import Foundation

final class RunStatsManager {
    static let shared = RunStatsManager()
    
    private let bestFloorKey = "aether_best_floor"
    private let clearsKey = "aether_dungeon_clears"
    private let killsKey = "aether_enemies_defeated"
    
    private init() {}
    
    var bestFloor: Int {
        get { max(1, UserDefaults.standard.integer(forKey: bestFloorKey)) }
        set {
            if newValue > bestFloor {
                UserDefaults.standard.set(newValue, forKey: bestFloorKey)
            }
        }
    }
    
    var dungeonClears: Int {
        get { UserDefaults.standard.integer(forKey: clearsKey) }
        set { UserDefaults.standard.set(newValue, forKey: clearsKey) }
    }
    
    var enemiesDefeated: Int {
        get { UserDefaults.standard.integer(forKey: killsKey) }
        set { UserDefaults.standard.set(newValue, forKey: killsKey) }
    }
    
    func recordFloorReached(_ floor: Int) {
        bestFloor = floor
    }
    
    func recordEnemyDefeated() {
        enemiesDefeated += 1
    }
    
    func recordDungeonClear() {
        dungeonClears += 1
        bestFloor = 5
    }
}
