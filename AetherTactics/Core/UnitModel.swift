import Foundation

enum Team {
    case player
    case enemy
}

enum UnitClass {
    case vanguard       // Tank / Melee
    case arcanist       // Ranged / Support
    case skeletonMinion // Musuh standar
    case shadowAssassin // Musuh cepat, high damage, HP rendah
    case necroMage      // Musuh ranged magic (Range 3)
    case golemBoss      // Final Boss Lantai 5
}

enum ActiveSkillSlot {
    case skill1
    case skill2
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
    
    // Sistem Level Up & Progression
    var level: Int = 1
    var currentXP: Int = 0
    let xpThreshold: Int = 100
    var pendingLevelUps: Int = 0
    var hasUnlockedSkill2: Bool = false
    var hasUnlockedPassive: Bool = false
    
    var isAlive: Bool { currentHP > 0 }
    
    var roleTag: String {
        switch unitClass {
        case .vanguard: return "MELEE TANK"
        case .arcanist: return "RANGED MAGE"
        case .skeletonMinion: return "SKELETON"
        case .shadowAssassin: return "ASSASSIN"
        case .necroMage: return "NECROMANCER"
        case .golemBoss: return "OVERLORD BOSS"
        }
    }
    
    func skillTitle(slot: ActiveSkillSlot) -> String {
        switch (unitClass, slot) {
        case (.vanguard, .skill1): return "SHIELD BASH (2 AP)"
        case (.vanguard, .skill2): return "IRON CLEAVE (2 AP)"
        case (.arcanist, .skill1): return "AETHER MEND (2 AP)"
        case (.arcanist, .skill2): return "CHAIN BOLT (2 AP)"
        default: return ""
        }
    }
    
    func skillRange(slot: ActiveSkillSlot) -> Int {
        switch (unitClass, slot) {
        case (.vanguard, .skill1): return 1
        case (.vanguard, .skill2): return 1
        case (.arcanist, .skill1): return 4
        case (.arcanist, .skill2): return 4
        default: return 0
        }
    }
    
    func skillDescription(slot: ActiveSkillSlot) -> String {
        switch (unitClass, slot) {
        case (.vanguard, .skill1):
            return "Range 1: Deals 25 DMG & knocks foe back 1 tile (+20 DMG into wall/trap)."
        case (.vanguard, .skill2):
            return "Range 1 AoE: Strikes ALL adjacent foes for \(attackDamage) DMG & heals +15 HP."
        case (.arcanist, .skill1):
            return "Range 4: Restores +35 HP to any ally within 4 tiles."
        case (.arcanist, .skill2):
            return "Range 4 Chain: Deals \(attackDamage + 10) DMG & arcs 25 DMG to 1 nearby foe."
        default:
            return ""
        }
    }
    
    var statUpgradePreview: String {
        switch unitClass {
        case .vanguard: return "+30 Max HP & +8 ATK"
        case .arcanist: return "+12 ATK & +15 Max HP"
        default: return ""
        }
    }
    
    var skill2UnlockPreview: String {
        switch unitClass {
        case .vanguard: return "Unlock IRON CLEAVE (AoE + Heal)"
        case .arcanist: return "Unlock CHAIN BOLT (2-Target Arc)"
        default: return ""
        }
    }
    
    var passiveUnlockPreview: String {
        switch unitClass {
        case .vanguard: return "THORNS ARMOR: Reflects 12 DMG to melee attackers"
        case .arcanist: return "AETHER SIPHON: Gains +1 AP upon defeating an enemy"
        default: return ""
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
    
    func gainXP(_ amount: Int) {
        guard team == .player, isAlive else { return }
        currentXP += amount
        while currentXP >= xpThreshold {
            currentXP -= xpThreshold
            level += 1
            pendingLevelUps += 1
        }
    }
    
    func applyStatUpgrade() {
        if unitClass == .vanguard {
            maxHP += 30
            currentHP = min(maxHP, currentHP + 30)
            attackDamage += 8
        } else if unitClass == .arcanist {
            attackDamage += 12
            maxHP += 15
            currentHP = min(maxHP, currentHP + 15)
        }
        pendingLevelUps = max(0, pendingLevelUps - 1)
    }
    
    func applySkill2Unlock() {
        hasUnlockedSkill2 = true
        maxHP += 10
        currentHP = min(maxHP, currentHP + 10)
        pendingLevelUps = max(0, pendingLevelUps - 1)
    }
    
    func applyPassiveUnlock() {
        hasUnlockedPassive = true
        maxHP += 10
        currentHP = min(maxHP, currentHP + 10)
        pendingLevelUps = max(0, pendingLevelUps - 1)
    }
    
    func regenerateTurnAP() {
        currentAP = min(maxAP, currentAP + apPerTurn)
    }
    
    func resetFloorAP() {
        currentAP = apPerTurn
    }
}
