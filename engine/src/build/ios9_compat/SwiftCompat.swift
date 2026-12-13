// What Flutter's Swift code uses that Swift 5.6, the last compiler with 32-bit
// iOS support, does not have. Compiled into each Swift module for 32-bit iOS.

import Foundation

extension NSLock {
  func withLock<R>(_ body: () throws -> R) rethrows -> R {
    lock()
    defer { unlock() }
    return try body()
  }
}

// Swift 5.6 rejects @objc protocols that refine the real one.
typealias Sendable = Any
