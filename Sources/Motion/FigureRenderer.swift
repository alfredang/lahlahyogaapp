import SwiftUI

/// Colours for the figure and its stage. The app supplies light and dark sets from `Theme`.
struct FigurePalette {
    var skin, skinFar, hair, top, legs, legsFar, gap, mat, matEdge, floor, accent, glow: Color

    static let light = FigurePalette(
        skin: Color(hex: 0xE9B08C), skinFar: Color(hex: 0xD0946F), hair: Color(hex: 0x1C1B19),
        top: Color(hex: 0xE8743B), legs: Color(hex: 0x3B3733), legsFar: Color(hex: 0x6E675F), gap: .white,
        mat: Color(hex: 0xF6D9C9), matEdge: Color(hex: 0xE9B79C), floor: Color(hex: 0xE4E0D6),
        accent: Color(hex: 0xB24A18), glow: Color(hex: 0xFFC53D))

    static let dark = FigurePalette(
        skin: Color(hex: 0xE9B08C), skinFar: Color(hex: 0xBC8462), hair: Color(hex: 0x7A5746),
        top: Color(hex: 0xE8743B), legs: Color(hex: 0xCFC8BC), legsFar: Color(hex: 0x8E877C), gap: Color(hex: 0x2D2B28),
        mat: Color(hex: 0x5A3420), matEdge: Color(hex: 0x7A4A30), floor: Color(hex: 0x45423D),
        accent: Color(hex: 0xF2935F), glow: Color(hex: 0xFFD257))
}

/// Draws one frame of a demo. Mirrored line for line by FigureRenderer.kt in the Android app.
struct FigureRenderer {
    let stage: Stage
    let palette: FigurePalette
    var mirrored = false
    var showsMat = true
    var showsPath = false
    /// Where the pose is felt, and 0…1 for the strength of the glow there.
    var zones: [FeelZone] = []
    var feel = 0.0

    private typealias Circle2 = (c: CGPoint, r: Double)

    func draw(_ frame: MotionFrame, in context: GraphicsContext, size: CGSize) {
        var ctx = context
        place(&ctx, size, frame.pose.tilt)
        let bones = Skeleton(frame.pose)

        if showsMat { drawMat(ctx, bones, frame.pose) }
        let q = frame.pose
        // The far side of the body is darker in a side view, and evens out as the figure turns to the viewer.
        let farLeg = max(0, 1 - abs(q.hipTurn) / 0.6), farArm = max(0, 1 - abs(q.chestTurn) / 0.6)
        let steps: [(GraphicsContext) -> Void]
        let legF = { (c: GraphicsContext) in leg(c, bones.legF, far: farLeg) }
        let legN = { (c: GraphicsContext) in leg(c, bones.legN, far: 0) }
        let armF = { (c: GraphicsContext) in arm(c, bones.armF, far: farArm) }
        let armN = { (c: GraphicsContext) in arm(c, bones.armN, far: 0) }
        let body = { (c: GraphicsContext) in torso(c, bones, q) }
        let face = { (c: GraphicsContext) in head(c, bones, q) }
        // Overhead arms go beside the ear, so they never hide the face.
        let overhead = bones.armN.end.y > bones.head.y + 12 && bones.head.y > bones.chest.y
        switch frame.order {
        case .side:
            steps = overhead ? [armF, legF, body, legN, armN, face] : [armF, legF, body, face, legN, armN]
        case .front:
            steps = overhead && abs(q.chestTurn) < 0.7 ? [armF, legF, legN, body, armN, face] : [legF, legN, body, face, armF, armN]
        case .twist: steps = abs(q.chestTurn) > 0.4 ? [armN, legF, body, face, legN, armF] : [armF, legF, body, face, legN, armN]
        case .open: steps = [legF, legN, armF, armN, body, face]
        }
        steps.forEach { $0(ctx) }
        if feel > 0 { drawFeel(ctx, bones, q) }
        if showsPath, let p = frame.moving, let key = frame.key { drawPath(ctx, into: key, progress: p) }
    }

    // MARK: Stage

    /// Moves to figure units (floor at y = 0, y up), fitted to the demo's box.
    private func place(_ ctx: inout GraphicsContext, _ size: CGSize, _ tilt: Double) {
        let b = stage.box
        let width = max(b[2] - b[0], 96), height = max(b[3] - b[1], 96)
        let floor = b[1] == 0 ? 10.0 : 0.0            // room for the mat's edge
        let scale = min(size.width / (width + 16), size.height / (height + 10 + floor))
        ctx.translateBy(x: size.width / 2, y: size.height / 2)
        ctx.scaleBy(x: mirrored ? -scale : scale, y: -scale)
        ctx.translateBy(x: -(b[0] + b[2]) / 2, y: -(b[1] - floor + max(b[3], b[1] + 96)) / 2)
    }

    private func drawMat(_ ctx: GraphicsContext, _ bones: Skeleton, _ q: FigurePose) {
        let b = stage.box, tilt = q.tilt
        func mix(_ a: Double, _ b: Double, _ k: Double) -> Double { a + (b - a) * k }
        var right = b[2] + 2
        if let wall = stage.wall, q.wall > 0 {
            ctx.fill(Path(CGRect(x: wall, y: -8, width: 7, height: b[3] + 10)), with: .color(palette.floor.opacity(q.wall)))
            right = mix(right, wall, q.wall)
        }
        // From the side the mat is a thin slab; seen from above it opens out.
        let mat = Path(roundedRect: CGRect(x: b[0] - 2, y: mix(-7, 26, tilt), width: right - b[0] + 2, height: mix(7, 84, tilt)),
                       cornerRadius: mix(3.5, 9, tilt))
        ctx.fill(mat, with: .color(palette.mat))
        ctx.stroke(mat, with: .color(palette.matEdge), lineWidth: 1 + 0.4 * tilt)
        guard tilt < 0.2 else { return }
        // A soft shadow under the whole body grounds the figure; it is fainter the higher the hips are.
        let xs = [bones.pelvis.x, bones.chest.x, bones.legN.end.x, bones.legF.end.x]
        let left = max(xs.min()! - 14, b[0]), far = min(xs.max()! + 14, right)
        let shadow = Path(ellipseIn: CGRect(x: left, y: -4.6, width: max(far - left, 1), height: 4))
        ctx.fill(shadow, with: .color(palette.matEdge.opacity(mix(0.65, 0.4, min(1, bones.pelvis.y / 90)) * (1 - tilt * 5))))
    }

    // MARK: Body

    private func leg(_ ctx: GraphicsContext, _ l: Skeleton.Limb, far: Double) {
        let foot = hull([(l.end, 4.2), (l.tip, 2.9)])
        paint(ctx, foot, palette.skin, palette.skinFar, far)
        var path = hull([(l.root, 8.8), (l.joint, 6.4)])
        path.addPath(hull([(l.joint, 6.4), (l.joint + (l.end - l.joint) * 0.32, 6.1), (l.end, 3.9)]))
        paint(ctx, path, palette.legs, palette.legsFar, far)
    }

    private func arm(_ ctx: GraphicsContext, _ l: Skeleton.Limb, far: Double) {
        var path = hull([(l.root, 4.9), (l.joint, 3.9)])
        path.addPath(hull([(l.joint, 3.9), (l.end, 2.7)]))
        path.addPath(hull([(l.end, 2.9), (l.tip, 2.2)]))
        paint(ctx, path, palette.skin, palette.skinFar, far)
    }

    private func torso(_ ctx: GraphicsContext, _ b: Skeleton, _ q: FigurePose) {
        let hipTurn = abs(q.hipTurn), chestTurn = abs(q.chestTurn)
        // Slices along the curved spine: hips, waist, ribs, shoulders.
        let widths = [8.0, 6.2, 5.6, 7.6, 10.6, 13.2]
        let radii = [8.8, 8.0, 7.2, 7.8, 8.4, 8.0 - 3.2 * chestTurn]
        var slices: [[Circle2]] = []
        for i in 0..<6 {
            let s = Double(i) / 5
            let u = 1 - s
            let c = b.pelvis * (u * u) + controlPoint(b) * (2 * u * s) + b.chest * (s * s)
            let turn = hipTurn + (chestTurn - hipTurn) * s
            let a = q.s1 + (q.s2 - q.s1).remainder(dividingBy: 360) * s
            let side = across(a) * (widths[i] * turn)
            slices.append([(c + side, radii[i]), (c - side, radii[i])])
        }
        // Neck first, so the top overlaps it.
        paint(ctx, hull([(b.chest, 4.4), (b.head, 4.2)]), palette.skin)
        var top = Path(), hips = Path()
        for i in 0..<5 {
            let part = hull(slices[i] + slices[i + 1])
            if i < 1 { hips.addPath(part) } else { top.addPath(part) }
        }
        var whole = top
        whole.addPath(hips)
        ctx.stroke(whole, with: .color(palette.gap), lineWidth: gap)
        ctx.fill(top, with: .color(palette.top))
        ctx.fill(hips, with: .color(palette.legs))
    }

    /// A curve through the middle of the back needs its control point pushed past it.
    private func controlPoint(_ b: Skeleton) -> CGPoint { b.mid * 2 - (b.pelvis + b.chest) * 0.5 }

    private func head(_ ctx: GraphicsContext, _ b: Skeleton, _ q: FigurePose) {
        let r = Skeleton.Size.headRadius
        var c = ctx
        c.translateBy(x: b.head.x, y: b.head.y)
        c.rotate(by: .degrees(-q.h))          // y up, so clockwise is negative
        let yaw = q.yaw
        let circle = { (x: Double, y: Double, r: Double) in Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)) }
        let bun = circle(-yaw * r * 0.80, r * (1.18 - 0.42 * abs(yaw)), r * 0.44)
        let skull = circle(-yaw * r * 0.10, r * 0.08, r * 1.06)
        paint(c, bun, palette.hair)
        paint(c, skull, palette.hair)
        var face = c
        face.clip(to: circle(0, 0, r))
        face.fill(Path(ellipseIn: CGRect(x: yaw * r * 0.46 - r * 0.86, y: -r * 1.16, width: r * 1.72, height: r * 1.72)),
                  with: .color(palette.skin))
        // Turning to the side, the nose comes out and the far eye goes out of sight, both gradually.
        let profile = min(1, max(0, (abs(yaw) - 0.35) / 0.3))
        c.fill(circle(yaw * r * (0.80 + 0.18 * profile), -r * 0.16, r * 0.15), with: .color(palette.skin.opacity(profile)))
        // Closed, calm eyes.
        for side in [-1.0, 1.0] {
            let x = yaw * r * 0.62 + side * r * 0.36 * (1 - abs(yaw) * 0.55)
            let seen = side == (yaw > 0 ? -1 : 1) ? 1 - profile : 1
            var eye = Path()
            eye.move(to: CGPoint(x: x - r * 0.17, y: -r * 0.12))
            eye.addQuadCurve(to: CGPoint(x: x + r * 0.17, y: -r * 0.12), control: CGPoint(x: x, y: -r * 0.32))
            face.stroke(eye, with: .color(palette.hair.opacity(seen)), style: StrokeStyle(lineWidth: 1.1, lineCap: .round))
            face.fill(circle(x + side * r * 0.16 * (1 - profile) - yaw * r * 0.12 * profile, -r * 0.46, r * 0.14),
                      with: .color(palette.top.opacity(0.45 * seen)))
        }
    }

    // MARK: Teaching layers

    /// A pulsing glow where the pose is felt.
    private func drawFeel(_ ctx: GraphicsContext, _ b: Skeleton, _ q: FigurePose) {
        for spot in zones.flatMap({ spots($0, b, q) }) {
            let r = spot.r * (0.92 + 0.12 * feel)
            let shading = GraphicsContext.Shading.radialGradient(
                Gradient(stops: [.init(color: palette.glow.opacity(0.95 * feel), location: 0),
                                 .init(color: palette.glow.opacity(0.70 * feel), location: 0.45),
                                 .init(color: palette.glow.opacity(0), location: 1)]),
                center: spot.c, startRadius: 0, endRadius: r)
            ctx.fill(Path(ellipseIn: CGRect(x: spot.c.x - r, y: spot.c.y - r, width: r * 2, height: r * 2)), with: shading)
        }
    }

    private func spots(_ zone: FeelZone, _ b: Skeleton, _ q: FigurePose) -> [Circle2] {
        let facing = 1 - abs(q.chestTurn)          // front/back offsets only show in a side view
        func bone(_ a: CGPoint, _ c: CGPoint, _ t: Double, _ off: Double, _ r: Double) -> Circle2 {
            let v = c - a, len = max(hypot(v.x, v.y), 0.001)
            return (a + v * t + CGPoint(x: -v.y / len, y: v.x / len) * (off * facing), r)
        }
        let back = across(q.s2) * (-5 * facing), lowBack = across(q.s1) * (-5 * facing)
        switch zone {
        case .quads: return [b.legN, b.legF].map { bone($0.root, $0.joint, 0.55, 3, 13) }
        case .hamstrings: return [b.legN, b.legF].map { bone($0.root, $0.joint, 0.55, -4, 13) }
        case .calves: return [b.legN, b.legF].map { bone($0.joint, $0.end, 0.35, -3, 11) }
        case .innerThigh: return [b.legN, b.legF].map { bone($0.root, $0.joint, 0.4, 0, 12) }
        case .glutes: return [(b.pelvis + lowBack, 14)]
        case .hips: return [b.legN, b.legF].map { ($0.root, 12) }
        case .core: return [(b.mid - lowBack * 0.7 - (b.mid - b.pelvis) * 0.15, 14)]
        case .chest: return [(b.chest - back - (b.chest - b.mid) * 0.35, 14)]
        case .shoulders: return [b.armN, b.armF].map { ($0.root, 11) }
        case .lowerBack: return [(b.pelvis + (b.mid - b.pelvis) * 0.55 + lowBack, 14)]
        case .upperBack: return [(b.mid + (b.chest - b.mid) * 0.6 + back, 15)]
        case .side: return [(b.mid - across(q.s1) * (8 * q.chestTurn), 15)]
        case .calm: return [(b.chest - (b.chest - b.mid) * 0.4, 24), (b.pelvis, 20), (b.head, 16)]
        }
    }

    /// A dashed arrow along the path of whichever part of the body travels furthest.
    private func drawPath(_ ctx: GraphicsContext, into key: MotionKey, progress: Double) {
        let parts: [(Skeleton) -> CGPoint] = [{ $0.armN.end }, { $0.legN.end }, { $0.armF.end }, { $0.legF.end }, { $0.pelvis }, { $0.head }]
        let a = Skeleton(key.figure(at: 0)), z = Skeleton(key.figure)
        let travel = parts.map { part -> Double in let v = part(z) - part(a); return hypot(v.x, v.y) }
        guard let far = travel.max(), far > 14, let which = travel.firstIndex(of: far) else { return }
        let points = (0...16).map { parts[which](Skeleton(key.figure(at: Double($0) / 16))) }
        var line = Path()
        line.addLines(points)
        let fade = min(1, min(progress, 1 - progress) * 5)
        let color = palette.accent.opacity(0.85 * fade)
        ctx.stroke(line, with: .color(color), style: StrokeStyle(lineWidth: 1.9, lineCap: .round, dash: [0.1, 5]))
        let end = points[16], v = end - points[12], len = max(hypot(v.x, v.y), 0.001)
        let u = v * (1 / len), n = CGPoint(x: -u.y, y: u.x)
        var arrow = Path()
        arrow.move(to: end + u * 5)
        arrow.addLine(to: end + n * 4.4 - u * 3)
        arrow.addLine(to: end - n * 4.4 - u * 3)
        arrow.closeSubpath()
        ctx.fill(arrow, with: .color(color))
    }

    // MARK: Shapes

    private let gap = 2.2

    /// Every part clears a thin margin around itself, like the petals in the LahLah icons.
    private func paint(_ ctx: GraphicsContext, _ path: Path, _ color: Color, _ farColor: Color? = nil, _ far: Double = 0) {
        ctx.stroke(path, with: .color(palette.gap), style: StrokeStyle(lineWidth: gap, lineJoin: .round))
        ctx.fill(path, with: .color(color))
        if let farColor, far > 0 { ctx.fill(path, with: .color(farColor.opacity(far))) }
    }

    /// The convex outline around a few circles: a limb, or a slice of the body.
    private func hull(_ circles: [Circle2]) -> Path {
        var pts: [CGPoint] = []
        pts.reserveCapacity(circles.count * 24)
        for c in circles {
            for i in 0..<24 {
                let a = Double(i) * .pi / 12
                pts.append(CGPoint(x: c.c.x + cos(a) * c.r, y: c.c.y + sin(a) * c.r))
            }
        }
        pts.sort { $0.x != $1.x ? $0.x < $1.x : $0.y < $1.y }
        func half(_ source: [CGPoint]) -> [CGPoint] {
            var out: [CGPoint] = []
            for p in source {
                while out.count >= 2 {
                    let a = out[out.count - 2], b = out[out.count - 1]
                    if (b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x) > 0 { break }
                    out.removeLast()
                }
                out.append(p)
            }
            out.removeLast()
            return out
        }
        var path = Path()
        path.addLines(half(pts) + half(pts.reversed()))
        path.closeSubpath()
        return path
    }
}
