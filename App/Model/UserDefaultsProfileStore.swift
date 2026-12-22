import Foundation
import SkyWarsCore

final class UserDefaultsProfileStore: ProfileStore {
    private let defaults: UserDefaults
    private let key = "skywars.profile.v2"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load() -> PlayerProfile {
        guard let data = defaults.data(forKey: key),
              let profile = try? ProfileCoding.decode(data) else {
            return PlayerProfile()
        }
        return profile
    }

    func save(_ profile: PlayerProfile) {
        guard let data = try? ProfileCoding.encode(profile) else { return }
        defaults.set(data, forKey: key)
    }
}
