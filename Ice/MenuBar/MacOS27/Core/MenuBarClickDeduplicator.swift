//
//  MenuBarClickDeduplicator.swift
//  Ice
//
// Modified for Sora Bar on 2026-12-05.

/// A physical click may reach both an AppKit status button and a global monitor.
/// Timestamp and event number identify the event without dropping rapid distinct clicks.
struct MenuBarClickDeduplicator {
    private struct Click: Equatable {
        let number: Int
        let timestamp: Double
    }

    private var recentClicks = [Click]()

    mutating func accept(number: Int, timestamp: Double) -> Bool {
        let click = Click(number: number, timestamp: timestamp)
        guard !recentClicks.contains(click) else {
            return false
        }
        recentClicks.append(click)
        if recentClicks.count > 64 {
            recentClicks.removeFirst()
        }
        return true
    }
}
