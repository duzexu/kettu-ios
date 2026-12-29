import KettuKit
import SwiftUI

/// Opens or closes a part of the thread where it was tapped: the row stays under the finger, it grows
/// or shrinks at its lower edge, and what is below moves along in the same motion. Everything in the
/// thread that opens goes through here. Outside a thread, as in a sheet, it only animates the change.
struct OpenInPlace: Equatable {
  /// One motion for all of it: quick to start, with no bounce.
  static let motion = Animation.smooth(duration: 0.32)
  /// By when `motion` has come to rest.
  static let rest = 0.5

  fileprivate var row: RowGlide?
  fileprivate var list: ThreadListScroller?
  fileprivate var reduceMotion = false

  func callAsFunction(_ change: () -> Void) {
    list?.holdForOpening(gliding: !reduceMotion)
    if reduceMotion {
      // The tap brings an animation of its own, which would still move the row's line.
      var still = Transaction()
      still.disablesAnimations = true
      return withTransaction(still, change)
    }
    withAnimation(Self.motion) {
      row?.start()
      change()
    }
  }

  static func == (a: Self, b: Self) -> Bool {
    a.row === b.row && a.list === b.list && a.reduceMotion == b.reduceMotion
  }
}

extension EnvironmentValues {
  @Entry var openInPlace = OpenInPlace()
}

/// The way of a row of the thread to a new height.
private final class RowGlide {
  /// One further each time the row opens or closes. The animation runs from where it is to here.
  @KettuTracked private(set) var goal = 0.0
  let height = RowHeight()

  func start() {
    height.start()
    goal += 1
  }
}

/// What a row shows now, kept by its layout, and where its way to a new height started.
private nonisolated final class RowHeight: @unchecked Sendable {
  var now: (place: Double, height: CGFloat) = (0, 0)
  private var from: (place: Double, height: CGFloat) = (0, 0)

  func start() { from = now }

  /// The height at `place` on the way to `goal`, where the content is `natural` high.
  func at(_ place: Double, goal: Double, natural: CGFloat) -> CGFloat {
    guard place < goal, goal > from.place else { return natural }
    let done = max(0, (place - from.place) / (goal - from.place))
    return max(0, from.height + (natural - from.height) * done)
  }
}

extension View {
  /// Gives a row of the thread's list its `openInPlace`. The list takes a row's new height at once
  /// and never animates it, so the row itself says its height on the way, frame by frame.
  func opensInPlace(in list: ThreadListScroller) -> some View { modifier(OpensInPlace(list: list)) }
}

private struct OpensInPlace: ViewModifier {
  let list: ThreadListScroller
  @State private var row = RowGlide()
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func body(content: Content) -> some View {
    observingReads {
      let goal = row.goal
      Group {
        if #available(iOS 16.0, *) {
          GlideLayout(place: goal, goal: goal, height: row.height) {
            if #available(iOS 17.0, *) {
              content.geometryGroup()
            } else {
              content.compositingGroup()
            }
          }
        } else {
          content.compositingGroup()
            .modifier(LegacyGlideLayout(place: goal, goal: goal, height: row.height))
        }
      }
      .clipShape(GlideClip(place: goal, goal: goal))
      // The list centers what is shorter than its cell.
      .frame(maxHeight: .infinity, alignment: .top)
      .environment(\.openInPlace, OpenInPlace(row: row, list: list, reduceMotion: reduceMotion))
    }
  }
}

/// Lays its content out at its own height from the top, and is itself as high as the row is on its
/// way. At rest that is the content's height.
@available(iOS 16.0, *)
private nonisolated struct GlideLayout: Layout {
  var place: Double
  let goal: Double
  let height: RowHeight

  var animatableData: Double {
    get { place }
    set { place = newValue }
  }

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    guard let content = subviews.first else { return .zero }
    let size = content.sizeThatFits(ProposedViewSize(width: proposal.width, height: nil))
    return CGSize(width: size.width, height: height.at(place, goal: goal, natural: size.height))
  }

  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    height.now = (place, bounds.height)
    subviews.first?.place(at: bounds.origin, proposal: ProposedViewSize(width: bounds.width, height: nil))
  }
}

/// iOS 15 supplies the same animated place through a modifier. Measure the single live row
/// with unconstrained height, then give the table the height from the shared interpolation.
private struct LegacyGlideLayout: AnimatableModifier {
  var place: Double
  let goal: Double
  let height: RowHeight
  @State private var natural: CGFloat?

  var animatableData: Double {
    get { place }
    set { place = newValue }
  }

  private nonisolated struct Sample: Equatable, Sendable {
    let place: Double
    let height: CGFloat
  }

  func body(content: Content) -> some View {
    let place = place
    let shown = place < goal ? natural.map { height.at(place, goal: goal, natural: $0) } : nil
    content
      .fixedSize(horizontal: false, vertical: true)
      .kettuGeometry(for: CGFloat.self, of: \.size.height) { natural = $0 }
      .frame(height: shown, alignment: .topLeading)
      .kettuGeometry(for: Sample.self) {
        Sample(place: place, height: $0.size.height)
      } action: { sample in
        height.now = (sample.place, sample.height)
      }
  }
}

/// Hides what a row has not opened to yet. At rest it leaves room for what a card draws around itself.
private nonisolated struct GlideClip: Shape {
  var place: Double
  let goal: Double

  var animatableData: Double {
    get { place }
    set { place = newValue }
  }

  func path(in rect: CGRect) -> Path {
    Path(rect.insetBy(dx: -40, dy: place < goal ? 0 : -40))
  }
}
