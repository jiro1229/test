import Testing
@testable import IceMacOS27Core

@Suite("Pending menu-bar presentations")
struct PresentationRequestTests {
    @Test("A slow cache refresh cannot reopen a dismissed panel")
    func dismissWhileRefreshing() {
        var requests = PresentationRequest()
        let refresh = requests.begin()
        requests.invalidate()
        #expect(!requests.accepts(refresh, isCancelled: false))
    }

    @Test("Switching sections or displays makes the first request obsolete")
    func switchSection() {
        var requests = PresentationRequest()
        let hidden = requests.begin()
        let alwaysHidden = requests.begin()
        #expect(!requests.accepts(hidden, isCancelled: false))
        #expect(requests.accepts(alwaysHidden, isCancelled: false))
    }

    @Test("A cancelled task cannot present even if it was the latest request")
    func cancellation() {
        var requests = PresentationRequest()
        let request = requests.begin()
        #expect(!requests.accepts(request, isCancelled: true))
    }

    @Test("A fresh click after dismissal can show the panel")
    func reopen() {
        var requests = PresentationRequest()
        let old = requests.begin()
        requests.invalidate()
        let new = requests.begin()
        #expect(!requests.accepts(old, isCancelled: false))
        #expect(requests.accepts(new, isCancelled: false))
    }

    @Test("Rapid toggles never accept an earlier queued concealment snapshot")
    func repeatedToggles() {
        var requests = PresentationRequest()
        var pending = [UInt64]()
        for _ in 0..<1_000 {
            pending.append(requests.begin())
        }
        for request in pending.dropLast() {
            #expect(!requests.accepts(request, isCancelled: false))
        }
        if let latest = pending.last {
            #expect(requests.accepts(latest, isCancelled: false))
            requests.invalidate()
            #expect(!requests.accepts(latest, isCancelled: false))
        }
    }
}
