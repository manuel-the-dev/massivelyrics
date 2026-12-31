#!/bin/bash
# Baut dist/MassiveLyrics.app. Feste Signatur, damit macOS die Erlaubnis nach einem Neubau behält.
set -euo pipefail
cd "$(dirname "$0")/.."
swift build -c release --product MassiveLyrics
APP=dist/MassiveLyrics.app
rm -rf "$APP"; mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$(swift build -c release --show-bin-path)/MassiveLyrics" "$APP/Contents/MacOS/"
cp Resources/*.png "$APP/Contents/Resources/"
cat > "$APP/Contents/Info.plist" <<'P'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleDevelopmentRegion</key><string>de</string>
<key>CFBundleName</key><string>MassiveLyrics</string>
<key>CFBundleDisplayName</key><string>MassiveLyrics</string>
<key>CFBundleExecutable</key><string>MassiveLyrics</string>
<key>CFBundleIdentifier</key><string>io.github.manuel-the-dev.massivelyrics</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>CFBundleVersion</key><string>2</string>
<key>LSMinimumSystemVersion</key><string>26.0</string>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
<key>NSAudioCaptureUsageDescription</key><string>MassiveLyrics hört die Musik des Macs mit, damit Szenen auf den Takt reagieren und jedes Wort im richtigen Moment erscheint. Der Ton wird nicht gespeichert.</string>
<key>NSAppleEventsUsageDescription</key><string>MassiveLyrics liest Titel und Songposition, damit der Songtext im richtigen Moment erscheint.</string>
</dict></plist>
P
codesign --force --sign - "$APP"
echo "Fertig: $APP"
