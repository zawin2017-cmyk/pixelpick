// PixelPick: a minimal color picker for macOS.
// Cmd+Shift+C -> the system eyedropper (magnifier loupe) appears
// click       -> the hex code of the clicked color is copied to the clipboard
// Esc         -> the eyedropper disappears, nothing happens
//
// To change the shortcut: edit KEY_CODE and/or MODIFIERS below,
// then run: zsh build.sh

import AppKit
import Carbon.HIToolbox

// Cmd+Shift+C. Some alternatives:
//   Cmd+P      : KEY_CODE = UInt32(kVK_ANSI_P), MODIFIERS = UInt32(cmdKey)
//   Ctrl+Alt+C : MODIFIERS = UInt32(controlKey | optionKey)
let KEY_CODE = UInt32(kVK_ANSI_C)
let MODIFIERS = UInt32(cmdKey | shiftKey)

final class AppDelegate: NSObject, NSApplicationDelegate {
    static var shared: AppDelegate!

    private var hotKeyRef: EventHotKeyRef?
    private var sampler: NSColorSampler?
    private var isSampling = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        registerHotKey()
    }

    private func registerHotKey() {
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        InstallEventHandler(GetApplicationEventTarget(), { _, _, _ -> OSStatus in
            DispatchQueue.main.async { AppDelegate.shared.startPicking() }
            return noErr
        }, 1, &eventType, nil, nil)

        let hotKeyID = EventHotKeyID(signature: OSType(0x5058_4B31), id: 1) // "PXK1"
        let status = RegisterEventHotKey(KEY_CODE, MODIFIERS, hotKeyID,
                                         GetApplicationEventTarget(), 0, &hotKeyRef)
        if status != noErr {
            FileHandle.standardError.write(Data("PixelPick: hotkey registration failed (status \(status))\n".utf8))
        }
    }

    fileprivate func startPicking() {
        guard !isSampling else { return }
        isSampling = true
        let sampler = NSColorSampler()
        self.sampler = sampler
        sampler.show { [weak self] picked in
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.isSampling = false
                self.sampler = nil
                // On Esc/cancel, picked is nil; the eyedropper closes by itself.
                guard let srgb = picked?.usingColorSpace(.sRGB) else { return }

                func channel(_ value: CGFloat) -> Int {
                    Int((min(max(value, 0), 1) * 255).rounded())
                }
                let hex = String(format: "#%02X%02X%02X",
                                 channel(srgb.redComponent),
                                 channel(srgb.greenComponent),
                                 channel(srgb.blueComponent))

                let pasteboard = NSPasteboard.general
                pasteboard.clearContents()
                pasteboard.setString(hex, forType: .string)

                self.showConfirmation(hex: hex, color: srgb)
            }
        }
    }

    // Small label near the cursor briefly confirming which hex was copied.
    private func showConfirmation(hex: String, color: NSColor) {
        let label = NSTextField(labelWithString: hex)
        label.font = .monospacedSystemFont(ofSize: 13, weight: .semibold)
        label.textColor = .white
        label.sizeToFit()

        let height: CGFloat = 36
        let swatchSize: CGFloat = 20
        let width = 8 + swatchSize + 8 + label.frame.width + 12

        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main
        var origin = NSPoint(x: mouse.x + 16, y: mouse.y + 16)
        if let visible = screen?.visibleFrame {
            if origin.x + width > visible.maxX { origin.x = mouse.x - width - 16 }
            if origin.y + height > visible.maxY { origin.y = mouse.y - height - 16 }
        }

        let panel = NSPanel(
            contentRect: NSRect(x: origin.x, y: origin.y, width: width, height: height),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isReleasedWhenClosed = false
        panel.level = .statusBar
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.ignoresMouseEvents = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

        let root = NSView(frame: NSRect(x: 0, y: 0, width: width, height: height))
        root.wantsLayer = true
        root.layer?.backgroundColor = NSColor(calibratedWhite: 0.08, alpha: 0.92).cgColor
        root.layer?.cornerRadius = 9

        let swatch = NSView(frame: NSRect(x: 8, y: (height - swatchSize) / 2,
                                          width: swatchSize, height: swatchSize))
        swatch.wantsLayer = true
        swatch.layer?.backgroundColor = color.cgColor
        swatch.layer?.cornerRadius = 5
        swatch.layer?.borderColor = NSColor(calibratedWhite: 1, alpha: 0.3).cgColor
        swatch.layer?.borderWidth = 1
        root.addSubview(swatch)

        label.frame.origin = NSPoint(x: 8 + swatchSize + 8, y: (height - label.frame.height) / 2)
        root.addSubview(label)

        panel.contentView = root
        panel.alphaValue = 0
        panel.orderFrontRegardless()

        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.12
            panel.animator().alphaValue = 1
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) {
            NSAnimationContext.runAnimationGroup({ context in
                context.duration = 0.3
                panel.animator().alphaValue = 0
            }, completionHandler: {
                panel.close()
            })
        }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
AppDelegate.shared = delegate
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
