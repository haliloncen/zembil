import AppKit

/// The card's movements: Core Animation springs on the layer's transform, so nothing is laid out again while they run
/// and nothing ticks once they end. Each one starts from what is on screen, so it can be turned round half way.
/// Reduce Motion: cross-fades only.
@MainActor
enum CardMotion {
    /// The transform that draws `frame` (the view's frame in its superview) at `rect`.
    static func transform(mapping frame: CGRect, to rect: CGRect, anchor: CGPoint) -> CATransform3D {
        let sx = max(0.03, rect.width / max(1, frame.width)), sy = max(0.03, rect.height / max(1, frame.height))
        let tx = rect.minX - frame.minX - anchor.x * frame.width * (1 - sx)
        let ty = rect.minY - frame.minY - anchor.y * frame.height * (1 - sy)
        return CATransform3DConcat(CATransform3DMakeScale(sx, sy, 1), CATransform3DMakeTranslation(tx, ty, 0))
    }

    private static func current(_ layer: CALayer, _ key: String) -> Any? {
        layer.presentation()?.value(forKeyPath: key) ?? layer.value(forKeyPath: key)
    }

    /// Grows out of `rect` (superview coordinates) into the view's frame.
    static func grow(_ view: NSView, from rect: CGRect?) {
        guard let layer = view.layer else { return }
        layer.removeAllAnimations()
        guard !CardAccessibility.reduceMotion, let rect else { return fadeIn(layer, scale: CardAccessibility.reduceMotion ? nil : 0.985, view: view) }
        let from = transform(mapping: view.frame, to: rect, anchor: layer.anchorPoint)
        let a = CASpringAnimation(perceptualDuration: 0.38, bounce: 0.12)
        a.keyPath = "transform"
        a.fromValue = NSValue(caTransform3D: from)
        a.toValue = NSValue(caTransform3D: CATransform3DIdentity)
        a.duration = a.settlingDuration
        layer.add(a, forKey: "grow")
        let o = CABasicAnimation(keyPath: "opacity")
        o.fromValue = 0.2
        o.toValue = 1
        o.duration = 0.2
        o.timingFunction = CAMediaTimingFunction(name: .easeOut)
        layer.add(o, forKey: "fade")
    }

    private static func fadeIn(_ layer: CALayer, scale: CGFloat?, view: NSView) {
        let o = CABasicAnimation(keyPath: "opacity")
        o.fromValue = 0
        o.toValue = 1
        o.duration = 0.16
        layer.add(o, forKey: "fade")
        if let scale {
            let f = view.frame
            let small = f.insetBy(dx: f.width * (1 - scale) / 2, dy: f.height * (1 - scale) / 2)
            let a = CASpringAnimation(perceptualDuration: 0.3, bounce: 0.1)
            a.keyPath = "transform"
            a.fromValue = NSValue(caTransform3D: transform(mapping: f, to: small, anchor: layer.anchorPoint))
            a.toValue = NSValue(caTransform3D: CATransform3DIdentity)
            a.duration = a.settlingDuration
            layer.add(a, forKey: "grow")
        }
    }

    /// Fades out with a slight shrink, then `done`.
    static func vanish(_ view: NSView, done: @escaping @MainActor () -> Void) {
        guard let layer = view.layer else { return done() }
        let f = view.frame
        let end = CardAccessibility.reduceMotion ? CATransform3DIdentity
            : transform(mapping: f, to: f.insetBy(dx: f.width * 0.015, dy: f.height * 0.015), anchor: layer.anchorPoint)
        let fromT = current(layer, "transform") ?? NSValue(caTransform3D: CATransform3DIdentity)
        let fromO = (layer.presentation()?.opacity).map { NSNumber(value: $0) } ?? NSNumber(value: 1)
        layer.removeAllAnimations()
        CATransaction.begin()
        CATransaction.setCompletionBlock { MainActor.assumeIsolated { done() } }
        let t = CABasicAnimation(keyPath: "transform")
        t.fromValue = fromT
        t.toValue = NSValue(caTransform3D: end)
        t.duration = 0.18
        t.timingFunction = CAMediaTimingFunction(name: .easeIn)
        let o = CABasicAnimation(keyPath: "opacity")
        o.fromValue = fromO
        o.toValue = 0
        o.duration = 0.17
        for a in [t, o] {
            a.fillMode = .forwards
            a.isRemovedOnCompletion = false
            layer.add(a, forKey: a.keyPath)
        }
        CATransaction.commit()
    }

    /// The view has its new frame; it glides there from `old`.
    static func glide(_ view: NSView, from old: CGRect) {
        guard let layer = view.layer, old != view.frame, !CardAccessibility.reduceMotion else { return }
        let a = CASpringAnimation(perceptualDuration: 0.34, bounce: 0.1)
        a.keyPath = "transform"
        a.fromValue = NSValue(caTransform3D: transform(mapping: view.frame, to: old, anchor: layer.anchorPoint))
        a.toValue = NSValue(caTransform3D: CATransform3DIdentity)
        a.duration = a.settlingDuration
        layer.add(a, forKey: "glide")
    }

    /// The contents change in place: a short cross-fade.
    static func crossFade(_ view: NSView) {
        guard let layer = view.layer else { return }
        let o = CABasicAnimation(keyPath: "opacity")
        o.fromValue = 0.25
        o.toValue = 1
        o.duration = 0.16
        o.timingFunction = CAMediaTimingFunction(name: .easeOut)
        layer.add(o, forKey: "contents")
    }
}
