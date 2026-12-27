import KettuKit
import SwiftUI

// CGPath is immutable once built, so sharing it across threads is safe.
nonisolated struct VectorShape: Shape, @unchecked Sendable {
  let path: CGPath
  let viewBox: CGRect

  func path(in rect: CGRect) -> Path {
    let scale = min(rect.width / viewBox.width, rect.height / viewBox.height)
    let transform = CGAffineTransform(translationX: rect.midX, y: rect.midY)
      .scaledBy(x: scale, y: scale)
      .translatedBy(x: -viewBox.midX, y: -viewBox.midY)
    return Path(path).applying(transform)
  }
}

/// Shared continuous corners, including the changing radii of the queue cards.
nonisolated struct KettuUnevenRoundedRectangle: InsettableShape {
  var topLeadingRadius: CGFloat = 0
  var bottomLeadingRadius: CGFloat = 0
  var bottomTrailingRadius: CGFloat = 0
  var topTrailingRadius: CGFloat = 0
  private(set) var borderInset: CGFloat = 0

  typealias RadiusPair = AnimatablePair<CGFloat, CGFloat>
  var animatableData: AnimatablePair<RadiusPair, RadiusPair> {
    get { .init(.init(topLeadingRadius, bottomLeadingRadius), .init(bottomTrailingRadius, topTrailingRadius)) }
    set {
      topLeadingRadius = newValue.first.first
      bottomLeadingRadius = newValue.first.second
      bottomTrailingRadius = newValue.second.first
      topTrailingRadius = newValue.second.second
    }
  }

  func inset(by amount: CGFloat) -> Self {
    var copy = self
    copy.borderInset += amount
    return copy
  }

  func path(in rect: CGRect) -> Path {
    if #available(iOS 16.0, *) {
      return UnevenRoundedRectangle(
        topLeadingRadius: topLeadingRadius, bottomLeadingRadius: bottomLeadingRadius,
        bottomTrailingRadius: bottomTrailingRadius, topTrailingRadius: topTrailingRadius
      ).inset(by: borderInset).path(in: rect)
    }
    guard rect.width > borderInset * 2, rect.height > borderInset * 2 else { return Path() }
    let box = rect.insetBy(dx: borderInset, dy: borderInset)
    let tl = max(0, topLeadingRadius - borderInset)
    let bl = max(0, bottomLeadingRadius - borderInset)
    let br = max(0, bottomTrailingRadius - borderInset)
    let tr = max(0, topTrailingRadius - borderInset)

    // Scale each corner of the system's unit-radius continuous path. Adjacent corners
    // share a short edge in proportion to their radii.
    func coordinate(_ value: CGFloat, from lower: CGFloat, to upper: CGFloat, start: CGFloat, end: CGFloat) -> CGFloat {
      guard start + end > 0 else {
        return value == Self.half ? (lower + upper) / 2 : value < Self.half ? lower : upper
      }
      let share = (upper - lower) / (start + end)
      if value == Self.half { return lower + start * share }
      if value < Self.half { return lower + min(value, share) * start }
      return upper - min(Self.half * 2 - value, share) * end
    }
    func point(_ p: CGPoint) -> CGPoint {
      let top = p.y < Self.half
      let left = p.x < Self.half
      return CGPoint(
        x: coordinate(p.x, from: box.minX, to: box.maxX, start: top ? tl : bl, end: top ? tr : br),
        y: coordinate(p.y, from: box.minY, to: box.maxY, start: left ? tl : tr, end: left ? bl : br))
    }
    var result = Path()
    Self.template.forEach { element in
      switch element {
      case .move(let p): result.move(to: point(p))
      case .line(let p): result.addLine(to: point(p))
      case .quadCurve(let p, let c): result.addQuadCurve(to: point(p), control: point(c))
      case .curve(let p, let c1, let c2): result.addCurve(to: point(p), control1: point(c1), control2: point(c2))
      case .closeSubpath: result.closeSubpath()
      }
    }
    return result
  }

  private static let half: CGFloat = 4
  private static let template = Path(
    roundedRect: CGRect(x: 0, y: 0, width: half * 2, height: half * 2), cornerRadius: 1, style: .continuous)
}
