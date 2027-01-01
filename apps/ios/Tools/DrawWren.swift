// Run with "swift Tools/DrawWren.swift" from the project directory on macOS.
import AppKit

let size = 1024
let space = CGColorSpaceCreateDeviceRGB()
var canvas = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8,
                       bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
canvas.translateBy(x: 0, y: CGFloat(size))
canvas.scaleBy(x: 10.24, y: -10.24)
func color(_ hex: Int) -> CGColor {
    CGColor(red: CGFloat(hex >> 16) / 255, green: CGFloat((hex >> 8) & 255) / 255,
            blue: CGFloat(hex & 255) / 255, alpha: 1)
}
func circle(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ tint: Int) {
    canvas.setFillColor(color(tint))
    canvas.fillEllipse(in: CGRect(x: x-r, y: y-r, width: 2*r, height: 2*r))
}
// Each segment contains either a point or two controls followed by an end point.
func path(_ tint: Int, _ segments: [[CGFloat]], stroke: CGFloat = 0) {
    let p = CGMutablePath()
    p.move(to: CGPoint(x: segments[0][0], y: segments[0][1]))
    for s in segments.dropFirst() {
        if s.count == 2 {
            p.addLine(to: CGPoint(x: s[0], y: s[1]))
        } else {
            p.addCurve(to: CGPoint(x:s[4],y:s[5]), control1: CGPoint(x:s[0],y:s[1]), control2: CGPoint(x:s[2],y:s[3]))
        }
    }
    canvas.addPath(p)
    if stroke > 0 {
        canvas.setLineCap(.round)
        canvas.setLineJoin(.round)
        canvas.setLineWidth(stroke)
        canvas.setStrokeColor(color(tint))
        canvas.strokePath()
    } else {
        canvas.setFillColor(color(tint))
        canvas.fillPath()
    }
}
let ink = 0x123345, blue = 0x1375AE, sky = 0x4BC7EA, gold = 0xFFAF38
func draw() {
    circle(51, 51, 40, 0xFFE591)
    path(ink, [[52,71],[50,83],[45,85]], stroke: 2.4)
    path(ink, [[61,71],[62,82],[58,84]], stroke: 2.4)
    path(0x215849, [[16,89],[33,82,65,85,87,76]], stroke: 3.6)
    path(0x248464, [[34,85],[27,74,17,73,10,74],[13,83,23,86,34,85]])
    path(0x179674, [[70,82],[75,91,86,91,92,86],[84,79,77,80,70,82]])
    path(0x48AB71, [[77,80],[78,66,90,64,95,64],[92,75,85,78,77,80]])
    // Upright tail and a pale cheek stripe.
    path(ink, [[36,65],[21,55,5,19,9,12],[14,5,29,44,41,54]])
    path(blue, [[33,61],[21,43,14,7,20,6],[26,4,28,36,43,54]])
    path(ink, [[74,31],[91,26],[80,36],[91,41],[72,41]])
    path(ink, [[24,64],[33,52,32,44,39,38],[42,10,76,10,79,33],[80,44,74,44,75,54],[77,82,38,87,24,64]])
    path(sky, [[39,38],[42,11,70,11,77,27],[67,22,51,25,39,38]])
    path(0xFFF8DC, [[52,55],[62,60,72,52,75,48],[79,80,48,84,35,73]])
    path(gold, [[54,52],[62,56,73,53,75,48],[77,58,72,68,58,70],[49,71,43,68,39,65]])
    path(0x78D7F2, [[44,39],[51,42,59,40,62,38],[60,47,49,50,44,39]])
    path(blue, [[20,67],[32,62,36,45,46,45],[59,45,61,60,48,66],[39,70,27,70,20,67]])
    path(sky, [[29,64],[39,58,38,48,48,48],[55,49,50,59,29,64]])
    circle(66,32,5.7,0xFFFFFF)
    circle(66.7,32.2,4.3,0x081D2C)
    circle(68,30.5,1.4,0xFFFFFF)
    path(0x278F87, [[85,16],[89,11]], stroke: 2.7)
    path(0x278F87, [[90,21],[96,19]], stroke: 2.7)
}
func save(_ name: String) throws {
    let rep = NSBitmapImageRep(cgImage: canvas.makeImage()!)
    // Export only pixels and colour information, without encoder metadata.
    let png = rep.representation(using: .png, properties: [:])!
    var output = png.prefix(8)
    var index = 8
    while index < png.count {
        let length = png[index..<(index + 4)].reduce(0) { $0 * 256 + Int($1) }
        let type = String(decoding: png[(index + 4)..<(index + 8)], as: UTF8.self)
        let end = index + 12 + length
        if ["IHDR", "IDAT", "IEND", "PLTE", "tRNS", "sRGB", "gAMA", "cHRM"].contains(type) {
            output.append(png[index..<end])
        }
        index = end
    }
    try output.write(to: URL(fileURLWithPath: name))
}
draw()
try save("GardenBirds/Assets.xcassets/Wren.imageset/Wren.png")
canvas = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8,
                   bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
canvas.translateBy(x: 0, y: CGFloat(size))
canvas.scaleBy(x: 10.24, y: -10.24)
canvas.setFillColor(color(0xBAEFDF))
canvas.fill(CGRect(x: 0, y: 0, width: 100, height: 100))
draw()
try save("GardenBirds/Assets.xcassets/AppIcon.appiconset/AppIcon.png")
