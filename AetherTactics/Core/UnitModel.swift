import Foundation

enum Team {
    case player
    case enemy
}

enum UnitClass {
    case vanguard       // Tank / Melee
    case arcanist       // Ranged / Support
    case skeletonMinion // Musuh Lantai 1-2
    case golemBoss      // Boss Lantai 3
}

final class UnitModel: Identifiable {
    let id = UUID()
    let name: String
    let team: Team
    let unitClass: UnitClass
    var coord: GridCoord
    
    var maxHP: Int
    var currentHP: Int
    
    // Sistem Simpan AP (AP Banking)
    let maxAP: Int = 5
    let apPerTurn: Int = 3
    var currentAP: Int
    
    var attackRange: Int
    var attackDamage: Int
    
    var isAlive: Bool { currentHP > 0 }
    
    var roleTag: String {
        switch unitClass {
        case .vanguard: return "MELEE TANK"
        case .arcanist: return "RANGED SUPPORT"
        case .skeletonMinion: return "DUNGEON FOE"
        case .golemBoss: return "FLOOR BOSS"
        }
    }
    
    var skillTitle: String {
        switch unitClass {
        case .vanguard: return "SHIELD BASH (2 AP)"
        case .arcanist: return "AETHER MEND (2 AP)"
        default: return ""
        }
    }
    
    var skillRange: Int {
        switch unitClass {
        case .vanguard: return 1
        case .arcanist: return 4
        default: return 0
        }
    }
    
    var skillDescription: String {
        switch unitClass {
        case .vanguard:
            return "Range 1: Deals 25 DMG & knocks target back 1 tile (+20 DMG if slammed into wall/trap)."
        case .arcanist:
            return "Range 4: Restores +35 HP to any ally within 4 tiles."
        default:
            return ""
        }
    }
    
    init(name: String, team: Team, unitClass: UnitClass, coord: GridCoord, maxHP: Int, initialAP: Int = 3, attackRange: Int, attackDamage: Int) {
        self.name = name
        self.team = team
        self.unitClass = unitClass
        self.coord = coord
        self.maxHP = maxHP
        self.currentHP = maxHP
        self.currentAP = min(maxAP, initialAP)
        self.attackRange = attackRange
        self.attackDamage = attackDamage
    }
    
    /// Menyimpan sisa AP dari giliran sebelumnya dan menambah +3 AP (maksimal 5 AP)
    func regenerateTurnAP() {
        currentAP = min(maxAP, currentAP + apPerTurn)
    }
    
    /// Reset ke 3 AP awal saat memulai lantai baru
    func resetFloorAP() {
        currentAP = apPerTurn
    }
}
