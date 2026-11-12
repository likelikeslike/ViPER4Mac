import CoreAudio
import Foundation
import SwiftUI
import UniformTypeIdentifiers

extension Color {
  static let viperPurple = Color(red: 0.66, green: 0.55, blue: 0.98)
  static let viperPurpleLight = Color(red: 0.87, green: 0.82, blue: 1.0)
  static let viperAccent = Color(red: 0.76, green: 0.67, blue: 1.0)
  static let viperDeepBg = Color(red: 0.04, green: 0.03, blue: 0.08)
  static let viperSurface = Color(red: 0.11, green: 0.11, blue: 0.12)
}

struct ViperVShape: Shape {
  func path(in rect: CGRect) -> Path {
    var path = Path()
    let sx = rect.width / 48.0
    let sy = rect.height / 48.0
    let ox: CGFloat = 4.0 * sx
    func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
      CGPoint(x: ox + x * sx, y: y * sy)
    }
    path.move(to: p(35.56, 8))
    path.addLine(to: p(27.41, 27.72))
    path.addLine(to: p(19.29, 8.01))
    path.addLine(to: p(19.27, 8.03))
    path.addLine(to: p(8.0, 8.03))
    path.addLine(to: p(24.09, 44.01))
    path.addLine(to: p(40.0, 8.04))
    path.closeSubpath()
    return path
  }
}

struct DisplayMap {
  let unit: String
  let decimals: Int
  let toDisplay: (Double) -> Double
  let fromDisplay: (Double) -> Double

  static func identity(unit: String = "", decimals: Int = 0) -> DisplayMap {
    DisplayMap(
      unit: unit, decimals: decimals,
      toDisplay: { Double($0) },
      fromDisplay: { $0 }
    )
  }

  static func scaled(_ divisor: Double, unit: String = "", decimals: Int = 1) -> DisplayMap {
    DisplayMap(
      unit: unit, decimals: decimals,
      toDisplay: { Double($0) / divisor },
      fromDisplay: { $0 * divisor }
    )
  }

  static func scaledMul(_ divisor: Double, _ factor: Double, unit: String = "", decimals: Int = 1) -> DisplayMap {
    DisplayMap(
      unit: unit, decimals: decimals,
      toDisplay: { Double($0) / divisor * factor },
      fromDisplay: { $0 / factor * divisor }
    )
  }

  static func offset(_ offset: Double, unit: String = "", decimals: Int = 0) -> DisplayMap {
    DisplayMap(
      unit: unit, decimals: decimals,
      toDisplay: { Double($0 + offset) },
      fromDisplay: { $0 - offset }
    )
  }

  static func logGainDb(unit: String = "dB", decimals: Int = 1) -> DisplayMap {
    DisplayMap(
      unit: unit, decimals: decimals,
      toDisplay: { $0 > 0 ? 20.0 * log10($0) : -99.9 },
      fromDisplay: { pow(10.0, $0 / 20.0) }
    )
  }

  static func compressorDb(unit: String = "dB", decimals: Int = 1) -> DisplayMap {
    DisplayMap(
      unit: unit, decimals: decimals,
      toDisplay: { Double(ViperUnits.compressorRawToDb(Float($0))) },
      fromDisplay: { Double(ViperUnits.compressorDbToRaw(Float($0))) }
    )
  }

  static func compressorMs(unit: String = "ms", decimals: Int = 0) -> DisplayMap {
    DisplayMap(
      unit: unit, decimals: decimals,
      toDisplay: { Double(ViperUnits.compressorSecondsToMs(Float($0))) },
      fromDisplay: { Double(ViperUnits.compressorMsToSeconds(Float($0))) }
    )
  }

  static func compressorRatio(decimals: Int = 1) -> DisplayMap {
    DisplayMap(
      unit: "", decimals: decimals,
      toDisplay: { Double(ViperUnits.compressorRawToRatio(Float($0))) },
      fromDisplay: { Double(ViperUnits.compressorRatioToRaw(Float($0))) }
    )
  }

  static func compressorAdapt(unit: String = "%", decimals: Int = 0) -> DisplayMap {
    DisplayMap(
      unit: unit, decimals: decimals,
      toDisplay: { Double(ViperUnits.compressorSecondsToAdaptAmount(Float($0)) * 100.0) },
      fromDisplay: { Double(ViperUnits.compressorAdaptAmountToSeconds(Float($0) / 100.0)) }
    )
  }
}

struct PopoverContentView: View {
  @Bindable private var state = ViPERState.shared

  @State private var expandedSections: Set<String> = []
  @State private var presetName: String = ""
  @State private var showSavePreset = false
  @State private var showEngineStatus = false
  @State private var dsPresetName: String = ""
  @State private var showSaveDsPreset = false
  @State private var showDevices = false
  @State private var showDeviceInfoUID: String? = nil
  @State private var dynEqBandToDelete: Int? = nil

  var body: some View {
    ScrollView {
      VStack(spacing: 10) {
        headerSection
        Divider()
        outputSection
        Divider()
        effectSections
        Divider()
        devicesSection
        Divider()
        presetSection
        Divider()
        footerSection
      }
      .padding(12)
    }
    .frame(width: 340, height: 560)
    .controlSize(.small)
  }

  // MARK: - Section Header Helpers

  private func sectionHeader(_ title: Text, icon: String, id: String, isOn: Binding<Bool>)
    -> some View
  {
    HStack(spacing: 6) {
      Toggle("", isOn: isOn)
        .toggleStyle(.switch)
        .labelsHidden()
        .controlSize(.mini)
        .tint(.viperPurple)
        .onTapGesture {}
      Image(systemName: icon)
        .font(.caption)
        .foregroundStyle(isOn.wrappedValue ? Color.viperAccent : .secondary)
        .frame(width: 16)
      HStack(spacing: 0) {
        title
          .font(.subheadline)
          .fontWeight(.medium)
          .foregroundStyle(isOn.wrappedValue ? Color.viperPurpleLight : .secondary)
        Spacer()
        Image(systemName: "chevron.right")
          .font(.caption2)
          .foregroundStyle(.secondary)
          .rotationEffect(.degrees(expandedSections.contains(id) ? 90 : 0))
      }
      .contentShape(Rectangle())
      .onTapGesture {
        withAnimation(.easeInOut(duration: 0.2)) {
          if expandedSections.contains(id) {
            expandedSections.remove(id)
          } else {
            expandedSections.insert(id)
          }
        }
      }
    }
    .padding(.vertical, 2)
  }

  private func toggleOnlyHeader(_ title: Text, icon: String, isOn: Binding<Bool>) -> some View {
    HStack(spacing: 6) {
      Toggle("", isOn: isOn)
        .toggleStyle(.switch)
        .labelsHidden()
        .controlSize(.mini)
        .tint(.viperPurple)
      Image(systemName: icon)
        .font(.caption)
        .foregroundStyle(isOn.wrappedValue ? Color.viperAccent : .secondary)
        .frame(width: 16)
      title
        .font(.subheadline)
        .fontWeight(.medium)
        .foregroundStyle(isOn.wrappedValue ? Color.viperPurpleLight : .secondary)
      Spacer()
    }
    .padding(.vertical, 2)
  }

  // MARK: - Header

  private var headerSection: some View {
    VStack(spacing: 8) {
      HStack {
        ViperVShape()
          .fill(Color.viperAccent)
          .frame(width: 18, height: 18)
        Text("ViPER4Mac")
          .font(.headline)
          .fontWeight(.bold)
          .foregroundStyle(Color.viperAccent)
        Button {
          showEngineStatus.toggle()
        } label: {
          Image(systemName: "info.circle")
            .font(.caption)
            .foregroundStyle(
              state.isProcessing ? Color.viperAccent : .secondary
            )
        }
        .buttonStyle(.borderless)
        .popover(isPresented: $showEngineStatus, arrowEdge: .bottom) {
          engineStatusPopover
        }
        Spacer()
        Toggle("", isOn: $state.isEnabled)
          .toggleStyle(.switch)
          .labelsHidden()
          .tint(.viperPurple)
      }
    }
  }

  // MARK: - Presets

  @State private var showPresets = false
  @State private var renamingPreset: String? = nil
  @State private var presetRenameText: String = ""
  @State private var updatingPreset: String? = nil
  @State private var loadingPreset: String? = nil
  @State private var deletingPreset: String? = nil
  @State private var showPresetInfoName: String? = nil

  private var presetSection: some View {
    VStack(spacing: 4) {
      HStack(spacing: 6) {
        Image(systemName: "chevron.right")
          .font(.caption2)
          .rotationEffect(.degrees(showPresets ? 90 : 0))
          .animation(.easeInOut(duration: 0.2), value: showPresets)
          .foregroundStyle(.secondary)
        Image(systemName: "doc.text.fill")
          .font(.caption)
          .foregroundStyle(Color.viperPurpleLight)
        Text("Presets")
          .font(.subheadline)
          .fontWeight(.medium)
          .foregroundStyle(Color.viperPurpleLight)
        Spacer()
      }
      .contentShape(Rectangle())
      .onTapGesture { withAnimation { showPresets.toggle() } }

      if showPresets {
        VStack(spacing: 4) {
          HStack(spacing: 6) {
            TextField("Preset name", text: $presetName)
              .textFieldStyle(.roundedBorder)
              .font(.caption)
            Button("Save") {
              let trimmed = presetName.trimmingCharacters(in: .whitespaces)
              guard !trimmed.isEmpty else { return }
              state.savePreset(name: trimmed)
              presetName = ""
            }
            .controlSize(.small)
            .disabled(presetName.trimmingCharacters(in: .whitespaces).isEmpty)
            Button("Import") {
              let panel = NSOpenPanel()
              panel.allowedContentTypes = [.json]
              panel.allowsMultipleSelection = false
              panel.canChooseDirectories = false
              if panel.runModal() == .OK, let url = panel.url {
                state.importPreset(from: url)
              }
            }
            .controlSize(.small)
          }

          ForEach(state.presetFiles, id: \.self) { name in
            let info = state.presetInfo(name)

            HStack(spacing: 6) {
              Image(systemName: "doc.text.fill")
                .font(.caption2)
                .foregroundStyle(.secondary)
              Text(name)
                .font(.caption)
                .lineLimit(1)
              Spacer()
              Button {
                showPresetInfoName = showPresetInfoName == name ? nil : name
              } label: {
                Image(systemName: "info.circle")
                  .font(.caption2)
                  .foregroundStyle(.secondary)
              }
              .buttonStyle(.borderless)
              .popover(
                isPresented: Binding(
                  get: { showPresetInfoName == name },
                  set: {
                    if !$0 {
                      showPresetInfoName = nil
                    }
                  }
                ),
                arrowEdge: .bottom
              ) {
                if let info {
                  presetInfoPopover(info)
                }
              }
            }
          }

          if state.presetFiles.isEmpty {
            Text("No presets")
              .font(.caption)
              .foregroundStyle(.secondary)
          }
        }
        .padding(.leading, 4)
      }
    }
    .sheet(item: Binding(
      get: { renamingPreset.map { RenameItem(id: $0) } },
      set: { renamingPreset = $0?.id }
    )) { item in
      VStack(spacing: 12) {
        Text("Rename Preset")
          .font(.headline)
        TextField("Preset name", text: $presetRenameText)
          .textFieldStyle(.roundedBorder)
        HStack {
          Button("Cancel") { renamingPreset = nil }
          Spacer()
          Button("Rename") {
            let trimmed = presetRenameText.trimmingCharacters(in: .whitespaces)
            if !trimmed.isEmpty && trimmed != item.id {
              state.renamePreset(oldName: item.id, newName: trimmed)
              showPresetInfoName = trimmed
            }
            renamingPreset = nil
          }
          .keyboardShortcut(.defaultAction)
          .disabled(presetRenameText.trimmingCharacters(in: .whitespaces).isEmpty)
        }
      }
      .padding(20)
      .frame(width: 280)
    }
    .confirmationDialog(
      "Update Preset",
      isPresented: Binding(
        get: { updatingPreset != nil },
        set: {
          if !$0 {
            updatingPreset = nil
          }
        }
      ),
      titleVisibility: .visible,
      presenting: updatingPreset
    ) { name in
      Button("Update") { state.savePreset(name: name) }
      Button("Cancel", role: .cancel) {}
    } message: { name in
      Text("Overwrite \"\(name)\" with the current settings?")
    }
    .confirmationDialog(
      "Load Preset",
      isPresented: Binding(
        get: { loadingPreset != nil },
        set: {
          if !$0 {
            loadingPreset = nil
          }
        }
      ),
      titleVisibility: .visible,
      presenting: loadingPreset
    ) { name in
      Button("Load") { state.loadPreset(name: name) }
      Button("Cancel", role: .cancel) {}
    } message: { name in
      Text("Load \"\(name)\" and replace the current settings?")
    }
    .confirmationDialog(
      "Delete Preset",
      isPresented: Binding(
        get: { deletingPreset != nil },
        set: {
          if !$0 {
            deletingPreset = nil
          }
        }
      ),
      titleVisibility: .visible,
      presenting: deletingPreset
    ) { name in
      Button("Delete", role: .destructive) {
        state.deletePreset(name: name)
        if showPresetInfoName == name {
          showPresetInfoName = nil
        }
      }
      Button("Cancel", role: .cancel) {}
    } message: { name in
      Text("Delete preset \"\(name)\"?")
    }
  }

  private func presetInfoPopover(_ info: PresetInfo) -> some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack {
        Text(info.name)
          .font(.subheadline)
          .fontWeight(.semibold)
          .foregroundStyle(Color.viperAccent)
        Button {
          presetRenameText = info.name
          renamingPreset = info.name
        } label: {
          Image(systemName: "pencil")
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .buttonStyle(.borderless)
        .help("Rename")
      }

      statusRow(Text("Created"), value: Text(Self.formatDate(ms: Int(info.createdAt))))
      statusRow(Text("Updated"), value: Text(Self.formatDate(ms: Int(info.updatedAt))))

      Divider()

      HStack(spacing: 12) {
        Button { loadingPreset = info.name } label: {
          Label("Load", systemImage: "arrow.down.circle")
            .font(.caption)
            .foregroundStyle(Color.viperPurple)
        }
        .buttonStyle(.borderless)
        Button { updatingPreset = info.name } label: {
          Label("Update", systemImage: "arrow.clockwise")
            .font(.caption)
            .foregroundStyle(Color.viperPurple)
        }
        .buttonStyle(.borderless)
        Button { state.revealPreset(name: info.name) } label: {
          Label("Reveal", systemImage: "folder")
            .font(.caption)
            .foregroundStyle(Color.viperPurple)
        }
        .buttonStyle(.borderless)
        Button { deletingPreset = info.name } label: {
          Label("Delete", systemImage: "trash")
            .font(.caption)
            .foregroundStyle(.red)
        }
        .buttonStyle(.borderless)
      }
    }
    .padding(12)
    .frame(width: 280)
  }

  // MARK: - Devices

  @State private var renamingDeviceUID: String? = nil
  @State private var deviceRenameText: String = ""
  @State private var updatingDeviceUID: String? = nil
  @State private var loadingDeviceUID: String? = nil
  @State private var deletingDeviceUID: String? = nil

  private var devicesSection: some View {
    VStack(spacing: 4) {
      HStack(spacing: 6) {
        Image(systemName: "chevron.right")
          .font(.caption2)
          .rotationEffect(.degrees(showDevices ? 90 : 0))
          .animation(.easeInOut(duration: 0.2), value: showDevices)
          .foregroundStyle(.secondary)
        Image(systemName: "speaker.wave.2.fill")
          .font(.caption)
          .foregroundStyle(Color.viperPurpleLight)
        Text("Devices")
          .font(.subheadline)
          .fontWeight(.medium)
          .foregroundStyle(Color.viperPurpleLight)
        Spacer()
      }
      .contentShape(Rectangle())
      .onTapGesture { withAnimation { showDevices.toggle() } }

      if showDevices {
        VStack(spacing: 4) {
          ForEach(state.deviceProfiles) { profile in
            let uid = profile.uid
            let name = profile.name
            let isHp = profile.isHeadphone
            let lastMs = profile.lastConnected
            let isActive = uid == state.currentDeviceUID
            let isBuiltIn = uid == "speaker" || uid.contains("BuiltIn")

            HStack(spacing: 6) {
              if isActive {
                Circle()
                  .fill(Color.green)
                  .frame(width: 6, height: 6)
              } else {
                Color.clear.frame(width: 6, height: 6)
              }
              Image(systemName: isHp ? "headphones" : "speaker.fill")
                .font(.caption2)
                .foregroundStyle(.secondary)
              Text(name)
                .font(.caption)
                .fontWeight(isActive ? .medium : .regular)
                .lineLimit(1)
              Spacer()
              if !isActive {
                Text(Self.timeAgo(ms: lastMs))
                  .font(.caption2)
                  .foregroundStyle(.secondary)
              }
              Button {
                showDeviceInfoUID = showDeviceInfoUID == uid ? nil : uid
              } label: {
                Image(systemName: "info.circle")
                  .font(.caption2)
                  .foregroundStyle(.secondary)
              }
              .buttonStyle(.borderless)
              .popover(
                isPresented: Binding(
                  get: { showDeviceInfoUID == uid },
                  set: {
                    if !$0 {
                      showDeviceInfoUID = nil
                    }
                  }
                ),
                arrowEdge: .bottom
              ) {
                deviceInfoPopover(
                  uid: uid, name: name, isHp: isHp,
                  lastMs: lastMs, isActive: isActive, isBuiltIn: isBuiltIn
                )
              }
            }
          }
        }
        .padding(.leading, 4)
      }
    }
    .sheet(item: Binding(
      get: { renamingDeviceUID.map { RenameItem(id: $0) } },
      set: { renamingDeviceUID = $0?.id }
    )) { item in
      VStack(spacing: 12) {
        Text("Rename Device")
          .font(.headline)
        TextField("Device name", text: $deviceRenameText)
          .textFieldStyle(.roundedBorder)
        HStack {
          Button("Cancel") { renamingDeviceUID = nil }
          Spacer()
          Button("Rename") {
            let trimmed = deviceRenameText.trimmingCharacters(in: .whitespaces)
            if !trimmed.isEmpty {
              state.renameDevice(item.id, newName: trimmed)
            }
            renamingDeviceUID = nil
          }
          .keyboardShortcut(.defaultAction)
          .disabled(deviceRenameText.trimmingCharacters(in: .whitespaces).isEmpty)
        }
      }
      .padding(20)
      .frame(width: 280)
    }
  }

  private func deviceInfoPopover(
    uid: String, name: String, isHp: Bool,
    lastMs: Int, isActive: Bool, isBuiltIn: Bool
  ) -> some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack {
        Text(name)
          .font(.subheadline)
          .fontWeight(.semibold)
          .foregroundStyle(Color.viperAccent)
        Button {
          showDeviceInfoUID = nil
          deviceRenameText = name
          renamingDeviceUID = uid
        } label: {
          Image(systemName: "pencil")
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .buttonStyle(.borderless)
      }

      statusRow(Text("UID"), value: Text(uid))
      statusRow(Text("Mode"), value: Text(isHp ? "Headphone" : "Speaker"))
      statusRow(
        Text("Last Connected"),
        value: Text(isActive ? "Active" : Self.formatDate(ms: lastMs)),
        color: isActive ? .green : nil
      )

      Divider()

      HStack(spacing: 12) {
        Button {
          loadingDeviceUID = uid
        } label: {
          Label("Load", systemImage: "arrow.down.circle")
            .font(.caption)
            .foregroundStyle(Color.viperPurple)
        }
        .buttonStyle(.borderless)

        Button {
          updatingDeviceUID = uid
        } label: {
          Label("Update", systemImage: "arrow.clockwise")
            .font(.caption)
            .foregroundStyle(Color.viperPurple)
        }
        .buttonStyle(.borderless)

        Button {
          deletingDeviceUID = uid
        } label: {
          Label("Delete", systemImage: "trash")
            .font(.caption)
            .foregroundStyle(isActive || isBuiltIn ? Color.gray.opacity(0.4) : Color.red)
        }
        .buttonStyle(.borderless)
        .disabled(isActive || isBuiltIn)
      }
    }
    .padding(12)
    .frame(width: 280)
    .confirmationDialog(
      "Update Device Profile",
      isPresented: Binding(
        get: { updatingDeviceUID != nil },
        set: {
          if !$0 {
            updatingDeviceUID = nil
          }
        }
      ),
      titleVisibility: .visible,
      presenting: updatingDeviceUID
    ) { uid in
      Button("Update") {
        state.saveDevicePreset(uid)
        showDeviceInfoUID = nil
      }
      Button("Cancel", role: .cancel) {}
    } message: { _ in
      Text("Overwrite \"\(name)\" with the current settings?")
    }
    .confirmationDialog(
      "Load Device Profile",
      isPresented: Binding(
        get: { loadingDeviceUID != nil },
        set: {
          if !$0 {
            loadingDeviceUID = nil
          }
        }
      ),
      titleVisibility: .visible,
      presenting: loadingDeviceUID
    ) { uid in
      Button("Load") {
        state.loadDevicePreset(uid)
        showDeviceInfoUID = nil
      }
      Button("Cancel", role: .cancel) {}
    } message: { _ in
      Text("Load \"\(name)\" and replace the current settings?")
    }
    .confirmationDialog(
      "Delete Device Profile",
      isPresented: Binding(
        get: { deletingDeviceUID != nil },
        set: {
          if !$0 {
            deletingDeviceUID = nil
          }
        }
      ),
      titleVisibility: .visible,
      presenting: deletingDeviceUID
    ) { uid in
      Button("Delete", role: .destructive) {
        state.deleteDeviceProfile(uid)
        showDeviceInfoUID = nil
      }
      Button("Cancel", role: .cancel) {}
    } message: { _ in
      Text("Delete \"\(name)\"?")
    }
  }

  private static func formatDate(ms: Int) -> String {
    guard ms > 0 else { return "N/A" }
    let date = Date(timeIntervalSince1970: Double(ms) / 1000.0)
    let fmt = DateFormatter()
    fmt.dateFormat = "yyyy-MM-dd HH:mm"
    return fmt.string(from: date)
  }

  private struct RenameItem: Identifiable { let id: String }

  private static func timeAgo(ms: Int) -> String {
    guard ms > 0 else { return "" }
    let seconds = Int(Date().timeIntervalSince1970) - ms / 1000
    if seconds < 60 {
      return "just now"
    }
    let minutes = seconds / 60
    if minutes < 60 {
      return "\(minutes)m ago"
    }
    let hours = minutes / 60
    if hours < 24 {
      return "\(hours)h ago"
    }
    let days = hours / 24
    return "\(days)d ago"
  }

  // MARK: - Output

  private var outputSection: some View {
    VStack(spacing: 6) {
      paramSlider(
        Text("Output Gain"), floatValue: $state.outputVolume, range: 0.01 ... 2.0,
        displayFn: { String(format: "%.1f dB", ViperUnits.scaleToDb($0)) },
        edit: .logGainDb()
      )

      paramSlider(
        Text("Output Pan"), floatValue: $state.channelPan, range: -1.0 ... 1.0,
        displayFn: { v in "\(Int((50.0 - v * 50.0).rounded())):\(Int((50.0 + v * 50.0).rounded()))" },
        edit: .identity()
      )

      paramSlider(
        Text("Limit"), floatValue: $state.limiter, range: 0.3 ... 1.0,
        displayFn: { String(format: "%.1f dB", ViperUnits.scaleToDb($0)) },
        edit: .logGainDb()
      )
    }
  }

  // MARK: - Effects

  private var effectSections: some View {
    VStack(spacing: 4) {
      agcSection
      compressorSection
      mbcSection
      ddcSection
      spectrumSection
      eqSection
      dynEqSection
      convolverSection
      surroundSection
      stereoImagerSection
      diffSurroundSection
      vheSection
      reverbSection
      dynamicSystemSection
      psychoacousticBassSection
      tubeSimulatorSection
      bassSection
      bassMonoSection
      claritySection
      cureSection
      analogXSection
      lufsTargetingSection
      toggleOnlyHeader(
        Text("Speaker Optimization"), icon: "hifispeaker.fill",
        isOn: $state.speakerCorrectionEnabled
      )
    }
  }

  // MARK: - EQ

  private var eqSection: some View {
    VStack(spacing: 4) {
      sectionHeader(
        Text("FIR Equalizer"), icon: "chart.bar.xaxis", id: "eq", isOn: $state.equalizerEnabled
      )
      if expandedSections.contains("eq") {
        EqCurveGraph(
          bands: state.equalizerBands,
          bandCount: state.equalizerBandCount,
          height: 120,
          interactive: true,
          onTap: { EqEditWindow.show() }
        )
        .padding(.leading, 4)
      }
    }
  }

  // MARK: - Effect Sections

  private var bassSection: some View {
    VStack(spacing: 4) {
      sectionHeader(Text("ViPER Bass"), icon: "waveform", id: "bass", isOn: $state.viperBassEnabled)
      if expandedSections.contains("bass") {
        VStack(spacing: 4) {
          Picker("Mode", selection: $state.viperBassMode) {
            Text("Natural").tag(0)
            Text("Pure Bass+").tag(1)
            Text("Subwoofer").tag(2)
          }
          .pickerStyle(.segmented)
          if state.viperBassMode != 2 {
            paramSlider(
              Text("Frequency"), intValue: $state.viperBassFrequency, range: 15 ... 150,
              displayFn: { "\($0) Hz" }, edit: .identity(unit: "Hz")
            )
          }
          paramSlider(
            Text("Gain"), floatValue: $state.viperBassGain, range: 0.5 ... 10.0,
            displayFn: { String(format: "%.1fx", $0) },
            edit: .identity(unit: "x", decimals: 1)
          )
          toggleRow(Text("Fade-in"), isOn: $state.viperBassAntiPop)
        }
        .padding(.leading, 4)
      }
    }
  }

  private var bassMonoSection: some View {
    VStack(spacing: 4) {
      sectionHeader(
        Text("ViPER Bass Mono"), icon: "waveform", id: "bassMono", isOn: $state.viperBassMonoEnabled
      )
      if expandedSections.contains("bassMono") {
        VStack(spacing: 4) {
          Picker("Mode", selection: $state.viperBassMonoMode) {
            Text("Natural").tag(0)
            Text("Pure Bass+").tag(1)
            Text("Subwoofer").tag(2)
          }
          .pickerStyle(.segmented)
          if state.viperBassMonoMode != 2 {
            paramSlider(
              Text("Frequency"), intValue: $state.viperBassMonoFrequency, range: 15 ... 150,
              displayFn: { "\($0) Hz" }, edit: .identity(unit: "Hz")
            )
          }
          paramSlider(
            Text("Gain"), floatValue: $state.viperBassMonoGain, range: 0.5 ... 10.0,
            displayFn: { String(format: "%.1fx", $0) },
            edit: .identity(unit: "x", decimals: 1)
          )
          toggleRow(Text("Fade-in"), isOn: $state.viperBassMonoAntiPop)
        }
        .padding(.leading, 4)
      }
    }
  }

  private var claritySection: some View {
    VStack(spacing: 4) {
      sectionHeader(
        Text("ViPER Clarity"), icon: "ear", id: "clarity", isOn: $state.viperClarityEnabled
      )
      if expandedSections.contains("clarity") {
        VStack(spacing: 4) {
          Picker("Mode", selection: $state.viperClarityMode) {
            Text("Natural").tag(0)
            Text("OZone+").tag(1)
            Text("XHiFi").tag(2)
          }
          .pickerStyle(.segmented)
          paramSlider(
            Text("Gain"), floatValue: $state.viperClarityGain, range: 0.0 ... 4.5,
            displayFn: { String(format: "%.1fx", $0) },
            edit: .identity(unit: "x", decimals: 1)
          )
        }
        .padding(.leading, 4)
      }
    }
  }

  private var surroundSection: some View {
    VStack(spacing: 4) {
      sectionHeader(
        Text("Field Surround"), icon: "person.and.background.dotted", id: "surround",
        isOn: $state.fieldSurroundEnabled
      )
      if expandedSections.contains("surround") {
        VStack(spacing: 4) {
          paramSlider(
            Text("Widening"), floatValue: $state.fieldSurroundWidening, range: 0.0 ... 8.0,
            displayFn: { String(format: "%.1f", $0) }, edit: .identity(decimals: 1)
          )
          steppedSlider(
            Text("Mid Image"),
            value: Binding(
              get: { Int(((state.fieldSurroundMidImage - 1.0) * 10.0).rounded()) },
              set: { state.fieldSurroundMidImage = Float($0) / 10.0 + 1.0 }
            ),
            maxIndex: 10, steps: 9
          )
          steppedSlider(
            Text("Depth"),
            value: Binding(
              get: { Int(((Float(state.fieldSurroundDepth) - 200.0) / 75.0).rounded()) },
              set: { state.fieldSurroundDepth = 200 + $0 * 75 }
            ),
            maxIndex: 10, steps: 9
          )
        }
        .padding(.leading, 4)
      }
    }
  }

  private var diffSurroundSection: some View {
    VStack(spacing: 4) {
      sectionHeader(
        Text("Differential Surround"), icon: "person.wave.2", id: "diffsurr",
        isOn: $state.diffSurroundEnabled
      )
      if expandedSections.contains("diffsurr") {
        VStack(spacing: 4) {
          paramSlider(
            Text("Delay"), floatValue: $state.diffSurroundDelay, range: 1.0 ... 20.0,
            displayFn: { String(format: "%.0f ms", $0) }, edit: .identity(unit: "ms")
          )
          toggleRow(Text("Reverse"), isOn: $state.diffSurroundReverse)
          paramSlider(
            Text("Wet/Dry"), floatValue: $state.diffSurroundWetDryMix, range: 0.0 ... 1.0,
            displayFn: { String(format: "%.0f%%", $0 * 100.0) }, edit: .scaled(0.01, unit: "%")
          )
          paramSlider(
            Text("LP Cutoff"),
            intValue: Binding(get: { state.diffSurroundLpCutoff }, set: { state.diffSurroundLpCutoff = (($0 + 2) / 5) * 5 }),
            range: 0 ... 20000,
            displayFn: { $0 == 0 ? "Off" : "\($0) Hz" }, edit: .identity(unit: "Hz")
          )
        }
        .padding(.leading, 4)
      }
    }
  }

  private var reverbSection: some View {
    VStack(spacing: 4) {
      sectionHeader(
        Text("Reverberation"), icon: "aqi.medium", id: "reverb", isOn: $state.reverbEnabled
      )
      if expandedSections.contains("reverb") {
        VStack(spacing: 4) {
          steppedSlider(
            Text("Room Size"), value: ratioStepBinding($state.reverbRoomSize), maxIndex: 10, steps: 9
          )
          steppedSlider(Text("Width"), value: ratioStepBinding($state.reverbRoomWidth), maxIndex: 10, steps: 9)
          steppedSlider(
            Text("Dampening"), value: ratioStepBinding($state.reverbDampening), maxIndex: 10, steps: 9
          )
          paramSlider(
            Text("Wet"), floatValue: $state.reverbWet, range: 0.0 ... 1.0,
            displayFn: { String(format: "%.0f%%", $0 * 100.0) }, edit: .scaled(0.01, unit: "%")
          )
          paramSlider(
            Text("Dry"), floatValue: $state.reverbDry, range: 0.0 ... 1.0,
            displayFn: { String(format: "%.0f%%", $0 * 100.0) }, edit: .scaled(0.01, unit: "%")
          )
        }
        .padding(.leading, 4)
      }
    }
  }

  private var dynamicSystemSection: some View {
    VStack(spacing: 4) {
      sectionHeader(
        Text("Dynamic System"), icon: "slider.horizontal.3", id: "dynsys",
        isOn: $state.dynamicSystemEnabled
      )
      if expandedSections.contains("dynsys") {
        VStack(spacing: 4) {
          HStack {
            Picker("Device", selection: $state.dynamicSystemDevice) {
              if state.dynamicSystemDevice == -1 {
                Text("Custom").tag(-1)
              }
              ForEach(0 ..< ViPERState.dynamicSystemDevices.count, id: \.self) { i in
                Text(ViPERState.dynamicSystemDevices[i].name).tag(i)
              }
              if !state.dsPresetFiles.isEmpty {
                Divider()
                ForEach(Array(state.dsPresetFiles.enumerated()), id: \.offset) { i, name in
                  Text(name).tag(1000 + i)
                }
              }
            }
            .onChange(of: state.dynamicSystemDevice) {
              let newValue = state.dynamicSystemDevice
              if newValue >= 1000 {
                let idx = newValue - 1000
                guard idx < state.dsPresetFiles.count else { return }
                state.loadDsPreset(name: state.dsPresetFiles[idx])
              }
            }
            Button {
              showSaveDsPreset = true
              dsPresetName = ""
            } label: {
              Image(systemName: "square.and.arrow.down")
                .font(.system(size: 11))
            }
            .buttonStyle(.borderless)
            .help("Save current DS as preset")
            if state.dynamicSystemDevice >= 1000 {
              Button {
                let idx = state.dynamicSystemDevice - 1000
                guard idx < state.dsPresetFiles.count else { return }
                state.deleteDsPreset(name: state.dsPresetFiles[idx])
                state.dynamicSystemDevice = -1
              } label: {
                Image(systemName: "trash")
                  .font(.system(size: 11))
                  .foregroundStyle(.red)
              }
              .buttonStyle(.borderless)
              .help("Delete selected preset")
            }
          }
          .sheet(isPresented: $showSaveDsPreset) {
            VStack(spacing: 12) {
              Text("Save DS Preset")
                .font(.headline)
              TextField("Preset name", text: $dsPresetName)
                .textFieldStyle(.roundedBorder)
                .frame(width: 200)
              HStack(spacing: 8) {
                Button("Cancel") {
                  showSaveDsPreset = false
                }
                Button("Save") {
                  let trimmed = dsPresetName.trimmingCharacters(in: .whitespacesAndNewlines)
                  guard !trimmed.isEmpty else { return }
                  state.saveDsPreset(name: trimmed)
                  showSaveDsPreset = false
                  if let idx = state.dsPresetFiles.firstIndex(of: trimmed) {
                    state.dynamicSystemDevice = 1000 + idx
                  }
                }
                .disabled(dsPresetName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .keyboardShortcut(.defaultAction)
              }
            }
            .padding(20)
          }
          paramSlider(
            Text("Strength"), floatValue: $state.dynamicSystemStrength, range: 0.0 ... 1.0,
            displayFn: { String(format: "%.0f%%", $0 * 100.0) },
            edit: .scaled(0.01, unit: "%")
          )
          paramSlider(
            Text("X Low Freq"),
            intValue: Binding(get: { state.dynamicSystemXLow }, set: { state.dynamicSystemXLow = (($0 + 2) / 5) * 5 }),
            range: 0 ... 2400, displayFn: { "\($0) Hz" }, edit: .identity(unit: "Hz")
          )
          paramSlider(
            Text("X High Freq"),
            intValue: Binding(get: { state.dynamicSystemXHigh }, set: { state.dynamicSystemXHigh = (($0 + 2) / 5) * 5 }),
            range: 0 ... 12000, displayFn: { "\($0) Hz" }, edit: .identity(unit: "Hz")
          )
          paramSlider(
            Text("Y Low Freq"),
            intValue: Binding(get: { state.dynamicSystemYLow }, set: { state.dynamicSystemYLow = (($0 + 2) / 5) * 5 }),
            range: 0 ... 200, displayFn: { "\($0) Hz" }, edit: .identity(unit: "Hz")
          )
          paramSlider(
            Text("Y High Freq"),
            intValue: Binding(get: { state.dynamicSystemYHigh }, set: { state.dynamicSystemYHigh = (($0 + 2) / 5) * 5 }),
            range: 0 ... 300, displayFn: { "\($0) Hz" }, edit: .identity(unit: "Hz")
          )
          paramSlider(
            Text("Side Gain Lo"), floatValue: $state.dynamicSystemSideGainLow, range: 0.0 ... 1.0,
            displayFn: { String(format: "%.0f%%", $0 * 100.0) }, edit: .scaled(0.01, unit: "%")
          )
          paramSlider(
            Text("Side Gain Hi"), floatValue: $state.dynamicSystemSideGainHigh, range: 0.0 ... 1.0,
            displayFn: { String(format: "%.0f%%", $0 * 100.0) }, edit: .scaled(0.01, unit: "%")
          )
        }
        .padding(.leading, 4)
      }
    }
  }

  private var analogXSection: some View {
    VStack(spacing: 4) {
      sectionHeader(Text("AnalogX"), icon: "memorychip", id: "analogx", isOn: $state.analogXEnabled)
      if expandedSections.contains("analogx") {
        Picker("Mode", selection: $state.analogXMode) {
          Text("Mild").tag(0)
          Text("Medium").tag(1)
          Text("Strong").tag(2)
        }
        .pickerStyle(.segmented)
        .padding(.leading, 4)
      }
    }
  }

  private var tubeSimulatorSection: some View {
    VStack(spacing: 4) {
      sectionHeader(
        Text("Tube Simulator"), icon: "music.note", id: "tube", isOn: $state.tubeSimulatorEnabled
      )
      if expandedSections.contains("tube") {
        VStack(spacing: 4) {
          Picker("Model", selection: $state.tubeSimulatorModel) {
            Text("12AX7").tag(0)
            Text("12AU7").tag(1)
            Text("6N1P").tag(2)
          }
          .pickerStyle(.segmented)
          paramSlider(
            Text("Drive"), floatValue: $state.tubeSimulatorDrive, range: 0.0 ... 1.0,
            displayFn: { String(format: "%.0f%%", $0 * 100.0) },
            edit: .scaled(0.01, unit: "%")
          )
          paramSlider(
            Text("Mix"), floatValue: $state.tubeSimulatorMix, range: 0.0 ... 1.0,
            displayFn: { String(format: "%.0f%%", $0 * 100.0) }, edit: .scaled(0.01, unit: "%")
          )
        }
        .padding(.leading, 4)
      }
    }
  }

  private var cureSection: some View {
    VStack(spacing: 4) {
      sectionHeader(
        Text("Auditory System Protection"), icon: "cross.case.fill", id: "cure",
        isOn: $state.cureEnabled
      )
      if expandedSections.contains("cure") {
        Picker("Preset", selection: $state.cureCrossfeedStrength) {
          Text("Mild").tag(0)
          Text("Medium").tag(1)
          Text("Strong").tag(2)
        }
        .pickerStyle(.segmented)
        .padding(.leading, 4)
      }
    }
  }

  private var compressorSection: some View {
    VStack(spacing: 4) {
      sectionHeader(
        Text("FET Compressor"), icon: "arrow.down.and.line.horizontal.and.arrow.up", id: "comp",
        isOn: $state.fetCompressorEnabled
      )
      if expandedSections.contains("comp") {
        VStack(spacing: 4) {
          paramSlider(
            Text("Threshold"), floatValue: $state.fetCompressorThreshold,
            range: ViperUnits.compressorDbToRaw(-48.0) ... 0.0,
            displayFn: { String(format: "%.1f dB", ViperUnits.compressorRawToDb($0)) },
            edit: .compressorDb()
          )
          paramSlider(
            Text("Ratio"), floatValue: $state.fetCompressorRatio, range: -2.0 ... 0.0,
            displayFn: { String(format: "%.1f", ViperUnits.compressorRawToRatio($0)) },
            edit: .compressorRatio()
          )
          toggleRow(Text("Auto Knee"), isOn: $state.fetCompressorAutoKnee)
          paramSlider(
            Text("Knee"), floatValue: $state.fetCompressorKnee, range: 0.0 ... ViperUnits.compressorDbToRaw(12.0),
            displayFn: { String(format: "%.1f dB", ViperUnits.compressorRawToDb($0)) },
            edit: .compressorDb(), enabled: !state.fetCompressorAutoKnee
          )
          paramSlider(
            Text("Knee Multi"), floatValue: $state.fetCompressorKneeMulti, range: 0.0 ... 4.0,
            displayFn: { String(format: "%.1fx", $0) },
            edit: .identity(unit: "x", decimals: 1)
          )
          toggleRow(Text("Auto Gain"), isOn: $state.fetCompressorAutoGain)
          paramSlider(
            Text("Gain"), floatValue: $state.fetCompressorGain, range: 0.0 ... ViperUnits.compressorDbToRaw(24.0),
            displayFn: { String(format: "%.1f dB", ViperUnits.compressorRawToDb($0)) },
            edit: .compressorDb(), enabled: !state.fetCompressorAutoGain
          )
          toggleRow(Text("Auto Attack"), isOn: $state.fetCompressorAutoAttack)
          paramSlider(
            Text("Attack"), floatValue: $state.fetCompressorAttack, range: 0.001 ... 0.1,
            displayFn: { String(format: "%.0f ms", ViperUnits.compressorSecondsToMs($0)) },
            edit: .compressorMs(), enabled: !state.fetCompressorAutoAttack
          )
          paramSlider(
            Text("Max Attack"), floatValue: $state.fetCompressorMaxAttack, range: 0.001 ... 0.1,
            displayFn: { String(format: "%.0f ms", ViperUnits.compressorSecondsToMs($0)) },
            edit: .compressorMs()
          )
          toggleRow(Text("Auto Release"), isOn: $state.fetCompressorAutoRelease)
          paramSlider(
            Text("Release"), floatValue: $state.fetCompressorRelease, range: 0.005 ... 0.5,
            displayFn: { String(format: "%.0f ms", ViperUnits.compressorSecondsToMs($0)) },
            edit: .compressorMs(), enabled: !state.fetCompressorAutoRelease
          )
          paramSlider(
            Text("Max Release"), floatValue: $state.fetCompressorMaxRelease, range: 0.005 ... 0.5,
            displayFn: { String(format: "%.0f ms", ViperUnits.compressorSecondsToMs($0)) },
            edit: .compressorMs()
          )
          paramSlider(
            Text("Crest"), floatValue: $state.fetCompressorCrest, range: 0.005 ... 0.3,
            displayFn: { String(format: "%.0f ms", ViperUnits.compressorSecondsToMs($0)) },
            edit: .compressorMs()
          )
          paramSlider(
            Text("Adapt"), floatValue: $state.fetCompressorAdapt, range: 1.0 ... 16.0,
            displayFn: { String(format: "%.0f%%", ViperUnits.compressorSecondsToAdaptAmount($0) * 100.0) },
            edit: .compressorAdapt()
          )
          toggleRow(Text("No Clip"), isOn: $state.fetCompressorNoClip)
        }
        .padding(.leading, 4)
      }
    }
  }

  private var vheSection: some View {
    VStack(spacing: 4) {
      sectionHeader(
        Text("Headphone Surround+"), icon: "headphones", id: "headphoneSurround", isOn: $state.headphoneSurroundEnabled
      )
      if expandedSections.contains("headphoneSurround") {
        steppedSlider(Text("Quality"), value: $state.headphoneSurroundQuality, maxIndex: 4, steps: 3)
          .padding(.leading, 4)
      }
    }
  }

  private var spectrumSection: some View {
    VStack(spacing: 4) {
      sectionHeader(
        Text("Spectrum Extension"), icon: "water.waves", id: "spectrumExtension",
        isOn: $state.spectrumExtensionEnabled
      )
      if expandedSections.contains("spectrumExtension") {
        VStack(spacing: 4) {
          paramSlider(
            Text("Strength"),
            intValue: Binding(
              get: { state.spectrumExtensionStrength },
              set: { state.spectrumExtensionStrength = (($0 + 2) / 5) * 5 }
            ),
            range: 2200 ... 8200,
            displayFn: { "\($0) Hz" }, edit: .identity(unit: "Hz")
          )
          paramSlider(
            Text("Exciter"), floatValue: $state.spectrumExtensionExciter, range: 0.0 ... 6.0,
            displayFn: { String(format: "%.0f%%", $0 / 0.056) },
            edit: .scaled(0.056, unit: "%")
          )
        }
        .padding(.leading, 4)
      }
    }
  }

  private var agcSection: some View {
    VStack(spacing: 4) {
      sectionHeader(
        Text("Playback Gain Control"), icon: "chart.line.uptrend.xyaxis", id: "playbackGainControl",
        isOn: $state.playbackGainControlEnabled
      )
      if expandedSections.contains("playbackGainControl") {
        VStack(spacing: 4) {
          paramSlider(
            Text("Strength"), floatValue: $state.playbackGainControlStrength, range: 0.5 ... 3.0,
            displayFn: { String(format: "%.1fx", $0) },
            edit: .identity(unit: "x", decimals: 1)
          )
          paramSlider(
            Text("Max Gain"), floatValue: $state.playbackGainControlMaxGain, range: 1.0 ... 10.0,
            displayFn: { String(format: "%.1fx", $0) },
            edit: .identity(unit: "x", decimals: 1)
          )
          paramSlider(
            Text("Threshold"), floatValue: $state.playbackGainControlOutputThreshold, range: 0.3 ... 1.0,
            displayFn: { String(format: "%.1f dB", ViperUnits.scaleToDb($0)) },
            edit: .logGainDb()
          )
        }
        .padding(.leading, 4)
      }
    }
  }

  private var ddcSection: some View {
    VStack(spacing: 4) {
      sectionHeader(
        Text("ViPER-DDC"), icon: "waveform.path.ecg.rectangle", id: "ddc", isOn: $state.ddcEnabled
      )
      if expandedSections.contains("ddc") {
        VStack(spacing: 4) {
          HStack(spacing: 6) {
            Text("File")
              .font(.caption)
              .foregroundStyle(.secondary)
              .frame(width: 65, alignment: .leading)
            Picker(
              "",
              selection: Binding(
                get: { state.ddcFilePath },
                set: { name in
                  if name.isEmpty {
                    state.ddcFilePath = ""
                    state.bridge.loadDdcCoefficients(nil, sec48000: nil, sectionCount: 0)
                  } else {
                    state.loadDDCByName(name)
                  }
                }
              )
            ) {
              Text("None").tag("")
              ForEach(state.ddcFiles, id: \.self) { name in
                Text(name).tag(name)
              }
            }
            .labelsHidden()
            .frame(maxWidth: .infinity)
          }
          HStack(spacing: 6) {
            Spacer()
            Button("Import") {
              let panel = NSOpenPanel()
              panel.allowedContentTypes = [UTType(filenameExtension: "vdc")].compactMap { $0 }
              panel.allowsOtherFileTypes = true
              panel.allowsMultipleSelection = false
              panel.canChooseDirectories = false
              if panel.runModal() == .OK, let url = panel.url {
                state.importDDC(from: url)
              }
            }
            .controlSize(.small)
            Button("Delete") {
              guard !state.ddcFilePath.isEmpty else { return }
              state.deleteDDC(state.ddcFilePath)
            }
            .controlSize(.small)
            .disabled(state.ddcFilePath.isEmpty)
          }
        }
        .padding(.leading, 4)
      }
    }
  }

  private var convolverSection: some View {
    VStack(spacing: 4) {
      sectionHeader(
        Text("Convolver"), icon: "waveform.circle", id: "conv", isOn: $state.convolutionEnabled
      )
      if expandedSections.contains("conv") {
        VStack(spacing: 4) {
          HStack(spacing: 6) {
            Text("Kernel")
              .font(.caption)
              .foregroundStyle(.secondary)
              .frame(width: 65, alignment: .leading)
            Picker(
              "",
              selection: Binding(
                get: { state.convolutionKernelPath },
                set: { name in
                  if name.isEmpty {
                    state.convolutionKernelPath = ""
                    state.bridge.unloadConvolverKernel()
                  } else {
                    state.loadKernelByName(name)
                  }
                }
              )
            ) {
              Text("None").tag("")
              ForEach(state.kernelFiles, id: \.self) { name in
                Text(name).tag(name)
              }
            }
            .labelsHidden()
            .frame(maxWidth: .infinity)
          }
          HStack(spacing: 6) {
            Spacer()
            Button("Import") {
              let panel = NSOpenPanel()
              panel.allowedContentTypes = [UTType.wav, UTType(filenameExtension: "irs")].compactMap
                { $0 }
              panel.allowsOtherFileTypes = true
              panel.allowsMultipleSelection = false
              panel.canChooseDirectories = false
              if panel.runModal() == .OK, let url = panel.url {
                state.importKernel(from: url)
              }
            }
            .controlSize(.small)
            Button("Delete") {
              guard !state.convolutionKernelPath.isEmpty else { return }
              state.deleteKernel(state.convolutionKernelPath)
            }
            .controlSize(.small)
            .disabled(state.convolutionKernelPath.isEmpty)
          }
          paramSlider(
            Text("Cross Ch."), floatValue: $state.convolutionCrossChannel, range: 0.0 ... 1.0,
            displayFn: { String(format: "%.0f%%", $0 * 100.0) }, edit: .scaled(0.01, unit: "%")
          )
        }
        .padding(.leading, 4)
      }
    }
  }

  // MARK: - Multiband Compressor

  private static let mbcBandNames = ["Sub", "Low", "Mid", "Pres", "Air"]

  private var mbcSection: some View {
    VStack(spacing: 4) {
      sectionHeader(
        Text("Multiband Compressor"), icon: "rectangle.compress.vertical", id: "multibandCompressor",
        isOn: $state.multibandCompressorEnabled
      )
      if expandedSections.contains("multibandCompressor") {
        VStack(spacing: 4) {
          Picker("Band", selection: $state.mbcSelectedBand) {
            ForEach(0 ..< 5, id: \.self) { i in
              Text(Self.mbcBandNames[i]).tag(i)
            }
          }
          .pickerStyle(.segmented)

          let b = state.mbcSelectedBand
          let lowFreq = b == 0 ? 20 : (state.multibandCompressorCrossovers[safe: b - 1] ?? 20)
          let highFreq = b < 4 ? (state.multibandCompressorCrossovers[safe: b] ?? 20000) : 20000
          Text("\(lowFreq) - \(b < 4 ? "\(highFreq)" : "20000+") Hz")
            .font(.caption2)
            .foregroundStyle(.secondary)

          toggleRow(
            Text("Band Enable"),
            isOn: Binding(
              get: { state.multibandCompressorBandEnables[safe: b] ?? true },
              set: { state.multibandCompressorBandEnables[b] = $0; state.dispatchMbcBand(b) }
            )
          )
          paramSlider(
            Text("Threshold"),
            floatValue: Binding(
              get: { state.multibandCompressorThresholds[safe: b] ?? ViperUnits.compressorDbToRaw(-18.0) },
              set: { state.multibandCompressorThresholds[b] = $0; state.dispatchMbcBand(b) }
            ),
            range: ViperUnits.compressorDbToRaw(-48.0) ... 0.0,
            displayFn: { String(format: "%.1f dB", ViperUnits.compressorRawToDb($0)) },
            edit: .compressorDb()
          )
          paramSlider(
            Text("Ratio"),
            floatValue: Binding(
              get: { state.multibandCompressorRatios[safe: b] ?? ViperUnits.compressorRatioToRaw(0.5) },
              set: { state.multibandCompressorRatios[b] = $0; state.dispatchMbcBand(b) }
            ),
            range: -2.0 ... 0.0, displayFn: { String(format: "%.1f", ViperUnits.compressorRawToRatio($0)) },
            edit: .compressorRatio()
          )
          paramSlider(
            Text("Knee"),
            floatValue: Binding(
              get: { state.multibandCompressorKnees[safe: b] ?? 0.0 },
              set: { state.multibandCompressorKnees[b] = $0; state.dispatchMbcBand(b) }
            ),
            range: 0.0 ... ViperUnits.compressorDbToRaw(12.0),
            displayFn: { String(format: "%.1f dB", ViperUnits.compressorRawToDb($0)) },
            edit: .compressorDb()
          )
          toggleRow(
            Text("Auto Gain"),
            isOn: Binding(
              get: { state.multibandCompressorAutoGains[safe: b] ?? true },
              set: { state.multibandCompressorAutoGains[b] = $0; state.dispatchMbcBand(b) }
            )
          )
          paramSlider(
            Text("Gain"),
            floatValue: Binding(
              get: { state.multibandCompressorGains[safe: b] ?? 0.0 },
              set: { state.multibandCompressorGains[b] = $0; state.dispatchMbcBand(b) }
            ),
            range: 0.0 ... ViperUnits.compressorDbToRaw(24.0),
            displayFn: { String(format: "%.1f dB", ViperUnits.compressorRawToDb($0)) },
            edit: .compressorDb(),
            enabled: !(state.multibandCompressorAutoGains[safe: b] ?? true)
          )
          toggleRow(
            Text("Auto Attack"),
            isOn: Binding(
              get: { state.multibandCompressorAutoAttacks[safe: b] ?? true },
              set: { state.multibandCompressorAutoAttacks[b] = $0; state.dispatchMbcBand(b) }
            )
          )
          paramSlider(
            Text("Attack"),
            floatValue: Binding(
              get: { state.multibandCompressorAttacks[safe: b] ?? ViperUnits.compressorMsToSeconds(1.0) },
              set: { state.multibandCompressorAttacks[b] = $0; state.dispatchMbcBand(b) }
            ),
            range: 0.001 ... 0.1, displayFn: { String(format: "%.0f ms", ViperUnits.compressorSecondsToMs($0)) },
            edit: .compressorMs(),
            enabled: !(state.multibandCompressorAutoAttacks[safe: b] ?? true)
          )
          toggleRow(
            Text("Auto Release"),
            isOn: Binding(
              get: { state.multibandCompressorAutoReleases[safe: b] ?? true },
              set: { state.multibandCompressorAutoReleases[b] = $0; state.dispatchMbcBand(b) }
            )
          )
          paramSlider(
            Text("Release"),
            floatValue: Binding(
              get: { state.multibandCompressorReleases[safe: b] ?? ViperUnits.compressorMsToSeconds(100.0) },
              set: { state.multibandCompressorReleases[b] = $0; state.dispatchMbcBand(b) }
            ),
            range: 0.005 ... 0.5, displayFn: { String(format: "%.0f ms", ViperUnits.compressorSecondsToMs($0)) },
            edit: .compressorMs(),
            enabled: !(state.multibandCompressorAutoReleases[safe: b] ?? true)
          )
          toggleRow(
            Text("Auto Knee"),
            isOn: Binding(
              get: { state.multibandCompressorAutoKnees[safe: b] ?? true },
              set: { state.multibandCompressorAutoKnees[b] = $0; state.dispatchMbcBand(b) }
            )
          )
          paramSlider(
            Text("Knee Multi"),
            floatValue: Binding(
              get: { state.multibandCompressorKneeMultis[safe: b] ?? 0.0 },
              set: { state.multibandCompressorKneeMultis[b] = $0; state.dispatchMbcBand(b) }
            ),
            range: 0.0 ... 4.0, displayFn: { String(format: "%.1fx", $0) },
            edit: .identity(unit: "x", decimals: 1)
          )
          paramSlider(
            Text("Max Attack"),
            floatValue: Binding(
              get: { state.multibandCompressorMaxAttacks[safe: b] ?? ViperUnits.compressorMsToSeconds(44.0) },
              set: { state.multibandCompressorMaxAttacks[b] = $0; state.dispatchMbcBand(b) }
            ),
            range: 0.001 ... 0.1, displayFn: { String(format: "%.0f ms", ViperUnits.compressorSecondsToMs($0)) },
            edit: .compressorMs()
          )
          paramSlider(
            Text("Max Release"),
            floatValue: Binding(
              get: { state.multibandCompressorMaxReleases[safe: b] ?? ViperUnits.compressorMsToSeconds(200.0) },
              set: { state.multibandCompressorMaxReleases[b] = $0; state.dispatchMbcBand(b) }
            ),
            range: 0.005 ... 0.5, displayFn: { String(format: "%.0f ms", ViperUnits.compressorSecondsToMs($0)) },
            edit: .compressorMs()
          )
          paramSlider(
            Text("Crest"),
            floatValue: Binding(
              get: { state.multibandCompressorCrests[safe: b] ?? ViperUnits.compressorMsToSeconds(100.0) },
              set: { state.multibandCompressorCrests[b] = $0; state.dispatchMbcBand(b) }
            ),
            range: 0.005 ... 0.3, displayFn: { String(format: "%.0f ms", ViperUnits.compressorSecondsToMs($0)) },
            edit: .compressorMs()
          )
          paramSlider(
            Text("Adapt"),
            floatValue: Binding(
              get: { state.multibandCompressorAdapts[safe: b] ?? ViperUnits.compressorAdaptAmountToSeconds(0.5) },
              set: { state.multibandCompressorAdapts[b] = $0; state.dispatchMbcBand(b) }
            ),
            range: 1.0 ... 16.0,
            displayFn: { String(format: "%.0f%%", ViperUnits.compressorSecondsToAdaptAmount($0) * 100.0) },
            edit: .compressorAdapt()
          )
          toggleRow(
            Text("No Clip"),
            isOn: Binding(
              get: { state.multibandCompressorNoClips[safe: b] ?? true },
              set: { state.multibandCompressorNoClips[b] = $0; state.dispatchMbcBand(b) }
            )
          )

          if b < 4 {
            paramSlider(
              Text("Crossover"),
              intValue: Binding(
                get: { state.multibandCompressorCrossovers[safe: b] ?? 500 },
                set: { let v = (($0 + 2) / 5) * 5; state.multibandCompressorCrossovers[b] = v; state.dispatchMbcCrossover(b) }
              ),
              range: 20 ... 20000, displayFn: { "\($0) Hz" }, edit: .identity(unit: "Hz")
            )
          }
        }
        .padding(.leading, 4)
      }
    }
  }

  // MARK: - Dynamic EQ

  private var dynEqSection: some View {
    VStack(spacing: 4) {
      sectionHeader(
        Text("Dynamic EQ"), icon: "waveform.path.ecg", id: "dyneq",
        isOn: $state.dynamicEqEnabled
      )
      if expandedSections.contains("dyneq") {
        VStack(spacing: 4) {
          ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 0) {
              ForEach(0 ..< state.dynamicEqBandCount, id: \.self) { i in
                let freq = state.dynamicEqFreqs[safe: i] ?? 1000
                let label: String = {
                  if freq >= 1000 {
                    let k = Double(freq) / 1000.0
                    return k == k.rounded(.down) ? "\(Int(k))kHz" : String(format: "%.1fkHz", k)
                  }
                  return "\(freq)Hz"
                }()
                Button(action: { state.dynEqSelectedBand = i }) {
                  HStack(spacing: 2) {
                    Text(label)
                      .font(.caption)
                      .lineLimit(1)
                      .fixedSize()
                    if state.dynamicEqBandCount > 1 {
                      Image(systemName: "xmark")
                        .font(.system(size: 7, weight: .bold))
                        .foregroundStyle(.secondary)
                        .onTapGesture {
                          dynEqBandToDelete = i
                        }
                    }
                  }
                  .padding(.horizontal, 8)
                  .padding(.vertical, 4)
                  .background(
                    state.dynEqSelectedBand == i
                      ? Color.accentColor.opacity(0.2)
                      : Color.clear
                  )
                  .cornerRadius(4)
                }
                .buttonStyle(.plain)
              }
              if state.dynamicEqBandCount < 10,
                 (state.dynamicEqFreqs.last ?? 0) < 20000
              {
                Button(action: { state.addDynEqBand() }) {
                  Image(systemName: "plus")
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                }
                .buttonStyle(.plain)
              }
            }
          }
          .confirmationDialog(
            "Delete this band?",
            isPresented: Binding(
              get: { dynEqBandToDelete != nil },
              set: {
                if !$0 {
                  dynEqBandToDelete = nil
                }
              }
            ),
            titleVisibility: .visible
          ) {
            Button("Delete", role: .destructive) {
              if let idx = dynEqBandToDelete {
                state.removeDynEqBand(at: idx)
                dynEqBandToDelete = nil
              }
            }
            Button("Cancel", role: .cancel) {
              dynEqBandToDelete = nil
            }
          }

          let b = min(state.dynEqSelectedBand, state.dynamicEqBandCount - 1)
          let minFreq = b > 0 ? (state.dynamicEqFreqs[safe: b - 1] ?? 20) + 5 : 20
          let maxFreq = b < state.dynamicEqBandCount - 1
            ? (state.dynamicEqFreqs[safe: b + 1] ?? 20000) - 5 : 20000
          paramSlider(
            Text("Frequency"),
            intValue: Binding(
              get: { state.dynamicEqFreqs[safe: b] ?? 1000 },
              set: { let v = (($0 + 2) / 5) * 5; state.dynamicEqFreqs[b] = v; state.dispatchDynEqBand(b) }
            ),
            range: minFreq ... maxFreq, displayFn: { "\($0) Hz" }, edit: .identity(unit: "Hz")
          )
          paramSlider(
            Text("Q"),
            floatValue: Binding(
              get: { state.dynamicEqQs[safe: b] ?? 1.5 },
              set: { state.dynamicEqQs[b] = $0; state.dispatchDynEqBand(b) }
            ),
            range: 0.5 ... 8.0, displayFn: { String(format: "%.1f", $0) },
            edit: .identity(decimals: 1)
          )
          paramSlider(
            Text("Gain"),
            floatValue: Binding(
              get: { state.dynamicEqGains[safe: b] ?? 0.0 },
              set: { state.dynamicEqGains[b] = $0; state.dispatchDynEqBand(b) }
            ),
            range: -12.0 ... 12.0, displayFn: { String(format: "%.1f dB", $0) },
            edit: .identity(unit: "dB", decimals: 1)
          )
          paramSlider(
            Text("Threshold"),
            floatValue: Binding(
              get: { state.dynamicEqThresholds[safe: b] ?? -25.0 },
              set: { state.dynamicEqThresholds[b] = $0; state.dispatchDynEqBand(b) }
            ),
            range: -80.0 ... 0.0, displayFn: { String(format: "%.1f dB", $0) },
            edit: .identity(unit: "dB", decimals: 1)
          )
          paramSlider(
            Text("Attack"),
            floatValue: Binding(
              get: { state.dynamicEqAttacks[safe: b] ?? 10.0 },
              set: { state.dynamicEqAttacks[b] = $0; state.dispatchDynEqBand(b) }
            ),
            range: 1.0 ... 100.0, displayFn: { String(format: "%.0f ms", $0) }, edit: .identity(unit: "ms")
          )
          paramSlider(
            Text("Release"),
            floatValue: Binding(
              get: { state.dynamicEqReleases[safe: b] ?? 100.0 },
              set: { state.dynamicEqReleases[b] = $0; state.dispatchDynEqBand(b) }
            ),
            range: 10.0 ... 500.0, displayFn: { String(format: "%.0f ms", $0) }, edit: .identity(unit: "ms")
          )
          Picker(
            "Filter",
            selection: Binding(
              get: { state.dynamicEqFilterTypes[safe: b] ?? 0 },
              set: { state.dynamicEqFilterTypes[b] = $0; state.dispatchDynEqBand(b) }
            )
          ) {
            Text("Peak").tag(0)
            Text("Low Shelf").tag(1)
            Text("High Shelf").tag(2)
          }
          .pickerStyle(.segmented)
        }
        .padding(.leading, 4)
      }
    }
  }

  // MARK: - Stereo Imager

  private var stereoImagerSection: some View {
    VStack(spacing: 4) {
      sectionHeader(
        Text("Stereo Imager"), icon: "dot.radiowaves.left.and.right", id: "stereoimg",
        isOn: $state.stereoImagerEnabled
      )
      if expandedSections.contains("stereoimg") {
        VStack(spacing: 4) {
          paramSlider(
            Text("Low Width"), floatValue: $state.stereoImagerLowWidth, range: 0.0 ... 2.0,
            displayFn: { String(format: "%.0f%%", $0 * 100.0) }, edit: .scaled(0.01, unit: "%")
          )
          paramSlider(
            Text("Mid Width"), floatValue: $state.stereoImagerMidWidth, range: 0.0 ... 2.0,
            displayFn: { String(format: "%.0f%%", $0 * 100.0) }, edit: .scaled(0.01, unit: "%")
          )
          paramSlider(
            Text("High Width"), floatValue: $state.stereoImagerHighWidth, range: 0.0 ... 2.0,
            displayFn: { String(format: "%.0f%%", $0 * 100.0) }, edit: .scaled(0.01, unit: "%")
          )
          paramSlider(
            Text("Low X-over"),
            intValue: Binding(get: { state.stereoImagerLowCrossover }, set: { state.stereoImagerLowCrossover = (($0 + 2) / 5) * 5 }),
            range: 80 ... 400,
            displayFn: { "\($0) Hz" }, edit: .identity(unit: "Hz")
          )
          paramSlider(
            Text("High X-over"),
            intValue: Binding(get: { state.stereoImagerHighCrossover }, set: { state.stereoImagerHighCrossover = (($0 + 2) / 5) * 5 }),
            range: 2000 ... 8000,
            displayFn: { "\($0) Hz" }, edit: .identity(unit: "Hz")
          )
        }
        .padding(.leading, 4)
      }
    }
  }

  // MARK: - LUFS Targeting

  private var lufsTargetingSection: some View {
    VStack(spacing: 4) {
      sectionHeader(
        Text("LUFS Targeting"), icon: "target", id: "lufs",
        isOn: $state.lufsEnabled
      )
      if expandedSections.contains("lufs") {
        VStack(spacing: 4) {
          paramSlider(
            Text("Target"), floatValue: $state.lufsTarget, range: -24.0 ... -8.0,
            displayFn: { String(format: "%.1f LUFS", $0) },
            edit: .identity(unit: "LUFS", decimals: 1)
          )
          paramSlider(
            Text("Max Gain"), floatValue: $state.lufsMaxGain, range: 0.0 ... 12.0,
            displayFn: { String(format: "%.1f dB", $0) },
            edit: .identity(unit: "dB", decimals: 1)
          )
          Picker("Speed", selection: $state.lufsSpeed) {
            Text("Slow").tag(0)
            Text("Medium").tag(1)
            Text("Fast").tag(2)
          }
          .pickerStyle(.segmented)
        }
        .padding(.leading, 4)
      }
    }
  }

  // MARK: - Psychoacoustic Bass

  private var psychoacousticBassSection: some View {
    VStack(spacing: 4) {
      sectionHeader(
        Text("Psychoacoustic Bass"), icon: "brain.head.profile", id: "psychobass",
        isOn: $state.psychoacousticBassEnabled
      )
      if expandedSections.contains("psychobass") {
        VStack(spacing: 4) {
          paramSlider(
            Text("Cutoff"), intValue: $state.psychoacousticBassCutoff, range: 60 ... 150,
            displayFn: { "\($0) Hz" }, edit: .identity(unit: "Hz")
          )
          paramSlider(
            Text("Intensity"), floatValue: $state.psychoacousticBassIntensity, range: 0.0 ... 1.0,
            displayFn: { String(format: "%.0f%%", $0 * 100.0) }, edit: .scaled(0.01, unit: "%")
          )
          Picker("Harmonic", selection: $state.psychoacousticBassHarmonicOrder) {
            Text("2nd").tag(2)
            Text("3rd").tag(3)
            Text("4th").tag(4)
            Text("5th").tag(5)
          }
          .pickerStyle(.segmented)
          paramSlider(
            Text("Orig. Level"), floatValue: $state.psychoacousticBassOriginalLevel, range: 0.0 ... 1.0,
            displayFn: { String(format: "%.0f%%", $0 * 100.0) }, edit: .scaled(0.01, unit: "%")
          )
        }
        .padding(.leading, 4)
      }
    }
  }

  // MARK: - Footer

  private var footerSection: some View {
    HStack {
      Toggle("Launch at Login", isOn: $state.launchAtLogin)
        .toggleStyle(.switch)
        .controlSize(.mini)
        .font(.caption)
        .foregroundStyle(.secondary)
        .tint(.viperPurple)
      Spacer()
      Button("Quit") {
        AudioEngine.shared.stop()
        NSApplication.shared.terminate(nil)
      }
      .buttonStyle(.plain)
      .foregroundStyle(.secondary)
      .font(.caption)
    }
    .padding(.top, 4)
  }

  // MARK: - Engine Status

  private var engineStatusPopover: some View {
    VStack(alignment: .leading, spacing: 8) {
      Text("ViPER4Mac")
        .font(.subheadline)
        .fontWeight(.semibold)
        .foregroundStyle(Color.viperAccent)

      statusRow(
        Text("App Version"),
        value: Text(
          Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
            ?? "?"
        )
      )
      statusRow(
        Text("DSP Version"),
        value: Text(state.dspVersion)
      )
      statusRow(
        Text("Streaming"),
        value: Text(state.isProcessing ? "Active" : "Inactive"),
        color: state.isProcessing ? .green : .orange
      )

      Divider()

      statusRow(
        Text("Output Class"),
        value: Text(state.isCurrentDeviceHeadphone ? "Headphone" : "Speaker")
      )
      statusRow(
        Text("Sample Rate"),
        value: Text(
          state.currentSampleRate > 0
            ? "\(state.currentSampleRate) Hz" : "N/A"
        )
      )
      statusRow(
        Text("Output Device"),
        value: Text(state.outputDeviceName)
      )
    }
    .padding(12)
    .frame(width: 220)
  }

  private func statusRow(_ label: Text, value: Text, color: Color? = nil) -> some View {
    HStack {
      label
        .font(.caption)
        .foregroundStyle(.secondary)
      Spacer()
      HStack(spacing: 4) {
        if let color {
          Circle()
            .fill(color)
            .frame(width: 6, height: 6)
        }
        value
          .font(.caption)
          .fontWeight(.medium)
          .foregroundStyle(.primary)
      }
    }
  }

  // MARK: - Helpers

  private func ratioStepBinding(_ value: Binding<Float>) -> Binding<Int> {
    Binding<Int>(
      get: { Int((value.wrappedValue * 10.0).rounded()) },
      set: { value.wrappedValue = Float($0) / 10.0 }
    )
  }

  private func toggleRow(_ label: Text, isOn: Binding<Bool>) -> some View {
    HStack {
      label
        .font(.caption)
        .foregroundStyle(.secondary)
      Spacer()
      Toggle("", isOn: isOn)
        .toggleStyle(.switch)
        .labelsHidden()
        .controlSize(.mini)
        .tint(.viperPurple)
    }
  }

  private func steppedSlider(
    _ label: Text, value: Binding<Int>, maxIndex: Int,
    steps _: Int, label displayLabel: String? = nil
  ) -> some View {
    let floatBinding = Binding<Float>(
      get: { Float(value.wrappedValue) },
      set: { value.wrappedValue = Int($0.rounded()) }
    )
    return HStack(spacing: 6) {
      label
        .font(.caption)
        .foregroundStyle(.secondary)
        .frame(width: 65, alignment: .leading)
      Slider(value: floatBinding, in: 0 ... Float(maxIndex), step: 1)
        .tint(.viperPurple)
      Text(displayLabel ?? "\(value.wrappedValue)")
        .font(.caption)
        .monospacedDigit()
        .lineLimit(1)
        .fixedSize()
        .frame(minWidth: 48, alignment: .trailing)
    }
  }

  private func paramSlider(
    _ label: Text, intValue: Binding<Int>, range: ClosedRange<Int>,
    displayFn: ((Int) -> String)? = nil, edit: DisplayMap? = nil,
    enabled: Bool = true
  ) -> some View {
    let floatBinding = Binding<Float>(
      get: { Float(intValue.wrappedValue) },
      set: { intValue.wrappedValue = Int($0) }
    )
    let display = displayFn?(intValue.wrappedValue) ?? "\(intValue.wrappedValue)"
    return HStack(spacing: 6) {
      label
        .font(.caption)
        .foregroundStyle(.secondary)
        .frame(width: 65, alignment: .leading)
      Slider(value: floatBinding, in: Float(range.lowerBound) ... Float(range.upperBound))
        .tint(.viperPurple)
        .disabled(!enabled)
      paramValueLabel(display, editable: enabled && edit != nil, intValue: intValue, range: range, edit: edit)
    }
    .opacity(enabled ? 1.0 : 0.5)
  }

  private func paramSlider(
    _ label: Text, floatValue: Binding<Float>, range: ClosedRange<Float>,
    displayFn: ((Float) -> String)? = nil, edit: DisplayMap? = nil,
    enabled: Bool = true
  ) -> some View {
    let display = displayFn?(floatValue.wrappedValue) ?? String(format: "%.2f", floatValue.wrappedValue)
    return HStack(spacing: 6) {
      label
        .font(.caption)
        .foregroundStyle(.secondary)
        .frame(width: 65, alignment: .leading)
      Slider(value: floatValue, in: range)
        .tint(.viperPurple)
        .disabled(!enabled)
      paramValueLabel(display, editable: enabled && edit != nil, floatValue: floatValue, range: range, edit: edit)
    }
    .opacity(enabled ? 1.0 : 0.5)
  }

  @ViewBuilder
  private func paramValueLabel(
    _ display: String, editable: Bool, intValue: Binding<Int>,
    range: ClosedRange<Int>, edit: DisplayMap?
  ) -> some View {
    let label = Text(display)
      .font(.caption)
      .monospacedDigit()
      .lineLimit(1)
      .fixedSize()
      .frame(minWidth: 48, alignment: .trailing)
      .foregroundStyle(editable ? Color.viperPurple : Color.secondary)
    if editable, let edit {
      let lo = edit.toDisplay(Double(range.lowerBound))
      let hi = edit.toDisplay(Double(range.upperBound))
      EditableValue(
        editLabel: "Value",
        value: edit.toDisplay(Double(intValue.wrappedValue)),
        range: min(lo, hi) ... max(lo, hi),
        decimals: edit.decimals,
        unit: edit.unit,
        onCommit: { entered in
          let raw = Int(edit.fromDisplay(entered).rounded())
          intValue.wrappedValue = min(range.upperBound, max(range.lowerBound, raw))
        }
      ) { label }
    } else {
      label
    }
  }

  @ViewBuilder
  private func paramValueLabel(
    _ display: String, editable: Bool, floatValue: Binding<Float>,
    range: ClosedRange<Float>, edit: DisplayMap?
  ) -> some View {
    let label = Text(display)
      .font(.caption)
      .monospacedDigit()
      .lineLimit(1)
      .fixedSize()
      .frame(minWidth: 48, alignment: .trailing)
      .foregroundStyle(editable ? Color.viperPurple : Color.secondary)
    if editable, let edit {
      let lo = edit.toDisplay(Double(range.lowerBound))
      let hi = edit.toDisplay(Double(range.upperBound))
      EditableValue(
        editLabel: "Value",
        value: edit.toDisplay(Double(floatValue.wrappedValue)),
        range: min(lo, hi) ... max(lo, hi),
        decimals: edit.decimals,
        unit: edit.unit,
        onCommit: { entered in
          let raw = Float(edit.fromDisplay(entered))
          floatValue.wrappedValue = min(range.upperBound, max(range.lowerBound, raw))
        }
      ) { label }
    } else {
      label
    }
  }
}
