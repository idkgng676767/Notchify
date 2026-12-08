import AppKit

/// The dropdown that holds the terminal. It must become key so the terminal gets typing.
final class DropdownPanel: NSPanel {
    override var canBecomeKey: Bool { true }

    init() {
        super.init(contentRect: .zero, styleMask: [.borderless], backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        level = .statusBar
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
    }
}

/// Black background that continues the notch downwards. Its top strip over the
/// notch closes the dropdown when clicked. The terminal fills the rest.
final class DropdownContentView: NSView {
    var notchSize = NSSize.zero {
        didSet { needsLayout = true }
    }
    var onNotchClick: (() -> Void)?
    private var terminal: NSView?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.backgroundColor = NSColor.black.cgColor
        layer?.cornerRadius = 14
        layer?.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        layer?.masksToBounds = true
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    func setTerminal(_ view: NSView) {
        terminal?.removeFromSuperview()
        terminal = view
        addSubview(view)
        needsLayout = true
    }

    override func layout() {
        super.layout()
        terminal?.frame = NSRect(
            x: 14,
            y: 12,
            width: bounds.width - 28,
            height: bounds.height - notchSize.height - 12
        )
    }

    override func mouseDown(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        let notchX = (bounds.width - notchSize.width) / 2
        let inNotch = point.x >= notchX
            && point.x <= notchX + notchSize.width
            && point.y >= bounds.height - notchSize.height
        if inNotch {
            onNotchClick?()
        } else {
            super.mouseDown(with: event)
        }
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        true
    }
}
