// swift distribution/screenshots/render.swift <asset directory>
// The directory contains raw/{iphone,iphone-medium,ipad}/manifest.json from xcresulttool.
import AppKit
import Foundation

_ = NSApplication.shared
let root = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
let copy = [
    "ja": ["年越しまで\nあと何秒？", "12回の鐘に合わせて\nぶどうを1粒ずつ", "花火とともに\n新年を祝おう"],
    "en-US": ["Count down to\nthe New Year", "Twelve chimes.\nTwelve grapes.", "Ring in the New Year\nwith fireworks"],
    "es-ES": ["Cuenta atrás\npara Año Nuevo", "Doce uvas,\ndoce campanadas", "Recibe el año\ncon fuegos artificiales"],
]
let stages = ["01-countdown", "02-chimes", "03-celebration"]
let locales = ["ja", "en-US", "es-ES"]
let paper = NSColor(srgbRed: 0.97, green: 0.93, blue: 0.85, alpha: 1)
let ink = NSColor(srgbRed: 0.07, green: 0.12, blue: 0.20, alpha: 1)
let rail = NSColor(srgbRed: 0.56, green: 0.43, blue: 0.26, alpha: 1)
struct Result: Decodable {
    let attachments: [Attachment]
    struct Attachment: Decodable {
        let exportedFileName: String
        let suggestedHumanReadableName: String
    }
}

func canvas(width: Int, height: Int, draw: (NSRect) -> Void) -> NSBitmapImageRep {
    let bitmap = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8,
        samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
        bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    NSGraphicsContext.current?.imageInterpolation = .high
    draw(NSRect(x: 0, y: 0, width: width, height: height))
    NSGraphicsContext.restoreGraphicsState()
    return bitmap
}

func text(_ title: String, size: CGFloat, color: NSColor, center: NSPoint) {
    let paragraph = NSMutableParagraphStyle()
    paragraph.alignment = .center
    paragraph.lineBreakMode = .byClipping
    let string = NSAttributedString(string: title, attributes: [
        .font: NSFont.systemFont(ofSize: size, weight: .bold),
        .foregroundColor: color,
        .paragraphStyle: paragraph,
    ])
    let size = string.boundingRect(with: NSSize(width: 10000, height: 10000), options: [.usesLineFragmentOrigin]).size
    string.draw(with: NSRect(x: center.x - ceil(size.width) / 2 - 12, y: center.y - ceil(size.height) / 2,
                             width: ceil(size.width) + 24, height: ceil(size.height) + 4),
                options: [.usesLineFragmentOrigin])
}

for device in ["iphone", "iphone-medium", "ipad"] {
    let isPhone = device.hasPrefix("iphone")
    let raw = root.appendingPathComponent("raw/\(device)")
    let output = root.appendingPathComponent("final/\(device)")
    let attachments = try JSONDecoder().decode([Result].self, from: Data(contentsOf: raw.appendingPathComponent("manifest.json")))
        .flatMap(\.attachments)
    var previews: [NSImage] = []
    for locale in locales {
        let directory = output.appendingPathComponent(locale)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        for (index, stage) in stages.enumerated() {
            let matches = attachments.filter { $0.suggestedHumanReadableName.hasPrefix("\(locale)-\(stage)_") }
            precondition(matches.count == 1, "Missing or duplicate capture: \(device) \(locale) \(stage)")
            let path = raw.appendingPathComponent(matches[0].exportedFileName)
            let source = NSBitmapImageRep(data: try Data(contentsOf: path))!
            let width = source.pixelsWide, height = source.pixelsHigh
            let accepted = device == "iphone-medium" ? [[1206, 2622]]
                : device == "iphone" ? [[1260, 2736], [1290, 2796], [1320, 2868]]
                : [[2064, 2752], [2048, 2732]]
            precondition(accepted.contains([width, height]), "Unexpected capture size: \(width)×\(height)")
            let screenshot = NSImage(size: NSSize(width: width, height: height))
            screenshot.addRepresentation(source)
            let bitmap = canvas(width: width, height: height) { bounds in
                paper.setFill()
                bounds.fill()
                let scale: CGFloat = isPhone ? 0.84 : 0.82
                let screen = NSRect(x: (bounds.width - bounds.width * scale) / 2,
                                    y: bounds.height * 0.027,
                                    width: bounds.width * scale, height: bounds.height * scale)
                let radius: CGFloat = isPhone ? 80 : 35
                let frame = screen.insetBy(dx: -12, dy: -12)
                ink.setFill()
                let rim = NSBezierPath(roundedRect: frame, xRadius: radius + 12, yRadius: radius + 12)
                rim.fill()
                rail.setStroke()
                rim.lineWidth = 4
                rim.stroke()
                NSGraphicsContext.saveGraphicsState()
                NSBezierPath(roundedRect: screen, xRadius: radius, yRadius: radius).addClip()
                screenshot.draw(in: screen, from: .zero, operation: .copy, fraction: 1)
                NSGraphicsContext.restoreGraphicsState()
                text(copy[locale]![index], size: device == "iphone-medium" ? 96 : (isPhone ? 105 : 110), color: ink,
                     center: NSPoint(x: bounds.midX, y: (bounds.maxY + frame.maxY) / 2))
            }
            let jpeg = bitmap.representation(using: .jpeg, properties: [.compressionFactor: 0.94])!
            try jpeg.write(to: directory.appendingPathComponent("\(stage).jpg"))
            previews.append(NSImage(data: jpeg)!)
        }
    }
    let thumbWidth = 178, thumbHeight = isPhone ? 386 : 237, gap = 14, label = 30
    let board = canvas(width: thumbWidth * 3 + gap * 4, height: (thumbHeight + label) * 3 + gap * 4) { bounds in
        ink.setFill()
        bounds.fill()
        for (index, image) in previews.enumerated() {
            let row = index / 3, col = index % 3
            let y = bounds.height - CGFloat((row + 1) * (thumbHeight + label + gap))
            if col == 0 {
                text(locales[row], size: 15, color: paper,
                     center: NSPoint(x: bounds.midX, y: y + CGFloat(thumbHeight + label / 2)))
            }
            let w = CGFloat(thumbHeight) * image.size.width / image.size.height
            image.draw(in: NSRect(x: CGFloat(gap + col * (thumbWidth + gap)) + (CGFloat(thumbWidth) - w) / 2,
                                  y: y, width: w, height: CGFloat(thumbHeight)), from: .zero,
                       operation: .copy, fraction: 1)
        }
    }
    try board.representation(using: .png, properties: [:])!.write(to: root.appendingPathComponent("preview-\(device).png"))
}
