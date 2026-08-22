// macOS helper for rasterizing density derivatives from the vector-extracted
// transparent Impax24 source mark. Run from apps/mobile with `swift`.
import AppKit
import Foundation

let fileManager = FileManager.default
let root = fileManager.currentDirectoryPath
let sourceURL = URL(fileURLWithPath: root)
  .appendingPathComponent("assets/brand/impax24_mark.png")
guard let sourceImage = NSImage(contentsOf: sourceURL),
      let source = sourceImage.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
  fatalError("Unable to read vector-derived Impax24 source mark")
}

func render(size: Int, markFraction: CGFloat, darkBackground: Bool) -> Data {
  let colorSpace = CGColorSpaceCreateDeviceRGB()
  let context = CGContext(
    data: nil,
    width: size,
    height: size,
    bitsPerComponent: 8,
    bytesPerRow: 0,
    space: colorSpace,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
  )!
  context.interpolationQuality = .high
  context.setAllowsAntialiasing(true)
  context.clear(CGRect(x: 0, y: 0, width: size, height: size))

  if darkBackground {
    context.setFillColor(CGColor(red: 7 / 255, green: 11 / 255, blue: 18 / 255, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: size, height: size))
    context.setFillColor(CGColor(red: 20 / 255, green: 41 / 255, blue: 52 / 255, alpha: 1))
    let glowInset = CGFloat(size) * 0.12
    context.fillEllipse(in: CGRect(
      x: glowInset,
      y: glowInset,
      width: CGFloat(size) - glowInset * 2,
      height: CGFloat(size) - glowInset * 2
    ))
  }

  let markSize = CGFloat(size) * markFraction
  let inset = (CGFloat(size) - markSize) / 2
  context.draw(source, in: CGRect(x: inset, y: inset, width: markSize, height: markSize))
  let bitmap = NSBitmapImageRep(cgImage: context.makeImage()!)
  return bitmap.representation(using: .png, properties: [:])!
}

let densities = [
  "mipmap-mdpi": 48,
  "mipmap-hdpi": 72,
  "mipmap-xhdpi": 96,
  "mipmap-xxhdpi": 144,
  "mipmap-xxxhdpi": 192,
]
for (directory, size) in densities {
  let output = URL(fileURLWithPath: root)
    .appendingPathComponent("android/app/src/main/res")
    .appendingPathComponent(directory)
    .appendingPathComponent("ic_launcher.png")
  try render(size: size, markFraction: 0.72, darkBackground: true).write(to: output)
}

try render(size: 64, markFraction: 1, darkBackground: false).write(
  to: URL(fileURLWithPath: root).appendingPathComponent("assets/brand/impax24_mark_small.png")
)
try render(size: 220, markFraction: 0.645, darkBackground: false).write(
  to: URL(fileURLWithPath: root)
    .appendingPathComponent("android/app/src/main/res/drawable/splash_logo.png")
)
try render(size: 512, markFraction: 0.72, darkBackground: true).write(
  to: URL(fileURLWithPath: root).appendingPathComponent("store_assets/icon_512.png")
)

print("Generated Impax24 launcher, splash, store, and small-size assets.")
