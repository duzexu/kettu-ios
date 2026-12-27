import Darwin

#if os(iOS)
  /// Durations passed between the app and KettuKit. Keep the native components on iOS 16+.
  public struct KettuDuration: Comparable, Hashable, Sendable {
    public let components: (seconds: Int64, attoseconds: Int64)

    @available(iOS 16.0, *)
    fileprivate init(_ duration: Duration) {
      components = duration.components
    }

    @available(iOS 16.0, *)
    fileprivate var native: Duration {
      Duration(secondsComponent: components.seconds, attosecondsComponent: components.attoseconds)
    }

    fileprivate init(nanoseconds: Int64) {
      let parts = nanoseconds.quotientAndRemainder(dividingBy: 1_000_000_000)
      components = (parts.quotient, parts.remainder * 1_000_000_000)
    }

    fileprivate var nanoseconds: Int64 {
      components.seconds * 1_000_000_000 + components.attoseconds / 1_000_000_000
    }

    public static let zero = Self(nanoseconds: 0)

    public static func seconds(_ value: Int) -> Self {
      if #available(iOS 16.0, *) { return Self(.seconds(value)) }
      return Self(nanoseconds: Int64(value) * 1_000_000_000)
    }

    public static func seconds(_ value: Double) -> Self {
      if #available(iOS 16.0, *) { return Self(.seconds(value)) }
      return Self(nanoseconds: Int64((value * 1_000_000_000).rounded()))
    }

    public static func milliseconds<T: BinaryInteger>(_ value: T) -> Self {
      if #available(iOS 16.0, *) { return Self(.milliseconds(value)) }
      return Self(nanoseconds: Int64(value) * 1_000_000)
    }

    public static func microseconds(_ value: Int) -> Self {
      if #available(iOS 16.0, *) { return Self(.microseconds(value)) }
      return Self(nanoseconds: Int64(value) * 1_000)
    }

    public func hash(into hasher: inout Hasher) {
      hasher.combine(components.seconds)
      hasher.combine(components.attoseconds)
    }

    public static func == (lhs: Self, rhs: Self) -> Bool { lhs.components == rhs.components }
    public static func < (lhs: Self, rhs: Self) -> Bool { lhs.components < rhs.components }

    public static func + (lhs: Self, rhs: Self) -> Self {
      if #available(iOS 16.0, *) { return Self(lhs.native + rhs.native) }
      return Self(nanoseconds: lhs.nanoseconds + rhs.nanoseconds)
    }

    public static func - (lhs: Self, rhs: Self) -> Self {
      if #available(iOS 16.0, *) { return Self(lhs.native - rhs.native) }
      return Self(nanoseconds: lhs.nanoseconds - rhs.nanoseconds)
    }

    public static func * (lhs: Self, rhs: Int) -> Self {
      if #available(iOS 16.0, *) { return Self(lhs.native * rhs) }
      return Self(nanoseconds: lhs.nanoseconds * Int64(rhs))
    }

    public static func / (lhs: Self, rhs: Self) -> Double {
      if #available(iOS 16.0, *) { return lhs.native / rhs.native }
      return Double(lhs.nanoseconds) / Double(rhs.nanoseconds)
    }
  }

  public struct KettuClock: Sendable {
    // A process-local origin lets the stored instant use the same representation on all systems.
    @available(iOS 16.0, *)
    fileprivate static let origin = ContinuousClock.now

    public struct Instant: Sendable, Comparable {
      fileprivate let offset: KettuDuration

      public static var now: Self {
        if #available(iOS 16.0, *) {
          return Self(offset: KettuDuration(KettuClock.origin.duration(to: .now)))
        }
        // Darwin's raw monotonic clock includes time asleep, unlike the uptime clock.
        return Self(offset: KettuDuration(nanoseconds: Int64(clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW))))
      }

      public static func < (lhs: Self, rhs: Self) -> Bool { lhs.offset < rhs.offset }

      public static func + (lhs: Self, rhs: KettuDuration) -> Self { Self(offset: lhs.offset + rhs) }
      public static func - (lhs: Self, rhs: KettuDuration) -> Self { Self(offset: lhs.offset - rhs) }
      public static func - (lhs: Self, rhs: Self) -> KettuDuration { lhs.offset - rhs.offset }
      public func duration(to other: Self) -> KettuDuration { other - self }
    }

    public static var now: Instant { .now }
    public init() {}
    public var now: Instant { .now }
  }
#else
  public typealias KettuDuration = Duration
  public typealias KettuClock = ContinuousClock
#endif

extension Task where Success == Never, Failure == Never {
  public static func kettuSleep(for duration: KettuDuration) async throws {
    #if os(iOS)
      if #available(iOS 16.0, *) {
        try await sleep(for: duration.native)
      } else {
        try await sleep(nanoseconds: UInt64(max(0, duration.nanoseconds)))
      }
    #else
      try await sleep(for: duration)
    #endif
  }

  public static func kettuSleep(until deadline: KettuClock.Instant) async throws {
    #if os(iOS)
      if #available(iOS 16.0, *) {
        try await sleep(until: KettuClock.origin + deadline.offset.native)
      } else {
        try await kettuSleep(for: deadline - .now)
      }
    #else
      try await sleep(until: deadline)
    #endif
  }
}
