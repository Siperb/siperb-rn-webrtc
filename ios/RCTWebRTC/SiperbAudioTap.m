#import "SiperbAudioTap.h"

@implementation SiperbAudioTapRenderer {
    // Weak: the tap's owner (the speech module) owns the tap; the module's detach map owns this.
    __weak id<SiperbAudioTap> _tap;
    // Reusable downmix buffer; only touched on this track's audio delivery thread.
    int16_t *_monoBuffer;
    NSUInteger _monoCapacity;
}

- (instancetype)initWithTrack:(RTCAudioTrack *)track tap:(id<SiperbAudioTap>)tap {
    self = [super init];
    if (self) {
        _track = track;
        _tap = tap;
    }
    return self;
}

- (void)dealloc {
    free(_monoBuffer);
}

static inline int16_t SiperbClampS16(float sample) {
    if (sample > 32767.0f) {
        return 32767;
    }
    if (sample < -32768.0f) {
        return -32768;
    }
    return (int16_t)sample;
}

- (void)renderPCMBuffer:(AVAudioPCMBuffer *)pcmBuffer {
    id<SiperbAudioTap> tap = _tap;
    if (tap == nil) {
        return;
    }
    AVAudioFormat *format = pcmBuffer.format;
    NSUInteger frames = pcmBuffer.frameLength;
    NSUInteger channels = format.channelCount;
    double sampleRate = format.sampleRate;
    if (frames == 0 || channels == 0 || sampleRate <= 0) {
        return;
    }
    if (frames > _monoCapacity) {
        int16_t *grown = realloc(_monoBuffer, frames * sizeof(int16_t));
        if (grown == NULL) {
            return;
        }
        _monoBuffer = grown;
        _monoCapacity = frames;
    }
    // Same four shapes RemoteAudioSink handles (renderer floats are normalized [-1, 1]).
    if (format.commonFormat == AVAudioPCMFormatFloat32 && pcmBuffer.floatChannelData != NULL) {
        float *const *data = pcmBuffer.floatChannelData;
        const float scale = 32767.0f / (float)channels;
        for (NSUInteger i = 0; i < frames; i++) {
            float acc = 0;
            for (NSUInteger c = 0; c < channels; c++) {
                acc += format.isInterleaved ? data[0][i * channels + c] : data[c][i];
            }
            _monoBuffer[i] = SiperbClampS16(acc * scale);
        }
    }
    else if (format.commonFormat == AVAudioPCMFormatInt16 && pcmBuffer.int16ChannelData != NULL) {
        int16_t *const *data = pcmBuffer.int16ChannelData;
        for (NSUInteger i = 0; i < frames; i++) {
            int32_t acc = 0;
            for (NSUInteger c = 0; c < channels; c++) {
                acc += format.isInterleaved ? data[0][i * channels + c] : data[c][i];
            }
            _monoBuffer[i] = (int16_t)(acc / (int32_t)channels);
        }
    }
    else {
        return;
    }
    [tap siperbAudioSamples:_monoBuffer frames:frames sampleRate:sampleRate];
}

@end
