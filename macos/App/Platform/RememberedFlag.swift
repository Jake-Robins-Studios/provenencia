import Foundation
import Observation

/// One on-or-off choice the researcher made, kept after quit in `UserDefaults`. Read once when the
/// flag is made (an absent key reads `default`); every set is written through. Observed.
@MainActor
@Observable
final class RememberedFlag {
    private let key: String
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var stored: Bool

    var value: Bool {
        get {
            access(keyPath: \.value)
            return stored
        }
        set {
            withMutation(keyPath: \.value) {
                stored = newValue
                defaults.set(newValue, forKey: key)
            }
        }
    }

    init(key: String, default defaultValue: Bool = false, defaults: UserDefaults = .standard) {
        self.key = key
        self.defaults = defaults
        stored = defaults.object(forKey: key) == nil ? defaultValue : defaults.bool(forKey: key)
    }
}
