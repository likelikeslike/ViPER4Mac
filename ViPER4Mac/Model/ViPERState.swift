import CoreAudio
import Foundation
import Observation
import ServiceManagement
import SwiftUI

private let logger = AppLogger(category: "ViPERState")

struct EqPreset: Codable {
  let name: String
  let bandCount: Int
  let bands: [Float]
}

struct DynSysPreset: Codable {
  let name: String
  let xLow: Int
  let xHigh: Int
  let yLow: Int
  let yHigh: Int
  let sideGainLow: Float
  let sideGainHigh: Float
}

struct PresetInfo {
  let name: String
  let createdAt: Int64
  let updatedAt: Int64
}

@Observable
final class ViPERState {
  static let shared = ViPERState()

  var bridge: ViPERBridge {
    AudioEngine.shared.viperBridge
  }

  struct BuiltinDsPreset {
    let key: String
    let name: LocalizedStringKey
    let coeffs: String
  }

  static let dynamicSystemDevices: [BuiltinDsPreset] = [
    BuiltinDsPreset(key: "ds_device_extreme_headphone_v2", name: "Extreme Headphone (v2)", coeffs: "140;6200;40;60;0.1;0.8"),
    BuiltinDsPreset(key: "ds_device_high_end_headphone_v2", name: "High-End Headphone (v2)", coeffs: "180;5800;55;80;0.1;0.7"),
    BuiltinDsPreset(key: "ds_device_common_headphone_v2", name: "Common Headphone (v2)", coeffs: "300;5600;60;105;0.1;0.5"),
    BuiltinDsPreset(key: "ds_device_low_end_headphone_v2", name: "Low-End Headphone (v2)", coeffs: "600;5400;60;105;0.1;0.2"),
    BuiltinDsPreset(key: "ds_device_common_earphone_v2", name: "Common Earphone (v2)", coeffs: "100;5600;40;80;0.5;0.5"),
    BuiltinDsPreset(key: "ds_device_extreme_headphone_v1", name: "Extreme Headphone (v1)", coeffs: "1200;6200;40;80;0;0.2"),
    BuiltinDsPreset(key: "ds_device_high_end_headphone_v1", name: "High-End Headphone (v1)", coeffs: "1000;6200;40;80;0;0.1"),
    BuiltinDsPreset(key: "ds_device_common_headphone_v1", name: "Common Headphone (v1)", coeffs: "800;6200;40;80;0.1;0"),
    BuiltinDsPreset(key: "ds_device_common_earphone_v1", name: "Common Earphone (v1)", coeffs: "400;6200;40;80;0.1;0"),
  ]

  struct MasterLimiterState: Codable {
    var threshold: Float = 1.0
    var outputVolume: Float = 1.0
    var channelPan: Float = 0.0
  }

  struct PlaybackGainControlState: Codable {
    var enable = false
    var strength: Float = 1.0
    var maxGain: Float = 1.0
    var outputThreshold: Float = 1.0
  }

  struct FetCompressorState: Codable {
    var enable = false
    var threshold: Float = ViperUnits.compressorDbToRaw(-18.0)
    var ratio: Float = ViperUnits.compressorRatioToRaw(1.0)
    var kneeAuto = true
    var knee: Float = 0.0
    var kneeMulti: Float = 0.0
    var gainAuto = true
    var gain: Float = 0.0
    var attackAuto = true
    var attack: Float = ViperUnits.compressorMsToSeconds(20.0)
    var maxAttack: Float = ViperUnits.compressorMsToSeconds(80.0)
    var releaseAuto = true
    var release: Float = ViperUnits.compressorMsToSeconds(50.0)
    var maxRelease: Float = ViperUnits.compressorMsToSeconds(100.0)
    var crest: Float = ViperUnits.compressorMsToSeconds(100.0)
    var adapt: Float = ViperUnits.compressorAdaptAmountToSeconds(0.5)
    var noClip = true
  }

  struct MultibandCompressorState: Codable {
    var enable = false
    var bandEnables: [Bool] = [true, true, true, true, true]
    var crossovers: [Int] = [120, 500, 4000, 8000]
    var thresholds: [Float] = Array(repeating: ViperUnits.compressorDbToRaw(-18.0), count: 5)
    var ratios: [Float] = Array(repeating: ViperUnits.compressorRatioToRaw(0.5), count: 5)
    var gains: [Float] = Array(repeating: 0.0, count: 5)
    var knees: [Float] = Array(repeating: 0.0, count: 5)
    var kneeMultis: [Float] = Array(repeating: 0.0, count: 5)
    var attacks: [Float] = Array(repeating: ViperUnits.compressorMsToSeconds(1.0), count: 5)
    var maxAttacks: [Float] = Array(repeating: ViperUnits.compressorMsToSeconds(44.0), count: 5)
    var releases: [Float] = Array(repeating: ViperUnits.compressorMsToSeconds(100.0), count: 5)
    var maxReleases: [Float] = Array(repeating: ViperUnits.compressorMsToSeconds(200.0), count: 5)
    var crests: [Float] = Array(repeating: ViperUnits.compressorMsToSeconds(100.0), count: 5)
    var adapts: [Float] = Array(repeating: ViperUnits.compressorAdaptAmountToSeconds(0.5), count: 5)
    var kneeAutos: [Bool] = [true, true, true, true, true]
    var gainAutos: [Bool] = [true, true, true, true, true]
    var attackAutos: [Bool] = [true, true, true, true, true]
    var releaseAutos: [Bool] = [true, true, true, true, true]
    var noClips: [Bool] = [true, true, true, true, true]
  }

  struct DynamicEqState: Codable {
    var enable = false
    var bandCount: Int = 3
    var freqs: [Int] = [60, 150, 400]
    var qs: [Float] = [1.0, 1.0, 1.5]
    var gains: [Float] = [0.0, 0.0, 0.0]
    var thresholds: [Float] = [-20.0, -20.0, -20.0]
    var attacks: [Float] = [10.0, 10.0, 10.0]
    var releases: [Float] = [100.0, 100.0, 100.0]
    var filterTypes: [Int] = [0, 0, 0]
  }

  struct StereoImagerState: Codable {
    var enable = false
    var lowWidth: Float = 1.0
    var midWidth: Float = 1.0
    var highWidth: Float = 1.0
    var lowCrossover: Int = 200
    var highCrossover: Int = 4000
  }

  struct LufsState: Codable {
    var enable = false
    var target: Float = -14.0
    var maxGain: Float = 6.0
    var speed: Int = 1
  }

  struct PsychoacousticBassState: Codable {
    var enable = false
    var cutoff: Int = 80
    var intensity: Float = 0.5
    var harmonicOrder: Int = 3
    var originalLevel: Float = 1.0
  }

  struct DdcState: Codable {
    var enable = false
    var device: String = ""
  }

  struct SpectrumExtensionState: Codable {
    var enable = false
    var strength: Int = 7600
    var exciter: Float = 0.0
  }

  struct EqualizerState: Codable {
    var enable = false
    var bandCount: Int = 10
    var bands: [Float] = Array(repeating: 0.0, count: 10)
    var presetId: Int? = nil
    var bandsMap: [Int: [Float]] = [10: Array(repeating: 0.0, count: 10)]

    enum CodingKeys: String, CodingKey {
      case enable, bandCount, bands, presetId
    }
  }

  struct ConvolverState: Codable {
    var enable = false
    var kernelFile: String = ""
    var crossChannel: Float = 0.0
  }

  struct FieldSurroundState: Codable {
    var enable = false
    var widening: Float = 0.0
    var midImage: Float = 1.5
    var depth: Int = 200
  }

  struct DiffSurroundState: Codable {
    var enable = false
    var delay: Float = 5.0
    var reverse: Bool = false
    var wetDryMix: Float = 1.0
    var lpCutoff: Int = 0
  }

  struct HeadphoneSurroundState: Codable {
    var enable = false
    var quality: Int = 0
  }

  struct ReverbState: Codable {
    var enable = false
    var roomSize: Float = 0.0
    var width: Float = 0.0
    var damp: Float = 0.5
    var wet: Float = 0.0
    var dry: Float = 1.0
  }

  struct DynamicSystemState: Codable {
    var enable = false
    var presetId: Int? = nil
    var device: Int = 0
    var strength: Float = 1.0
    var xLow: Int = 100
    var xHigh: Int = 5600
    var yLow: Int = 40
    var yHigh: Int = 80
    var sideGainLow: Float = 0.5
    var sideGainHigh: Float = 0.5
  }

  struct BassState: Codable {
    var enable = false
    var mode: Int = 0
    var frequency: Int = 60
    var gain: Float = 0.5
    var antiPop: Bool = false
  }

  struct BassMonoState: Codable {
    var enable = false
    var mode: Int = 0
    var frequency: Int = 60
    var gain: Float = 0.5
    var antiPop: Bool = false
  }

  struct ClarityState: Codable {
    var enable = false
    var mode: Int = 0
    var gain: Float = 0.5
  }

  struct TubeSimulatorState: Codable {
    var enable = false
    var model: Int = 0
    var drive: Float = 0.5
    var mix: Float = 0.3

    enum CodingKeys: String, CodingKey {
      case enable, model, drive, mix
    }

    init() {}

    init(from decoder: Decoder) throws {
      let container = try decoder.container(keyedBy: CodingKeys.self)
      enable = try container.decodeIfPresent(Bool.self, forKey: .enable) ?? false
      model = try container.decodeIfPresent(Int.self, forKey: .model) ?? 0
      let decodedDrive = try container.decodeIfPresent(Float.self, forKey: .drive) ?? 0.5
      drive = min(max(decodedDrive, 0.0), 1.0)
      mix = try container.decodeIfPresent(Float.self, forKey: .mix) ?? 0.3
    }
  }

  struct CureState: Codable {
    var enable = false
    var crossfeedPreset: Int = 0
  }

  struct AnalogXState: Codable {
    var enable = false
    var mode: Int = 0
  }

  struct SpeakerCorrectionState: Codable {
    var enable = false
  }

  struct ModeState: Codable {
    var schemaVersion: Double? = nil
    var name: String? = nil
    var createdAt: Int64? = nil
    var updatedAt: Int64? = nil
    var masterLimiter = MasterLimiterState()
    var playbackGainControl = PlaybackGainControlState()
    var lufs = LufsState()
    var fetCompressor = FetCompressorState()
    var multibandCompressor = MultibandCompressorState()
    var ddc = DdcState()
    var spectrumExtension = SpectrumExtensionState()
    var equalizer = EqualizerState()
    var dynamicEq = DynamicEqState()
    var convolver = ConvolverState()
    var fieldSurround = FieldSurroundState()
    var diffSurround = DiffSurroundState()
    var stereoImager = StereoImagerState()
    var headphoneSurround = HeadphoneSurroundState()
    var reverb = ReverbState()
    var dynamicSystem = DynamicSystemState()
    var psychoacousticBass = PsychoacousticBassState()
    var bass = BassState()
    var bassMono = BassMonoState()
    var clarity = ClarityState()
    var cure = CureState()
    var tubeSimulator = TubeSimulatorState()
    var analogX = AnalogXState()
    var speakerCorrection = SpeakerCorrectionState()
  }

  private var suppressDispatch = false

  var isEnabled = true {
    didSet {
      guard isEnabled != oldValue else { return }
      AudioEngine.shared.processingEnabled = isEnabled
      logger.info("Processing \(isEnabled ? "enabled" : "disabled")")
    }
  }

  var launchAtLogin: Bool = SMAppService.mainApp.status == .enabled {
    didSet {
      do {
        if launchAtLogin {
          try SMAppService.mainApp.register()
        } else {
          try SMAppService.mainApp.unregister()
        }
      } catch {
        launchAtLogin = SMAppService.mainApp.status == .enabled
      }
    }
  }

  var outputVolume: Float = 1.0 {
    didSet { dispatchTypedSnapshot() }
  }

  var channelPan: Float = 0.0 {
    didSet { dispatchTypedSnapshot() }
  }

  var limiter: Float = 1.0 {
    didSet { dispatchTypedSnapshot() }
  }

  var convolutionEnabled = false {
    didSet {
      guard !suppressDispatch else { return }
      dispatchTypedSnapshot()
    }
  }

  var convolutionCrossChannel: Float = 0.0 {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var convolutionKernelPath: String = ""

  var headphoneSurroundEnabled = false {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var headphoneSurroundQuality: Int = 0 {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var ddcEnabled = false {
    didSet {
      guard !suppressDispatch else { return }
      dispatchTypedSnapshot()
    }
  }

  var ddcFilePath: String = ""

  var spectrumExtensionEnabled = false {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var spectrumExtensionStrength: Int = 7600 {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var spectrumExtensionExciter: Float = 0.0 {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var equalizerEnabled = false {
    didSet { dispatchTypedSnapshot() }
  }

  var equalizerBandCount: Int = 10
  var equalizerBands: [Float] = Array(repeating: 0.0, count: 10)
  var equalizerBandsMap: [Int: [Float]] = [10: Array(repeating: 0.0, count: 10)]

  var fieldSurroundEnabled = false {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var fieldSurroundWidening: Float = 0.0 {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var fieldSurroundMidImage: Float = 1.5 {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var fieldSurroundDepth: Int = 200 {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var diffSurroundEnabled = false {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var diffSurroundDelay: Float = 5.0 {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var diffSurroundReverse: Bool = false {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var reverbEnabled = false {
    didSet { dispatchTypedSnapshot() }
  }

  var reverbRoomSize: Float = 0.0 {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var reverbRoomWidth: Float = 0.0 {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var reverbDampening: Float = 0.5 {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var reverbWet: Float = 0.0 {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var reverbDry: Float = 1.0 {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var dynamicSystemEnabled = false {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var dynamicSystemDevice: Int = 0 {
    didSet {
      guard !suppressDispatch else { return }
      applyDynamicSystemDevice(dynamicSystemDevice)
    }
  }

  var dynamicSystemStrength: Float = 0.5 {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var dynamicSystemXLow: Int = 100 {
    didSet {
      guard !suppressDispatch else { return }
      markDsCustom()
      dispatchTypedSnapshot()
    }
  }

  var dynamicSystemXHigh: Int = 5600 {
    didSet {
      guard !suppressDispatch else { return }
      markDsCustom()
      dispatchTypedSnapshot()
    }
  }

  var dynamicSystemYLow: Int = 40 {
    didSet {
      guard !suppressDispatch else { return }
      markDsCustom()
      dispatchTypedSnapshot()
    }
  }

  var dynamicSystemYHigh: Int = 80 {
    didSet {
      guard !suppressDispatch else { return }
      markDsCustom()
      dispatchTypedSnapshot()
    }
  }

  var dynamicSystemSideGainLow: Float = 0.5 {
    didSet {
      guard !suppressDispatch else { return }
      markDsCustom()
      dispatchTypedSnapshot()
    }
  }

  var dynamicSystemSideGainHigh: Float = 0.5 {
    didSet {
      guard !suppressDispatch else { return }
      markDsCustom()
      dispatchTypedSnapshot()
    }
  }

  var fetCompressorEnabled = false {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var fetCompressorThreshold: Float = ViperUnits.compressorDbToRaw(-18.0) {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var fetCompressorRatio: Float = ViperUnits.compressorRatioToRaw(1.0) {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var fetCompressorAutoKnee = true {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var fetCompressorKnee: Float = 0.0 {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var fetCompressorKneeMulti: Float = 0.0 {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var fetCompressorAutoGain = true {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var fetCompressorGain: Float = 0.0 {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var fetCompressorAutoAttack = true {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var fetCompressorAttack: Float = ViperUnits.compressorMsToSeconds(20.0) {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var fetCompressorMaxAttack: Float = ViperUnits.compressorMsToSeconds(80.0) {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var fetCompressorAutoRelease = true {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var fetCompressorRelease: Float = ViperUnits.compressorMsToSeconds(50.0) {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var fetCompressorMaxRelease: Float = ViperUnits.compressorMsToSeconds(100.0) {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var fetCompressorCrest: Float = ViperUnits.compressorMsToSeconds(100.0) {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var fetCompressorAdapt: Float = ViperUnits.compressorAdaptAmountToSeconds(0.5) {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var fetCompressorNoClip = true {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var diffSurroundWetDryMix: Float = 1.0 {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var diffSurroundLpCutoff: Int = 0 {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var stereoImagerEnabled = false {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var stereoImagerLowWidth: Float = 1.0 {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var stereoImagerMidWidth: Float = 1.0 {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var stereoImagerHighWidth: Float = 1.0 {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var stereoImagerLowCrossover: Int = 200 {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var stereoImagerHighCrossover: Int = 4000 {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var lufsEnabled = false {
    didSet { dispatchTypedSnapshot() }
  }

  var lufsTarget: Float = -14.0 {
    didSet { dispatchTypedSnapshot() }
  }

  var lufsMaxGain: Float = 6.0 {
    didSet { dispatchTypedSnapshot() }
  }

  var lufsSpeed: Int = 1 {
    didSet { dispatchTypedSnapshot() }
  }

  var psychoacousticBassEnabled = false {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var psychoacousticBassCutoff: Int = 80 {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var psychoacousticBassIntensity: Float = 0.5 {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var psychoacousticBassHarmonicOrder: Int = 3 {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var psychoacousticBassOriginalLevel: Float = 1.0 {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var dynamicEqEnabled = false {
    didSet { dispatchTypedSnapshot() }
  }

  var dynamicEqBandCount: Int = 3
  var dynEqSelectedBand: Int = 0
  var dynamicEqFreqs: [Int] = [60, 150, 400]
  var dynamicEqQs: [Float] = [1.0, 1.0, 1.5]
  var dynamicEqGains: [Float] = [0.0, 0.0, 0.0]
  var dynamicEqThresholds: [Float] = [-20.0, -20.0, -20.0]
  var dynamicEqAttacks: [Float] = [10.0, 10.0, 10.0]
  var dynamicEqReleases: [Float] = [100.0, 100.0, 100.0]
  var dynamicEqFilterTypes: [Int] = [0, 0, 0]

  var multibandCompressorEnabled = false {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var mbcSelectedBand: Int = 0
  var multibandCompressorCrossovers: [Int] = [120, 500, 4000, 8000]
  var multibandCompressorThresholds: [Float] = Array(repeating: ViperUnits.compressorDbToRaw(-18.0), count: 5)
  var multibandCompressorRatios: [Float] = Array(repeating: ViperUnits.compressorRatioToRaw(0.5), count: 5)
  var multibandCompressorGains: [Float] = Array(repeating: 0.0, count: 5)
  var multibandCompressorKnees: [Float] = Array(repeating: 0.0, count: 5)
  var multibandCompressorAttacks: [Float] = Array(repeating: ViperUnits.compressorMsToSeconds(1.0), count: 5)
  var multibandCompressorReleases: [Float] = Array(repeating: ViperUnits.compressorMsToSeconds(100.0), count: 5)
  var multibandCompressorAutoGains: [Bool] = [true, true, true, true, true]
  var multibandCompressorAutoAttacks: [Bool] = [true, true, true, true, true]
  var multibandCompressorAutoReleases: [Bool] = [true, true, true, true, true]
  var multibandCompressorAutoKnees: [Bool] = [true, true, true, true, true]
  var multibandCompressorKneeMultis: [Float] = Array(repeating: 0.0, count: 5)
  var multibandCompressorMaxAttacks: [Float] = Array(repeating: ViperUnits.compressorMsToSeconds(44.0), count: 5)
  var multibandCompressorMaxReleases: [Float] = Array(repeating: ViperUnits.compressorMsToSeconds(200.0), count: 5)
  var multibandCompressorCrests: [Float] = Array(repeating: ViperUnits.compressorMsToSeconds(100.0), count: 5)
  var multibandCompressorAdapts: [Float] = Array(repeating: ViperUnits.compressorAdaptAmountToSeconds(0.5), count: 5)
  var multibandCompressorBandEnables: [Bool] = [true, true, true, true, true]
  var multibandCompressorNoClips: [Bool] = [true, true, true, true, true]

  var viperBassEnabled = false {
    didSet { dispatchTypedSnapshot() }
  }

  var viperBassMode: Int = 0 {
    didSet { dispatchTypedSnapshot() }
  }

  var viperBassFrequency: Int = 60 {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var viperBassGain: Float = 0.5 {
    didSet { dispatchTypedSnapshot() }
  }

  var viperBassAntiPop: Bool = false {
    didSet { dispatchTypedSnapshot() }
  }

  var viperBassMonoEnabled = false {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var viperBassMonoMode: Int = 0 {
    didSet { dispatchTypedSnapshot() }
  }

  var viperBassMonoFrequency: Int = 60 {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var viperBassMonoGain: Float = 0.5 {
    didSet { dispatchTypedSnapshot() }
  }

  var viperBassMonoAntiPop: Bool = false {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var viperClarityEnabled = false {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var viperClarityMode: Int = 0 {
    didSet { dispatchTypedSnapshot() }
  }

  var viperClarityGain: Float = 0.5 {
    didSet { dispatchTypedSnapshot() }
  }

  var cureEnabled = false {
    didSet { dispatchTypedSnapshot() }
  }

  var cureCrossfeedStrength: Int = 0 {
    didSet { dispatchTypedSnapshot() }
  }

  var tubeSimulatorEnabled = false {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var tubeSimulatorModel: Int = 0 {
    didSet { dispatchTypedSnapshot() }
  }

  var tubeSimulatorDrive: Float = 0.5 {
    didSet { dispatchTypedSnapshot() }
  }

  var tubeSimulatorMix: Float = 0.3 {
    didSet { dispatchTypedSnapshot() }
  }

  var analogXEnabled = false {
    didSet { dispatchTypedSnapshot() }
  }

  var analogXMode: Int = 0 {
    didSet { dispatchTypedSnapshot() }
  }

  var speakerCorrectionEnabled = false {
    didSet {
      guard !suppressDispatch else { return }
      dispatchTypedSnapshot()
    }
  }

  var ddcFiles: [String] = []
  var kernelFiles: [String] = []
  var presetFiles: [String] = []
  var eqPresetFiles: [String] = []
  var dsPresetFiles: [String] = []

  var deviceProfiles: [DeviceProfileSummary] = []

  struct DeviceProfileSummary: Identifiable, Equatable {
    let uid: String
    let name: String
    let isHeadphone: Bool
    let lastConnected: Int
    var id: String {
      uid
    }
  }

  var currentDeviceUID: String = ""
  var currentDeviceName: String = ""

  var isProcessing = false
  var currentSampleRate: UInt32 = 0
  var outputDeviceName: String = "None"
  var dspVersion: String = "N/A"
  private var lastProcessedFrames: UInt64 = 0
  private var statusTimer: Timer?
  private var pendingSave: Bool = false

  var playbackGainControlEnabled = false {
    didSet { dispatchTypedSnapshot() }
  }

  var playbackGainControlStrength: Float = 1.0 {
    didSet { dispatchTypedSnapshot() }
  }

  var playbackGainControlMaxGain: Float = 1.0 {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  var playbackGainControlOutputThreshold: Float = 1.0 {
    didSet {
      dispatchTypedSnapshot()
    }
  }

  private(set) var isCurrentDeviceHeadphone: Bool = true

  private init() {
    suppressDispatch = true
    let detected = AudioOutputDetector.shared.currentOutputType
    isCurrentDeviceHeadphone = detected == .headphone
    refreshFileLists()
    restoreSettings()
    suppressDispatch = false
    reloadActiveFiles()
    dispatchTypedSnapshot()
    startStatusTimer()
    logger.info(
      "Init: device=\(isCurrentDeviceHeadphone ? "headphone" : "speaker")"
    )
  }

  private func startStatusTimer() {
    refreshEngineStatus()
    statusTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
      self?.refreshEngineStatus()
    }
  }

  func refreshEngineStatus() {
    let engine = AudioEngine.shared
    let newOutputName = engine.outputDeviceName
    if newOutputName != outputDeviceName {
      outputDeviceName = newOutputName
    }
    let newRate = bridge.getSamplingRate()
    if newRate != currentSampleRate {
      currentSampleRate = newRate
    }
    let newDspVersion = "\(bridge.getVersionName()) (\(bridge.getVersionCode()))"
    if newDspVersion != dspVersion {
      dspVersion = newDspVersion
    }
    let processedFrames = bridge.getProcessedFrames()
    let newProcessing = processedFrames > 0 && processedFrames != lastProcessedFrames
    if newProcessing != isProcessing {
      isProcessing = newProcessing
    }
    lastProcessedFrames = processedFrames
  }

  private func reloadActiveFiles() {
    if !ddcFilePath.isEmpty {
      let url = ProfileFileManager.shared.fileURL(name: ddcFilePath, type: .ddc)
      if FileManager.default.fileExists(atPath: url.path) {
        loadDDCFile(at: url)
      } else {
        logger.info("DDC file missing, clearing: \(ddcFilePath)")
        ddcFilePath = ""
        ddcEnabled = false
      }
    }
    if !convolutionKernelPath.isEmpty {
      let url = ProfileFileManager.shared.fileURL(name: convolutionKernelPath, type: .kernel)
      if FileManager.default.fileExists(atPath: url.path) {
        loadConvolverKernel(at: url)
      } else {
        logger.info("Convolver kernel missing, clearing: \(convolutionKernelPath)")
        convolutionKernelPath = ""
        convolutionEnabled = false
      }
    }
  }

  static func fitBand(_ src: [Int], _ n: Int, _ fill: Int) -> [Int] {
    (0 ..< n).map { $0 < src.count ? src[$0] : fill }
  }

  static func fitBand(_ src: [Float], _ n: Int, _ fill: Float) -> [Float] {
    (0 ..< n).map { $0 < src.count ? src[$0] : fill }
  }

  private func dispatchTypedSnapshot() {
    guard !suppressDispatch else { return }
    bridge.applyParams(activeModeSnapshot().toViperParams())
    pendingSave = true
  }

  func saveIfDirty() {
    guard pendingSave else { return }
    pendingSave = false
    saveSettings()
  }

  private func activeModeSnapshot() -> ModeState {
    var s = ModeState()
    s.masterLimiter.outputVolume = outputVolume
    s.masterLimiter.channelPan = channelPan
    s.masterLimiter.threshold = limiter
    s.convolver.enable = convolutionEnabled
    s.convolver.crossChannel = convolutionCrossChannel
    s.convolver.kernelFile = convolutionKernelPath
    s.headphoneSurround.enable = headphoneSurroundEnabled
    s.headphoneSurround.quality = headphoneSurroundQuality
    s.ddc.enable = ddcEnabled
    s.ddc.device = ddcFilePath
    s.spectrumExtension.enable = spectrumExtensionEnabled
    s.spectrumExtension.strength = spectrumExtensionStrength
    s.spectrumExtension.exciter = spectrumExtensionExciter
    s.equalizer.enable = equalizerEnabled
    s.equalizer.bandCount = equalizerBandCount
    s.equalizer.bands = equalizerBands
    s.equalizer.bandsMap = equalizerBandsMap
    s.fieldSurround.enable = fieldSurroundEnabled
    s.fieldSurround.widening = fieldSurroundWidening
    s.fieldSurround.midImage = fieldSurroundMidImage
    s.fieldSurround.depth = fieldSurroundDepth
    s.diffSurround.enable = diffSurroundEnabled
    s.diffSurround.delay = diffSurroundDelay
    s.diffSurround.reverse = diffSurroundReverse
    s.diffSurround.wetDryMix = diffSurroundWetDryMix
    s.diffSurround.lpCutoff = diffSurroundLpCutoff
    s.reverb.enable = reverbEnabled
    s.reverb.roomSize = reverbRoomSize
    s.reverb.width = reverbRoomWidth
    s.reverb.damp = reverbDampening
    s.reverb.wet = reverbWet
    s.reverb.dry = reverbDry
    s.dynamicSystem.enable = dynamicSystemEnabled
    s.dynamicSystem.device = dynamicSystemDevice
    s.dynamicSystem.strength = dynamicSystemStrength
    s.dynamicSystem.xLow = dynamicSystemXLow
    s.dynamicSystem.xHigh = dynamicSystemXHigh
    s.dynamicSystem.yLow = dynamicSystemYLow
    s.dynamicSystem.yHigh = dynamicSystemYHigh
    s.dynamicSystem.sideGainLow = dynamicSystemSideGainLow
    s.dynamicSystem.sideGainHigh = dynamicSystemSideGainHigh
    s.tubeSimulator.enable = tubeSimulatorEnabled
    s.tubeSimulator.model = tubeSimulatorModel
    s.tubeSimulator.drive = tubeSimulatorDrive
    s.tubeSimulator.mix = tubeSimulatorMix
    s.cure.enable = cureEnabled
    s.cure.crossfeedPreset = cureCrossfeedStrength
    s.analogX.enable = analogXEnabled
    s.analogX.mode = analogXMode
    s.speakerCorrection.enable = speakerCorrectionEnabled
    s.bass.enable = viperBassEnabled
    s.bass.mode = viperBassMode
    s.bass.frequency = viperBassFrequency
    s.bass.gain = viperBassGain
    s.bass.antiPop = viperBassAntiPop
    s.bassMono.enable = viperBassMonoEnabled
    s.bassMono.mode = viperBassMonoMode
    s.bassMono.frequency = viperBassMonoFrequency
    s.bassMono.gain = viperBassMonoGain
    s.bassMono.antiPop = viperBassMonoAntiPop
    s.clarity.enable = viperClarityEnabled
    s.clarity.mode = viperClarityMode
    s.clarity.gain = viperClarityGain
    s.playbackGainControl.enable = playbackGainControlEnabled
    s.playbackGainControl.strength = playbackGainControlStrength
    s.playbackGainControl.maxGain = playbackGainControlMaxGain
    s.playbackGainControl.outputThreshold = playbackGainControlOutputThreshold
    s.fetCompressor.enable = fetCompressorEnabled
    s.fetCompressor.threshold = fetCompressorThreshold
    s.fetCompressor.ratio = fetCompressorRatio
    s.fetCompressor.kneeAuto = fetCompressorAutoKnee
    s.fetCompressor.knee = fetCompressorKnee
    s.fetCompressor.kneeMulti = fetCompressorKneeMulti
    s.fetCompressor.gainAuto = fetCompressorAutoGain
    s.fetCompressor.gain = fetCompressorGain
    s.fetCompressor.attackAuto = fetCompressorAutoAttack
    s.fetCompressor.attack = fetCompressorAttack
    s.fetCompressor.maxAttack = fetCompressorMaxAttack
    s.fetCompressor.releaseAuto = fetCompressorAutoRelease
    s.fetCompressor.release = fetCompressorRelease
    s.fetCompressor.maxRelease = fetCompressorMaxRelease
    s.fetCompressor.crest = fetCompressorCrest
    s.fetCompressor.adapt = fetCompressorAdapt
    s.fetCompressor.noClip = fetCompressorNoClip
    s.stereoImager.enable = stereoImagerEnabled
    s.stereoImager.lowWidth = stereoImagerLowWidth
    s.stereoImager.midWidth = stereoImagerMidWidth
    s.stereoImager.highWidth = stereoImagerHighWidth
    s.stereoImager.lowCrossover = stereoImagerLowCrossover
    s.stereoImager.highCrossover = stereoImagerHighCrossover
    s.lufs.enable = lufsEnabled
    s.lufs.target = lufsTarget
    s.lufs.maxGain = lufsMaxGain
    s.lufs.speed = lufsSpeed
    s.psychoacousticBass.enable = psychoacousticBassEnabled
    s.psychoacousticBass.cutoff = psychoacousticBassCutoff
    s.psychoacousticBass.intensity = psychoacousticBassIntensity
    s.psychoacousticBass.harmonicOrder = psychoacousticBassHarmonicOrder
    s.psychoacousticBass.originalLevel = psychoacousticBassOriginalLevel
    s.dynamicEq.enable = dynamicEqEnabled
    s.dynamicEq.bandCount = dynamicEqBandCount
    let deqN = max(0, dynamicEqBandCount)
    s.dynamicEq.freqs = Array(dynamicEqFreqs.prefix(deqN))
    s.dynamicEq.qs = Array(dynamicEqQs.prefix(deqN))
    s.dynamicEq.gains = Array(dynamicEqGains.prefix(deqN))
    s.dynamicEq.thresholds = Array(dynamicEqThresholds.prefix(deqN))
    s.dynamicEq.attacks = Array(dynamicEqAttacks.prefix(deqN))
    s.dynamicEq.releases = Array(dynamicEqReleases.prefix(deqN))
    s.dynamicEq.filterTypes = Array(dynamicEqFilterTypes.prefix(deqN))
    s.multibandCompressor.enable = multibandCompressorEnabled
    s.multibandCompressor.crossovers = multibandCompressorCrossovers
    s.multibandCompressor.thresholds = multibandCompressorThresholds
    s.multibandCompressor.ratios = multibandCompressorRatios
    s.multibandCompressor.gains = multibandCompressorGains
    s.multibandCompressor.knees = multibandCompressorKnees
    s.multibandCompressor.attacks = multibandCompressorAttacks
    s.multibandCompressor.releases = multibandCompressorReleases
    s.multibandCompressor.gainAutos = multibandCompressorAutoGains
    s.multibandCompressor.attackAutos = multibandCompressorAutoAttacks
    s.multibandCompressor.releaseAutos = multibandCompressorAutoReleases
    s.multibandCompressor.kneeAutos = multibandCompressorAutoKnees
    s.multibandCompressor.kneeMultis = multibandCompressorKneeMultis
    s.multibandCompressor.maxAttacks = multibandCompressorMaxAttacks
    s.multibandCompressor.maxReleases = multibandCompressorMaxReleases
    s.multibandCompressor.crests = multibandCompressorCrests
    s.multibandCompressor.adapts = multibandCompressorAdapts
    s.multibandCompressor.bandEnables = multibandCompressorBandEnables
    s.multibandCompressor.noClips = multibandCompressorNoClips
    return s
  }

  func handleDeviceChanged(_ device: AudioOutputDetector.DeviceInfo) {
    let newIsHeadphone = device.type == .headphone
    let oldUID = currentDeviceUID
    let oldIsHeadphone = isCurrentDeviceHeadphone
    let typeChanged = newIsHeadphone != oldIsHeadphone
    let uidChanged = device.uid != oldUID && !device.uid.isEmpty

    guard typeChanged || uidChanged else { return }

    logger.info(
      "Device transition: \(oldIsHeadphone ? "headphone" : "speaker")/\(oldUID) -> \(newIsHeadphone ? "headphone" : "speaker")/\(device.uid)"
    )

    currentDeviceUID = device.uid
    currentDeviceName = device.name
    if typeChanged {
      isCurrentDeviceHeadphone = newIsHeadphone
    }

    if let modeState = readDeviceProfile(uid: device.uid) {
      applyModeStateToLiveProperties(modeState)
    }
    reloadActiveFiles()
    dispatchTypedSnapshot()
    pendingSave = false
    ensureDeviceEntry(device.uid, isHeadphone: newIsHeadphone)
  }

  private func writeDeviceProfile(uid: String, isHeadphone: Bool) {
    guard !uid.isEmpty else { return }
    let url = ProfileFileManager.shared.fileURL(
      name: "\(safeFileName(uid)).json", type: .deviceProfile
    )
    let snapshot = activeModeSnapshot()
    let encoder = JSONEncoder()
    encoder.outputFormatting = .prettyPrinted
    guard let data = try? encoder.encode(snapshot) else { return }
    var wrapper: [String: Any] = [
      "deviceUID": uid,
      "deviceName": currentDeviceUID == uid ? currentDeviceName : uid,
      "isHeadphone": isHeadphone,
      "lastConnected": Int(Date().timeIntervalSince1970 * 1000),
    ]
    if let settings = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
      wrapper["settings"] = settings
    }
    if let jsonData = try? JSONSerialization.data(withJSONObject: wrapper, options: .prettyPrinted) {
      try? jsonData.write(to: url)
    }
  }

  private func readDeviceProfile(uid: String) -> ModeState? {
    guard !uid.isEmpty else { return nil }
    let url = ProfileFileManager.shared.fileURL(
      name: "\(safeFileName(uid)).json", type: .deviceProfile
    )
    guard FileManager.default.fileExists(atPath: url.path),
          let data = try? Data(contentsOf: url),
          let wrapper = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
          let settings = wrapper["settings"] as? [String: Any],
          let settingsData = try? JSONSerialization.data(withJSONObject: settings),
          let modeState = try? JSONDecoder().decode(ModeState.self, from: settingsData)
    else { return nil }
    return modeState
  }

  func saveCurrentDeviceSettings() {
    guard !currentDeviceUID.isEmpty else { return }
    let url = ProfileFileManager.shared.fileURL(
      name: "\(safeFileName(currentDeviceUID)).json", type: .deviceProfile
    )

    var existingIsHp: Bool? = nil
    if let existingData = try? Data(contentsOf: url),
       let existingDict = try? JSONSerialization.jsonObject(with: existingData) as? [String: Any]
    {
      existingIsHp = existingDict["isHeadphone"] as? Bool
    }
    let isHp = existingIsHp ?? isCurrentDeviceHeadphone

    let snapshot = activeModeSnapshot()
    let encoder = JSONEncoder()
    encoder.outputFormatting = .prettyPrinted
    guard let data = try? encoder.encode(snapshot) else { return }
    var wrapper: [String: Any] = [
      "deviceUID": currentDeviceUID,
      "deviceName": currentDeviceName,
      "isHeadphone": isHp,
      "lastConnected": Int(Date().timeIntervalSince1970 * 1000),
    ]
    if let settings = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
      wrapper["settings"] = settings
    }
    if let jsonData = try? JSONSerialization.data(withJSONObject: wrapper, options: .prettyPrinted) {
      try? jsonData.write(to: url)
    }
  }

  private func safeFileName(_ uid: String) -> String {
    uid.replacingOccurrences(of: ":", with: "_")
  }

  func loadDeviceSettings(_ uid: String, isHeadphone: Bool) {
    let url = ProfileFileManager.shared.fileURL(
      name: "\(safeFileName(uid)).json", type: .deviceProfile
    )
    guard FileManager.default.fileExists(atPath: url.path),
          let data = try? Data(contentsOf: url),
          var wrapper = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
          let settings = wrapper["settings"] as? [String: Any],
          let settingsData = try? JSONSerialization.data(withJSONObject: settings)
    else {
      ensureDeviceEntry(uid, isHeadphone: isHeadphone)
      return
    }

    if (wrapper["isHeadphone"] as? Bool) != isHeadphone {
      wrapper["isHeadphone"] = isHeadphone
      if let fixed = try? JSONSerialization.data(withJSONObject: wrapper, options: .prettyPrinted) {
        try? fixed.write(to: url)
      }
    }

    guard let modeState = try? JSONDecoder().decode(ModeState.self, from: settingsData) else {
      return
    }
    applyModeStateToLiveProperties(modeState)
    dispatchTypedSnapshot()
    saveSettings()
  }

  func ensureDeviceEntry(_ uid: String, isHeadphone _: Bool) {
    let url = ProfileFileManager.shared.fileURL(
      name: "\(safeFileName(uid)).json", type: .deviceProfile
    )
    if !FileManager.default.fileExists(atPath: url.path) {
      saveCurrentDeviceSettings()
    } else {
      bumpDeviceLastConnected(uid)
    }
    refreshFileLists()
  }

  private func bumpDeviceLastConnected(_ uid: String) {
    let url = ProfileFileManager.shared.fileURL(
      name: "\(safeFileName(uid)).json", type: .deviceProfile
    )
    guard let data = try? Data(contentsOf: url),
          var dict = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
    else { return }
    dict["lastConnected"] = Int(Date().timeIntervalSince1970 * 1000)
    if let newData = try? JSONSerialization.data(withJSONObject: dict, options: .prettyPrinted) {
      try? newData.write(to: url)
    }
  }

  func renameDevice(_ uid: String, newName: String) {
    let url = ProfileFileManager.shared.fileURL(
      name: "\(safeFileName(uid)).json", type: .deviceProfile
    )
    guard let data = try? Data(contentsOf: url),
          var dict = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
    else { return }
    dict["deviceName"] = newName
    if let newData = try? JSONSerialization.data(withJSONObject: dict, options: .prettyPrinted) {
      try? newData.write(to: url)
    }
    if uid == currentDeviceUID {
      currentDeviceName = newName
    }
    refreshFileLists()
  }

  func deleteDeviceProfile(_ uid: String) {
    let fileName = "\(safeFileName(uid)).json"
    ProfileFileManager.shared.deleteFile(name: fileName, type: .deviceProfile)
    refreshFileLists()
  }

  func loadDevicePreset(_ uid: String) {
    let url = ProfileFileManager.shared.fileURL(
      name: "\(safeFileName(uid)).json", type: .deviceProfile
    )
    guard let data = try? Data(contentsOf: url),
          let wrapper = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
          let settings = wrapper["settings"] as? [String: Any],
          let settingsData = try? JSONSerialization.data(withJSONObject: settings),
          let modeState = try? JSONDecoder().decode(ModeState.self, from: settingsData)
    else { return }
    applyModeStateToLiveProperties(modeState)
    reloadActiveFiles()
    dispatchTypedSnapshot()
    saveSettings()
  }

  func saveDevicePreset(_ uid: String) {
    let url = ProfileFileManager.shared.fileURL(
      name: "\(safeFileName(uid)).json", type: .deviceProfile
    )
    let snapshot = activeModeSnapshot()
    guard let encoded = try? JSONEncoder().encode(snapshot),
          let settings = try? JSONSerialization.jsonObject(with: encoded)
    else { return }
    var dict: [String: Any]
    if let data = try? Data(contentsOf: url),
       let existing = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
    {
      dict = existing
    } else {
      dict = [
        "deviceUID": uid,
        "deviceName": currentDeviceUID == uid ? currentDeviceName : uid,
        "isHeadphone": isCurrentDeviceHeadphone,
        "lastConnected": Int(Date().timeIntervalSince1970 * 1000),
      ]
    }
    dict["settings"] = settings
    if let newData = try? JSONSerialization.data(withJSONObject: dict, options: .prettyPrinted) {
      try? newData.write(to: url)
    }
  }

  private func applyModeStateToLiveProperties(_ rawState: ModeState) {
    let s = rawState.clamped()
    suppressDispatch = true
    outputVolume = s.masterLimiter.outputVolume
    channelPan = s.masterLimiter.channelPan
    limiter = s.masterLimiter.threshold
    convolutionEnabled = s.convolver.enable
    convolutionCrossChannel = s.convolver.crossChannel
    convolutionKernelPath = s.convolver.kernelFile
    headphoneSurroundEnabled = s.headphoneSurround.enable
    headphoneSurroundQuality = s.headphoneSurround.quality
    ddcEnabled = s.ddc.enable
    ddcFilePath = s.ddc.device
    spectrumExtensionEnabled = s.spectrumExtension.enable
    spectrumExtensionStrength = s.spectrumExtension.strength
    spectrumExtensionExciter = s.spectrumExtension.exciter
    equalizerEnabled = s.equalizer.enable
    equalizerBandCount = s.equalizer.bandCount
    equalizerBands = s.equalizer.bands
    equalizerBandsMap = s.equalizer.bandsMap
    fieldSurroundEnabled = s.fieldSurround.enable
    fieldSurroundWidening = s.fieldSurround.widening
    fieldSurroundMidImage = s.fieldSurround.midImage
    fieldSurroundDepth = s.fieldSurround.depth
    diffSurroundEnabled = s.diffSurround.enable
    diffSurroundDelay = s.diffSurround.delay
    diffSurroundReverse = s.diffSurround.reverse
    diffSurroundWetDryMix = s.diffSurround.wetDryMix
    diffSurroundLpCutoff = s.diffSurround.lpCutoff
    reverbEnabled = s.reverb.enable
    reverbRoomSize = s.reverb.roomSize
    reverbRoomWidth = s.reverb.width
    reverbDampening = s.reverb.damp
    reverbWet = s.reverb.wet
    reverbDry = s.reverb.dry
    dynamicSystemEnabled = s.dynamicSystem.enable
    dynamicSystemDevice = s.dynamicSystem.device
    dynamicSystemStrength = s.dynamicSystem.strength
    dynamicSystemXLow = s.dynamicSystem.xLow
    dynamicSystemXHigh = s.dynamicSystem.xHigh
    dynamicSystemYLow = s.dynamicSystem.yLow
    dynamicSystemYHigh = s.dynamicSystem.yHigh
    dynamicSystemSideGainLow = s.dynamicSystem.sideGainLow
    dynamicSystemSideGainHigh = s.dynamicSystem.sideGainHigh
    tubeSimulatorEnabled = s.tubeSimulator.enable
    tubeSimulatorModel = s.tubeSimulator.model
    tubeSimulatorDrive = s.tubeSimulator.drive
    tubeSimulatorMix = s.tubeSimulator.mix
    cureEnabled = s.cure.enable
    cureCrossfeedStrength = s.cure.crossfeedPreset
    analogXEnabled = s.analogX.enable
    analogXMode = s.analogX.mode
    speakerCorrectionEnabled = s.speakerCorrection.enable
    viperBassEnabled = s.bass.enable
    viperBassMode = s.bass.mode
    viperBassFrequency = s.bass.frequency
    viperBassGain = s.bass.gain
    viperBassAntiPop = s.bass.antiPop
    viperBassMonoEnabled = s.bassMono.enable
    viperBassMonoMode = s.bassMono.mode
    viperBassMonoFrequency = s.bassMono.frequency
    viperBassMonoGain = s.bassMono.gain
    viperBassMonoAntiPop = s.bassMono.antiPop
    viperClarityEnabled = s.clarity.enable
    viperClarityMode = s.clarity.mode
    viperClarityGain = s.clarity.gain
    playbackGainControlEnabled = s.playbackGainControl.enable
    playbackGainControlStrength = s.playbackGainControl.strength
    playbackGainControlMaxGain = s.playbackGainControl.maxGain
    playbackGainControlOutputThreshold = s.playbackGainControl.outputThreshold
    fetCompressorEnabled = s.fetCompressor.enable
    fetCompressorThreshold = s.fetCompressor.threshold
    fetCompressorRatio = s.fetCompressor.ratio
    fetCompressorAutoKnee = s.fetCompressor.kneeAuto
    fetCompressorKnee = s.fetCompressor.knee
    fetCompressorKneeMulti = s.fetCompressor.kneeMulti
    fetCompressorAutoGain = s.fetCompressor.gainAuto
    fetCompressorGain = s.fetCompressor.gain
    fetCompressorAutoAttack = s.fetCompressor.attackAuto
    fetCompressorAttack = s.fetCompressor.attack
    fetCompressorMaxAttack = s.fetCompressor.maxAttack
    fetCompressorAutoRelease = s.fetCompressor.releaseAuto
    fetCompressorRelease = s.fetCompressor.release
    fetCompressorMaxRelease = s.fetCompressor.maxRelease
    fetCompressorCrest = s.fetCompressor.crest
    fetCompressorAdapt = s.fetCompressor.adapt
    fetCompressorNoClip = s.fetCompressor.noClip
    stereoImagerEnabled = s.stereoImager.enable
    stereoImagerLowWidth = s.stereoImager.lowWidth
    stereoImagerMidWidth = s.stereoImager.midWidth
    stereoImagerHighWidth = s.stereoImager.highWidth
    stereoImagerLowCrossover = s.stereoImager.lowCrossover
    stereoImagerHighCrossover = s.stereoImager.highCrossover
    lufsEnabled = s.lufs.enable
    lufsTarget = s.lufs.target
    lufsMaxGain = s.lufs.maxGain
    lufsSpeed = s.lufs.speed
    psychoacousticBassEnabled = s.psychoacousticBass.enable
    psychoacousticBassCutoff = s.psychoacousticBass.cutoff
    psychoacousticBassIntensity = s.psychoacousticBass.intensity
    psychoacousticBassHarmonicOrder = s.psychoacousticBass.harmonicOrder
    psychoacousticBassOriginalLevel = s.psychoacousticBass.originalLevel
    dynamicEqEnabled = s.dynamicEq.enable
    dynamicEqBandCount = s.dynamicEq.bandCount
    let deqN = max(0, s.dynamicEq.bandCount)
    dynamicEqFreqs = Self.fitBand(s.dynamicEq.freqs, deqN, 1000)
    dynamicEqQs = Self.fitBand(s.dynamicEq.qs, deqN, 1.5)
    dynamicEqGains = Self.fitBand(s.dynamicEq.gains, deqN, 0.0)
    dynamicEqThresholds = Self.fitBand(s.dynamicEq.thresholds, deqN, -30.0)
    dynamicEqAttacks = Self.fitBand(s.dynamicEq.attacks, deqN, 10.0)
    dynamicEqReleases = Self.fitBand(s.dynamicEq.releases, deqN, 100.0)
    dynamicEqFilterTypes = Self.fitBand(s.dynamicEq.filterTypes, deqN, 0)
    multibandCompressorEnabled = s.multibandCompressor.enable
    multibandCompressorCrossovers = s.multibandCompressor.crossovers
    multibandCompressorThresholds = s.multibandCompressor.thresholds
    multibandCompressorRatios = s.multibandCompressor.ratios
    multibandCompressorGains = s.multibandCompressor.gains
    multibandCompressorKnees = s.multibandCompressor.knees
    multibandCompressorAttacks = s.multibandCompressor.attacks
    multibandCompressorReleases = s.multibandCompressor.releases
    multibandCompressorAutoGains = s.multibandCompressor.gainAutos
    multibandCompressorAutoAttacks = s.multibandCompressor.attackAutos
    multibandCompressorAutoReleases = s.multibandCompressor.releaseAutos
    multibandCompressorAutoKnees = s.multibandCompressor.kneeAutos
    multibandCompressorKneeMultis = s.multibandCompressor.kneeMultis
    multibandCompressorMaxAttacks = s.multibandCompressor.maxAttacks
    multibandCompressorMaxReleases = s.multibandCompressor.maxReleases
    multibandCompressorCrests = s.multibandCompressor.crests
    multibandCompressorAdapts = s.multibandCompressor.adapts
    multibandCompressorBandEnables = s.multibandCompressor.bandEnables
    multibandCompressorNoClips = s.multibandCompressor.noClips
    suppressDispatch = false
  }

  func sendEQBand(index _: Int, level _: Float) {
    equalizerBandsMap[equalizerBandCount] = equalizerBands
    dispatchTypedSnapshot()
  }

  func setEQBandCount(_ count: Int) {
    let oldCount = equalizerBandCount
    logger.debug("EQ band count: \(oldCount) -> \(count)")
    equalizerBandsMap[oldCount] = equalizerBands

    equalizerBandCount = count
    let restored = equalizerBandsMap[count] ?? Array(repeating: 0.0, count: count)
    equalizerBands = restored

    dispatchTypedSnapshot()
  }

  private func applyDynamicSystemDevice(_ index: Int) {
    guard index >= 0 && index < Self.dynamicSystemDevices.count else { return }
    let coeffs = Self.dynamicSystemDevices[index].coeffs
    let parts = coeffs.split(separator: ";").compactMap { Float($0) }
    guard parts.count >= 6 else { return }
    let prev = suppressDispatch
    suppressDispatch = true
    dynamicSystemXLow = Int(parts[0].rounded())
    dynamicSystemXHigh = Int(parts[1].rounded())
    dynamicSystemYLow = Int(parts[2].rounded())
    dynamicSystemYHigh = Int(parts[3].rounded())
    dynamicSystemSideGainLow = parts[4]
    dynamicSystemSideGainHigh = parts[5]
    suppressDispatch = prev
    dispatchTypedSnapshot()
  }

  private func markDsCustom() {
    guard dynamicSystemDevice != -1 else { return }
    let prev = suppressDispatch
    suppressDispatch = true
    dynamicSystemDevice = -1
    suppressDispatch = prev
  }

  func dispatchDynEqBand(_ band: Int) {
    guard !suppressDispatch, band < dynamicEqBandCount else { return }
    dispatchTypedSnapshot()
  }

  func addDynEqBand() {
    guard dynamicEqBandCount < 10 else { return }
    let lastFreq = dynamicEqFreqs.last ?? 0
    guard lastFreq < 20000 else { return }
    let newFreq = dynamicEqFreqs.isEmpty || lastFreq == 0
      ? 1000
      : min(lastFreq * 2, 20000)
    dynamicEqFreqs.append(newFreq)
    dynamicEqQs.append(1.5)
    dynamicEqGains.append(0.0)
    dynamicEqThresholds.append(-30.0)
    dynamicEqAttacks.append(10.0)
    dynamicEqReleases.append(100.0)
    dynamicEqFilterTypes.append(0)
    dynamicEqBandCount += 1
    dynEqSelectedBand = dynamicEqBandCount - 1
    guard !suppressDispatch else { return }
    dispatchDynEqBand(dynamicEqBandCount - 1)
    dispatchTypedSnapshot()
  }

  func removeDynEqBand(at index: Int) {
    guard dynamicEqBandCount > 1, index < dynamicEqBandCount else { return }
    dynamicEqFreqs.remove(at: index)
    dynamicEqQs.remove(at: index)
    dynamicEqGains.remove(at: index)
    dynamicEqThresholds.remove(at: index)
    dynamicEqAttacks.remove(at: index)
    dynamicEqReleases.remove(at: index)
    dynamicEqFilterTypes.remove(at: index)
    dynamicEqBandCount -= 1
    if dynEqSelectedBand >= dynamicEqBandCount {
      dynEqSelectedBand = dynamicEqBandCount - 1
    }
    guard !suppressDispatch else { return }
    for i in 0 ..< dynamicEqBandCount {
      dispatchDynEqBand(i)
    }
    dispatchTypedSnapshot()
  }

  func dispatchMbcCrossover(_ band: Int) {
    guard !suppressDispatch, band < 4 else { return }
    dispatchTypedSnapshot()
  }

  func dispatchMbcBand(_ band: Int) {
    guard !suppressDispatch, band < 5 else { return }
    dispatchTypedSnapshot()
  }

  func loadDDCFile(at url: URL) {
    logger.info("Loading DDC: \(url.lastPathComponent)")
    guard let content = try? String(contentsOf: url, encoding: .utf8) else {
      logger.error("Failed to load DDC: \(url.lastPathComponent)")
      return
    }
    let lines = content.components(separatedBy: .newlines)

    var coeffs44100: [Float]?
    var coeffs48000: [Float]?

    for line in lines {
      let trimmed = line.trimmingCharacters(in: .whitespaces)
      if trimmed.hasPrefix("SR_44100:") {
        let str = String(trimmed.dropFirst("SR_44100:".count))
        coeffs44100 = str.split(separator: ",").compactMap {
          Float($0.trimmingCharacters(in: .whitespaces))
        }
      } else if trimmed.hasPrefix("SR_48000:") {
        let str = String(trimmed.dropFirst("SR_48000:".count))
        coeffs48000 = str.split(separator: ",").compactMap {
          Float($0.trimmingCharacters(in: .whitespaces))
        }
      }
    }

    guard let c44 = coeffs44100, let c48 = coeffs48000,
          c44.count == c48.count, c44.count % 5 == 0
    else {
      logger.error("Failed to load DDC: \(url.lastPathComponent)")
      return
    }

    let sectionCount = UInt32(c44.count / 5)
    let ok = c44.withUnsafeBufferPointer { p44 -> Bool in
      c48.withUnsafeBufferPointer { p48 -> Bool in
        bridge.loadDdcCoefficients(
          p44.baseAddress!,
          sec48000: p48.baseAddress!,
          sectionCount: sectionCount
        )
      }
    }
    if !ok {
      logger.error("DSP rejected DDC coefficients: \(url.lastPathComponent)")
      return
    }
    ddcFilePath = url.lastPathComponent
  }

  func loadConvolverKernel(at url: URL) {
    guard let wavData = try? Data(contentsOf: url) else {
      logger.error("Failed to load convolver kernel: \(url.lastPathComponent)")
      return
    }
    guard let floats = decodeWavToFloat(wavData) else {
      logger.error("Failed to load convolver kernel: \(url.lastPathComponent)")
      return
    }
    let channelCount = getWavChannelCount(wavData)
    let totalFloats = floats.count
    let frameCount = UInt32(totalFloats / max(channelCount, 1))
    let kernelId = UInt32(Self.stableHash(url.lastPathComponent) & 0x7FFF_FFFF)
    logger.info(
      "Loading convolver kernel: \(url.lastPathComponent) frames=\(frameCount) ch=\(channelCount)"
    )

    let resolvedId = floats.withUnsafeBufferPointer { ptr -> UInt32 in
      bridge.loadConvolverKernel(
        ptr.baseAddress!,
        frameCount: frameCount,
        channels: UInt32(channelCount),
        kernelId: kernelId
      )
    }
    if resolvedId == 0 {
      logger.error("DSP rejected convolver kernel: \(url.lastPathComponent)")
      return
    }
    convolutionKernelPath = url.lastPathComponent
  }

  func refreshFileLists() {
    ddcFiles = ProfileFileManager.shared.listFiles(type: .ddc)
    kernelFiles = ProfileFileManager.shared.listFiles(type: .kernel)
    presetFiles = ProfileFileManager.shared.listFiles(type: .preset)
      .map { ($0 as NSString).deletingPathExtension }
    eqPresetFiles = ProfileFileManager.shared.listFiles(type: .eqPreset)
      .map { ($0 as NSString).deletingPathExtension }
    dsPresetFiles = ProfileFileManager.shared.listFiles(type: .dynSysPreset)
      .map { ($0 as NSString).deletingPathExtension }
    deviceProfiles = Self.scanDeviceProfiles()
  }

  private static func scanDeviceProfiles() -> [DeviceProfileSummary] {
    let dir = ProfileFileManager.shared.directoryPath(for: .deviceProfile)
    guard let files = try? FileManager.default.contentsOfDirectory(atPath: dir) else {
      return []
    }
    var result: [DeviceProfileSummary] = []
    result.reserveCapacity(files.count)
    for file in files where file.hasSuffix(".json") {
      let path = "\(dir)/\(file)"
      guard let data = try? Data(contentsOf: URL(fileURLWithPath: path)),
            let dict = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
      else { continue }
      let uid = dict["deviceUID"] as? String ?? ""
      guard !uid.isEmpty else { continue }
      result.append(DeviceProfileSummary(
        uid: uid,
        name: dict["deviceName"] as? String ?? "Unknown",
        isHeadphone: dict["isHeadphone"] as? Bool ?? true,
        lastConnected: dict["lastConnected"] as? Int ?? 0
      ))
    }
    result.sort { $0.lastConnected > $1.lastConnected }
    return result
  }

  private static let stateKey = "ViPER4Mac.state"
  private static let enabledKey = "ViPER4Mac.isEnabled"

  func saveSettings() {
    let snapshot = activeModeSnapshot()
    let encoder = JSONEncoder()
    if let data = try? encoder.encode(snapshot) {
      UserDefaults.standard.set(data, forKey: Self.stateKey)
    }
    UserDefaults.standard.set(isEnabled, forKey: Self.enabledKey)
    logger.info("Settings saved to UserDefaults")
    saveCurrentDeviceSettings()
  }

  private func restoreSettings() {
    let decoder = JSONDecoder()
    if let data = UserDefaults.standard.data(forKey: Self.stateKey),
       let state = try? decoder.decode(ModeState.self, from: data)
    {
      applyModeStateToLiveProperties(state)
      logger.info("Restored state from UserDefaults")
    }
    if UserDefaults.standard.object(forKey: Self.enabledKey) != nil {
      isEnabled = UserDefaults.standard.bool(forKey: Self.enabledKey)
    }
  }

  func importDDC(from url: URL) {
    guard let name = ProfileFileManager.shared.importFile(from: url, type: .ddc) else { return }
    refreshFileLists()
    loadDDCByName(name)
    logger.info("Imported DDC: \(url.lastPathComponent)")
  }

  func importKernel(from url: URL) {
    guard let name = ProfileFileManager.shared.importFile(from: url, type: .kernel) else { return }
    refreshFileLists()
    loadKernelByName(name)
    logger.info("Imported kernel: \(url.lastPathComponent)")
  }

  func loadDDCByName(_ name: String) {
    let url = ProfileFileManager.shared.fileURL(name: name, type: .ddc)
    loadDDCFile(at: url)
    if ddcEnabled {
      dispatchTypedSnapshot()
    }
  }

  func loadKernelByName(_ name: String) {
    let url = ProfileFileManager.shared.fileURL(name: name, type: .kernel)
    loadConvolverKernel(at: url)
    if convolutionEnabled {
      dispatchTypedSnapshot()
    }
  }

  func deleteDDC(_ name: String) {
    logger.info("Deleting DDC: \(name)")
    ProfileFileManager.shared.deleteFile(name: name, type: .ddc)
    if ddcFilePath == name {
      ddcFilePath = ""
      bridge.loadDdcCoefficients(nil, sec48000: nil, sectionCount: 0)
    }
    refreshFileLists()
  }

  func deleteKernel(_ name: String) {
    logger.info("Deleting kernel: \(name)")
    ProfileFileManager.shared.deleteFile(name: name, type: .kernel)
    if convolutionKernelPath == name {
      convolutionKernelPath = ""
      bridge.unloadConvolverKernel()
    }
    refreshFileLists()
  }

  func savePreset(name: String) {
    logger.info("Saving preset: \(name)")
    let now = Int64(Date().timeIntervalSince1970 * 1000)
    let existingInfo = presetInfo(name)
    var snapshot = activeModeSnapshot()
    snapshot.schemaVersion = 2.1
    snapshot.name = name
    snapshot.createdAt = existingInfo?.createdAt ?? now
    snapshot.updatedAt = now
    let encoder = JSONEncoder()
    encoder.outputFormatting = .prettyPrinted
    guard let data = try? encoder.encode(snapshot) else {
      logger.error("savePreset: encode failed for \(name)")
      return
    }
    let url = ProfileFileManager.shared.fileURL(name: "\(name).json", type: .preset)
    try? data.write(to: url)
    refreshFileLists()
  }

  func loadPreset(name: String) {
    let url = ProfileFileManager.shared.fileURL(name: "\(name).json", type: .preset)
    guard let data = try? Data(contentsOf: url),
          let preset = try? JSONDecoder().decode(ModeState.self, from: data)
    else {
      logger.error("loadPreset: failed to decode \(name)")
      return
    }
    logger.info("Loading preset: \(name)")
    applyModeStateToLiveProperties(preset)
    reloadActiveFiles()
    dispatchTypedSnapshot()
  }

  func renamePreset(oldName: String, newName: String) {
    ProfileFileManager.shared.renameFile("\(oldName).json", to: "\(newName).json", type: .preset)
    refreshFileLists()
  }

  func presetInfo(_ name: String) -> PresetInfo? {
    let url = ProfileFileManager.shared.fileURL(name: "\(name).json", type: .preset)
    guard FileManager.default.fileExists(atPath: url.path) else { return nil }
    let attrs = try? FileManager.default.attributesOfItem(atPath: url.path)
    let fileCreated = (attrs?[.creationDate] as? Date).map { Int64($0.timeIntervalSince1970 * 1000) }
    let fileUpdated = (attrs?[.modificationDate] as? Date).map { Int64($0.timeIntervalSince1970 * 1000) }
    let preset = (try? Data(contentsOf: url)).flatMap { try? JSONDecoder().decode(ModeState.self, from: $0) }
    let createdAt = preset?.createdAt ?? fileCreated ?? fileUpdated ?? 0
    let updatedAt = preset?.updatedAt ?? fileUpdated ?? createdAt
    return PresetInfo(
      name: name,
      createdAt: createdAt,
      updatedAt: updatedAt
    )
  }

  func revealPreset(name: String) {
    let url = ProfileFileManager.shared.fileURL(name: "\(name).json", type: .preset)
    NSWorkspace.shared.activateFileViewerSelecting([url])
  }

  func deletePreset(name: String) {
    logger.info("Deleting preset: \(name)")
    ProfileFileManager.shared.deleteFile(name: "\(name).json", type: .preset)
    refreshFileLists()
  }

  func saveEqPreset(name: String) {
    let preset = EqPreset(name: name, bandCount: equalizerBandCount, bands: equalizerBands)
    let encoder = JSONEncoder()
    encoder.outputFormatting = .prettyPrinted
    guard let data = try? encoder.encode(preset) else { return }
    let url = ProfileFileManager.shared.fileURL(name: "\(name).json", type: .eqPreset)
    try? data.write(to: url)
    refreshFileLists()
  }

  func loadEqPreset(name: String) {
    let url = ProfileFileManager.shared.fileURL(name: "\(name).json", type: .eqPreset)
    guard let data = try? Data(contentsOf: url),
          let preset = try? JSONDecoder().decode(EqPreset.self, from: data)
    else { return }
    guard preset.bandCount == equalizerBandCount else { return }
    equalizerBands = preset.bands
    equalizerBandsMap[equalizerBandCount] = preset.bands
    for _ in 0 ..< preset.bands.count {
      dispatchTypedSnapshot()
    }
  }

  func deleteEqPreset(name: String) {
    ProfileFileManager.shared.deleteFile(name: "\(name).json", type: .eqPreset)
    refreshFileLists()
  }

  func saveDsPreset(name: String) {
    let preset = DynSysPreset(
      name: name, xLow: dynamicSystemXLow, xHigh: dynamicSystemXHigh, yLow: dynamicSystemYLow, yHigh: dynamicSystemYHigh,
      sideGainLow: dynamicSystemSideGainLow, sideGainHigh: dynamicSystemSideGainHigh
    )
    let encoder = JSONEncoder()
    encoder.outputFormatting = .prettyPrinted
    guard let data = try? encoder.encode(preset) else { return }
    let url = ProfileFileManager.shared.fileURL(name: "\(name).json", type: .dynSysPreset)
    try? data.write(to: url)
    refreshFileLists()
  }

  func loadDsPreset(name: String) {
    let url = ProfileFileManager.shared.fileURL(name: "\(name).json", type: .dynSysPreset)
    guard let data = try? Data(contentsOf: url),
          let preset = try? JSONDecoder().decode(DynSysPreset.self, from: data)
    else { return }
    dynamicSystemXLow = preset.xLow
    dynamicSystemXHigh = preset.xHigh
    dynamicSystemYLow = preset.yLow
    dynamicSystemYHigh = preset.yHigh
    dynamicSystemSideGainLow = preset.sideGainLow
    dynamicSystemSideGainHigh = preset.sideGainHigh
  }

  func deleteDsPreset(name: String) {
    ProfileFileManager.shared.deleteFile(name: "\(name).json", type: .dynSysPreset)
    refreshFileLists()
  }

  func eqPresetsForCurrentBandCount() -> [String] {
    eqPresetFiles.filter { name in
      let url = ProfileFileManager.shared.fileURL(name: "\(name).json", type: .eqPreset)
      guard let data = try? Data(contentsOf: url),
            let preset = try? JSONDecoder().decode(EqPreset.self, from: data)
      else { return false }
      return preset.bandCount == equalizerBandCount
    }
  }

  func importPreset(from url: URL) {
    guard let data = try? Data(contentsOf: url),
          (try? JSONDecoder().decode(ModeState.self, from: data)) != nil
    else { return }
    _ = ProfileFileManager.shared.importFile(from: url, type: .preset)
    refreshFileLists()
    logger.info("Imported preset: \(url.lastPathComponent)")
  }

  private static func stableHash(_ string: String) -> Int {
    var hash: UInt32 = 0x811C_9DC5
    for byte in string.utf8 {
      hash ^= UInt32(byte)
      hash &*= 0x0100_0193
    }
    return Int(hash)
  }

  private func getWavChannelCount(_ data: Data) -> Int {
    guard data.count >= 44 else { return 1 }
    let channels: UInt16 = data.withUnsafeBytes { $0.load(fromByteOffset: 22, as: UInt16.self) }
    return Int(UInt16(littleEndian: channels))
  }

  private func decodeWavToFloat(_ data: Data) -> [Float]? {
    guard data.count >= 44 else { return nil }

    let riff = String(data: data[0 ..< 4], encoding: .ascii)
    let wave = String(data: data[8 ..< 12], encoding: .ascii)
    guard riff == "RIFF", wave == "WAVE" else { return nil }

    var audioFormat: UInt16 = 0
    var bitsPerSample: UInt16 = 0
    var dataBytes: Data?

    var pos = 12
    while pos + 8 <= data.count {
      let chunkId = String(data: data[pos ..< pos + 4], encoding: .ascii) ?? ""
      let chunkSize: UInt32 = data.withUnsafeBytes {
        $0.load(fromByteOffset: pos + 4, as: UInt32.self)
      }
      let size = Int(UInt32(littleEndian: chunkSize))
      let contentStart = pos + 8

      switch chunkId {
      case "fmt ":
        guard contentStart + 16 <= data.count else { return nil }
        audioFormat = data.withUnsafeBytes {
          $0.load(fromByteOffset: contentStart, as: UInt16.self)
        }
        audioFormat = UInt16(littleEndian: audioFormat)
        bitsPerSample = data.withUnsafeBytes {
          $0.load(fromByteOffset: contentStart + 14, as: UInt16.self)
        }
        bitsPerSample = UInt16(littleEndian: bitsPerSample)
      case "data":
        let end = min(contentStart + size, data.count)
        dataBytes = data[contentStart ..< end]
      default:
        break
      }
      pos = contentStart + size
      if pos % 2 != 0 {
        pos += 1
      }
    }

    guard let pcmData = dataBytes else { return nil }

    if audioFormat == 3 && bitsPerSample == 32 {
      let count = pcmData.count / 4
      return pcmData.withUnsafeBytes { buf in
        (0 ..< count).map { buf.load(fromByteOffset: $0 * 4, as: Float.self) }
      }
    } else if audioFormat == 1 && bitsPerSample == 16 {
      let count = pcmData.count / 2
      return pcmData.withUnsafeBytes { buf in
        (0 ..< count).map {
          Float(Int16(littleEndian: buf.load(fromByteOffset: $0 * 2, as: Int16.self))) / 32768.0
        }
      }
    } else if audioFormat == 1 && bitsPerSample == 24 {
      let count = pcmData.count / 3
      var result = [Float](repeating: 0, count: count)
      pcmData.withUnsafeBytes { buf in
        for i in 0 ..< count {
          let b0 = Int32(buf.load(fromByteOffset: i * 3, as: UInt8.self))
          let b1 = Int32(buf.load(fromByteOffset: i * 3 + 1, as: UInt8.self))
          let b2 = Int32(buf.load(fromByteOffset: i * 3 + 2, as: UInt8.self))
          let val = (b2 << 24) | (b1 << 16) | (b0 << 8)
          result[i] = Float(val) / Float(Int32.max)
        }
      }
      return result
    }
    return nil
  }
}
