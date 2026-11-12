#import "ViPERBridge.h"
#include "ViPERParams.h"
#include "viper/ViPER.h"
#include <atomic>
#include <cstring>
#include <vector>

#ifndef VIPER_VERSION_CODE
#define VIPER_VERSION_CODE 0
#endif
#ifndef VIPER_VERSION_NAME
#define VIPER_VERSION_NAME "0.0.0"
#endif

struct ViPERCommand {
  enum Type : uint8_t {
    APPLY_PARAMS,
    SET_SAMPLE_RATE,
  };
  Type type;
  viper::ViPERParams params;
  uint32_t sampleRate;
};

static constexpr int kCommandQueueSize = 64;
static constexpr size_t kMaxFrameCount = 4096;

@implementation ViPERBridge {
  ViPER _engine;
  std::vector<float> _processBuffer;

  ViPERCommand _commandQueue[kCommandQueueSize];
  std::atomic<uint32_t> _cmdHead;
  std::atomic<uint32_t> _cmdTail;
}

- (instancetype)init {
  self = [super init];
  if (self) {
    _processBuffer.resize(kMaxFrameCount * 2);
    _cmdHead.store(0, std::memory_order_relaxed);
    _cmdTail.store(0, std::memory_order_relaxed);
  }
  return self;
}

- (void)enqueueCommand:(const ViPERCommand &)cmd {
  uint32_t head = _cmdHead.load(std::memory_order_relaxed);
  uint32_t tail = _cmdTail.load(std::memory_order_acquire);
  uint32_t nextHead = (head + 1) % kCommandQueueSize;
  if (nextHead == tail) {
    return;
  }
  _commandQueue[head] = cmd;
  _cmdHead.store(nextHead, std::memory_order_release);
}

- (void)drainCommands {
  uint32_t tail = _cmdTail.load(std::memory_order_relaxed);
  uint32_t head = _cmdHead.load(std::memory_order_acquire);
  while (tail != head) {
    const auto &cmd = _commandQueue[tail];
    switch (cmd.type) {
    case ViPERCommand::APPLY_PARAMS:
      _engine.ApplyParams(cmd.params);
      break;
    case ViPERCommand::SET_SAMPLE_RATE:
      _engine.SetSamplingRate(cmd.sampleRate);
      _engine.ResetAllEffects();
      break;
    }
    tail = (tail + 1) % kCommandQueueSize;
  }
  _cmdTail.store(tail, std::memory_order_release);
}

- (void)processAudio:(float *)buffer frameCount:(uint32_t)frameCount {
  [self drainCommands];

  uint32_t sampleCount = frameCount * 2;
  if (_processBuffer.size() < sampleCount) {
    _processBuffer.resize(sampleCount);
  }
  memcpy(_processBuffer.data(), buffer, sampleCount * sizeof(float));
  _engine.Process(_processBuffer, frameCount);
  memcpy(buffer, _processBuffer.data(), sampleCount * sizeof(float));
}

- (void)setSamplingRate:(uint32_t)rate {
  ViPERCommand cmd{};
  cmd.type = ViPERCommand::SET_SAMPLE_RATE;
  cmd.sampleRate = rate;
  [self enqueueCommand:cmd];
}

- (uint32_t)getSamplingRate {
  return _engine.GetSamplingRate();
}

- (uint64_t)getProcessedFrames {
  return _engine.GetProcessedFrames();
}

- (NSString *)getVersionName {
  return @VIPER_VERSION_NAME;
}

- (uint32_t)getVersionCode {
  return VIPER_VERSION_CODE;
}

#pragma mark - Wave B typed dispatch

- (NSUInteger)viperParamsSize {
  return sizeof(viper::ViPERParams);
}

- (void)applyParams:(NSData *)data {
  if (data.length != sizeof(viper::ViPERParams)) {
    NSLog(@"applyParams: size mismatch (%lu got, %zu expected) — Swift "
          @"layout drift?",
          (unsigned long)data.length, sizeof(viper::ViPERParams));
    return;
  }
  ViPERCommand cmd{};
  cmd.type = ViPERCommand::APPLY_PARAMS;
  std::memcpy(&cmd.params, data.bytes, sizeof(viper::ViPERParams));
  [self enqueueCommand:cmd];
}

- (uint32_t)loadConvolverKernel:(const float *)samples
                     frameCount:(uint32_t)frameCount
                       channels:(uint32_t)channels
                       kernelId:(uint32_t)kernelId {
  auto resolvedId =
      _engine.LoadConvolverKernel(samples, frameCount, channels, kernelId);
  return resolvedId.has_value() ? *resolvedId : 0;
}

- (void)unloadConvolverKernel {
  _engine.UnloadConvolverKernel();
}

- (BOOL)loadDdcCoefficients:(const float * _Nullable)sec44100
                    sec48000:(const float * _Nullable)sec48000
                sectionCount:(uint32_t)sectionCount {
  auto *p44 = reinterpret_cast<const viper::BiquadSection *>(sec44100);
  auto *p48 = reinterpret_cast<const viper::BiquadSection *>(sec48000);
  _engine.LoadDdcCoefficients(p44, p48, sectionCount);
  return YES;
}

@end
