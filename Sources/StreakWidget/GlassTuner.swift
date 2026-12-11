import AppKit

/// Keeps the Liquid Glass look the same whether or not the panel is the key window.
///
/// On macOS 26, `NSGlassEffectView` shows its vibrant layer (opacity 1) only while the window is key
/// and hides it (opacity 0) otherwise, so clicking the panel made it suddenly look much glassier.
/// We pin that layer to a fixed opacity in between. This depends on private layer structure:
/// if the layer isn't found (a future macOS), nothing is changed and the system default applies.
@MainActor
struct GlassTuner {
    /// 0 = the frosted non-key look, 1 = the clear key look.
    var vibrancy: Float = 0.5

    func apply(to root: NSView?) {
        guard let layer = root?.layer else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        visit(layer, depth: 0)
        CATransaction.commit()
    }

    static func vibrantLayers(in root: NSView?) -> [CALayer] {
        var found: [CALayer] = []
        func walk(_ l: CALayer, _ depth: Int) {
            if isVibrantPortal(l) { found.append(l) }
            guard depth < 10 else { return }
            for s in l.sublayers ?? [] { walk(s, depth + 1) }
        }
        if let l = root?.layer { walk(l, 0) }
        return found
    }

    private func visit(_ layer: CALayer, depth: Int) {
        if Self.isVibrantPortal(layer), layer.opacity != vibrancy {
            layer.opacity = vibrancy
        }
        guard depth < 10 else { return }
        for s in layer.sublayers ?? [] { visit(s, depth: depth + 1) }
    }

    /// The layer that toggles with key state: an SDF layer with the vibrant color filter
    /// that hosts an SDF portal layer.
    private static func isVibrantPortal(_ layer: CALayer) -> Bool {
        guard String(describing: type(of: layer)) == "CASDFLayer",
              let filters = layer.filters, filters.contains(where: { "\($0)" == "vibrantColorMatrix" }) else { return false }
        return layer.sublayers?.contains { String(describing: type(of: $0)) == "SDFPortalLayer" } ?? false
    }
}
