// OwnedSlot.swift
// =====================================================================
// Where a session driver waits between being BUILT and being RUN (D-116).
//
// A session driver is a single-owner state machine: one flow builds it,
// subscribes to it, then plays it hand after hand, one awaited call at a time.
// It is not `Sendable` and must not become so — its methods run OFF the main
// actor on purpose (the producer never runs on the main thread, D-015), and
// nothing but its one owner may touch it.
//
// A table's view model builds the driver in its initializer and plays it in
// `run()`. In between it has to be kept somewhere, and a main-actor object's
// stored property belongs to the main actor: Swift 6 will not let such a value
// be handed to code that runs elsewhere — rightly, since nothing would stop the
// main actor from touching it meanwhile.
//
// This slot is the hand-over, and the compiler checks it. The driver goes in once
// (`sending`: whoever puts it in gives it up) and comes out once (`sending`: whoever
// takes it out is its only owner). `run()` takes it, and from there it is a local
// value passed on to the producer task — never again a property of anything. No
// `@unchecked Sendable`, no `nonisolated(unsafe)`: the lock is the standard
// library's `Mutex`, which is why this needs iOS 18.

import Synchronization

final class OwnedSlot<Value>: Sendable {
    private let slot: Mutex<Value?>

    /// Puts `value` in. The caller gives it up.
    init(_ value: sending Value) { slot = Mutex(Optional(value)) }

    /// Takes the value out, leaving the slot empty: the caller is now its only
    /// owner. Nil if it has been taken already.
    func take() -> sending Value? { slot.withLock { $0.take() } }
}
