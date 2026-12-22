package com.oney.WebRTCModule.audio;

/**
 * A NATIVE consumer of call audio — e.g. on-device live transcription. Attached with
 * {@code WebRTCModule.addAudioTap(trackId, tap)}: a LOCAL audio track taps the microphone at the
 * same read-only point the call recorder uses (the ADM's samples callback: the platform's
 * VOICE_COMMUNICATION capture, i.e. after echo cancellation); a REMOTE audio track taps that
 * track's decoded audio through an AudioTrackSink.
 *
 * Audio never goes to JS through this interface: it exists so a native module can read the
 * call's audio without a second capture path (which would fight WebRTC for the microphone).
 *
 * onAudio runs on a REAL-TIME WebRTC audio thread. Copy what you need and return; never block,
 * allocate heavily or do IO. {@code samples} is reused by the caller after you return.
 */
public interface SiperbAudioTap {
    /**
     * @param samples    interleaved 16-bit PCM (only the first {@code count} entries are valid)
     * @param count      total samples (frames × channels)
     * @param sampleRate Hz, as delivered (typically 48000)
     * @param channels   channel count
     */
    void onAudio(short[] samples, int count, int sampleRate, int channels);
}
