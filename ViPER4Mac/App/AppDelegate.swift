import AppKit
import SwiftUI

private let logger = AppLogger(category: "AppDelegate")

final class AppDelegate: NSObject, NSApplicationDelegate {
  static var shared: AppDelegate?
  private var statusItem: NSStatusItem?
  private(set) var popover: NSPopover?

  func applicationDidFinishLaunching(_: Notification) {
    let runningApps = NSRunningApplication.runningApplications(
      withBundleIdentifier: Bundle.main.bundleIdentifier ?? ""
    )
    if runningApps.count > 1 {
      logger.warning("Another instance is already running, terminating.")
      NSApp.terminate(nil)
      return
    }

    AppDelegate.shared = self
    logger.info("applicationDidFinishLaunching")
    AudioEngine.shared.start()
    setupEngineDeviceCallback()
    setupStatusItem()
    setupOutputDetector()
  }

  func applicationDidResignActive(_: Notification) {
    ViPERState.shared.saveIfDirty()
  }

  func applicationWillTerminate(_: Notification) {
    ViPERState.shared.saveIfDirty()
    AudioOutputDetector.shared.stop()
    AudioEngine.shared.stop()
  }

  private func setupStatusItem() {
    statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

    if let button = statusItem?.button {
      button.image = makeViperIcon()
      button.action = #selector(togglePopover)
      button.target = self
    }

    let pop = NSPopover()
    pop.contentSize = NSSize(width: 340, height: 560)
    pop.behavior = .transient
    pop.contentViewController = NSHostingController(rootView: PopoverContentView())
    popover = pop
  }

  private func setupOutputDetector() {
    let detector = AudioOutputDetector.shared
    detector.onDeviceChanged = { deviceInfo in
      ViPERState.shared.handleDeviceChanged(deviceInfo)
    }
    let initial = detector.activeDevice
    if !initial.uid.isEmpty {
      ViPERState.shared.currentDeviceUID = initial.uid
      ViPERState.shared.currentDeviceName = initial.name
      ViPERState.shared.ensureDeviceEntry(initial.uid, isHeadphone: initial.type == .headphone)
    }
    detector.start()
  }

  private func setupEngineDeviceCallback() {
    AudioEngine.shared.onOutputDeviceChanged = {
      AudioOutputDetector.shared.checkAndNotify()
      ViPERState.shared.refreshEngineStatus()
    }
  }

  @objc private func togglePopover() {
    guard let popover, let button = statusItem?.button else { return }
    if popover.isShown {
      popover.performClose(nil)
    } else {
      popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
      popover.contentViewController?.view.window?.makeKey()
    }
  }

  private func makeViperIcon() -> NSImage {
    let size = NSSize(width: 18, height: 18)
    let image = NSImage(size: size, flipped: false) { rect in
      var flip = CGAffineTransform(scaleX: 1, y: -1)
      flip = flip.translatedBy(x: 0, y: -rect.height)
      let cgPath = ViperVShape().path(in: rect).cgPath.copy(using: &flip)!
      let path = NSBezierPath(cgPath: cgPath)
      NSColor.black.setFill()
      path.fill()
      return true
    }
    image.isTemplate = true
    return image
  }
}
