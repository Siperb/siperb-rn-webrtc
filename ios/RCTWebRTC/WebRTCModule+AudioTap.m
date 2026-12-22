#import <React/RCTLog.h>

#import "CallAudioRecordingManager.h"
#import "WebRTCModule+AudioTap.h"
#import "WebRTCModule+RTCPeerConnection.h"

@implementation WebRTCModule (AudioTap)

// tap → its detach block. Confined to the worker queue (a category can't add ivars; there is one module).
static NSMapTable<id<SiperbAudioTap>, dispatch_block_t> *SiperbAudioTapDetachers(void) {
    static NSMapTable *map;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        map = [NSMapTable strongToStrongObjectsMapTable];
    });
    return map;
}

- (RTCAudioTrack *)siperbRemoteAudioTrack:(NSString *)trackId {
    for (NSNumber *peerConnectionId in self.peerConnections) {
        RTCMediaStreamTrack *track = self.peerConnections[peerConnectionId].remoteTracks[trackId];
        if ([track isKindOfClass:[RTCAudioTrack class]]) {
            return (RTCAudioTrack *)track;
        }
    }
    return nil;
}

- (NSString *)siperbAddAudioTapOnWorker:(id<SiperbAudioTap>)tap trackId:(NSString *)trackId {
    NSMapTable<id<SiperbAudioTap>, dispatch_block_t> *detachers = SiperbAudioTapDetachers();
    dispatch_block_t previous = [detachers objectForKey:tap];
    if (previous != nil) {
        [detachers removeObjectForKey:tap];
        previous();
    }
    RTCMediaStreamTrack *local = self.localTracks[trackId];
    if ([local isKindOfClass:[RTCAudioTrack class]]) {
        CallAudioRecordingManager *manager = [CallAudioRecordingManager sharedManager];
        if (!manager.micCaptureAvailable) {
            RCTLogWarn(@"[AudioTap] no mic capture on this audio processing module");
            return nil;
        }
        [manager.micDelegate siperbAddMicTap:tap];
        __weak CallRecordingAudioProcessingDelegate *delegate = manager.micDelegate;
        [detachers setObject:^{
            [delegate siperbRemoveMicTap:tap];
        } forKey:tap];
        return @"local";
    }
    RTCAudioTrack *remote = [self siperbRemoteAudioTrack:trackId];
    if (remote != nil) {
        SiperbAudioTapRenderer *renderer = [[SiperbAudioTapRenderer alloc] initWithTrack:remote tap:tap];
        [remote addRenderer:renderer];
        [detachers setObject:^{
            [renderer.track removeRenderer:renderer];
        } forKey:tap];
        return @"remote";
    }
    return nil;
}

- (NSString *)siperbAddAudioTap:(id<SiperbAudioTap>)tap trackId:(NSString *)trackId {
    __block NSString *kind = nil;
    dispatch_sync(self.workerQueue, ^{
        kind = [self siperbAddAudioTapOnWorker:tap trackId:trackId];
    });
    return kind;
}

- (void)siperbRemoveAudioTap:(id<SiperbAudioTap>)tap {
    dispatch_async(self.workerQueue, ^{
        NSMapTable<id<SiperbAudioTap>, dispatch_block_t> *detachers = SiperbAudioTapDetachers();
        dispatch_block_t detach = [detachers objectForKey:tap];
        if (detach != nil) {
            [detachers removeObjectForKey:tap];
            detach();
        }
    });
}

@end
