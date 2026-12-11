#!/usr/bin/env swift

import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

// ============================================================================
// COLOR & DRAWING HELPERS
// ============================================================================

let colorSpace = CGColorSpaceCreateDeviceRGB()

func cgColor(_ hex: UInt32, alpha: CGFloat = 1.0) -> CGColor {
    let r = CGFloat((hex >> 16) & 0xFF) / 255.0
    let g = CGFloat((hex >> 8) & 0xFF) / 255.0
    let b = CGFloat(hex & 0xFF) / 255.0
    return CGColor(colorSpace: colorSpace, components: [r, g, b, alpha])!
}

let outlineColor     = cgColor(0x322C3A) // soft dark charcoal outline (2px)
let farOutlineColor  = cgColor(0x5A5168) // softer charcoal-lavender outline for far legs
let furTopColor      = cgColor(0xFFFFFF) // brightest snow-white top highlight
let furMidColor      = cgColor(0xFAF8F6) // snow-white Munchkin fur
let furShadeColor    = cgColor(0xE2DCE8) // soft cool-lavender shading (D)
let furDeepShade     = cgColor(0xCEC4DC) // deeper lavender underside shadow
let farLegTopColor   = cgColor(0xE5DFEC) // far leg shaded lavender (D)
let farLegBotColor   = cgColor(0xD0C6DE) // far leg deeper lavender
let earPinkTop       = cgColor(0xFBC7D4) // soft pink inner ear top
let earPinkBot       = cgColor(0xF395AE) // sakura pink inner ear base
let nosePink         = cgColor(0xF596B0) // cute pink nose
let blushPink        = cgColor(0xF9AABF, alpha: 0.72)
let blushClear       = cgColor(0xFBC6D0, alpha: 0.0)
let eyeDarkColor     = cgColor(0x2B2534)
let eyeIrisTint      = cgColor(0x5B4D75)
let ledgeBarColor    = cgColor(0x3A3A3A)

let strokeWidth: CGFloat = 2.0

func makeLinearGradient(_ colors: [CGColor], locations: [CGFloat]) -> CGGradient {
    CGGradient(colorsSpace: colorSpace, colors: colors as CFArray, locations: locations)!
}

func fillAndStroke(
    _ ctx: CGContext,
    path: CGPath,
    gradientColors: [CGColor],
    locations: [CGFloat],
    start: CGPoint,
    end: CGPoint,
    stroke: CGColor = outlineColor,
    lineWidth: CGFloat = strokeWidth
) {
    ctx.saveGState()
    ctx.addPath(path)
    ctx.clip()
    let grad = makeLinearGradient(gradientColors, locations: locations)
    ctx.drawLinearGradient(grad, start: start, end: end, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    ctx.restoreGState()

    if lineWidth > 0 {
        ctx.saveGState()
        ctx.addPath(path)
        ctx.setStrokeColor(stroke)
        ctx.setLineWidth(lineWidth)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.strokePath()
        ctx.restoreGState()
    }
}

func drawSoftBlush(_ ctx: CGContext, center: CGPoint, rx: CGFloat, ry: CGFloat) {
    ctx.saveGState()
    ctx.translateBy(x: center.x, y: center.y)
    ctx.scaleBy(x: 1.0, y: ry / rx)
    let grad = makeLinearGradient([blushPink, blushClear], locations: [0.0, 1.0])
    ctx.drawRadialGradient(grad, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: rx, options: [])
    ctx.restoreGState()
}

func drawFriendlyEye(_ ctx: CGContext, center: CGPoint, rx: CGFloat = 3.5, ry: CGFloat = 4.4, lookOffsetX: CGFloat = -0.3) {
    let rect = CGRect(x: center.x - rx, y: center.y - ry, width: rx * 2, height: ry * 2)
    let eyePath = CGPath(ellipseIn: rect, transform: nil)

    // Base dark eye
    ctx.saveGState()
    ctx.addPath(eyePath)
    ctx.setFillColor(eyeDarkColor)
    ctx.fillPath()

    // Soft violet-plum lower iris sheen clipped inside eye
    ctx.addPath(eyePath)
    ctx.clip()
    ctx.setFillColor(eyeIrisTint)
    ctx.fillEllipse(in: CGRect(x: center.x - rx * 0.75, y: center.y + ry * 0.12, width: rx * 1.5, height: ry * 0.95))
    ctx.restoreGState()

    // Main top-left specular highlight
    ctx.saveGState()
    ctx.setFillColor(furTopColor)
    let hiR = rx * 0.42
    ctx.fillEllipse(in: CGRect(
        x: center.x - rx * 0.45 + lookOffsetX - hiR * 0.5,
        y: center.y - ry * 0.42 - hiR * 0.5,
        width: hiR * 2,
        height: hiR * 2
    ))
    // Tiny secondary lower-right sparkle
    let loR = rx * 0.2
    ctx.fillEllipse(in: CGRect(
        x: center.x + rx * 0.32 - loR,
        y: center.y + ry * 0.34 - loR,
        width: loR * 2,
        height: loR * 2
    ))
    ctx.restoreGState()
}

func drawClosedEye(_ ctx: CGContext, center: CGPoint, halfWidth: CGFloat = 4.5, dip: CGFloat = 2.8) {
    let p = CGMutablePath()
    p.move(to: CGPoint(x: center.x - halfWidth, y: center.y - dip * 0.3))
    p.addQuadCurve(
        to: CGPoint(x: center.x + halfWidth, y: center.y - dip * 0.3),
        control: CGPoint(x: center.x, y: center.y + dip * 1.3)
    )
    ctx.saveGState()
    ctx.addPath(p)
    ctx.setStrokeColor(outlineColor)
    ctx.setLineWidth(1.9)
    ctx.setLineCap(.round)
    ctx.strokePath()
    ctx.restoreGState()
}

func drawNoseAndSmile(_ ctx: CGContext, noseCenter: CGPoint, scale: CGFloat = 1.0, showSmile: Bool = true) {
    // Rounded little triangle nose
    let nx = noseCenter.x
    let ny = noseCenter.y
    let w: CGFloat = 2.6 * scale
    let h: CGFloat = 1.9 * scale
    let nose = CGMutablePath()
    nose.move(to: CGPoint(x: nx - w, y: ny - h * 0.4))
    nose.addQuadCurve(to: CGPoint(x: nx + w, y: ny - h * 0.4), control: CGPoint(x: nx, y: ny - h * 0.85))
    nose.addQuadCurve(to: CGPoint(x: nx, y: ny + h * 0.85), control: CGPoint(x: nx + w * 0.7, y: ny + h * 0.45))
    nose.addQuadCurve(to: CGPoint(x: nx - w, y: ny - h * 0.4), control: CGPoint(x: nx - w * 0.7, y: ny + h * 0.45))
    nose.closeSubpath()

    ctx.saveGState()
    ctx.addPath(nose)
    ctx.setFillColor(nosePink)
    ctx.fillPath()
    // Tiny nose highlight
    ctx.setFillColor(cgColor(0xFFFFFF, alpha: 0.7))
    ctx.fillEllipse(in: CGRect(x: nx - 1.1 * scale, y: ny - 0.8 * scale, width: 1.4 * scale, height: 0.9 * scale))
    ctx.restoreGState()

    guard showSmile else { return }

    // Cute cat 'w' smile
    let mouth = CGMutablePath()
    let my = ny + h * 0.85
    mouth.move(to: CGPoint(x: nx - 4.2 * scale, y: my + 1.0 * scale))
    mouth.addQuadCurve(
        to: CGPoint(x: nx, y: my + 0.6 * scale),
        control: CGPoint(x: nx - 2.1 * scale, y: my + 3.4 * scale)
    )
    mouth.addQuadCurve(
        to: CGPoint(x: nx + 4.2 * scale, y: my + 1.0 * scale),
        control: CGPoint(x: nx + 2.1 * scale, y: my + 3.4 * scale)
    )
    ctx.saveGState()
    ctx.addPath(mouth)
    ctx.setStrokeColor(outlineColor)
    ctx.setLineWidth(1.5 * scale)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)
    ctx.strokePath()
    ctx.restoreGState()
}

func drawEar(_ ctx: CGContext, baseL: CGPoint, tip: CGPoint, baseR: CGPoint) {
    let outer = CGMutablePath()
    outer.move(to: baseL)
    outer.addQuadCurve(
        to: tip,
        control: CGPoint(x: (baseL.x + tip.x) * 0.5 - (baseR.x - baseL.x) * 0.18, y: (baseL.y + tip.y) * 0.5)
    )
    outer.addQuadCurve(
        to: baseR,
        control: CGPoint(x: (baseR.x + tip.x) * 0.5 + (baseR.x - baseL.x) * 0.18, y: (baseR.y + tip.y) * 0.5)
    )
    outer.closeSubpath()

    fillAndStroke(
        ctx,
        path: outer,
        gradientColors: [furTopColor, furMidColor, furShadeColor],
        locations: [0.0, 0.72, 1.0],
        start: tip,
        end: CGPoint(x: (baseL.x + baseR.x) * 0.5, y: (baseL.y + baseR.y) * 0.5)
    )

    // Pink inner ear triangle
    let cx = (baseL.x + baseR.x) * 0.5
    let cy = (baseL.y + baseR.y) * 0.5
    let inTip = CGPoint(x: cx + (tip.x - cx) * 0.72, y: cy + (tip.y - cy) * 0.72)
    let inL = CGPoint(x: cx + (baseL.x - cx) * 0.54, y: cy + (baseL.y - cy) * 0.54 + 0.8)
    let inR = CGPoint(x: cx + (baseR.x - cx) * 0.54, y: cy + (baseR.y - cy) * 0.54 + 0.8)

    let inner = CGMutablePath()
    inner.move(to: inL)
    inner.addQuadCurve(to: inTip, control: CGPoint(x: (inL.x + inTip.x) * 0.5, y: (inL.y + inTip.y) * 0.5))
    inner.addQuadCurve(to: inR, control: CGPoint(x: (inR.x + inTip.x) * 0.5, y: (inR.y + inTip.y) * 0.5))
    inner.closeSubpath()

    fillAndStroke(
        ctx,
        path: inner,
        gradientColors: [earPinkTop, earPinkBot],
        locations: [0.0, 1.0],
        start: inTip,
        end: CGPoint(x: cx, y: cy),
        lineWidth: 0
    )
}

func makeFluffyHeadPath(center: CGPoint, rx: CGFloat, ry: CGFloat, tiltLeft: CGFloat = 0.0) -> CGPath {
    // Organic rounded chibi cat head with soft fluffy cheek tufts on both sides
    let cx = center.x
    let cy = center.y
    let p = CGMutablePath()
    p.move(to: CGPoint(x: cx, y: cy - ry)) // top crown
    // Upper-right curve to right cheek tuft
    p.addCurve(
        to: CGPoint(x: cx + rx * 0.96, y: cy + ry * 0.04),
        control1: CGPoint(x: cx + rx * 0.65, y: cy - ry * 0.98),
        control2: CGPoint(x: cx + rx * 0.98, y: cy - ry * 0.45)
    )
    // Right cheek fur tuft (gentle sticker-like double fluff)
    p.addQuadCurve(
        to: CGPoint(x: cx + rx * 1.12, y: cy + ry * 0.24),
        control: CGPoint(x: cx + rx * 1.08, y: cy + ry * 0.14)
    )
    p.addQuadCurve(
        to: CGPoint(x: cx + rx * 0.96, y: cy + ry * 0.36),
        control: CGPoint(x: cx + rx * 1.06, y: cy + ry * 0.34)
    )
    p.addQuadCurve(
        to: CGPoint(x: cx + rx * 1.03, y: cy + ry * 0.54),
        control: CGPoint(x: cx + rx * 1.04, y: cy + ry * 0.46)
    )
    // Lower-right jawline to chin
    p.addCurve(
        to: CGPoint(x: cx + tiltLeft, y: cy + ry),
        control1: CGPoint(x: cx + rx * 0.85, y: cy + ry * 0.92),
        control2: CGPoint(x: cx + rx * 0.42, y: cy + ry * 1.02)
    )
    // Chin to lower-left jawline
    p.addCurve(
        to: CGPoint(x: cx - rx * 1.03, y: cy + ry * 0.54),
        control1: CGPoint(x: cx - rx * 0.42, y: cy + ry * 1.02),
        control2: CGPoint(x: cx - rx * 0.85, y: cy + ry * 0.92)
    )
    // Left cheek fur tuft
    p.addQuadCurve(
        to: CGPoint(x: cx - rx * 0.96, y: cy + ry * 0.36),
        control: CGPoint(x: cx - rx * 1.04, y: cy + ry * 0.46)
    )
    p.addQuadCurve(
        to: CGPoint(x: cx - rx * 1.12, y: cy + ry * 0.24),
        control: CGPoint(x: cx - rx * 1.06, y: cy + ry * 0.34)
    )
    p.addQuadCurve(
        to: CGPoint(x: cx - rx * 0.96, y: cy + ry * 0.04),
        control: CGPoint(x: cx - rx * 1.08, y: cy + ry * 0.14)
    )
    // Upper-left back to crown
    p.addCurve(
        to: CGPoint(x: cx, y: cy - ry),
        control1: CGPoint(x: cx - rx * 0.98, y: cy - ry * 0.45),
        control2: CGPoint(x: cx - rx * 0.65, y: cy - ry * 0.98)
    )
    p.closeSubpath()
    return p
}

func drawCatHead(
    _ ctx: CGContext,
    center: CGPoint,
    rx: CGFloat,
    ry: CGFloat,
    faceShiftX: CGFloat = -2.5,
    closedEyes: Bool = false,
    showSmile: Bool = true
) {
    // 1. Ears behind head
    drawEar(
        ctx,
        baseL: CGPoint(x: center.x - rx * 0.78, y: center.y - ry * 0.45),
        tip:   CGPoint(x: center.x - rx * 0.68, y: center.y - ry * 1.38),
        baseR: CGPoint(x: center.x - rx * 0.18, y: center.y - ry * 0.88)
    )
    drawEar(
        ctx,
        baseL: CGPoint(x: center.x + rx * 0.18, y: center.y - ry * 0.88),
        tip:   CGPoint(x: center.x + rx * 0.68, y: center.y - ry * 1.38),
        baseR: CGPoint(x: center.x + rx * 0.78, y: center.y - ry * 0.45)
    )

    // 2. Fluffy head with gentle white -> lavender shading
    let headPath = makeFluffyHeadPath(center: center, rx: rx, ry: ry)
    fillAndStroke(
        ctx,
        path: headPath,
        gradientColors: [furTopColor, furMidColor, furShadeColor],
        locations: [0.0, 0.72, 1.0],
        start: CGPoint(x: center.x - rx * 0.3, y: center.y - ry),
        end: CGPoint(x: center.x + rx * 0.2, y: center.y + ry * 1.05)
    )

    // Soft bright muzzle highlight
    ctx.saveGState()
    ctx.setFillColor(cgColor(0xFFFFFF, alpha: 0.85))
    ctx.fillEllipse(in: CGRect(
        x: center.x + faceShiftX - 7.5,
        y: center.y + ry * 0.08,
        width: 15.0,
        height: 11.0
    ))
    ctx.restoreGState()

    // 3. Soft radial pink cheek blush
    let eyeSpread = rx * 0.44
    drawSoftBlush(ctx, center: CGPoint(x: center.x + faceShiftX - eyeSpread - 2.6, y: center.y + ry * 0.24), rx: 5.5, ry: 3.3)
    drawSoftBlush(ctx, center: CGPoint(x: center.x + faceShiftX + eyeSpread + 2.6, y: center.y + ry * 0.24), rx: 5.5, ry: 3.3)

    // 4. Eyes
    let leftEye = CGPoint(x: center.x + faceShiftX - eyeSpread, y: center.y - ry * 0.06)
    let rightEye = CGPoint(x: center.x + faceShiftX + eyeSpread, y: center.y - ry * 0.06)
    if closedEyes {
        drawClosedEye(ctx, center: leftEye, halfWidth: 4.3, dip: 2.6)
        drawClosedEye(ctx, center: rightEye, halfWidth: 4.3, dip: 2.6)
    } else {
        drawFriendlyEye(ctx, center: leftEye, rx: 3.4, ry: 4.3, lookOffsetX: faceShiftX < 0 ? -0.4 : 0.0)
        drawFriendlyEye(ctx, center: rightEye, rx: 3.4, ry: 4.3, lookOffsetX: faceShiftX < 0 ? -0.4 : 0.0)
    }

    // 5. Pink nose & gentle cat smile
    drawNoseAndSmile(ctx, noseCenter: CGPoint(x: center.x + faceShiftX, y: center.y + ry * 0.16), scale: 0.95, showSmile: showSmile)
}

func renderCanvas(width: Int, height: Int, to url: URL, draw: (CGContext) -> Void) throws {
    let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue
    guard let ctx = CGContext(
        data: nil,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: width * 4,
        space: colorSpace,
        bitmapInfo: bitmapInfo
    ) else {
        fatalError("Failed to create CGContext for \(url.path)")
    }

    ctx.setShouldAntialias(true)
    ctx.setAllowsAntialiasing(true)
    ctx.interpolationQuality = .high
    ctx.clear(CGRect(x: 0, y: 0, width: width, height: height))

    // Top-down coordinate space (y=0 at top, y=height at bottom)
    ctx.saveGState()
    ctx.translateBy(x: 0, y: CGFloat(height))
    ctx.scaleBy(x: 1.0, y: -1.0)
    draw(ctx)
    ctx.restoreGState()

    guard let cgImage = ctx.makeImage() else {
        fatalError("Failed to create CGImage for \(url.path)")
    }

    try FileManager.default.createDirectory(
        at: url.deletingLastPathComponent(),
        withIntermediateDirectories: true
    )

    guard let dest = CGImageDestinationCreateWithURL(
        url as CFURL,
        UTType.png.identifier as CFString,
        1,
        nil
    ) else {
        fatalError("Failed to create PNG destination for \(url.path)")
    }

    CGImageDestinationAddImage(dest, cgImage, nil)
    guard CGImageDestinationFinalize(dest) else {
        fatalError("Failed to write PNG to \(url.path)")
    }
}

// ============================================================================
// 1. SIT (96x96) - Sitting facing left, plush chest, two-tone tail curled around feet
// ============================================================================

func drawSit(_ ctx: CGContext) {
    // 1. Far front paw behind body (shaded D, slightly left)
    let farPaw = CGPath(roundedRect: CGRect(x: 22, y: 74, width: 11, height: 19), cornerWidth: 5.0, cornerHeight: 5.0, transform: nil)
    fillAndStroke(
        ctx,
        path: farPaw,
        gradientColors: [farLegTopColor, farLegBotColor],
        locations: [0.0, 1.0],
        start: CGPoint(x: 27, y: 74),
        end: CGPoint(x: 27, y: 93),
        stroke: farOutlineColor,
        lineWidth: 1.8
    )

    // 2. Sitting plump body (facing left)
    let body = CGMutablePath()
    body.move(to: CGPoint(x: 34, y: 50))
    // Curved fluffy chest facing left
    body.addCurve(to: CGPoint(x: 26, y: 78), control1: CGPoint(x: 22, y: 58), control2: CGPoint(x: 21, y: 71))
    // Bottom baseline from front paws to haunch
    body.addCurve(to: CGPoint(x: 68, y: 92), control1: CGPoint(x: 29, y: 92), control2: CGPoint(x: 52, y: 94))
    // Plump sitting rump & sloping back
    body.addCurve(to: CGPoint(x: 74, y: 72), control1: CGPoint(x: 78, y: 90), control2: CGPoint(x: 79, y: 80))
    body.addCurve(to: CGPoint(x: 56, y: 48), control1: CGPoint(x: 70, y: 60), control2: CGPoint(x: 64, y: 51))
    body.closeSubpath()

    fillAndStroke(
        ctx,
        path: body,
        gradientColors: [furTopColor, furMidColor, furShadeColor],
        locations: [0.0, 0.58, 1.0],
        start: CGPoint(x: 36, y: 50),
        end: CGPoint(x: 72, y: 90)
    )

    // Soft lavender haunch shading crescent inside body
    ctx.saveGState()
    ctx.addPath(body)
    ctx.clip()
    let haunchShade = CGPath(ellipseIn: CGRect(x: 51, y: 66, width: 26, height: 24), transform: nil)
    ctx.addPath(haunchShade)
    ctx.setFillColor(cgColor(0xDCD4E6, alpha: 0.72))
    ctx.fillPath()
    // Bright white fluffy chest tuft patch
    let chestPatch = CGPath(ellipseIn: CGRect(x: 24, y: 53, width: 24, height: 26), transform: nil)
    ctx.addPath(chestPatch)
    ctx.setFillColor(cgColor(0xFFFFFF, alpha: 0.92))
    ctx.fillPath()
    ctx.restoreGState()

    // Re-stroke body outline cleanly over internal shading
    ctx.saveGState()
    ctx.addPath(body)
    ctx.setStrokeColor(outlineColor)
    ctx.setLineWidth(strokeWidth)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)
    ctx.strokePath()
    ctx.restoreGState()

    // 3. Near front paw (bright white, seamless open top into chest)
    let nearPawFill = CGMutablePath()
    nearPawFill.move(to: CGPoint(x: 31, y: 75))
    nearPawFill.addLine(to: CGPoint(x: 31, y: 89))
    nearPawFill.addQuadCurve(to: CGPoint(x: 36.5, y: 94), control: CGPoint(x: 31, y: 94))
    nearPawFill.addQuadCurve(to: CGPoint(x: 42, y: 89), control: CGPoint(x: 42, y: 94))
    nearPawFill.addLine(to: CGPoint(x: 42, y: 75))
    nearPawFill.closeSubpath()
    fillAndStroke(
        ctx,
        path: nearPawFill,
        gradientColors: [furTopColor, furMidColor],
        locations: [0.0, 1.0],
        start: CGPoint(x: 36, y: 75),
        end: CGPoint(x: 36, y: 94),
        lineWidth: 0
    )
    let nearPawStroke = CGMutablePath()
    nearPawStroke.move(to: CGPoint(x: 31, y: 77))
    nearPawStroke.addLine(to: CGPoint(x: 31, y: 89))
    nearPawStroke.addQuadCurve(to: CGPoint(x: 36.5, y: 94), control: CGPoint(x: 31, y: 94))
    nearPawStroke.addQuadCurve(to: CGPoint(x: 42, y: 89), control: CGPoint(x: 42, y: 94))
    nearPawStroke.addLine(to: CGPoint(x: 42, y: 77))
    ctx.saveGState()
    ctx.addPath(nearPawStroke)
    ctx.setStrokeColor(outlineColor)
    ctx.setLineWidth(strokeWidth)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)
    ctx.strokePath()
    ctx.restoreGState()

    // 4. Plush two-tone tail curled snugly around the feet!
    let tail = CGMutablePath()
    tail.move(to: CGPoint(x: 73, y: 81))
    tail.addCurve(to: CGPoint(x: 84, y: 85), control1: CGPoint(x: 80, y: 79), control2: CGPoint(x: 86, y: 80))
    tail.addCurve(to: CGPoint(x: 68, y: 94), control1: CGPoint(x: 83, y: 93), control2: CGPoint(x: 76, y: 95))
    tail.addCurve(to: CGPoint(x: 39, y: 93.5), control1: CGPoint(x: 58, y: 94.5), control2: CGPoint(x: 46, y: 94.5))
    // Fluffy curled tail tip tucking right beside front paw
    tail.addCurve(to: CGPoint(x: 39, y: 83.5), control1: CGPoint(x: 34, y: 92), control2: CGPoint(x: 34, y: 84))
    tail.addCurve(to: CGPoint(x: 68, y: 84), control1: CGPoint(x: 47, y: 83), control2: CGPoint(x: 59, y: 86))
    tail.addQuadCurve(to: CGPoint(x: 73, y: 81), control: CGPoint(x: 72, y: 83))
    tail.closeSubpath()

    fillAndStroke(
        ctx,
        path: tail,
        gradientColors: [furTopColor, furMidColor, furShadeColor, furDeepShade],
        locations: [0.0, 0.45, 0.78, 1.0],
        start: CGPoint(x: 42, y: 83),
        end: CGPoint(x: 78, y: 95)
    )

    // 5. Big friendly chibi head (facing left)
    drawCatHead(ctx, center: CGPoint(x: 40, y: 36), rx: 21.5, ry: 17.5, faceShiftX: -3.2)
}

// ============================================================================
// 2. HANG (96x96) - Both front paws gripping ON TOP of 2px #3A3A3A ledge at y=12..14
// ============================================================================

func drawHang(_ ctx: CGContext) {
    // 1. Dangling plush two-tone tail (behind rump, hanging down-right)
    let tail = CGMutablePath()
    tail.move(to: CGPoint(x: 61, y: 71))
    tail.addCurve(to: CGPoint(x: 72, y: 86), control1: CGPoint(x: 71, y: 72), control2: CGPoint(x: 75, y: 79))
    tail.addCurve(to: CGPoint(x: 62, y: 92), control1: CGPoint(x: 71, y: 92), control2: CGPoint(x: 65, y: 94))
    tail.addCurve(to: CGPoint(x: 58, y: 78), control1: CGPoint(x: 59, y: 89), control2: CGPoint(x: 57, y: 83))
    tail.closeSubpath()
    fillAndStroke(
        ctx,
        path: tail,
        gradientColors: [furTopColor, furShadeColor, furDeepShade],
        locations: [0.0, 0.6, 1.0],
        start: CGPoint(x: 68, y: 92),
        end: CGPoint(x: 60, y: 72)
    )

    // 2. Dangling stubby hind legs with cute pink paw pads
    for lx in [34.0, 54.0] {
        let leg = CGPath(roundedRect: CGRect(x: lx, y: 72, width: 10, height: 15), cornerWidth: 5, cornerHeight: 5, transform: nil)
        fillAndStroke(
            ctx,
            path: leg,
            gradientColors: [furMidColor, furShadeColor],
            locations: [0.0, 1.0],
            start: CGPoint(x: lx + 5, y: 72),
            end: CGPoint(x: lx + 5, y: 87)
        )
        // Little pink center paw bean
        ctx.saveGState()
        ctx.setFillColor(nosePink)
        ctx.fillEllipse(in: CGRect(x: lx + 3.2, y: 81.2, width: 3.6, height: 3.0))
        ctx.restoreGState()
    }

    // 3. Plump dangling body
    let body = CGPath(roundedRect: CGRect(x: 31, y: 51, width: 34, height: 27), cornerWidth: 14, cornerHeight: 13, transform: nil)
    fillAndStroke(
        ctx,
        path: body,
        gradientColors: [furTopColor, furMidColor, furShadeColor],
        locations: [0.0, 0.65, 1.0],
        start: CGPoint(x: 48, y: 51),
        end: CGPoint(x: 48, y: 78)
    )
    // Bright white fluffy belly/chest highlight
    ctx.saveGState()
    ctx.setFillColor(cgColor(0xFFFFFF, alpha: 0.92))
    ctx.fillEllipse(in: CGRect(x: 36, y: 55, width: 24, height: 18))
    ctx.restoreGState()

    // 4. Short raised forearms connecting shoulders up behind the ledge bar (centered under paws)
    for armX in [23.0, 63.0] {
        let arm = CGPath(roundedRect: CGRect(x: armX, y: 12, width: 10, height: 22), cornerWidth: 5, cornerHeight: 5, transform: nil)
        fillAndStroke(
            ctx,
            path: arm,
            gradientColors: [furMidColor, furShadeColor],
            locations: [0.0, 1.0],
            start: CGPoint(x: armX + 5, y: 12),
            end: CGPoint(x: armX + 5, y: 34)
        )
    }

    // 5. Head just below the ledge line (ears sit right under y=12..14)
    drawCatHead(ctx, center: CGPoint(x: 48, y: 39), rx: 21.5, ry: 16.5, faceShiftX: 0.0)

    // 6. 2px dark-grey (#3A3A3A) ledge bar across FULL WIDTH at y = 12..14
    ctx.saveGState()
    ctx.setShouldAntialias(false)
    ctx.setFillColor(ledgeBarColor)
    ctx.fill(CGRect(x: 0, y: 12, width: 96, height: 2))
    ctx.restoreGState()

    // 7. BOTH front paws gripping ON TOP of the ledge bar (overlapping y=12..14 from above!)
    for pawCenterX in [28.0, 68.0] {
        let pawRect = CGRect(x: pawCenterX - 7.5, y: 5.0, width: 15.0, height: 11.5)
        let paw = CGPath(roundedRect: pawRect, cornerWidth: 6.5, cornerHeight: 5.5, transform: nil)
        fillAndStroke(
            ctx,
            path: paw,
            gradientColors: [furTopColor, furMidColor, furShadeColor],
            locations: [0.0, 0.7, 1.0],
            start: CGPoint(x: pawCenterX, y: 5.0),
            end: CGPoint(x: pawCenterX, y: 16.5)
        )
        // Two cute toe divider lines resting right on top of the ledge edge
        ctx.saveGState()
        ctx.setStrokeColor(outlineColor)
        ctx.setLineWidth(1.6)
        ctx.setLineCap(.round)
        for dx in [-2.6, 2.6] {
            ctx.move(to: CGPoint(x: pawCenterX + dx, y: 11.2))
            ctx.addLine(to: CGPoint(x: pawCenterX + dx, y: 15.2))
        }
        ctx.strokePath()
        ctx.restoreGState()
    }
}

// ============================================================================
// 3. SLEEP (96x96) - Curled up asleep in loaf/donut shape, eyes closed
// ============================================================================

func drawSleep(_ ctx: CGContext) {
    // 1. Cozy curled marshmallow donut body resting on baseline y=94
    let body = CGMutablePath()
    body.move(to: CGPoint(x: 16, y: 76))
    body.addCurve(to: CGPoint(x: 54, y: 44), control1: CGPoint(x: 14, y: 56), control2: CGPoint(x: 32, y: 43))
    body.addCurve(to: CGPoint(x: 86, y: 72), control1: CGPoint(x: 76, y: 45), control2: CGPoint(x: 88, y: 57))
    body.addCurve(to: CGPoint(x: 52, y: 94), control1: CGPoint(x: 85, y: 88), control2: CGPoint(x: 72, y: 94.5))
    body.addCurve(to: CGPoint(x: 16, y: 76), control1: CGPoint(x: 30, y: 94), control2: CGPoint(x: 17, y: 89))
    body.closeSubpath()

    fillAndStroke(
        ctx,
        path: body,
        gradientColors: [furTopColor, furMidColor, furShadeColor],
        locations: [0.0, 0.62, 1.0],
        start: CGPoint(x: 46, y: 44),
        end: CGPoint(x: 56, y: 94)
    )

    // Soft curved lavender contour shadow separating curled back from head/belly
    ctx.saveGState()
    ctx.addPath(body)
    ctx.clip()
    let curlShadow = CGMutablePath()
    curlShadow.move(to: CGPoint(x: 48, y: 58))
    curlShadow.addQuadCurve(to: CGPoint(x: 72, y: 78), control: CGPoint(x: 58, y: 72))
    curlShadow.addQuadCurve(to: CGPoint(x: 52, y: 76), control: CGPoint(x: 61, y: 80))
    curlShadow.closeSubpath()
    ctx.addPath(curlShadow)
    ctx.setFillColor(cgColor(0xDCD4E6, alpha: 0.65))
    ctx.fillPath()
    ctx.restoreGState()

    // Re-stroke body cleanly
    ctx.saveGState()
    ctx.addPath(body)
    ctx.setStrokeColor(outlineColor)
    ctx.setLineWidth(strokeWidth)
    ctx.strokePath()
    ctx.restoreGState()

    // 2. Plush two-tone tail wrapped snugly along bottom-front
    let tail = CGMutablePath()
    tail.move(to: CGPoint(x: 81, y: 73))
    tail.addCurve(to: CGPoint(x: 68, y: 92.5), control1: CGPoint(x: 85, y: 83), control2: CGPoint(x: 78, y: 91.5))
    tail.addCurve(to: CGPoint(x: 34, y: 91.5), control1: CGPoint(x: 57, y: 94), control2: CGPoint(x: 44, y: 94))
    tail.addCurve(to: CGPoint(x: 34, y: 80.5), control1: CGPoint(x: 28, y: 89), control2: CGPoint(x: 28, y: 81))
    tail.addCurve(to: CGPoint(x: 68, y: 82), control1: CGPoint(x: 44, y: 80), control2: CGPoint(x: 58, y: 84))
    tail.addCurve(to: CGPoint(x: 81, y: 73), control1: CGPoint(x: 74, y: 80), control2: CGPoint(x: 77, y: 70))
    tail.closeSubpath()

    fillAndStroke(
        ctx,
        path: tail,
        gradientColors: [furTopColor, furMidColor, furShadeColor, furDeepShade],
        locations: [0.0, 0.45, 0.8, 1.0],
        start: CGPoint(x: 36, y: 80),
        end: CGPoint(x: 76, y: 94)
    )

    // 3. Tucked sleeping head nestled on the left side (closed eyes, no smile needed—peaceful face)
    drawCatHead(ctx, center: CGPoint(x: 32, y: 63), rx: 19.5, ry: 15.0, faceShiftX: -1.8, closedEyes: true, showSmile: false)

    // 4. Little tucked front paw resting under chin
    let paw = CGPath(roundedRect: CGRect(x: 22, y: 77, width: 15, height: 10), cornerWidth: 5, cornerHeight: 5, transform: nil)
    fillAndStroke(
        ctx,
        path: paw,
        gradientColors: [furTopColor, furMidColor],
        locations: [0.0, 1.0],
        start: CGPoint(x: 29, y: 77),
        end: CGPoint(x: 29, y: 87)
    )
}

// ============================================================================
// 4. WALK (768x96 = 8 frames of 96x96) - Real 4-legged lateral-sequence walk
//    Sequence: LH -> LF -> RH -> RF
// ============================================================================

struct LegPose {
    let footDX: CGFloat
    let lift: CGFloat
    let kneeBendX: CGFloat // slight organic bend at mid-leg
}

let walkLegPoses: [LegPose] = [
    LegPose(footDX: -8.0, lift: 0.0, kneeBendX: -3.5), // 0: Contact (planted forward)
    LegPose(footDX: -4.0, lift: 0.0, kneeBendX: -1.8), // 1: Early stance
    LegPose(footDX:  0.0, lift: 0.0, kneeBendX:  0.0), // 2: Mid-stance / Passing
    LegPose(footDX:  4.0, lift: 0.0, kneeBendX:  1.8), // 3: Late stance
    LegPose(footDX:  8.0, lift: 0.0, kneeBendX:  3.5), // 4: Push-off (planted back)
    LegPose(footDX:  6.5, lift: 4.8, kneeBendX:  3.8), // 5: Lift (air behind)
    LegPose(footDX: -2.0, lift: 7.2, kneeBendX: -3.0), // 6: Mid-swing (bent & lifted high)
    LegPose(footDX: -7.5, lift: 4.2, kneeBendX: -4.2), // 7: Reach (air forward)
]

func drawWalkLeg(
    _ ctx: CGContext,
    anchorX: CGFloat,
    hipY: CGFloat,
    baselineY: CGFloat,
    phase: Int,
    isFar: Bool
) {
    let pose = walkLegPoses[phase]
    let footX = anchorX + pose.footDX
    let footY = baselineY - pose.lift
    let midX  = (anchorX + footX) * 0.5 + pose.kneeBendX * 0.35
    let midY  = (hipY + footY) * 0.5

    let topHalfW: CGFloat = 4.6
    let botHalfW: CGFloat = 4.2

    // Build smooth rounded capsule leg with adorable paw rounding at bottom
    let leg = CGMutablePath()
    leg.move(to: CGPoint(x: anchorX - topHalfW, y: hipY))
    leg.addQuadCurve(
        to: CGPoint(x: footX - botHalfW, y: footY - 3.8),
        control: CGPoint(x: midX - topHalfW, y: midY)
    )
    // Rounded paw sole (sits flush on footY)
    leg.addCurve(
        to: CGPoint(x: footX + botHalfW, y: footY - 3.8),
        control1: CGPoint(x: footX - botHalfW, y: footY + 0.8),
        control2: CGPoint(x: footX + botHalfW, y: footY + 0.8)
    )
    leg.addQuadCurve(
        to: CGPoint(x: anchorX + topHalfW, y: hipY),
        control: CGPoint(x: midX + topHalfW, y: midY)
    )
    leg.closeSubpath()

    if isFar {
        fillAndStroke(
            ctx,
            path: leg,
            gradientColors: [farLegTopColor, farLegBotColor],
            locations: [0.0, 1.0],
            start: CGPoint(x: anchorX, y: hipY),
            end: CGPoint(x: footX, y: footY),
            stroke: farOutlineColor,
            lineWidth: 1.85
        )
    } else {
        // Fill closed leg shape without top stroke, then draw clean open U-stroke so hip blends into torso
        fillAndStroke(
            ctx,
            path: leg,
            gradientColors: [furMidColor, furTopColor],
            locations: [0.0, 1.0],
            start: CGPoint(x: anchorX, y: hipY),
            end: CGPoint(x: footX, y: footY),
            lineWidth: 0
        )
        let openStroke = CGMutablePath()
        openStroke.move(to: CGPoint(x: anchorX - topHalfW, y: hipY + 1.5))
        openStroke.addQuadCurve(
            to: CGPoint(x: footX - botHalfW, y: footY - 3.8),
            control: CGPoint(x: midX - topHalfW, y: midY)
        )
        openStroke.addCurve(
            to: CGPoint(x: footX + botHalfW, y: footY - 3.8),
            control1: CGPoint(x: footX - botHalfW, y: footY + 0.8),
            control2: CGPoint(x: footX + botHalfW, y: footY + 0.8)
        )
        openStroke.addQuadCurve(
            to: CGPoint(x: anchorX + topHalfW, y: hipY + 1.5),
            control: CGPoint(x: midX + topHalfW, y: midY)
        )
        ctx.saveGState()
        ctx.addPath(openStroke)
        ctx.setStrokeColor(outlineColor)
        ctx.setLineWidth(strokeWidth)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.strokePath()
        ctx.restoreGState()
    }
}

func drawWalkTail(_ ctx: CGContext, base: CGPoint, swayAngleDeg: CGFloat) {
    ctx.saveGState()
    ctx.translateBy(x: base.x, y: base.y)
    ctx.rotate(by: swayAngleDeg * .pi / 180.0)

    let tail = CGMutablePath()
    tail.move(to: CGPoint(x: -3, y: 2))
    tail.addCurve(to: CGPoint(x: 9, y: -25), control1: CGPoint(x: 2, y: -8), control2: CGPoint(x: 2, y: -21))
    // Plush rounded tail tip
    tail.addCurve(to: CGPoint(x: 18, y: -19), control1: CGPoint(x: 14, y: -28), control2: CGPoint(x: 20, y: -24))
    tail.addCurve(to: CGPoint(x: 4, y: 6), control1: CGPoint(x: 16, y: -10), control2: CGPoint(x: 10, y: 1))
    tail.closeSubpath()

    // Two-tone gradient: snow-white top/tip -> soft cool lavender underside/base
    fillAndStroke(
        ctx,
        path: tail,
        gradientColors: [furTopColor, furMidColor, furShadeColor, furDeepShade],
        locations: [0.0, 0.42, 0.76, 1.0],
        start: CGPoint(x: 14, y: -25),
        end: CGPoint(x: 2, y: 5)
    )
    ctx.restoreGState()
}

func drawWalkFrame(_ ctx: CGContext, frame f: Int) {
    // 8-frame lateral-sequence walk: LH -> LF -> RH -> RF
    // Passing frames f=0, 4 get a subtle upward bob (-2px at 96px Retina = 1pt).
    // Contact frames f=2, 6 sit at bob=0.
    let bobs: [CGFloat] = [-2.0, 0.0, 0.0, 0.0, -2.0, 0.0, 0.0, 0.0]
    let bob = bobs[f]
    let swayDeg = sin(CGFloat(f) * (.pi * 2.0 / 8.0)) * 13.0

    let lhPhase = (f + 0) % 8 // Near Hind
    let lfPhase = (f + 6) % 8 // Near Fore
    let rhPhase = (f + 4) % 8 // Far Hind
    let rfPhase = (f + 2) % 8 // Far Fore

    let baselineY: CGFloat = 94.0
    let hipY: CGFloat = 73.5 + bob

    // 1. Plush two-tone swaying tail behind rump
    drawWalkTail(ctx, base: CGPoint(x: 74, y: 59 + bob), swayAngleDeg: swayDeg)

    // 2. Far legs (shaded lavender D behind torso)
    drawWalkLeg(ctx, anchorX: 26, hipY: hipY, baselineY: baselineY, phase: rfPhase, isFar: true)  // Far Fore (RF)
    drawWalkLeg(ctx, anchorX: 60, hipY: hipY, baselineY: baselineY, phase: rhPhase, isFar: true)  // Far Hind (RH)

    // 3. Plump horizontal Munchkin torso
    let torso = CGMutablePath()
    torso.move(to: CGPoint(x: 28, y: 54 + bob))
    // Gentle back curve to rounded rump
    torso.addCurve(
        to: CGPoint(x: 72, y: 55 + bob),
        control1: CGPoint(x: 42, y: 52 + bob),
        control2: CGPoint(x: 60, y: 52 + bob)
    )
    // Rounded rump
    torso.addCurve(
        to: CGPoint(x: 71, y: 77 + bob),
        control1: CGPoint(x: 81, y: 58 + bob),
        control2: CGPoint(x: 80, y: 74 + bob)
    )
    // Soft belly line
    torso.addCurve(
        to: CGPoint(x: 26, y: 77 + bob),
        control1: CGPoint(x: 58, y: 79.5 + bob),
        control2: CGPoint(x: 38, y: 79.5 + bob)
    )
    // Fluffy tufted chest curve up to neck
    torso.addCurve(
        to: CGPoint(x: 19, y: 65 + bob),
        control1: CGPoint(x: 19, y: 75 + bob),
        control2: CGPoint(x: 17, y: 70 + bob)
    )
    torso.addQuadCurve(
        to: CGPoint(x: 28, y: 54 + bob),
        control: CGPoint(x: 21, y: 57 + bob)
    )
    torso.closeSubpath()

    fillAndStroke(
        ctx,
        path: torso,
        gradientColors: [furTopColor, furMidColor, furShadeColor],
        locations: [0.0, 0.62, 1.0],
        start: CGPoint(x: 46, y: 52 + bob),
        end: CGPoint(x: 52, y: 79 + bob)
    )

    // Soft lavender rump shading + bright fluffy chest inside torso
    ctx.saveGState()
    ctx.addPath(torso)
    ctx.clip()
    ctx.setFillColor(cgColor(0xDCD4E6, alpha: 0.62))
    ctx.fillEllipse(in: CGRect(x: 55, y: 61 + bob, width: 24, height: 18))
    ctx.setFillColor(cgColor(0xFFFFFF, alpha: 0.92))
    ctx.fillEllipse(in: CGRect(x: 18, y: 56 + bob, width: 20, height: 19))
    ctx.restoreGState()

    // Re-stroke torso cleanly
    ctx.saveGState()
    ctx.addPath(torso)
    ctx.setStrokeColor(outlineColor)
    ctx.setLineWidth(strokeWidth)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)
    ctx.strokePath()
    ctx.restoreGState()

    // 4. Near legs (crisp white foreground, in front of belly)
    drawWalkLeg(ctx, anchorX: 33, hipY: hipY, baselineY: baselineY, phase: lfPhase, isFar: false) // Near Fore (LF)
    drawWalkLeg(ctx, anchorX: 67, hipY: hipY, baselineY: baselineY, phase: lhPhase, isFar: false) // Near Hind (LH)

    // 5. Big friendly chibi head facing left
    drawCatHead(ctx, center: CGPoint(x: 26, y: 42 + bob), rx: 19.5, ry: 15.8, faceShiftX: -3.2)
}

// ============================================================================
// MAIN
// ============================================================================

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let outDir = root.appendingPathComponent("docs/concepts/illust")

do {
    try renderCanvas(width: 96, height: 96, to: outDir.appendingPathComponent("sit.png")) { ctx in
        drawSit(ctx)
    }
    try renderCanvas(width: 96, height: 96, to: outDir.appendingPathComponent("hang.png")) { ctx in
        drawHang(ctx)
    }
    try renderCanvas(width: 96, height: 96, to: outDir.appendingPathComponent("sleep.png")) { ctx in
        drawSleep(ctx)
    }
    try renderCanvas(width: 768, height: 96, to: outDir.appendingPathComponent("walk.png")) { ctx in
        for f in 0..<8 {
            ctx.saveGState()
            ctx.translateBy(x: CGFloat(f * 96), y: 0)
            drawWalkFrame(ctx, frame: f)
            ctx.restoreGState()
        }
    }
    print("Generated illust concept sprites in \(outDir.path)")
} catch {
    fputs("Error: \(error)\n", stderr)
    exit(1)
}
