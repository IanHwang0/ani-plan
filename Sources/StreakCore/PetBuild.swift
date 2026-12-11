import Foundation

/// Ear shape of a photo pet.
public enum EarShape: String, Codable, CaseIterable, Sendable {
    /// Pointed ears standing up, as drawn in the sprites.
    case upright
    /// Small ears folded flat against a round head (Scottish Fold).
    case folded
    /// Long ears hanging down beside the head (spaniels, beagles, retrievers).
    case floppy
}

/// Fur length of a photo pet.
public enum CoatLength: String, Codable, CaseIterable, Sendable {
    case short
    /// A ragged, fuller outline and a thicker tail.
    case long
}

/// The shape of a photo pet beyond its colours.
public struct PetBuild: Codable, Equatable, Hashable, Sendable {
    public var ears: EarShape
    public var coat: CoatLength

    public init(ears: EarShape = .upright, coat: CoatLength = .short) {
        self.ears = ears
        self.coat = coat
    }

    public static let standard = PetBuild()
}

/// Reshapes a sprite frame (palette-letter grid) to a pet's build: ears and fur length.
/// Works on any frame; parts it cannot find (no upright ears in a curled-up frame) are left alone.
public enum SpriteShaper {
    public typealias Grid = [[Character]]

    public static func reshape(_ grid: Grid, build: PetBuild) -> Grid {
        var g = grid
        if build.coat == .long { g = fluffed(g) }
        switch build.ears {
        case .upright: break
        case .folded: g = foldingEars(g)
        case .floppy: g = droopingEars(g)
        }
        return g
    }

    // MARK: Ears

    /// Upright ears at the top of the figure: two separate clusters with pink inside, standing
    /// on a head row that joins them.
    struct Ears: Equatable {
        /// First row of the ears and the head row under them.
        var top: Int, head: Int
        /// Columns of the left and right ear, and of the head below them.
        var left: ClosedRange<Int>, right: ClosedRange<Int>
        var headSpan: ClosedRange<Int>
    }

    static func filled(_ c: Character) -> Bool { c != "." }

    static func runs(_ row: [Character]) -> [ClosedRange<Int>] {
        var out: [ClosedRange<Int>] = []
        var start: Int?
        for (x, c) in row.enumerated() {
            if filled(c) { if start == nil { start = x } } else if let s = start { out.append(s...(x - 1)); start = nil }
        }
        if let s = start { out.append(s...(row.count - 1)) }
        return out
    }

    static func findEars(_ g: Grid) -> Ears? {
        // Try each wide run as the top of the head, from the top down: in a play bow the
        // raised rump is higher than the head.
        for head in g.indices.dropFirst(2) {
            for span in runs(g[head]) where span.count >= 10 {
                if let ears = ears(on: span, row: head, in: g) { return ears }
            }
        }
        return nil
    }

    /// Two ears standing on the head run `span` of row `head`, if there are.
    static func ears(on span: ClosedRange<Int>, row head: Int, in g: Grid) -> Ears? {
        let above = runs(g[head - 1]).filter { $0.count <= 7 && span.contains($0.lowerBound) && span.contains($0.upperBound) }
        guard above.count >= 2, let l0 = above.first, let r0 = above.last, r0.lowerBound - l0.upperBound >= 2
        else { return nil }
        // Follow each ear up while it tapers. Light fur (C) on top is a paw reaching up,
        // which ends the ear there.
        func climb(_ start: ClosedRange<Int>) -> (top: Int, cols: ClosedRange<Int>) {
            var top = head - 1, cols = start, width = start
            var y = head - 2
            while y >= 0 {
                guard let run = runs(g[y]).first(where: { $0.overlaps(width) }), run.count <= width.count,
                      !run.contains(where: { g[y][$0] == "C" })
                else { break }
                top = y
                width = run
                cols = min(cols.lowerBound, run.lowerBound)...max(cols.upperBound, run.upperBound)
                y -= 1
            }
            return (top, cols)
        }
        let left = climb(l0), right = climb(r0)
        let l = left.cols, r = right.cols
        let top = min(left.top, right.top)
        guard head - top >= 2, !l.overlaps(r) else { return nil }
        // A paw sitting on an ear means the ear is mostly hidden: leave it.
        guard top == 0 || !runs(g[top - 1]).contains(where: { $0.overlaps(l) || $0.overlaps(r) }) else { return nil }
        // Pink inside both ears tells ears from paws and bumps of the body.
        func pink(_ cols: ClosedRange<Int>) -> Bool {
            (top...head).contains { y in cols.contains { g[y][$0] == "P" } }
        }
        guard pink(l), pink(r) else { return nil }
        // The head's width a little below the ears.
        let below = min(g.count - 1, head + 2)
        let headSpan = runs(g[below]).first(where: { $0.overlaps(l.lowerBound...r.upperBound) }) ?? span
        return Ears(top: top, head: head, left: l, right: r, headSpan: headSpan)
    }

    /// Ears folded forward: only a low rounded bump of each ear is left.
    static func foldingEars(_ g: Grid) -> Grid {
        guard let ears = findEars(g) else { return g }
        var out = g
        let keep = ears.head - 1
        for y in ears.top..<keep {
            for x in ears.left { out[y][x] = "." }
            for x in ears.right { out[y][x] = "." }
        }
        // The kept row becomes a flat flap of fur: outline at its ends and on top.
        for cols in [ears.left, ears.right] {
            let cells = cols.filter { filled(g[keep][$0]) }
            guard let a = cells.first, let b = cells.last else { continue }
            let inner = (a + 1)...max(a + 1, b - 1)
            for x in cols { out[keep][x] = "." }
            // A narrower bump: drop one pixel on the outer side.
            for x in inner where b - a >= 3 { out[keep][x] = "K" }
        }
        // Pink ear insides showing in the head row turn to fur.
        for x in ears.left.lowerBound...ears.right.upperBound where out[ears.head][x] == "P" {
            out[ears.head][x] = "O"
        }
        return out
    }

    /// Ears hanging down beside the head, in the shaded fur colour.
    static func droopingEars(_ g: Grid) -> Grid {
        guard let ears = findEars(g) else { return g }
        var out = g
        for y in ears.top..<ears.head {
            for x in ears.left { out[y][x] = "." }
            for x in ears.right { out[y][x] = "." }
        }
        // The old ear bases in the head row become its top outline.
        for x in ears.left.lowerBound...ears.right.upperBound where filled(out[ears.head][x]) {
            out[ears.head][x] = "K"
        }
        // Rounded flaps hanging over the sides of the head, the outer edge a little outside it.
        let flap: [String] = [
            "..KKK",
            ".KDDK",
            "KDDDK",
            "KDDDK",
            "KDDK.",
            ".KK..",
        ]
        let h = out.count, w = out.first?.count ?? 0
        for (x0, mirrored) in [(ears.headSpan.lowerBound - 2, false), (ears.headSpan.upperBound - 2, true)] {
            for (dy, line) in flap.enumerated() {
                for (dx, c) in line.enumerated() where c != "." {
                    let x = x0 + (mirrored ? 4 - dx : dx), y = ears.head + dy
                    guard x >= 0, y >= 0, x < w, y < h else { continue }
                    out[y][x] = c
                }
            }
        }
        return out
    }

    // MARK: Long fur

    /// A fuller, ragged outline: on some outline pixels the outline steps one pixel out and
    /// the fur grows into its place. Feet rows and ears are left alone.
    static func fluffed(_ g: Grid) -> Grid {
        let h = g.count, w = g.first?.count ?? 0
        guard h > 0, w > 0 else { return g }
        let rows = g.indices.filter { g[$0].contains(where: filled) }
        guard let top = rows.first, let bottom = rows.last else { return g }
        let earBottom = findEars(g)?.head ?? top
        func at(_ x: Int, _ y: Int) -> Character { x >= 0 && y >= 0 && x < w && y < h ? g[y][x] : "." }
        func isFur(_ c: Character) -> Bool { c == "O" || c == "D" || c == "C" }
        var out = g
        for y in 0..<h {
            // Keep the feet planted: no fluff on the two bottom rows of the figure.
            guard y > earBottom, y < bottom - 1 else { continue }
            for x in 0..<w where g[y][x] == "K" {
                // Ragged, not a solid ring: every other pixel along the outline.
                guard (x + y * 2) % 3 != 0 else { continue }
                for (dx, dy) in [(-1, 0), (1, 0), (0, -1), (0, 1)] {
                    let ox = x + dx, oy = y + dy
                    let inner = at(x - dx, y - dy)
                    guard at(ox, oy) == ".", isFur(inner), ox >= 0, oy >= 0, ox < w, oy < h,
                          oy > earBottom, oy < bottom - 1
                    else { continue }
                    out[oy][ox] = "K"
                    out[y][x] = inner
                    break
                }
            }
        }
        return out
    }
}
