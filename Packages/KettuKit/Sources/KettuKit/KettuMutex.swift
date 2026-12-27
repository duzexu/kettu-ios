import Foundation
import Synchronization
import os

/// Provides the same synchronous critical section on iOS 15–17, where Mutex is unavailable.
/// Each instance owns exactly one storage object, including when captured by several tasks.
public final class KettuMutex<Value>: Sendable {
  private let storage: any Storage<Value>

  public init(_ value: sending Value) {
    if #available(iOS 18.0, *) {
      storage = Native(value)
    } else {
      storage = Legacy(value)
    }
  }

  public func withLock<Result, E: Error>(
    _ body: (inout sending Value) throws(E) -> sending Result
  ) throws(E) -> sending Result {
    try storage.withLock(body)
  }
}

private protocol Storage<Value>: Sendable {
  associatedtype Value
  func withLock<Result, E: Error>(
    _ body: (inout sending Value) throws(E) -> sending Result
  ) throws(E) -> sending Result
}

@available(iOS 18.0, *)
private final class Native<Value>: Storage {
  private let lock: Mutex<Value>

  init(_ value: sending Value) { lock = Mutex(value) }

  func withLock<Result, E: Error>(
    _ body: (inout sending Value) throws(E) -> sending Result
  ) throws(E) -> sending Result {
    try lock.withLock(body)
  }
}

// Only the lock holder can access the value. Keep the same transfer boundaries as Mutex.
private final class Legacy<Value>: Storage, @unchecked Sendable {
  private let lock = NSLock()
  private var value: Value

  init(_ value: sending Value) { self.value = value }

  func withLock<Result, E: Error>(
    _ body: (inout sending Value) throws(E) -> sending Result
  ) throws(E) -> sending Result {
    lock.lock()
    defer { lock.unlock() }
    return try body(&value)
  }
}

/// Keep one address for the unfair lock even when the handle crosses task boundaries.
public struct KettuUnfairLock<State: Sendable>: Sendable {
  private let storage: any UnfairStorage<State>

  public init(initialState: State) {
    if #available(iOS 16.0, *) {
      storage = OSAllocatedUnfairLock(initialState: initialState)
    } else {
      storage = LegacyUnfairStorage(initialState)
    }
  }

  public func withLock<Result: Sendable>(_ body: @Sendable (inout State) throws -> Result) rethrows -> Result {
    try storage.withLock(body)
  }
}

private protocol UnfairStorage<State>: Sendable {
  associatedtype State
  func withLock<Result: Sendable>(_ body: @Sendable (inout State) throws -> Result) rethrows -> Result
}

@available(iOS 16.0, *)
extension OSAllocatedUnfairLock: UnfairStorage {}

private final class LegacyUnfairStorage<State: Sendable>: UnfairStorage, @unchecked Sendable {
  private let lock = UnsafeMutablePointer<os_unfair_lock>.allocate(capacity: 1)
  private var state: State

  init(_ state: State) {
    self.state = state
    lock.initialize(to: os_unfair_lock())
  }

  deinit {
    lock.deinitialize(count: 1)
    lock.deallocate()
  }

  func withLock<Result: Sendable>(_ body: @Sendable (inout State) throws -> Result) rethrows -> Result {
    os_unfair_lock_lock(lock)
    defer { os_unfair_lock_unlock(lock) }
    return try body(&state)
  }
}
