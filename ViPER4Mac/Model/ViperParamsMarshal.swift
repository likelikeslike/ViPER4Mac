import Foundation

extension ViPERState.ModeState {
  func toViperParams() -> Data {
    var buf = ViperParamsBuffer()
    let L = ViperParamsLayout.self

    let mlBase = L.masterLimiter
    buf.writeFloat(masterLimiter.threshold, at: mlBase + L.MasterLimiter.threshold)
    buf.writeFloat(masterLimiter.outputVolume, at: mlBase + L.MasterLimiter.outputVolume)
    buf.writeFloat(masterLimiter.channelPan, at: mlBase + L.MasterLimiter.channelPan)

    let pgcBase = L.playbackGainControl
    buf.writeBool(playbackGainControl.enable, at: pgcBase + L.PlaybackGainControl.enable)
    buf.writeFloat(playbackGainControl.strength, at: pgcBase + L.PlaybackGainControl.strength)
    buf.writeFloat(playbackGainControl.maxGain, at: pgcBase + L.PlaybackGainControl.maxGain)
    buf.writeFloat(playbackGainControl.outputThreshold, at: pgcBase + L.PlaybackGainControl.outputThreshold)

    let lufsBase = L.lufs
    buf.writeBool(lufs.enable, at: lufsBase + L.Lufs.enable)
    buf.writeFloat(lufs.target, at: lufsBase + L.Lufs.target)
    buf.writeFloat(lufs.maxGain, at: lufsBase + L.Lufs.maxGain)
    buf.writeInt32(Int32(lufs.speed), at: lufsBase + L.Lufs.speed)

    let fetBase = L.fetCompressor
    buf.writeBool(fetCompressor.enable, at: fetBase + L.FetCompressor.enable)
    buf.writeFloat(fetCompressor.threshold, at: fetBase + L.FetCompressor.threshold)
    buf.writeFloat(fetCompressor.ratio, at: fetBase + L.FetCompressor.ratio)
    buf.writeFloat(fetCompressor.knee, at: fetBase + L.FetCompressor.knee)
    buf.writeBool(fetCompressor.kneeAuto, at: fetBase + L.FetCompressor.kneeAuto)
    buf.writeFloat(fetCompressor.gain, at: fetBase + L.FetCompressor.gain)
    buf.writeBool(fetCompressor.gainAuto, at: fetBase + L.FetCompressor.gainAuto)
    buf.writeFloat(fetCompressor.attack, at: fetBase + L.FetCompressor.attack)
    buf.writeBool(fetCompressor.attackAuto, at: fetBase + L.FetCompressor.attackAuto)
    buf.writeFloat(fetCompressor.release, at: fetBase + L.FetCompressor.release)
    buf.writeBool(fetCompressor.releaseAuto, at: fetBase + L.FetCompressor.releaseAuto)
    buf.writeFloat(fetCompressor.kneeMulti, at: fetBase + L.FetCompressor.kneeMulti)
    buf.writeFloat(fetCompressor.maxAttack, at: fetBase + L.FetCompressor.maxAttack)
    buf.writeFloat(fetCompressor.maxRelease, at: fetBase + L.FetCompressor.maxRelease)
    buf.writeFloat(fetCompressor.crest, at: fetBase + L.FetCompressor.crest)
    buf.writeFloat(fetCompressor.adapt, at: fetBase + L.FetCompressor.adapt)
    buf.writeBool(fetCompressor.noClip, at: fetBase + L.FetCompressor.noClip)

    let bassBase = L.bass
    buf.writeBool(bass.enable, at: bassBase + L.Bass.enable)
    buf.writeInt32(Int32(bass.mode), at: bassBase + L.Bass.mode)
    buf.writeUInt32(UInt32(bass.frequency), at: bassBase + L.Bass.frequency)
    buf.writeFloat(bass.gain, at: bassBase + L.Bass.gain)
    buf.writeBool(bass.antiPop, at: bassBase + L.Bass.antiPop)

    let bassMonoBase = L.bassMono
    buf.writeBool(bassMono.enable, at: bassMonoBase + L.BassMono.enable)
    buf.writeInt32(Int32(bassMono.mode), at: bassMonoBase + L.BassMono.mode)
    buf.writeUInt32(UInt32(bassMono.frequency), at: bassMonoBase + L.BassMono.frequency)
    buf.writeFloat(bassMono.gain, at: bassMonoBase + L.BassMono.gain)
    buf.writeBool(bassMono.antiPop, at: bassMonoBase + L.BassMono.antiPop)

    let psyBase = L.psychoacousticBass
    buf.writeBool(psychoacousticBass.enable, at: psyBase + L.PsychoacousticBass.enable)
    buf.writeUInt32(UInt32(psychoacousticBass.cutoff), at: psyBase + L.PsychoacousticBass.cutoff)
    buf.writeFloat(psychoacousticBass.intensity, at: psyBase + L.PsychoacousticBass.intensity)
    buf.writeUInt32(UInt32(psychoacousticBass.harmonicOrder), at: psyBase + L.PsychoacousticBass.harmonicOrder)
    buf.writeFloat(psychoacousticBass.originalLevel, at: psyBase + L.PsychoacousticBass.originalLevel)

    let seBase = L.spectrumExtension
    buf.writeBool(spectrumExtension.enable, at: seBase + L.SpectrumExtension.enable)
    buf.writeInt32(Int32(spectrumExtension.strength), at: seBase + L.SpectrumExtension.strength)
    buf.writeFloat(spectrumExtension.exciter, at: seBase + L.SpectrumExtension.exciter)

    let eqBase = L.equalizer
    buf.writeBool(equalizer.enable, at: eqBase + L.Equalizer.enable)
    buf.writeUInt32(UInt32(equalizer.bandCount), at: eqBase + L.Equalizer.bandCount)
    let eqBandLevelsBase = eqBase + L.Equalizer.bandLevels
    let activeEqBands = min(equalizer.bandCount, L.Equalizer.bandLevelsLen)
    let activeEqValues = min(equalizer.bands.count, activeEqBands)
    for i in 0 ..< activeEqValues {
      buf.writeFloat(equalizer.bands[i], at: eqBandLevelsBase + i * MemoryLayout<Float>.size)
    }

    let convBase = L.convolver
    buf.writeBool(convolver.enable, at: convBase + L.Convolver.enable)
    buf.writeFloat(convolver.crossChannel, at: convBase + L.Convolver.crossChannel)

    let ddcBase = L.ddc
    buf.writeBool(ddc.enable, at: ddcBase + L.Ddc.enable)

    let fsBase = L.fieldSurround
    buf.writeBool(fieldSurround.enable, at: fsBase + L.FieldSurround.enable)
    buf.writeFloat(fieldSurround.widening, at: fsBase + L.FieldSurround.widening)
    buf.writeFloat(fieldSurround.midImage, at: fsBase + L.FieldSurround.midImage)
    buf.write(Int16(clamping: fieldSurround.depth), at: fsBase + L.FieldSurround.depth)

    let dsBase = L.diffSurround
    buf.writeBool(diffSurround.enable, at: dsBase + L.DiffSurround.enable)
    buf.writeFloat(diffSurround.delay, at: dsBase + L.DiffSurround.delay)
    buf.writeBool(diffSurround.reverse, at: dsBase + L.DiffSurround.reverse)
    buf.writeFloat(diffSurround.wetDryMix, at: dsBase + L.DiffSurround.wetDryMix)
    buf.writeFloat(Float(diffSurround.lpCutoff), at: dsBase + L.DiffSurround.lpCutoff)

    let siBase = L.stereoImager
    buf.writeBool(stereoImager.enable, at: siBase + L.StereoImager.enable)
    buf.writeFloat(stereoImager.lowWidth, at: siBase + L.StereoImager.lowWidth)
    buf.writeFloat(stereoImager.midWidth, at: siBase + L.StereoImager.midWidth)
    buf.writeFloat(stereoImager.highWidth, at: siBase + L.StereoImager.highWidth)
    buf.writeFloat(Float(stereoImager.lowCrossover), at: siBase + L.StereoImager.lowCrossover)
    buf.writeFloat(Float(stereoImager.highCrossover), at: siBase + L.StereoImager.highCrossover)

    let hsBase = L.headphoneSurround
    buf.writeBool(headphoneSurround.enable, at: hsBase + L.HeadphoneSurround.enable)
    buf.writeInt32(Int32(headphoneSurround.quality), at: hsBase + L.HeadphoneSurround.quality)

    let rvbBase = L.reverb
    buf.writeBool(reverb.enable, at: rvbBase + L.Reverb.enable)
    buf.writeFloat(reverb.roomSize, at: rvbBase + L.Reverb.roomSize)
    buf.writeFloat(reverb.width, at: rvbBase + L.Reverb.width)
    buf.writeFloat(reverb.damp, at: rvbBase + L.Reverb.damp)
    buf.writeFloat(reverb.wet, at: rvbBase + L.Reverb.wet)
    buf.writeFloat(reverb.dry, at: rvbBase + L.Reverb.dry)

    let dynSysBase = L.dynamicSystem
    buf.writeBool(dynamicSystem.enable, at: dynSysBase + L.DynamicSystem.enable)
    buf.writeInt32(Int32(dynamicSystem.xLow), at: dynSysBase + L.DynamicSystem.xCoeffLow)
    buf.writeInt32(Int32(dynamicSystem.xHigh), at: dynSysBase + L.DynamicSystem.xCoeffHigh)
    buf.writeInt32(Int32(dynamicSystem.yLow), at: dynSysBase + L.DynamicSystem.yCoeffLow)
    buf.writeInt32(Int32(dynamicSystem.yHigh), at: dynSysBase + L.DynamicSystem.yCoeffHigh)
    buf.writeFloat(dynamicSystem.sideGainLow, at: dynSysBase + L.DynamicSystem.sideGainLow)
    buf.writeFloat(dynamicSystem.sideGainHigh, at: dynSysBase + L.DynamicSystem.sideGainHigh)
    buf.writeFloat(dynamicSystem.strength, at: dynSysBase + L.DynamicSystem.strength)

    let claBase = L.clarity
    buf.writeBool(clarity.enable, at: claBase + L.Clarity.enable)
    buf.writeInt32(Int32(clarity.mode), at: claBase + L.Clarity.mode)
    buf.writeFloat(clarity.gain, at: claBase + L.Clarity.gain)

    let cureBase = L.cure
    buf.writeBool(cure.enable, at: cureBase + L.Cure.enable)
    buf.writeInt32(Int32(cure.crossfeedPreset), at: cureBase + L.Cure.crossfeedPreset)

    let tubeBase = L.tubeSimulator
    buf.writeBool(tubeSimulator.enable, at: tubeBase + L.TubeSimulator.enable)
    buf.writeInt32(Int32(tubeSimulator.model), at: tubeBase + L.TubeSimulator.model)
    buf.writeFloat(tubeSimulator.drive, at: tubeBase + L.TubeSimulator.drive)
    buf.writeFloat(tubeSimulator.mix, at: tubeBase + L.TubeSimulator.mix)

    let axBase = L.analogX
    buf.writeBool(analogX.enable, at: axBase + L.AnalogX.enable)
    buf.writeInt32(Int32(analogX.mode), at: axBase + L.AnalogX.mode)

    let scBase = L.speakerCorrection
    buf.writeBool(speakerCorrection.enable, at: scBase + L.SpeakerCorrection.enable)

    let mbcBase = L.multibandCompressor
    buf.writeBool(multibandCompressor.enable, at: mbcBase + L.MultibandCompressor.enable)
    buf.writeUInt32(UInt32(multibandCompressor.crossovers.count + 1), at: mbcBase + L.MultibandCompressor.bandCount)
    let mbcCrossBase = mbcBase + L.MultibandCompressor.crossoverFrequencies
    let activeCrossovers = min(multibandCompressor.crossovers.count, L.MultibandCompressor.crossoverFrequenciesLen)
    for i in 0 ..< activeCrossovers {
      buf.writeFloat(Float(multibandCompressor.crossovers[i]), at: mbcCrossBase + i * MemoryLayout<Float>.size)
    }
    let mbcBandsBase = mbcBase + L.MultibandCompressor.bands
    let mbcBandStride = L.MultibandCompressorBand.SIZE
    let activeMbcBands = min(multibandCompressor.bandEnables.count, L.MultibandCompressor.bandsLen)
    for i in 0 ..< activeMbcBands {
      let b = mbcBandsBase + i * mbcBandStride
      buf.writeBool(multibandCompressor.bandEnables[i], at: b + L.MultibandCompressorBand.enable)
      buf.writeFloat(multibandCompressor.thresholds[i], at: b + L.MultibandCompressorBand.threshold)
      buf.writeFloat(multibandCompressor.ratios[i], at: b + L.MultibandCompressorBand.ratio)
      buf.writeFloat(multibandCompressor.knees[i], at: b + L.MultibandCompressorBand.knee)
      buf.writeBool(multibandCompressor.kneeAutos[i], at: b + L.MultibandCompressorBand.kneeAuto)
      buf.writeFloat(multibandCompressor.gains[i], at: b + L.MultibandCompressorBand.gain)
      buf.writeBool(multibandCompressor.gainAutos[i], at: b + L.MultibandCompressorBand.gainAuto)
      buf.writeFloat(multibandCompressor.attacks[i], at: b + L.MultibandCompressorBand.attack)
      buf.writeBool(multibandCompressor.attackAutos[i], at: b + L.MultibandCompressorBand.attackAuto)
      buf.writeFloat(multibandCompressor.releases[i], at: b + L.MultibandCompressorBand.release)
      buf.writeBool(multibandCompressor.releaseAutos[i], at: b + L.MultibandCompressorBand.releaseAuto)
      buf.writeFloat(multibandCompressor.kneeMultis[i], at: b + L.MultibandCompressorBand.kneeMulti)
      buf.writeFloat(multibandCompressor.maxAttacks[i], at: b + L.MultibandCompressorBand.maxAttack)
      buf.writeFloat(multibandCompressor.maxReleases[i], at: b + L.MultibandCompressorBand.maxRelease)
      buf.writeFloat(multibandCompressor.crests[i], at: b + L.MultibandCompressorBand.crest)
      buf.writeFloat(multibandCompressor.adapts[i], at: b + L.MultibandCompressorBand.adapt)
      buf.writeBool(multibandCompressor.noClips[i], at: b + L.MultibandCompressorBand.noClip)
    }

    let deqBase = L.dynamicEq
    buf.writeBool(dynamicEq.enable, at: deqBase + L.DynamicEq.enable)
    buf.writeUInt32(UInt32(dynamicEq.bandCount), at: deqBase + L.DynamicEq.bandCount)
    let deqBandsBase = deqBase + L.DynamicEq.bands
    let deqBandStride = L.DynamicEqBand.SIZE
    let activeDeqBands = min(dynamicEq.bandCount, L.DynamicEq.bandsLen)
    for i in 0 ..< activeDeqBands {
      let b = deqBandsBase + i * deqBandStride
      buf.writeFloat(Float(dynamicEq.freqs[i]), at: b + L.DynamicEqBand.frequency)
      buf.writeFloat(dynamicEq.qs[i], at: b + L.DynamicEqBand.q)
      buf.writeFloat(dynamicEq.gains[i], at: b + L.DynamicEqBand.gain)
      buf.writeFloat(dynamicEq.thresholds[i], at: b + L.DynamicEqBand.threshold)
      buf.writeFloat(dynamicEq.attacks[i], at: b + L.DynamicEqBand.attack)
      buf.writeFloat(dynamicEq.releases[i], at: b + L.DynamicEqBand.release)
      buf.writeInt32(Int32(dynamicEq.filterTypes[i]), at: b + L.DynamicEqBand.filterType)
    }

    return buf.asData()
  }
}
