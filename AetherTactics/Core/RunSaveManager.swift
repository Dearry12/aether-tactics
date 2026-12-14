import Foundation

struct SavedHeroData: Codable {
    let unitClassRaw: String
    let maxHP: Int
    let currentHP: Int
    let attackDamage: Int
    let level: Int
    let currentXP: Int
    let pendingLevelUps: Int
    let hasUnlockedSkill2: Bool
    let hasUnlockedPassive: Bool
    let hasUnlockedMastery: Bool?
}

struct SavedRunState: Codable {
    let currentFloor: Int
    let totalTurns: Int
    let isOverdrive: Bool
    let activeRelicRaws: [String]
    let heroes: [SavedHeroData]
    let savedGrid: GridMap?
}

final class RunSaveManager {
    static let shared = RunSaveManager()
    
    private let defaults = UserDefaults.standard
    private let saveKey = "aether_active_run_save"
    
    private init() {}
    
    func saveRun(_ state: SavedRunState) {
        if let encoded = try? JSONEncoder().encode(state) {
            defaults.set(encoded, forKey: saveKey)
        }
    }
    
    func loadSavedRun() -> SavedRunState? {
        guard let data = defaults.data(forKey: saveKey),
              let decoded = try? JSONDecoder().decode(SavedRunState.self, from: data) else {
            return nil
        }
        return decoded
    }
    
    func clearSavedRun() {
        defaults.removeObject(forKey: saveKey)
    }
}
