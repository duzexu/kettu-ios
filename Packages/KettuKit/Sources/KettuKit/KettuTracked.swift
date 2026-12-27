import Combine
import Observation

/// One property, one value. On iOS 17+ SwiftUI tracks reads through its own registrar.
/// Earlier views can subscribe to the projected publisher for just this property.
@MainActor
@propertyWrapper
public final class KettuTracked<Value> {
  private var value: Value
  private let changed: (Value, Value) -> Bool
  private let observation: any PropertyObservation

  private init(_ value: Value, changed: @escaping (Value, Value) -> Bool) {
    self.value = value
    self.changed = changed
    if #available(iOS 17.0, *) {
      observation = ObservationRegistrar()
    } else {
      observation = ObservableObjectPublisher()
    }
  }

  public convenience init(wrappedValue: Value) {
    self.init(wrappedValue) { _, _ in true }
  }

  public convenience init(wrappedValue: Value) where Value: Equatable {
    self.init(wrappedValue, changed: { $0 != $1 })
  }

  public var projectedValue: ObservableObjectPublisher? {
    observation as? ObservableObjectPublisher
  }

  public var wrappedValue: Value {
    get {
      if #available(iOS 17.0, *), let registrar = observation as? ObservationRegistrar {
        registrar.access(self, keyPath: \.wrappedValue)
      } else if let publisher = projectedValue {
        KettuReadTracking.record(publisher)
      }
      return value
    }
    set {
      guard changed(value, newValue) else {
        value = newValue
        return
      }
      if #available(iOS 17.0, *), let registrar = observation as? ObservationRegistrar {
        registrar.withMutation(of: self, keyPath: \.wrappedValue) { value = newValue }
      } else {
        projectedValue?.send()
        value = newValue
      }
    }
    _modify {
      if #available(iOS 17.0, *), let registrar = observation as? ObservationRegistrar {
        registrar.access(self, keyPath: \.wrappedValue)
        registrar.willSet(self, keyPath: \.wrappedValue)
        defer { registrar.didSet(self, keyPath: \.wrappedValue) }
        yield &value
      } else {
        if let publisher = projectedValue { KettuReadTracking.record(publisher) }
        projectedValue?.send()
        yield &value
      }
    }
  }
}

@available(iOS 17.0, *)
extension KettuTracked: Observable {}

// A stored property cannot have a conditional platform availability.
private protocol PropertyObservation {}
@available(iOS 17.0, *)
extension ObservationRegistrar: PropertyObservation {}
extension ObservableObjectPublisher: PropertyObservation {}

/// A single synchronous read of derived UI state. Keep only the read dependencies,
/// and deliver the first will-change event before the property is written.
@MainActor
public final class KettuReadTracking {
  private final class Reads {
    var publishers: [ObjectIdentifier: ObservableObjectPublisher] = [:]
  }

  private static var current: Reads?
  private var subscription: AnyCancellable?

  public init() {}

  fileprivate static func record(_ publisher: ObservableObjectPublisher) {
    current?.publishers[ObjectIdentifier(publisher)] = publisher
  }

  public func read<Value>(_ make: () -> Value, onChange: @escaping @Sendable () -> Void) -> Value {
    if #available(iOS 17.0, *) {
      return withObservationTracking(make, onChange: onChange)
    }
    // A nested derived value owns its inputs. Its parent observes the derived result.
    let outer = Self.current
    let reads = Reads()
    Self.current = reads
    let result = make()
    Self.current = outer
    subscription = Publishers.MergeMany(reads.publishers.values)
      .first()
      .sink { onChange() }
    return result
  }
}
