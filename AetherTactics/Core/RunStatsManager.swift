import Foundation

final class RunStatsManager {
    static let shared = RunStatsManager()
    
    private let defaults = UserDefaults.standard
    private let highestFloorKey = "aether_highest_floor"
    private let totalEnemiesKey = "aether_total_enemies"
    private let dungeonClearsKey = "aether_dungeon_clears"
    private let overdriveClearsKey = "aether_overdrive_clears"
    private let bestRankKey = "aether_best_rank"
    
    private init() {}
    
    var highestFloor: Int {
        max(1, defaults.integer(forKey: highestFloorKey))
    }
    
    var totalEnemiesDefeated: Int {
        defaults.integer(forKey: totalEnemiesKey)
    }
    
    var dungeonClears: Int {
        defaults.integer(forKey: dungeonClearsKey)
    }
    
    var overdriveClears: Int {
        defaults.integer(forKey: overdriveClearsKey)
    }
    
    var isOverdriveUnlocked: Bool {
        dungeonClears >= 1
    }
    
    var bestRank: String {
        defaults.string(forKey: bestRankKey) ?? "-"
    }
    
    func recordFloorReached(_ floor: Int) {
        if floor > highestFloor {
            defaults.set(floor, forKey: highestFloorKey)
        }
    }
    
    func recordEnemyDefeated() {
        defaults.set(totalEnemiesDefeated + 1, forKey: totalEnemiesKey)
    }
    
    func recordDungeonClear(isOverdrive: Bool, rank: String) {
        defaults.set(dungeonClears + 1, forKey: dungeonClearsKey)
        if isOverdrive {
            defaults.set(overdriveClears + 1, forKey: overdriveClearsKey)
        }
        let rankPriority = ["S": 3, "A": 2, "B": 1, "-": 0]
        let currentScore = rankPriority[bestRank] ?? 0
        let newScore = rankPriority[rank] ?? 0
        if newScore > currentScore {
            defaults.set(rank, forKey: bestRankKey)
        }
    }
}
