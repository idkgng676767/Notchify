import AppKit
import SwiftTerm

/// A login shell running in a SwiftTerm view. Hiding the dropdown does not stop it.
@MainActor
final class ShellSession: NSObject, LocalProcessTerminalViewDelegate {
    let terminal: LocalProcessTerminalView
    private(set) var hasExited = false

    override init() {
        terminal = LocalProcessTerminalView(frame: .zero)
        super.init()
        terminal.processDelegate = self
        terminal.font = NSFont.monospacedSystemFont(ofSize: 13, weight: .regular)
        terminal.nativeBackgroundColor = .black
        terminal.nativeForegroundColor = NSColor(white: 0.92, alpha: 1)
    }

    /// Starts a login interactive shell, so PATH and the shell's rc files load
    /// and commands such as `claude` are found.
    func start() {
        var env = ProcessInfo.processInfo.environment
        let shell = env["SHELL"] ?? "/bin/zsh"
        // startProcess replaces the whole environment, so keep the app's own
        // variables and set only what a terminal needs.
        env["TERM"] = "xterm-256color"
        env["COLORTERM"] = "truecolor"
        env["LANG"] = "en_US.UTF-8"
        let variables = env.map { "\($0.key)=\($0.value)" }
        terminal.startProcess(
            executable: shell,
            args: ["-l", "-i"],
            environment: variables,
            currentDirectory: NSHomeDirectory()
        )
    }

    func sizeChanged(source: LocalProcessTerminalView, newCols: Int, newRows: Int) {}

    func setTerminalTitle(source: LocalProcessTerminalView, title: String) {}

    func hostCurrentDirectoryUpdate(source: TerminalView, directory: String?) {}

    func processTerminated(source: TerminalView, exitCode: Int32?) {
        hasExited = true
        terminal.feed(text: "\r\n[shell exited, close and reopen the notch to start a new one]\r\n")
    }
}
