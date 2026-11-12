import Foundation

struct ViperParamsBuffer {
  private(set) var data: Data

  init() {
    data = Data(count: ViperParamsLayout.SIZE)
  }

  func asData() -> Data {
    data
  }

  mutating func write<T: FixedWidthInteger>(_ value: T, at offset: Int) {
    precondition(offset >= 0 && offset + MemoryLayout<T>.size <= data.count,
                 "ViperParamsBuffer.write: offset \(offset) out of range")
    data.withUnsafeMutableBytes { raw in
      raw.baseAddress!
        .advanced(by: offset)
        .assumingMemoryBound(to: T.self)
        .pointee = value
    }
  }

  mutating func writeFloat(_ value: Float, at offset: Int) {
    precondition(offset >= 0 && offset + 4 <= data.count,
                 "ViperParamsBuffer.writeFloat: offset \(offset) out of range")
    data.withUnsafeMutableBytes { raw in
      raw.baseAddress!
        .advanced(by: offset)
        .assumingMemoryBound(to: Float.self)
        .pointee = value
    }
  }

  mutating func writeBool(_ value: Bool, at offset: Int) {
    precondition(offset >= 0 && offset < data.count,
                 "ViperParamsBuffer.writeBool: offset \(offset) out of range")
    let byte: UInt8 = value ? 1 : 0
    data[offset] = byte
  }

  mutating func writeInt32(_ value: Int32, at offset: Int) {
    write(value, at: offset)
  }

  mutating func writeUInt32(_ value: UInt32, at offset: Int) {
    write(value, at: offset)
  }
}

private let LogGainPerDb = Float(log(10.0) / 20.0)

enum ViperUnits {
  static func compressorDbToRaw(_ db: Float) -> Float {
    db * LogGainPerDb
  }

  static func compressorRawToDb(_ raw: Float) -> Float {
    raw / LogGainPerDb
  }

  static func compressorMsToSeconds(_ ms: Float) -> Float {
    ms / 1000.0
  }

  static func compressorSecondsToMs(_ seconds: Float) -> Float {
    seconds * 1000.0
  }

  static func compressorRatioToRaw(_ ratio: Float) -> Float {
    -ratio
  }

  static func compressorRawToRatio(_ raw: Float) -> Float {
    -raw
  }

  static func compressorAdaptAmountToSeconds(_ amount: Float) -> Float {
    pow(4.0, amount)
  }

  static func compressorSecondsToAdaptAmount(_ seconds: Float) -> Float {
    seconds > 0 ? log(seconds) / log(4.0) : 0.0
  }

  static func scaleToDb(_ scale: Float) -> Float {
    scale > 0 ? 20.0 * log10(scale) : -99.9
  }

  static func dbToScale(_ db: Float) -> Float {
    pow(10.0, db / 20.0)
  }
}
