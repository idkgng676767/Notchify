import AppKit

/// Where the notch is, in screen coordinates. A screen without a notch gets a
/// pill in the middle of the menu bar, so the app still works there.
struct NotchGeometry {
    let screenFrame: NSRect
    let notch: NSRect

    static func current() -> NotchGeometry? {
        let screens = NSScreen.screens
        guard let screen = screens.first(where: { $0.safeAreaInsets.top > 0 }) ?? NSScreen.main ?? screens.first else {
            return nil
        }

        let inset = screen.safeAreaInsets.top
        if inset > 0, let left = screen.auxiliaryTopLeftArea, let right = screen.auxiliaryTopRightArea {
            let notch = NSRect(x: left.maxX, y: screen.frame.maxY - inset, width: right.minX - left.maxX, height: inset)
            return NotchGeometry(screenFrame: screen.frame, notch: notch)
        }

        let bar = NSStatusBar.system.thickness
        let width: CGFloat = 200
        let notch = NSRect(x: screen.frame.midX - width / 2, y: screen.frame.maxY - bar, width: width, height: bar)
        return NotchGeometry(screenFrame: screen.frame, notch: notch)
    }
}

/// Opens and closes the terminal dropdown from the notch.
@MainActor
final class NotchController {
    private static let dropdownSize = NSSize(width: 720, height: 340)

    private let dropdownPanel = DropdownPanel()
    private let dropdownView = DropdownContentView()
    private var session: ShellSession?
    private var notchRect = NSRect.zero
    private var clickMonitor: Any?
    private var screenObserver: NSObjectProtocol?
    private var activationObserver: NSObjectProtocol?

    func start() {
        dropdownView.onNotchClick = { [weak self] in self?.toggle() }
        dropdownPanel.contentView = dropdownView
        position()

        // The notch sits in the menu bar, which takes clicks before any window
        // of ours can. A global monitor sees clicks in other apps and the menu
        // bar, so the notch is detected from the click position instead.
        clickMonitor = NSEvent.addGlobalMonitorForEvents(matching: .leftMouseDown) { [weak self] _ in
            let point = NSEvent.mouseLocation
            Task { @MainActor in self?.handleClickOutside(at: point) }
        }

        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.screensChanged() }
        }

        // While the dropdown is open, another app that activates itself would take
        // the keyboard. Take it back, so typing always goes to the terminal.
        activationObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.reclaimFocusIfNeeded() }
        }
    }

    private func reclaimFocusIfNeeded() {
        guard dropdownPanel.isVisible,
              NSWorkspace.shared.frontmostApplication != NSRunningApplication.current else { return }
        NSApp.activate(ignoringOtherApps: true)
        dropdownPanel.makeKeyAndOrderFront(nil)
        _ = dropdownPanel.makeFirstResponder(session?.terminal)
    }

    private func position() {
        guard let geometry = NotchGeometry.current() else { return }
        notchRect = geometry.notch
        dropdownView.notchSize = geometry.notch.size

        let size = Self.dropdownSize
        let frame = NSRect(
            x: geometry.notch.midX - size.width / 2,
            y: geometry.screenFrame.maxY - size.height,
            width: size.width,
            height: size.height
        )
        dropdownPanel.setFrame(frame, display: true)
    }

    private func screensChanged() {
        close()
        position()
    }

    /// A click in another app or the menu bar. While the dropdown is open any
    /// such click closes it; while it is closed, a click on the notch opens it.
    private func handleClickOutside(at point: NSPoint) {
        if dropdownPanel.isVisible {
            close()
        } else if notchRect.contains(point) {
            open()
        }
    }

    private func toggle() {
        if dropdownPanel.isVisible {
            close()
        } else {
            open()
        }
    }

    private func open() {
        position()
        if session == nil || session?.hasExited == true {
            startSession()
        }

        dropdownPanel.alphaValue = 0
        NSApp.activate(ignoringOtherApps: true)
        dropdownPanel.makeKeyAndOrderFront(nil)
        _ = dropdownPanel.makeFirstResponder(session?.terminal)
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.12
            dropdownPanel.animator().alphaValue = 1
        }
    }

    private func close() {
        guard dropdownPanel.isVisible else { return }
        dropdownPanel.orderOut(nil)
    }

    private func startSession() {
        let newSession = ShellSession()
        session = newSession
        dropdownView.setTerminal(newSession.terminal)
        // Lay out first so the shell starts with the terminal's real size.
        dropdownView.layoutSubtreeIfNeeded()
        newSession.start()
    }
}
