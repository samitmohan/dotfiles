// themekey: Cmd+Shift+K runs theme-toggle while cmux is the frontmost app.
// A Carbon hotkey gets the key before any pane does (Claude Code, ipython, nvim)
// and needs no Accessibility permission. It is registered only while cmux is in
// front, so other apps keep their own Cmd+Shift+K.
// ~/.zshrc starts it from a cmux shell: cmux refuses socket clients it did not
// start, so a launchd agent could not run `cmux themes set`.
// Build: swiftc -O themekey.swift -o ~/.local/bin/themekey
import AppKit
import Carbon.HIToolbox

let cmux = "com.cmuxterm.app"
let toggle = NSString(string: "~/.local/bin/theme-toggle").expandingTildeInPath
var hotKey: EventHotKeyRef?

// one copy only: two would each run theme-toggle and cancel out
let lock = open(NSString(string: "~/.local/state/themekey.lock").expandingTildeInPath, O_CREAT | O_RDWR, 0o644)
if lock < 0 || flock(lock, LOCK_EX | LOCK_NB) != 0 { exit(0) }

var pressed = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in
    let p = Process()
    p.executableURL = URL(fileURLWithPath: toggle)
    try? p.run()
    return noErr
}, 1, &pressed, nil, nil)

func follow(_ app: NSRunningApplication?) {
    let front = app?.bundleIdentifier == cmux
    if front, hotKey == nil {
        let status = RegisterEventHotKey(UInt32(kVK_ANSI_K), UInt32(cmdKey | shiftKey),
                                         EventHotKeyID(signature: 0x74686b79, id: 1), GetApplicationEventTarget(), 0, &hotKey)
        print("cmux in front, hotkey on, status \(status)")
    } else if !front, let key = hotKey {
        UnregisterEventHotKey(key)
        hotKey = nil
        print("cmux in back, hotkey off")
    }
}

let center = NSWorkspace.shared.notificationCenter
center.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { note in
    follow(note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)
}
// quit with cmux; the next cmux shell starts a fresh copy
center.addObserver(forName: NSWorkspace.didTerminateApplicationNotification, object: nil, queue: .main) { note in
    if (note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?.bundleIdentifier == cmux { exit(0) }
}
setvbuf(stdout, nil, _IOLBF, 0)
follow(NSWorkspace.shared.frontmostApplication)
NSApplication.shared.setActivationPolicy(.prohibited)
NSApplication.shared.run()
