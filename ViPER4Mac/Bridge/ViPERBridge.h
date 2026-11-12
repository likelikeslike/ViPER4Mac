#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface ViPERBridge : NSObject

- (instancetype)init;
- (void)processAudio:(float *)buffer frameCount:(uint32_t)frameCount;

- (void)applyParams:(NSData *)data;
- (NSUInteger)viperParamsSize;

- (uint32_t)loadConvolverKernel:(const float *)samples
                     frameCount:(uint32_t)frameCount
                       channels:(uint32_t)channels
                       kernelId:(uint32_t)kernelId;
- (void)unloadConvolverKernel;

- (BOOL)loadDdcCoefficients:(const float * _Nullable)sec44100
                    sec48000:(const float * _Nullable)sec48000
                sectionCount:(uint32_t)sectionCount;

- (void)setSamplingRate:(uint32_t)rate;
- (uint32_t)getSamplingRate;
- (uint64_t)getProcessedFrames;
- (NSString *)getVersionName;
- (uint32_t)getVersionCode;

@end

NS_ASSUME_NONNULL_END
