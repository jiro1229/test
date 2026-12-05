//
//  PresentationRequest.swift
//  Ice
//
// Modified for Sora Bar on 2026-12-05.

/// Invalidates asynchronous UI work when a newer presentation or dismissal wins.
struct PresentationRequest {
    private var generation: UInt64 = 0

    mutating func begin() -> UInt64 {
        generation &+= 1
        return generation
    }

    mutating func invalidate() {
        generation &+= 1
    }

    func accepts(_ request: UInt64, isCancelled: Bool) -> Bool {
        generation == request && !isCancelled
    }
}
