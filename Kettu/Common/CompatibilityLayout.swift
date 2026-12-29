import KettuKit
import SwiftUI

/// The native layouts differ in how they size a long chip, fill the row, or align the last line.
/// Keep their proposals and placement unchanged wherever Layout is available.
struct KettuFlow<Content: View>: View {
  enum Style {
    case wrap, bot, market, inbox, filters
    case attachments(fallbackWidth: CGFloat)
  }

  let style: Style
  let spacing: CGFloat
  let lineSpacing: CGFloat
  let content: Content

  init(
    _ style: Style = .wrap, spacing: CGFloat = 6, lineSpacing: CGFloat? = nil, @ViewBuilder content: () -> Content
  ) {
    self.style = style
    self.spacing = spacing
    self.lineSpacing = lineSpacing ?? spacing
    self.content = content()
  }

  var body: some View {
    if #available(iOS 16.0, *) {
      switch style {
      case .wrap: WrapLayout(spacing: spacing, lineSpacing: lineSpacing) { content }
      case .bot: BotChipFlow(spacing: spacing) { content }
      case .market: MarketFlow(spacing: spacing) { content }
      case .inbox: InboxFlowChips(spacing: spacing, lineSpacing: lineSpacing) { content }
      case .filters: UsageWrap(spacing: spacing) { content }
      case .attachments(let fallback):
        TrailingWrapLayout(spacing: spacing, lineSpacing: lineSpacing, fallbackMaxWidth: fallback) { content }
      }
    } else {
      switch style {
      case .wrap:
        LegacyFlow(spacing: spacing, lineSpacing: lineSpacing) { content }
      case .bot:
        LegacyFlow(spacing: spacing, lineSpacing: spacing, fillsWidth: true) { content }
      case .market:
        LegacyFlow(spacing: spacing, lineSpacing: spacing, fillsWidth: true, natural: true) { content }
      case .inbox:
        LegacyFlow(spacing: spacing, lineSpacing: lineSpacing, fillsWidth: true, idealWidth: 340) { content }
      case .filters:
        LegacyFlow(spacing: spacing, lineSpacing: 0, fillsWidth: true) { content }
      case .attachments(let fallback):
        LegacyFlow(spacing: spacing, lineSpacing: lineSpacing, idealWidth: fallback, trailing: true) { content }
      }
    }
  }
}

private struct FlowSize: Equatable, Sendable {
  let id: Namespace.ID
  let size: CGSize
}

private struct FlowSizes: PreferenceKey {
  static var defaultValue: [FlowSize] { [] }
  static func reduce(value: inout [FlowSize], nextValue: () -> [FlowSize]) {
    value.append(contentsOf: nextValue())
  }
}

private struct FlowPlacement {
  var itemWidth: CGFloat?
  var natural = false
  var points: [Namespace.ID: CGPoint] = [:]
}

private extension EnvironmentValues {
  @Entry var kettuFlowPlacement = FlowPlacement()
}

extension View {
  /// Apply to each individual chip, inside its ForEach or conditional.
  @ViewBuilder func kettuFlowItem() -> some View {
    if #available(iOS 16.0, *) {
      self
    } else {
      modifier(LegacyFlowItem())
    }
  }
}

/// Measure the displayed item in place. The namespace follows SwiftUI identity across reordering.
private struct LegacyFlowItem: ViewModifier {
  @Namespace private var id
  @Environment(\.kettuFlowPlacement) private var placement

  func body(content: Content) -> some View {
    let point = placement.points[id] ?? .zero
    content
      .fixedSize(horizontal: placement.natural, vertical: true)
      .frame(width: placement.itemWidth, alignment: .leading)
      .background {
        GeometryReader { proxy in
          Color.clear.preference(key: FlowSizes.self, value: [FlowSize(id: id, size: proxy.size)])
        }
        .allowsHitTesting(false)
      }
      .alignmentGuide(.leading) { $0[.leading] - point.x }
      .alignmentGuide(.top) { $0[.top] - point.y }
  }
}

private struct LegacyFlow<Content: View>: View {
  let spacing: CGFloat
  let lineSpacing: CGFloat
  var fillsWidth = false
  var natural = false
  var idealWidth: CGFloat? = nil
  var trailing = false
  @ViewBuilder var content: Content

  var body: some View {
    LegacyMeasuredItems(
      spacing: spacing, fillsWidth: fillsWidth, natural: natural, idealWidth: idealWidth, positions: positions
    ) { content }
  }

  private func positions(_ limit: CGFloat, _ sizes: [CGSize]) -> [CGPoint] {
    if trailing {
      return SentAttachmentsLayout.trailingRowFrames(
        itemSizes: sizes, maxWidth: limit, spacing: spacing, lineSpacing: lineSpacing
      ).frames.map(\.origin)
    }
    var x: CGFloat = 0
    var y: CGFloat = 0
    var line: CGFloat = 0
    return sizes.map { size in
      if x > 0 && x + size.width > limit {
        x = 0
        y += line + lineSpacing
        line = 0
      }
      let point = CGPoint(x: x, y: y)
      x += size.width + spacing
      line = max(line, size.height)
      return point
    }
  }
}

/// On iOS 15 the enclosing layout supplies the width proposal and the origins in display order.
/// Mark each item with kettuFlowItem() to keep its identity, gestures and state during reflow.
struct LegacyMeasuredItems<Content: View>: View {
  let spacing: CGFloat
  var fillsWidth = true
  var natural = false
  var idealWidth: CGFloat? = nil
  var itemWidth: (CGFloat, Int) -> CGFloat? = { _, _ in nil }
  let positions: (CGFloat, [CGSize]) -> [CGPoint]
  @ViewBuilder var content: Content
  @State private var items: [FlowSize] = []
  @State private var width: CGFloat?

  // A layout can supply its own fallback width instead of using one natural row.
  private var unconstrainedWidth: CGFloat {
    if let idealWidth { return idealWidth }
    return items.reduce(0) { $0 + $1.size.width } + CGFloat(max(0, items.count - 1)) * spacing
  }

  var body: some View {
    let limit = width ?? idealWidth ?? .infinity
    let origins = positions(limit, items.map(\.size))
    let points = Dictionary(zip(items.map(\.id), origins), uniquingKeysWith: { _, last in last })
    ZStack(alignment: .topLeading) {
      // A lower-priority probe receives the parent's offer without widening a compact row.
      Color.clear.frame(idealWidth: unconstrainedWidth, maxHeight: 0)
        .kettuGeometry(for: CGFloat.self, of: { $0.size.width }) { width = $0 }
        .layoutPriority(fillsWidth ? 0 : -1)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
      content
    }
    .environment(
      \.kettuFlowPlacement,
      FlowPlacement(itemWidth: itemWidth(limit, items.count), natural: natural, points: points)
    )
    .onPreferenceChange(FlowSizes.self) { sizes in items = sizes }
    .transformPreference(FlowSizes.self) { $0.removeAll() }
  }
}

/// A short badge reports its own width. The flexible frame only limits the proposal to the label.
struct KettuWidthCap<Content: View>: View {
  let maxWidth: CGFloat
  @ViewBuilder let content: () -> Content

  var body: some View {
    if #available(iOS 16.0, *) {
      BadgeWidthLayout(maxWidth: maxWidth) { content() }
    } else {
      LegacyBadge(maxWidth: GeometrySafety.nonNegativeFinite(maxWidth), content: content())
    }
  }
}

private struct LegacyBadge<Content: View>: View {
  let maxWidth: CGFloat
  let content: Content
  @State private var size: CGSize?

  var body: some View {
    ZStack {
      content
        .kettuGeometry(for: CGSize.self, of: { $0.size }) { size = $0 }
        .frame(maxWidth: maxWidth)
        .layoutPriority(-1)
      if let size {
        Color.clear.frame(width: min(size.width, maxWidth), height: size.height)
          .allowsHitTesting(false).accessibilityHidden(true)
      }
    }
  }
}

@available(iOS 16.0, *)
private struct BadgeWidthLayout: Layout {
  let maxWidth: CGFloat

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    guard let child = subviews.first else { return .zero }
    let cap = GeometrySafety.nonNegativeFinite(maxWidth)
    let cappedWidth = GeometrySafety.cappedDimension(proposal.width, max: cap)
    let size = child.sizeThatFits(
      ProposedViewSize(width: cappedWidth, height: GeometrySafety.proposalWidth(proposal.height))
    )
    return CGSize(
      width: GeometrySafety.clamped(size.width, min: 0, max: cap),
      height: GeometrySafety.nonNegativeFinite(size.height)
    )
  }

  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    guard let child = subviews.first else { return }
    child.place(
      at: CGPoint(x: bounds.midX, y: bounds.midY),
      anchor: .center,
      proposal: ProposedViewSize(
        width: GeometrySafety.nonNegativeFinite(bounds.width),
        height: GeometrySafety.nonNegativeFinite(bounds.height)
      )
    )
  }
}

extension View {
  @ViewBuilder func kettuOpacityTransition() -> some View {
    if #available(iOS 16.0, *) {
      contentTransition(.opacity)
    } else {
      self
    }
  }

  @ViewBuilder func kettuNumericTransition() -> some View {
    if #available(iOS 16.0, *) {
      contentTransition(.numericText())
    } else {
      self
    }
  }
}

extension View {
  /// Keep this label whole before its neighbors. On iOS 15 the sizing copy is already fixed.
  /// Fixing the live label too would widen the row before it could choose a narrower candidate.
  @ViewBuilder func kettuFitLabel() -> some View {
    if #available(iOS 16.0, *) {
      fixedSize()
    } else {
      layoutPriority(1)
    }
  }
}

/// A two-candidate horizontal ViewThatFits. Use for rows with no appearance or focus callbacks.
/// The sizing copy only measures the first candidate. It never receives input or accessibility focus.
struct KettuHorizontalFit<Wide: View, Narrow: View>: View {
  @ViewBuilder var wide: Wide
  @ViewBuilder var narrow: Narrow

  var body: some View {
    if #available(iOS 16.0, *) {
      ViewThatFits(in: .horizontal) {
        wide
        narrow
      }
    } else {
      LegacyHorizontalChoices(count: 1) { _ in
        wide
      } content: { index in
        if index != nil { wide } else { narrow }
      }
    }
  }
}

/// Try display-only candidates in their original order. The final fallback is free to truncate or wrap.
struct KettuHorizontalChoices<Choice, Row: View, Fallback: View>: View {
  let choices: [Choice]
  @ViewBuilder let row: (Choice) -> Row
  @ViewBuilder let fallback: () -> Fallback

  var body: some View {
    if #available(iOS 16.0, *) {
      ViewThatFits(in: .horizontal) {
        ForEach(choices.indices, id: \.self) { index in row(choices[index]) }
        fallback()
      }
    } else {
      LegacyHorizontalChoices(count: choices.count) { index in
        row(choices[index])
      } content: { index in
        if let index { row(choices[index]) } else { fallback() }
      }
    }
  }
}

/// iOS 15 replacement for measuring two subviews with an unspecified proposal.
/// Only the enclosing page decides how to allocate the width and order the views.
struct LegacyMeasuredPair<First: View, Second: View, Content: View>: View {
  let spacing: CGFloat
  let first: First
  let second: Second
  @ViewBuilder let layout: (CGFloat, CGFloat, CGFloat) -> Content
  @State private var available: CGFloat?
  @State private var firstWidth: CGFloat?
  @State private var secondWidth: CGFloat?

  private var ideal: CGFloat? {
    guard let firstWidth, let secondWidth else { return nil }
    return firstWidth + spacing + secondWidth
  }

  var body: some View {
    ZStack(alignment: .leading) {
      Color.clear.frame(idealWidth: ideal, maxHeight: 0)
        .kettuGeometry(for: CGFloat.self, of: { $0.size.width }) { available = $0 }
        .layoutPriority(-1)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
      if let available, let firstWidth, let secondWidth {
        layout(available, firstWidth, secondWidth)
      } else {
        HStack(spacing: spacing) {
          first
          second
        }
      }
    }
    .background {
      HStack(spacing: spacing) {
        first.kettuGeometry(for: CGFloat.self, of: { $0.size.width }) { firstWidth = $0 }
        second.kettuGeometry(for: CGFloat.self, of: { $0.size.width }) { secondWidth = $0 }
      }
      .fixedSize()
      .hidden()
      .allowsHitTesting(false)
      .accessibilityHidden(true)
    }
  }
}
