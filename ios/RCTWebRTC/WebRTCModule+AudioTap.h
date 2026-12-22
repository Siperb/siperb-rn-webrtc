#import "SiperbAudioTap.h"
#import "WebRTCModule.h"

NS_ASSUME_NONNULL_BEGIN

/**
 * Native audio taps (on-device live transcription). For NATIVE consumers only — a module that reaches
 * WebRTCModule through the module registry; audio never crosses into JS here. The Android twin is
 * WebRTCModule.addAudioTap / removeAudioTap.
 */
@interface WebRTCModule (AudioTap)

/**
 * Attach `tap` to the audio of `trackId`. Returns @"local" (the microphone, post-AEC), @"remote" (that
 * remote track's decoded audio), or nil (no such audio track, or no mic capture on this factory).
 * Re-attaching a tap first detaches it. Thread-safe: hops onto the module's worker queue, where the
 * track maps live — never call it FROM that queue.
 */
- (nullable NSString *)siperbAddAudioTap:(id<SiperbAudioTap>)tap trackId:(NSString *)trackId;

/** Detach `tap` (a no-op if it is not attached). Asynchronous, on the worker queue. */
- (void)siperbRemoveAudioTap:(id<SiperbAudioTap>)tap;

@end

NS_ASSUME_NONNULL_END
