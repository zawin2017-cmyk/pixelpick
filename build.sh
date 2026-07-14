#!/bin/zsh
# Builds PixelPick and (re)installs the launch agent so it is always running.
# Requires Xcode Command Line Tools (xcode-select --install).
set -euo pipefail

SRC="$(cd "$(dirname "$0")" && pwd)"
APP="$HOME/Applications/PixelPick.app"
LABEL="nl.dockwize.pixelpick"
AGENT="$HOME/Library/LaunchAgents/$LABEL.plist"
GUI="gui/$(id -u)"

# Stop the running instance first (no-op on first install).
launchctl bootout "$GUI/$LABEL" 2>/dev/null || true

mkdir -p "$APP/Contents/MacOS" "$HOME/Library/LaunchAgents" "$HOME/Library/Logs"

swiftc -O -swift-version 5 "$SRC/main.swift" -o "$APP/Contents/MacOS/PixelPick"
cp "$SRC/Info.plist" "$APP/Contents/Info.plist"
codesign --force --sign - "$APP"

cat > "$AGENT" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>Label</key>
	<string>$LABEL</string>
	<key>ProgramArguments</key>
	<array>
		<string>$APP/Contents/MacOS/PixelPick</string>
	</array>
	<key>RunAtLoad</key>
	<true/>
	<key>KeepAlive</key>
	<true/>
	<key>ProcessType</key>
	<string>Interactive</string>
	<key>StandardErrorPath</key>
	<string>$HOME/Library/Logs/PixelPick.log</string>
</dict>
</plist>
EOF

launchctl enable "$GUI/$LABEL" 2>/dev/null || true
launchctl bootstrap "$GUI" "$AGENT" || launchctl load -w "$AGENT"

echo "Done: PixelPick is running. Press Cmd+Shift+C to pick a color."
