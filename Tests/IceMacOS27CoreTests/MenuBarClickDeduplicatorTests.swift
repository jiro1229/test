import Testing
@testable import IceMacOS27Core

@Suite("Physical menu bar clicks")
struct MenuBarClickDeduplicatorTests {
    @Test("A button and global monitor observing one click toggle only once")
    func duplicateDelivery() {
        var clicks = MenuBarClickDeduplicator()
        var toggles = 0
        for _ in 0..<2 where clicks.accept(number: 42, timestamp: 100) {
            toggles += 1
        }
        #expect(toggles == 1)
    }

    @Test("A delayed monitor callback is ignored even after a newer click")
    func delayedDelivery() {
        var clicks = MenuBarClickDeduplicator()
        let accepted1 = clicks.accept(number: 42, timestamp: 100)
        #expect(accepted1)
        let accepted2 = clicks.accept(number: 43, timestamp: 101)
        #expect(accepted2)
        let accepted3 = clicks.accept(number: 42, timestamp: 100)
        #expect(!accepted3)
    }

    @Test("Fast distinct clicks are retained rather than time-debounced")
    func rapidClicks() {
        var clicks = MenuBarClickDeduplicator()
        let accepted4 = clicks.accept(number: 42, timestamp: 100)
        #expect(accepted4)
        let accepted5 = clicks.accept(number: 43, timestamp: 100.001)
        #expect(accepted5)
    }

    @Test("Zero or reused event numbers still distinguish later clicks")
    func reusedNumber() {
        var clicks = MenuBarClickDeduplicator()
        let accepted6 = clicks.accept(number: 0, timestamp: 100)
        #expect(accepted6)
        let accepted7 = clicks.accept(number: 0, timestamp: 100)
        #expect(!accepted7)
        let accepted8 = clicks.accept(number: 0, timestamp: 101)
        #expect(accepted8)
    }

    @Test("Alternating button and empty-space clicks stay responsive")
    func repeatedClicks() {
        var clicks = MenuBarClickDeduplicator()
        var isShown = false
        for number in 1...1_000 {
            if clicks.accept(number: number, timestamp: Double(number)) { isShown.toggle() }
            if clicks.accept(number: number, timestamp: Double(number)) { isShown.toggle() }
            #expect(isShown == (number % 2 == 1))
        }
    }
}
