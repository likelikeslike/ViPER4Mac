import Foundation

enum ParamRanges {
  static let int: [String: ClosedRange<Int>] = [
    "lufs.speed": 0 ... 2,
    "multibandCompressor.crossovers": 30 ... 16000,
    "spectrumExtension.strength": 2200 ... 8200,
    "dynamicEq.freqs": 20 ... 20000,
    "fieldSurround.depth": 200 ... 950,
    "diffSurround.lpCutoff": 0 ... 20000,
    "stereoImager.lowCrossover": 80 ... 400,
    "stereoImager.highCrossover": 2000 ... 8000,
    "headphoneSurround.quality": 0 ... 4,
    "dynamicSystem.xLow": 0 ... 2400,
    "dynamicSystem.xHigh": 0 ... 12000,
    "dynamicSystem.yLow": 0 ... 200,
    "dynamicSystem.yHigh": 0 ... 300,
    "psychoacousticBass.cutoff": 60 ... 150,
    "psychoacousticBass.harmonicOrder": 2 ... 5,
    "bass.frequency": 15 ... 150,
    "bassMono.frequency": 15 ... 150,
  ]

  static let double: [String: ClosedRange<Double>] = [
    "masterLimiter.outputVolume": 0.01 ... 2.0,
    "masterLimiter.channelPan": -1.0 ... 1.0,
    "masterLimiter.threshold": 0.3 ... 1.0,
    "playbackGainControl.strength": 0.5 ... 3.0,
    "playbackGainControl.maxGain": 1.0 ... 10.0,
    "playbackGainControl.outputThreshold": 0.3 ... 1.0,
    "lufs.target": -24.0 ... -8.0,
    "lufs.maxGain": 0.0 ... 12.0,
    "fetCompressor.threshold": Double(ViperUnits.compressorDbToRaw(-48.0)) ... 0.0,
    "fetCompressor.ratio": -2.0 ... 0.0,
    "fetCompressor.knee": 0.0 ... Double(ViperUnits.compressorDbToRaw(12.0)),
    "fetCompressor.kneeMulti": 0.0 ... 4.0,
    "fetCompressor.gain": 0.0 ... Double(ViperUnits.compressorDbToRaw(24.0)),
    "fetCompressor.attack": 0.001 ... 0.1,
    "fetCompressor.maxAttack": 0.001 ... 0.1,
    "fetCompressor.release": 0.005 ... 0.5,
    "fetCompressor.maxRelease": 0.005 ... 0.5,
    "fetCompressor.crest": 0.005 ... 0.3,
    "fetCompressor.adapt": 1.0 ... 16.0,
    "multibandCompressor.thresholds": Double(ViperUnits.compressorDbToRaw(-48.0)) ... 0.0,
    "multibandCompressor.ratios": -2.0 ... 0.0,
    "multibandCompressor.gains": 0.0 ... Double(ViperUnits.compressorDbToRaw(24.0)),
    "multibandCompressor.knees": 0.0 ... Double(ViperUnits.compressorDbToRaw(12.0)),
    "multibandCompressor.kneeMultis": 0.0 ... 4.0,
    "multibandCompressor.attacks": 0.001 ... 0.1,
    "multibandCompressor.maxAttacks": 0.001 ... 0.1,
    "multibandCompressor.releases": 0.005 ... 0.5,
    "multibandCompressor.maxReleases": 0.005 ... 0.5,
    "multibandCompressor.crests": 0.005 ... 0.3,
    "multibandCompressor.adapts": 1.0 ... 16.0,
    "spectrumExtension.exciter": 0.0 ... 6.0,
    "equalizer.bands": -12.0 ... 12.0,
    "dynamicEq.qs": 0.5 ... 8.0,
    "dynamicEq.gains": -12.0 ... 12.0,
    "dynamicEq.thresholds": -80.0 ... 0.0,
    "dynamicEq.attacks": 1.0 ... 100.0,
    "dynamicEq.releases": 10.0 ... 500.0,
    "convolver.crossChannel": 0.0 ... 1.0,
    "fieldSurround.widening": 0.0 ... 8.0,
    "fieldSurround.midImage": 1.0 ... 2.0,
    "diffSurround.delay": 1.0 ... 20.0,
    "diffSurround.wetDryMix": 0.0 ... 1.0,
    "stereoImager.lowWidth": 0.0 ... 2.0,
    "stereoImager.midWidth": 0.0 ... 2.0,
    "stereoImager.highWidth": 0.0 ... 2.0,
    "reverb.roomSize": 0.0 ... 1.0,
    "reverb.width": 0.0 ... 1.0,
    "reverb.damp": 0.0 ... 1.0,
    "reverb.wet": 0.0 ... 1.0,
    "reverb.dry": 0.0 ... 1.0,
    "dynamicSystem.strength": 0.0 ... 1.0,
    "dynamicSystem.sideGainLow": 0.0 ... 1.0,
    "dynamicSystem.sideGainHigh": 0.0 ... 1.0,
    "psychoacousticBass.intensity": 0.0 ... 1.0,
    "psychoacousticBass.originalLevel": 0.0 ... 1.0,
    "bass.gain": 0.5 ... 10.0,
    "bassMono.gain": 0.5 ... 10.0,
    "clarity.gain": 0.0 ... 4.5,
  ]

  static func clampInt(_ value: Int, _ key: String) -> Int {
    guard let r = int[key] else { return value }
    return min(r.upperBound, max(r.lowerBound, value))
  }

  static func clampIntArray(_ values: [Int], _ key: String) -> [Int] {
    guard let r = int[key] else { return values }
    return values.map { min(r.upperBound, max(r.lowerBound, $0)) }
  }

  static func clampDouble(_ value: Double, _ key: String) -> Double {
    guard let r = double[key] else { return value }
    return min(r.upperBound, max(r.lowerBound, value))
  }

  static func clampFloat(_ value: Float, _ key: String) -> Float {
    Float(clampDouble(Double(value), key))
  }

  static func clampFloatArray(_ values: [Float], _ key: String) -> [Float] {
    guard let r = double[key] else { return values }
    return values.map { Float(min(r.upperBound, max(r.lowerBound, Double($0)))) }
  }
}

extension ViPERState.ModeState {
  func clamped() -> ViPERState.ModeState {
    var s = self
    s.masterLimiter.outputVolume = ParamRanges.clampFloat(s.masterLimiter.outputVolume, "masterLimiter.outputVolume")
    s.masterLimiter.channelPan = ParamRanges.clampFloat(s.masterLimiter.channelPan, "masterLimiter.channelPan")
    s.masterLimiter.threshold = ParamRanges.clampFloat(s.masterLimiter.threshold, "masterLimiter.threshold")
    s.playbackGainControl.strength = ParamRanges.clampFloat(s.playbackGainControl.strength, "playbackGainControl.strength")
    s.playbackGainControl.maxGain = ParamRanges.clampFloat(s.playbackGainControl.maxGain, "playbackGainControl.maxGain")
    s.playbackGainControl.outputThreshold = ParamRanges.clampFloat(s.playbackGainControl.outputThreshold, "playbackGainControl.outputThreshold")
    s.lufs.target = ParamRanges.clampFloat(s.lufs.target, "lufs.target")
    s.lufs.maxGain = ParamRanges.clampFloat(s.lufs.maxGain, "lufs.maxGain")
    s.lufs.speed = ParamRanges.clampInt(s.lufs.speed, "lufs.speed")
    s.fetCompressor.threshold = ParamRanges.clampFloat(s.fetCompressor.threshold, "fetCompressor.threshold")
    s.fetCompressor.ratio = ParamRanges.clampFloat(s.fetCompressor.ratio, "fetCompressor.ratio")
    s.fetCompressor.knee = ParamRanges.clampFloat(s.fetCompressor.knee, "fetCompressor.knee")
    s.fetCompressor.kneeMulti = ParamRanges.clampFloat(s.fetCompressor.kneeMulti, "fetCompressor.kneeMulti")
    s.fetCompressor.gain = ParamRanges.clampFloat(s.fetCompressor.gain, "fetCompressor.gain")
    s.fetCompressor.attack = ParamRanges.clampFloat(s.fetCompressor.attack, "fetCompressor.attack")
    s.fetCompressor.maxAttack = ParamRanges.clampFloat(s.fetCompressor.maxAttack, "fetCompressor.maxAttack")
    s.fetCompressor.release = ParamRanges.clampFloat(s.fetCompressor.release, "fetCompressor.release")
    s.fetCompressor.maxRelease = ParamRanges.clampFloat(s.fetCompressor.maxRelease, "fetCompressor.maxRelease")
    s.fetCompressor.crest = ParamRanges.clampFloat(s.fetCompressor.crest, "fetCompressor.crest")
    s.fetCompressor.adapt = ParamRanges.clampFloat(s.fetCompressor.adapt, "fetCompressor.adapt")
    s.multibandCompressor.crossovers = ParamRanges.clampIntArray(s.multibandCompressor.crossovers, "multibandCompressor.crossovers")
    s.multibandCompressor.thresholds = ParamRanges.clampFloatArray(s.multibandCompressor.thresholds, "multibandCompressor.thresholds")
    s.multibandCompressor.ratios = ParamRanges.clampFloatArray(s.multibandCompressor.ratios, "multibandCompressor.ratios")
    s.multibandCompressor.gains = ParamRanges.clampFloatArray(s.multibandCompressor.gains, "multibandCompressor.gains")
    s.multibandCompressor.knees = ParamRanges.clampFloatArray(s.multibandCompressor.knees, "multibandCompressor.knees")
    s.multibandCompressor.kneeMultis = ParamRanges.clampFloatArray(s.multibandCompressor.kneeMultis, "multibandCompressor.kneeMultis")
    s.multibandCompressor.attacks = ParamRanges.clampFloatArray(s.multibandCompressor.attacks, "multibandCompressor.attacks")
    s.multibandCompressor.maxAttacks = ParamRanges.clampFloatArray(s.multibandCompressor.maxAttacks, "multibandCompressor.maxAttacks")
    s.multibandCompressor.releases = ParamRanges.clampFloatArray(s.multibandCompressor.releases, "multibandCompressor.releases")
    s.multibandCompressor.maxReleases = ParamRanges.clampFloatArray(s.multibandCompressor.maxReleases, "multibandCompressor.maxReleases")
    s.multibandCompressor.crests = ParamRanges.clampFloatArray(s.multibandCompressor.crests, "multibandCompressor.crests")
    s.multibandCompressor.adapts = ParamRanges.clampFloatArray(s.multibandCompressor.adapts, "multibandCompressor.adapts")
    s.spectrumExtension.strength = ParamRanges.clampInt(s.spectrumExtension.strength, "spectrumExtension.strength")
    s.spectrumExtension.exciter = ParamRanges.clampFloat(s.spectrumExtension.exciter, "spectrumExtension.exciter")
    s.equalizer.bands = ParamRanges.clampFloatArray(s.equalizer.bands, "equalizer.bands")
    s.dynamicEq.freqs = ParamRanges.clampIntArray(s.dynamicEq.freqs, "dynamicEq.freqs")
    s.dynamicEq.qs = ParamRanges.clampFloatArray(s.dynamicEq.qs, "dynamicEq.qs")
    s.dynamicEq.gains = ParamRanges.clampFloatArray(s.dynamicEq.gains, "dynamicEq.gains")
    s.dynamicEq.thresholds = ParamRanges.clampFloatArray(s.dynamicEq.thresholds, "dynamicEq.thresholds")
    s.dynamicEq.attacks = ParamRanges.clampFloatArray(s.dynamicEq.attacks, "dynamicEq.attacks")
    s.dynamicEq.releases = ParamRanges.clampFloatArray(s.dynamicEq.releases, "dynamicEq.releases")
    s.convolver.crossChannel = ParamRanges.clampFloat(s.convolver.crossChannel, "convolver.crossChannel")
    s.fieldSurround.widening = ParamRanges.clampFloat(s.fieldSurround.widening, "fieldSurround.widening")
    s.fieldSurround.midImage = ParamRanges.clampFloat(s.fieldSurround.midImage, "fieldSurround.midImage")
    s.fieldSurround.depth = ParamRanges.clampInt(s.fieldSurround.depth, "fieldSurround.depth")
    s.diffSurround.delay = ParamRanges.clampFloat(s.diffSurround.delay, "diffSurround.delay")
    s.diffSurround.wetDryMix = ParamRanges.clampFloat(s.diffSurround.wetDryMix, "diffSurround.wetDryMix")
    s.diffSurround.lpCutoff = ParamRanges.clampInt(s.diffSurround.lpCutoff, "diffSurround.lpCutoff")
    s.stereoImager.lowWidth = ParamRanges.clampFloat(s.stereoImager.lowWidth, "stereoImager.lowWidth")
    s.stereoImager.midWidth = ParamRanges.clampFloat(s.stereoImager.midWidth, "stereoImager.midWidth")
    s.stereoImager.highWidth = ParamRanges.clampFloat(s.stereoImager.highWidth, "stereoImager.highWidth")
    s.stereoImager.lowCrossover = ParamRanges.clampInt(s.stereoImager.lowCrossover, "stereoImager.lowCrossover")
    s.stereoImager.highCrossover = ParamRanges.clampInt(s.stereoImager.highCrossover, "stereoImager.highCrossover")
    s.headphoneSurround.quality = ParamRanges.clampInt(s.headphoneSurround.quality, "headphoneSurround.quality")
    s.reverb.roomSize = ParamRanges.clampFloat(s.reverb.roomSize, "reverb.roomSize")
    s.reverb.width = ParamRanges.clampFloat(s.reverb.width, "reverb.width")
    s.reverb.damp = ParamRanges.clampFloat(s.reverb.damp, "reverb.damp")
    s.reverb.wet = ParamRanges.clampFloat(s.reverb.wet, "reverb.wet")
    s.reverb.dry = ParamRanges.clampFloat(s.reverb.dry, "reverb.dry")
    s.dynamicSystem.strength = ParamRanges.clampFloat(s.dynamicSystem.strength, "dynamicSystem.strength")
    s.dynamicSystem.xLow = ParamRanges.clampInt(s.dynamicSystem.xLow, "dynamicSystem.xLow")
    s.dynamicSystem.xHigh = ParamRanges.clampInt(s.dynamicSystem.xHigh, "dynamicSystem.xHigh")
    s.dynamicSystem.yLow = ParamRanges.clampInt(s.dynamicSystem.yLow, "dynamicSystem.yLow")
    s.dynamicSystem.yHigh = ParamRanges.clampInt(s.dynamicSystem.yHigh, "dynamicSystem.yHigh")
    s.dynamicSystem.sideGainLow = ParamRanges.clampFloat(s.dynamicSystem.sideGainLow, "dynamicSystem.sideGainLow")
    s.dynamicSystem.sideGainHigh = ParamRanges.clampFloat(s.dynamicSystem.sideGainHigh, "dynamicSystem.sideGainHigh")
    s.psychoacousticBass.cutoff = ParamRanges.clampInt(s.psychoacousticBass.cutoff, "psychoacousticBass.cutoff")
    s.psychoacousticBass.intensity = ParamRanges.clampFloat(s.psychoacousticBass.intensity, "psychoacousticBass.intensity")
    s.psychoacousticBass.harmonicOrder = ParamRanges.clampInt(s.psychoacousticBass.harmonicOrder, "psychoacousticBass.harmonicOrder")
    s.psychoacousticBass.originalLevel = ParamRanges.clampFloat(s.psychoacousticBass.originalLevel, "psychoacousticBass.originalLevel")
    s.bass.frequency = ParamRanges.clampInt(s.bass.frequency, "bass.frequency")
    s.bass.gain = ParamRanges.clampFloat(s.bass.gain, "bass.gain")
    s.bassMono.frequency = ParamRanges.clampInt(s.bassMono.frequency, "bassMono.frequency")
    s.bassMono.gain = ParamRanges.clampFloat(s.bassMono.gain, "bassMono.gain")
    s.clarity.gain = ParamRanges.clampFloat(s.clarity.gain, "clarity.gain")
    return s
  }
}
