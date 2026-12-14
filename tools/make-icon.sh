#!/bin/bash
# Génère app/Resources/AppIcon.icns : une pellicule et une flèche de compression.
# Usage : tools/make-icon.sh   (macOS : swift, sips, iconutil)
set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d -t vconv-icon)
trap 'rm -r "$work"' EXIT

cat > "$work/draw.swift" <<'SWIFT'
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let s: CGFloat = 1024
let ctx = CGContext(data: nil, width: Int(s), height: Int(s), bitsPerComponent: 8, bytesPerRow: 0,
                    space: CGColorSpace(name: CGColorSpace.sRGB)!,
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
let rgb = { (r: CGFloat, g: CGFloat, b: CGFloat, a: CGFloat) in CGColor(srgbRed: r, green: g, blue: b, alpha: a) }

// Fond : carré arrondi, dégradé bleu nuit → bleu sarcelle.
let inset: CGFloat = 100
let body = CGRect(x: inset, y: inset, width: s - 2 * inset, height: s - 2 * inset)
ctx.saveGState()
ctx.addPath(CGPath(roundedRect: body, cornerWidth: 185, cornerHeight: 185, transform: nil))
ctx.clip()
let grad = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                      colors: [rgb(0.11, 0.42, 0.52, 1), rgb(0.07, 0.14, 0.27, 1)] as CFArray,
                      locations: [0, 1])!
ctx.drawLinearGradient(grad, start: CGPoint(x: 0, y: s - inset), end: CGPoint(x: 0, y: inset), options: [])
ctx.restoreGState()

// Pellicule : bande claire avec perforations.
let film = CGRect(x: 250, y: 300, width: 524, height: 424)
ctx.setFillColor(rgb(0.95, 0.96, 0.97, 1))
ctx.addPath(CGPath(roundedRect: film, cornerWidth: 36, cornerHeight: 36, transform: nil))
ctx.fillPath()
ctx.setFillColor(rgb(0.07, 0.14, 0.27, 1))
for i in 0..<5 {
    let y = film.minY + 34 + CGFloat(i) * 76
    ctx.addPath(CGPath(roundedRect: CGRect(x: film.minX + 22, y: y, width: 38, height: 44), cornerWidth: 8, cornerHeight: 8, transform: nil))
    ctx.addPath(CGPath(roundedRect: CGRect(x: film.maxX - 60, y: y, width: 38, height: 44), cornerWidth: 8, cornerHeight: 8, transform: nil))
}
ctx.fillPath()

// Flèches de compression : deux chevrons qui se rejoignent vers le centre.
ctx.setStrokeColor(rgb(0.11, 0.42, 0.52, 1))
ctx.setLineWidth(46)
ctx.setLineCap(.round)
ctx.setLineJoin(.round)
let cx = s / 2, cy = film.midY
for dir: CGFloat in [1, -1] {
    ctx.move(to: CGPoint(x: cx - 110, y: cy + dir * 150))
    ctx.addLine(to: CGPoint(x: cx, y: cy + dir * 50))
    ctx.addLine(to: CGPoint(x: cx + 110, y: cy + dir * 150))
}
ctx.strokePath()

let url = URL(fileURLWithPath: CommandLine.arguments[1])
let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(dest, ctx.makeImage()!, nil)
CGImageDestinationFinalize(dest)
SWIFT

swift "$work/draw.swift" "$work/icon-1024.png"
set_dir="$work/AppIcon.iconset"
mkdir "$set_dir"
for n in 16 32 128 256 512; do
  sips -z $n $n "$work/icon-1024.png" --out "$set_dir/icon_${n}x${n}.png" >/dev/null
  d=$((n * 2))
  sips -z $d $d "$work/icon-1024.png" --out "$set_dir/icon_${n}x${n}@2x.png" >/dev/null
done
iconutil -c icns "$set_dir" -o "$root/app/Resources/AppIcon.icns"
cp "$work/icon-1024.png" "${ICON_PNG:-/dev/null}" 2>/dev/null || true
echo "icône : $root/app/Resources/AppIcon.icns"
