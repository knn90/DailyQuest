import AppKit
import CoreGraphics
import Foundation

// DailyQuest app icon — "today's row is marked"
//
// THESIS: a ruled ledger page with one row filled in and struck through by a mark
// made in one motion. Refuses the category default this brief kept pulling toward —
// a checkmark glyph inside a badge on a tile — because that is a success state from
// any app, while a marked row is this product's own artifact.
// OWN-WORLD: DESIGN.md's Warm Paper Ledger, inherited whole. Warm paper ground,
// graphite hairline ruling with a notebook margin rule, one row tinted Ledger Green
// at 40% (the strength DESIGN.md gives meaning surfaces), one Ink Slate tick. No
// orange: the Two-Signal Rule says this icon reports done, never do-next. No ring,
// no shadow, no gradient (the Flat-Ink Rule).
// MARK: the tick's long arm overshoots the tinted row, because a mark made by hand
// does not respect the printed rule. That overshoot is the whole idea.

// MARK: - Palette (DESIGN.md tokens, verbatim)

func rgb(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(
        srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
        green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255,
        alpha: alpha
    )
}

struct Palette {
    let paper: CGColor
    let rule: CGColor
    let ink: CGColor          // the tick
    let green: CGColor
    let bandAlpha: CGFloat
    let ruleAlpha: CGFloat
    let marginAlpha: CGFloat
}

let light = Palette(
    paper: rgb(0xFAF7F2),     // warm-paper
    rule: rgb(0x6B7683),      // graphite
    ink: rgb(0x2B3440),       // ink-slate
    green: rgb(0x52B583),     // ledger-green
    bandAlpha: 0.42,          // DESIGN.md: green lives at 40% behind meaning surfaces
    ruleAlpha: 0.20,
    marginAlpha: 0.32
)

// In dark the page inverts, so the mark inverts with it — ink becomes paper, the way
// a pencil line becomes a chalk line. The band carries more green because 42% over
// near-black reads as sludge.
let dark = Palette(
    paper: rgb(0x14171C),     // warm-paper-dark
    rule: rgb(0x8A93A0),      // graphite-dark
    ink: rgb(0xF4F6F8),       // ink-slate-dark
    green: rgb(0x52B583),
    bandAlpha: 0.62,
    ruleAlpha: 0.22,
    marginAlpha: 0.34
)

// MARK: - Geometry (fractions of the canvas, so every size renders identically)

let ruleSpacing: CGFloat = 0.148         // one ruled row
let ruleWidth: CGFloat = 0.0075
let marginX: CGFloat = 0.212             // the notebook margin rule
let bandTop = ruleSpacing * 3            // locked to the ruling, never floating on it
let bandHeight = ruleSpacing * 2         // today's row: two pitches, so the mark has room

// The tick, in canvas coordinates (origin top-left, y down). Three properties do the
// work: the short arm is stubby, the vertex sits below the row's centre line, and the
// long arm exits through the top of the tinted row. Balanced ticks read as UI glyphs.
let tickWidth: CGFloat = 0.108
let tick: [CGPoint] = [
    CGPoint(x: 0.318, y: 0.560),   // starts right of the margin rule, as writing does
    CGPoint(x: 0.455, y: 0.700),
    CGPoint(x: 0.745, y: 0.330),   // exits through the top of the row
]

func render(size: CGFloat, palette p: Palette, to url: URL) {
    let ctx = CGContext(
        data: nil,
        width: Int(size),
        height: Int(size),
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: CGColorSpace(name: CGColorSpace.sRGB)!,
        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
    )!

    // Flip to a top-left origin so the fractions above read like a design spec.
    ctx.translateBy(x: 0, y: size)
    ctx.scaleBy(x: 1, y: -1)
    ctx.setAllowsAntialiasing(true)

    func px(_ f: CGFloat) -> CGFloat { f * size }

    // Ground — opaque, full bleed. The store rejects any alpha channel.
    ctx.setFillColor(p.paper)
    ctx.fill(CGRect(x: 0, y: 0, width: size, height: size))

    // Ruled page. Ruling runs off both edges, the way it does on a real page; the
    // iOS mask clips it rather than a drawn frame containing it.
    ctx.setLineWidth(px(ruleWidth))
    ctx.setLineCap(.butt)
    ctx.setStrokeColor(p.rule.copy(alpha: p.ruleAlpha)!)
    var y = ruleSpacing
    while y < 1 {
        // No ruling inside the filled row: a marked row is one row, not two stacked
        // on a line that shows through the tint.
        if y < bandTop - 0.004 || y > bandTop + bandHeight + 0.004 {
            ctx.move(to: CGPoint(x: 0, y: px(y)))
            ctx.addLine(to: CGPoint(x: size, y: px(y)))
        }
        y += ruleSpacing
    }
    ctx.strokePath()

    // The margin rule — the detail that makes this a page rather than a texture.
    ctx.setStrokeColor(p.rule.copy(alpha: p.marginAlpha)!)
    ctx.move(to: CGPoint(x: px(marginX), y: 0))
    ctx.addLine(to: CGPoint(x: px(marginX), y: size))
    ctx.strokePath()

    // Today's row: full bleed, so it reads as a row of the page and not as a pill
    // floating on it.
    ctx.setFillColor(p.green.copy(alpha: p.bandAlpha)!)
    ctx.fill(CGRect(x: 0, y: px(bandTop), width: size, height: px(bandHeight)))

    // The mark, in one continuous stroke with round caps and joins.
    ctx.setLineWidth(px(tickWidth))
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)
    ctx.setStrokeColor(p.ink)
    ctx.move(to: CGPoint(x: px(tick[0].x), y: px(tick[0].y)))
    for point in tick.dropFirst() {
        ctx.addLine(to: CGPoint(x: px(point.x), y: px(point.y)))
    }
    ctx.strokePath()

    let image = ctx.makeImage()!
    let rep = NSBitmapImageRep(cgImage: image)
    rep.size = NSSize(width: size, height: size)
    try! rep.representation(using: .png, properties: [:])!.write(to: url)
    print("wrote \(url.lastPathComponent) at \(Int(size))px")
}

// MARK: - Output

let out = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)

render(size: 1024, palette: light, to: out.appendingPathComponent("AppIcon.png"))
render(size: 1024, palette: dark, to: out.appendingPathComponent("AppIcon-Dark.png"))
