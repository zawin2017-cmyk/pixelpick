# PixelPick

A tiny, invisible color picker for macOS. Press **Cmd+Shift+C** anywhere, click a pixel, and its hex code (e.g. `#3A7BD5`) is on your clipboard. Press **Esc** to cancel.

- No dock icon, no menu bar icon, no window. It just sits in the background waiting for the hotkey.
- Uses the native macOS eyedropper (`NSColorSampler`), so it needs **no permissions** at all: no screen recording, no accessibility.
- Works on every display and over fullscreen apps.
- A small label near your cursor briefly confirms the copied color.
- Around 10 MB of memory, zero CPU while idle.
- Starts automatically at login and restarts itself if it ever crashes (launchd `KeepAlive`).

## Install

Requires macOS 11+ and the Xcode Command Line Tools (`xcode-select --install`).

```sh
git clone https://github.com/zawin2017-cmyk/pixelpick.git
cd pixelpick
zsh build.sh
```

That compiles the app to `~/Applications/PixelPick.app`, installs a launch agent at `~/Library/LaunchAgents/nl.dockwize.pixelpick.plist`, and starts it immediately. macOS may show a one-time notification that a background item was added; that is the launch agent.

## Changing the hotkey

The chosen combination is claimed system-wide, so it stops doing whatever it did in other apps. Cmd+Shift+C, for example, normally means "copy style" in Pages/Word and toggles the element inspector in Chrome DevTools. Pick something you never use, edit `KEY_CODE` and `MODIFIERS` at the top of [main.swift](main.swift), and run `zsh build.sh` again.

## Pause / resume

```sh
launchctl bootout gui/$(id -u)/nl.dockwize.pixelpick     # stop
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/nl.dockwize.pixelpick.plist   # start again
```

## Uninstall

```sh
launchctl bootout gui/$(id -u)/nl.dockwize.pixelpick
rm -rf ~/Applications/PixelPick.app ~/Library/LaunchAgents/nl.dockwize.pixelpick.plist
```

## How it works

One Swift file. A Carbon `RegisterEventHotKey` global hotkey (no accessibility permission needed, and it swallows the keystroke so the frontmost app never sees it) triggers `NSColorSampler`, Apple's own eyedropper. The picked color is converted to sRGB and copied as an uppercase hex string. Errors, if any, land in `~/Library/Logs/PixelPick.log`.

## License

MIT, see [LICENSE](LICENSE).
