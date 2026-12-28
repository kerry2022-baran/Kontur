import UIKit

func gray(_ white: CGFloat, _ alpha: CGFloat = 1) -> UIColor { return UIColor(white: white, alpha: alpha) }

func font(_ size: CGFloat, _ style: String = "Medium") -> UIFont {
    return UIFont(name: "Onest-" + style, size: size) ?? .systemFont(ofSize: size)
}

/// All visible text goes through here, so it is always lowercase.
func text(_ string: String, _ size: CGFloat, _ frame: CGRect, style: String = "Medium",
          color: UIColor = .white, align: NSTextAlignment = .left) -> UILabel {
    let label = UILabel(frame: frame)
    label.text = string.lowercased()
    label.font = font(size, style)
    label.textColor = color
    label.textAlignment = align
    label.adjustsFontSizeToFitWidth = true
    return label
}

func spring(_ duration: Double = 0.6, delay: Double = 0, damping: CGFloat = 0.75,
            _ animations: @escaping () -> Void, done: ((Bool) -> Void)? = nil) {
    UIView.animate(withDuration: duration, delay: delay, usingSpringWithDamping: damping, initialSpringVelocity: 0.3,
                   options: [.allowUserInteraction, .beginFromCurrentState], animations: animations, completion: done)
}

/// Imitation glass: a soft gray gradient with a lit top edge. No live blur, so lists stay smooth.
final class Card: UIView {
    private let fill = CAGradientLayer()
    init(_ frame: CGRect, radius: CGFloat = 26, bright: CGFloat = 0.14) {
        super.init(frame: frame)
        fill.frame = bounds
        fill.colors = [gray(1, bright).cgColor, gray(1, bright * 0.35).cgColor]
        fill.startPoint = .zero
        fill.endPoint = CGPoint(x: 0.7, y: 1)
        fill.cornerRadius = radius
        fill.borderWidth = 0.7
        fill.borderColor = gray(1, 0.16).cgColor
        layer.addSublayer(fill)
    }
    required init?(coder: NSCoder) { fatalError() }
}

final class Press: UIControl {
    var tap: (() -> Void)?
    override init(frame: CGRect) {
        super.init(frame: frame)
        addTarget(self, action: #selector(fire), for: .touchUpInside)
    }
    required init?(coder: NSCoder) { fatalError() }
    @objc private func fire() { tap?() }
    override var isHighlighted: Bool {
        didSet { spring(0.4, damping: 0.5, { self.transform = self.isHighlighted ? CGAffineTransform(scaleX: 0.95, y: 0.95) : .identity }) }
    }
}

/// Swipe left to delete.
final class SwipeRow: UIView {
    var delete: (() -> Void)?
    override init(frame: CGRect) {
        super.init(frame: frame)
        addGestureRecognizer(UIPanGestureRecognizer(target: self, action: #selector(pan(_:))))
    }
    required init?(coder: NSCoder) { fatalError() }
    override func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
        guard let pan = g as? UIPanGestureRecognizer else { return true }
        let v = pan.velocity(in: self)
        return v.x < 0 && abs(v.x) > abs(v.y)
    }
    @objc private func pan(_ g: UIPanGestureRecognizer) {
        let x = min(0, g.translation(in: self).x)
        if g.state == .changed {
            transform = CGAffineTransform(translationX: x, y: 0)
            alpha = 1 + x / bounds.width
        } else if g.state == .ended && x < -bounds.width * 0.4 {
            UIView.animate(withDuration: 0.25, animations: {
                self.transform = CGAffineTransform(translationX: -self.bounds.width * 1.3, y: 0)
                self.alpha = 0
            }, completion: { _ in self.delete?() })
        } else if g.state == .ended || g.state == .cancelled {
            spring(damping: 0.6, { self.transform = .identity; self.alpha = 1 })
        }
    }
}

final class Scroll: UIScrollView {
    override func touchesShouldCancel(in view: UIView) -> Bool { return true }
}

func ring(in view: UIView, radius: CGFloat, value: CGFloat, color: UIColor) {
    let center = CGPoint(x: view.bounds.midX, y: view.bounds.midY)
    let path = UIBezierPath(arcCenter: center, radius: radius, startAngle: -.pi / 2, endAngle: .pi * 1.5, clockwise: true)
    for (stroke, end) in [(gray(1, 0.08), CGFloat(1)), (color, value)] {
        let layer = CAShapeLayer()
        layer.path = path.cgPath
        layer.fillColor = nil
        layer.strokeColor = stroke.cgColor
        layer.lineWidth = 15
        layer.lineCap = .round
        layer.strokeEnd = end
        layer.isHidden = end == 0
        view.layer.addSublayer(layer)
        guard stroke == color else { continue }
        let draw = CABasicAnimation(keyPath: "strokeEnd")
        draw.fromValue = 0
        draw.duration = 1.3
        draw.timingFunction = CAMediaTimingFunction(controlPoints: 0.2, 0.9, 0.2, 1)
        layer.add(draw, forKey: "draw")
    }
}

/// Slowly drifting soft light blobs behind the glass.
func backdrop(_ frame: CGRect) -> UIView {
    let view = UIView(frame: frame)
    view.backgroundColor = .black
    for (i, white) in [CGFloat(0.34), 0.22, 0.16].enumerated() {
        let blob = CAGradientLayer()
        blob.type = .radial
        blob.colors = [gray(white).cgColor, gray(white, 0).cgColor]
        blob.startPoint = CGPoint(x: 0.5, y: 0.5)
        blob.endPoint = CGPoint(x: 1, y: 1)
        blob.frame = CGRect(x: CGFloat(i) * 110 - 160, y: CGFloat(i) * 230 - 140, width: 460, height: 460)
        let drift = CABasicAnimation(keyPath: "position")
        drift.byValue = CGPoint(x: i == 1 ? -150 : 130, y: 90)
        drift.duration = 9 + Double(i) * 3
        drift.autoreverses = true
        drift.repeatCount = .infinity
        drift.isRemovedOnCompletion = false
        blob.add(drift, forKey: "drift")
        view.layer.addSublayer(blob)
    }
    return view
}
