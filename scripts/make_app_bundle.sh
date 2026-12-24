#!/bin/sh
set -eu

APP_NAME="Audio Tagger"
BUNDLE_ID="com.audiotagger.app"
VERSION="${VERSION:-1.0.0}"
BIN="${1:-./tagger}"
OUT_APP="${2:-./Audio Tagger.app}"

if [ ! -x "$BIN" ]; then
    echo "error: binary '$BIN' not found or not executable; run 'make build' first" >&2
    exit 1
fi

rm -rf "$OUT_APP"
mkdir -p "$OUT_APP/Contents/MacOS" "$OUT_APP/Contents/Resources"

cp "$BIN" "$OUT_APP/Contents/MacOS/tagger"
chmod +x "$OUT_APP/Contents/MacOS/tagger"

# Generate crisp native macOS squircle AppIcon.icns using Swift/CoreGraphics + iconutil
TMP_ICON_DIR=$(mktemp -d)
trap 'rm -rf "$TMP_ICON_DIR"' EXIT

ICONSET="$TMP_ICON_DIR/AppIcon.iconset"
mkdir -p "$ICONSET"

if command -v swift >/dev/null 2>&1 && command -v iconutil >/dev/null 2>&1; then
    swift - "$ICONSET" <<'SWIFT'
import AppKit
import CoreGraphics

let outDir = CommandLine.arguments[1]
let sizes: [(Int, String)] = [
    (16, "icon_16x16.png"), (32, "icon_16x16@2x.png"),
    (32, "icon_32x32.png"), (64, "icon_32x32@2x.png"),
    (128, "icon_128x128.png"), (256, "icon_128x128@2x.png"),
    (256, "icon_256x256.png"), (512, "icon_256x256@2x.png"),
    (512, "icon_512x512.png"), (1024, "icon_512x512@2x.png"),
]

func renderIcon(px: Int) -> Data? {
    let s = CGFloat(px)
    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
        isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
    ) else { return nil }
    NSGraphicsContext.saveGraphicsState()
    guard let gctx = NSGraphicsContext(bitmapImageRep: rep) else { return nil }
    NSGraphicsContext.current = gctx
    let ctx = gctx.cgContext

    // macOS Big Sur+ squircle canvas inset (~10% margin)
    let inset = s * 0.095
    let rect = CGRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2)
    let radius = rect.width * 0.225
    let bgPath = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)

    // Subtle outer shadow + dark slate gradient
    ctx.saveGState()
    ctx.addPath(bgPath)
    ctx.clip()
    let colors = [
        CGColor(red: 0.16, green: 0.19, blue: 0.27, alpha: 1.0),
        CGColor(red: 0.09, green: 0.11, blue: 0.16, alpha: 1.0),
    ] as CFArray
    let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0.0, 1.0])!
    ctx.drawLinearGradient(grad, start: CGPoint(x: s / 2, y: rect.maxY), end: CGPoint(x: s / 2, y: rect.minY), options: [])

    // Subtle accent blue ambient glow top-right
    let glowColors = [
        CGColor(red: 0.30, green: 0.55, blue: 1.0, alpha: 0.38),
        CGColor(red: 0.30, green: 0.55, blue: 1.0, alpha: 0.0),
    ] as CFArray
    let glow = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: glowColors, locations: [0.0, 1.0])!
    ctx.drawRadialGradient(
        glow,
        startCenter: CGPoint(x: rect.maxX - rect.width * 0.18, y: rect.maxY - rect.height * 0.18),
        startRadius: 0,
        endCenter: CGPoint(x: rect.maxX - rect.width * 0.18, y: rect.maxY - rect.height * 0.18),
        endRadius: rect.width * 0.72,
        options: []
    )
    ctx.restoreGState()

    // Rim highlight
    ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.14))
    ctx.setLineWidth(max(1.0, s * 0.012))
    ctx.addPath(bgPath)
    ctx.strokePath()

    // Stylized audio tag + music note badge in center
    let tagW = rect.width * 0.58
    let tagH = rect.height * 0.58
    let tx = (s - tagW) / 2
    let ty = (s - tagH) / 2
    let tagRect = CGRect(x: tx, y: ty, width: tagW, height: tagH)
    let tagPath = CGPath(roundedRect: tagRect, cornerWidth: tagW * 0.22, cornerHeight: tagW * 0.22, transform: nil)
    let accentGrad = CGGradient(
        colorsSpace: CGColorSpaceCreateDeviceRGB(),
        colors: [
            CGColor(red: 0.36, green: 0.61, blue: 1.0, alpha: 1.0),
            CGColor(red: 0.15, green: 0.39, blue: 0.92, alpha: 1.0),
        ] as CFArray,
        locations: [0.0, 1.0]
    )!
    ctx.saveGState()
    ctx.addPath(tagPath)
    ctx.clip()
    ctx.drawLinearGradient(accentGrad, start: CGPoint(x: s / 2, y: tagRect.maxY), end: CGPoint(x: s / 2, y: tagRect.minY), options: [])
    ctx.restoreGState()

    // Crisp musical eighth-note glyph inside the blue tile
    ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.96))
    let stemW = tagW * 0.105
    let stemH = tagH * 0.44
    let stemX = tagRect.midX + tagW * 0.04
    let stemY = tagRect.midY - tagH * 0.16
    ctx.fill(CGRect(x: stemX, y: stemY, width: stemW, height: stemH))
    // Flag
    let flag = CGMutablePath()
    flag.move(to: CGPoint(x: stemX, y: stemY + stemH))
    flag.addLine(to: CGPoint(x: stemX + tagW * 0.24, y: stemY + stemH - tagH * 0.10))
    flag.addLine(to: CGPoint(x: stemX + tagW * 0.24, y: stemY + stemH - tagH * 0.22))
    flag.addLine(to: CGPoint(x: stemX, y: stemY + stemH - tagH * 0.12))
    flag.closeSubpath()
    ctx.addPath(flag)
    ctx.fillPath()
    // Notehead ellipse
    let headW = tagW * 0.29
    let headH = tagH * 0.22
    ctx.fillEllipse(in: CGRect(x: stemX - headW + stemW * 0.85, y: stemY - headH * 0.42, width: headW, height: headH))

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])
}

for (px, name) in sizes {
    if let data = renderIcon(px: px) {
        try? data.write(to: URL(fileURLWithPath: "\(outDir)/\(name)"))
    }
}
SWIFT
    iconutil -c icns "$ICONSET" -o "$OUT_APP/Contents/Resources/AppIcon.icns"
fi

cat > "$OUT_APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>
    <string>${APP_NAME}</string>
    <key>CFBundleDisplayName</key>
    <string>${APP_NAME}</string>
    <key>CFBundleIdentifier</key>
    <string>${BUNDLE_ID}</string>
    <key>CFBundleVersion</key>
    <string>${VERSION}</string>
    <key>CFBundleShortVersionString</key>
    <string>${VERSION}</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleExecutable</key>
    <string>tagger</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>LSMinimumSystemVersion</key>
    <string>15.0</string>
    <key>LSApplicationCategoryType</key>
    <string>public.app-category.music</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSSupportsAutomaticGraphicsSwitching</key>
    <true/>
    <key>CFBundleDocumentTypes</key>
    <array>
        <dict>
            <key>CFBundleTypeName</key>
            <string>Audio File</string>
            <key>CFBundleTypeRole</key>
            <string>Editor</string>
            <key>LSHandlerRank</key>
            <string>Alternate</string>
            <key>CFBundleTypeExtensions</key>
            <array>
                <string>flac</string>
                <string>mp3</string>
                <string>m4a</string>
                <string>mp4</string>
                <string>m4b</string>
                <string>wav</string>
                <string>wave</string>
                <string>aiff</string>
                <string>aif</string>
                <string>aifc</string>
                <string>ogg</string>
                <string>opus</string>
            </array>
            <key>LSItemContentTypes</key>
            <array>
                <string>org.xiph.flac</string>
                <string>public.flac</string>
                <string>public.mp3</string>
                <string>public.mpeg-4-audio</string>
                <string>com.apple.m4a-audio</string>
                <string>public.mpeg-4</string>
                <string>com.microsoft.waveform-audio</string>
                <string>public.aiff-audio</string>
                <string>public.aifc-audio</string>
                <string>org.xiph.ogg</string>
                <string>org.xiph.opus</string>
                <string>public.audio</string>
            </array>
        </dict>
        <dict>
            <key>CFBundleTypeName</key>
            <string>Audio Folder</string>
            <key>CFBundleTypeRole</key>
            <string>Viewer</string>
            <key>LSHandlerRank</key>
            <string>Alternate</string>
            <key>LSItemContentTypes</key>
            <array>
                <string>public.folder</string>
            </array>
        </dict>
    </array>
</dict>
</plist>
EOF

codesign --deep --force -s - "$OUT_APP" >/dev/null 2>&1 || true
echo "ok: bundled $OUT_APP ($(du -sh "$OUT_APP" | awk '{print $1}'))"
