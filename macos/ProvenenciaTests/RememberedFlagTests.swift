import Foundation
import Observation
import Testing
@testable import Provenencia

@Suite
@MainActor
struct RememberedFlagTests {
    private func makeDefaults() -> UserDefaults {
        let suiteName = "RememberedFlagTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        return defaults
    }

    /// D-5: an absent key reads the default, a set is written through, and the set is observed.
    @Test func absentKeyReadsTheDefault() {
        let defaults = makeDefaults()
        #expect(!RememberedFlag(key: "k", defaults: defaults).value)

        let on = RememberedFlag(key: "k", default: true, defaults: defaults)
        #expect(on.value)
        on.value = false
        #expect(!RememberedFlag(key: "k", default: true, defaults: defaults).value)

        var fired = false
        withObservationTracking { _ = on.value } onChange: { fired = true }
        on.value = true
        #expect(fired)
    }
}
