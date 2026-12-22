#import <AVFoundation/AVFoundation.h>
#import <Foundation/Foundation.h>

#import <WebRTC/WebRTC.h>

NS_ASSUME_NONNULL_BEGIN

/**
 * A NATIVE consumer of call audio — e.g. on-device live transcription. Attached with
 * -[WebRTCModule siperbAddAudioTap:trackId:] (WebRTCModule+AudioTap.h): a LOCAL audio track taps the
 * microphone at the call recorder's read-only point (the audio processing module's capture
 * post-processing delegate, i.e. AFTER echo cancellation); a REMOTE audio track taps that track's
 * decoded audio through an RTCAudioRenderer (a track takes several, so a recording on the same
 * track is untouched).
 *
 * Audio never goes to JS through this protocol: it exists so a native module can read the call's
 * audio without a second capture path (which would fight WebRTC for the microphone).
 *
 * The callback runs on a REAL-TIME WebRTC audio thread. Copy what you need and return; never block,
 * allocate heavily or do IO. `samples` is reused by the caller after you return.
 * (The Android twin is com.oney.WebRTCModule.audio.SiperbAudioTap.)
 */
@protocol SiperbAudioTap <NSObject>

/** Mono 16-bit PCM: `frames` samples at `sampleRate` Hz (typically 48000). */
- (void)siperbAudioSamples:(const int16_t *)samples frames:(NSUInteger)frames sampleRate:(double)sampleRate;

@end

/**
 * Renders one remote RTCAudioTrack into a SiperbAudioTap: downmixes whatever PCM shape the track
 * delivers (float32 or int16, interleaved or not) to mono int16. Attached and detached by
 * WebRTCModule+AudioTap.
 */
@interface SiperbAudioTapRenderer : NSObject<RTCAudioRenderer>

@property(nonatomic, strong, readonly) RTCAudioTrack *track;

- (instancetype)initWithTrack:(RTCAudioTrack *)track tap:(id<SiperbAudioTap>)tap;

@end

NS_ASSUME_NONNULL_END
