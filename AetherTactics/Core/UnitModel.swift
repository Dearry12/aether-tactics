import Foundation

enum Team: String, Codable {
    case player
    case enemy
}

enum UnitClass: String, CaseIterable, Codable {
    case vanguard = "Vanguard"
    case arcanist = "Arcanist"
    case shadowblade = "Shadowblade"
    case skeletonMinion = "Skeleton"
    case shadowAssassin = "Assassin"
    case necroMage = "Necromancer"
    case golemBoss = "Overlord Golem"
}

enum ActiveSkillSlot {
    case skill1
    case skill2
}

enum DuoSynergy: String {
    case stormBastion = "STORM BASTION"
    case bloodFlank = "BLOOD FLANK"
    case toxicConduit = "TOXIC CONDUIT"
    case tacticalSquad = "TACTICAL SQUAD"
    
    static func resolve(for classes: [UnitClass]) -> DuoSynergy {
        let set = Set(classes)
        if set.contains(.vanguard) && set.contains(.arcanist) {
            return .stormBastion
        } else if set.contains(.vanguard) && set.contains(.shadowblade) {
            return .bloodFlank
        } else if set.contains(.arcanist) && set.contains(.shadowblade) {
            return .toxicConduit
        }
        return .tacticalSquad
    }
    
    var menuBannerText: String {
        switch self {
        case .stormBastion:
            return "DUO [STORM BASTION]: Bash inflicts ⚡SHOCK!"
        case .bloodFlank:
            return "DUO [BLOOD FLANK]: Flanking Crits heal +8 HP!"
        case .toxicConduit:
            return "DUO [TOXIC CONDUIT]: Resonance deals 38 AoE!"
        case .tacticalSquad:
            return "DUO: Balanced Tactical Squad"
        }
    }
    
    var hudSummary: String {
        switch self {
        case .stormBastion:
            return "Duo [STORM BASTION]: Shield Bash inflicts ⚡SHOCK."
        case .bloodFlank:
            return "Duo [BLOOD FLANK]: Flanking Crits heal party +8 HP."
        case .toxicConduit:
            return "Duo [TOXIC CONDUIT]: Resonance blasts deal 38 AoE DMG."
        case .tacticalSquad:
            return "Push/Swap enemies out of red tiles or combo SHOCK + POISON!"
        }
    }
}

enum RunRelic: String, CaseIterable, Equatable, Codable {
    case vampiricFang = "Vampiric Fang"
    case chronoBoots = "Chrono Boots"
    case aetherLens = "Aether Lens"
    case ironHeart = "Iron Heart"
    
    var description: String {
        switch self {
        case .vampiricFang: return "Heal +12 HP on every enemy defeated."
        case .chronoBoots: return "Party starts every floor with +1 Bonus AP."
        case .aetherLens: return "Flanking Crits deal +50% DMG (up from +35%)."
        case .ironHeart: return "+25 Max HP immediately to all heroes."
        }
    }
}

final class UnitModel: Identifiable {
    let id = UUID()
    let name: String
    let team: Team
    let unitClass: UnitClass
    var coord: GridCoord
    
    var maxHP: Int
    var currentHP: Int
    var maxAP: Int = 5
    var currentAP: Int
    var attackRange: Int
    var attackDamage: Int
    var attacksThisTurn: Int = 0
    
    // Progression & Tactical Traits
    var level: Int = 1
    var currentXP: Int = 0
    var pendingLevelUps: Int = 0
    var hasUnlockedSkill2: Bool = false
    var hasUnlockedPassive: Bool = false
    var hasUnlockedMastery: Bool = false
    
    // Elemental Status Effects
    var shockTurns: Int = 0
    var poisonTurns: Int = 0
    
    var isAlive: Bool { currentHP > 0 }
    var xpThreshold: Int { level * 100 }
    
    var turnAPGain: Int {
        return unitClass == .shadowblade ? 4 : 3
    }
    
    var basicAttackAPCost: Int {
        return min(3, attacksThisTurn + 1)
    }
    
    init(name: String, team: Team, unitClass: UnitClass, coord: GridCoord, maxHP: Int, initialAP: Int, attackRange: Int, attackDamage: Int) {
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
    
    static func createHero(_ heroClass: UnitClass, at coord: GridCoord) -> UnitModel {
        switch heroClass {
        case .vanguard:
            return UnitModel(name: "Vanguard", team: .player, unitClass: .vanguard, coord: coord, maxHP: 130, initialAP: 3, attackRange: 1, attackDamage: 30)
        case .arcanist:
            return UnitModel(name: "Arcanist", team: .player, unitClass: .arcanist, coord: coord, maxHP: 85, initialAP: 3, attackRange: 3, attackDamage: 35)
        case .shadowblade:
            return UnitModel(name: "Shadowblade", team: .player, unitClass: .shadowblade, coord: coord, maxHP: 95, initialAP: 4, attackRange: 1, attackDamage: 34)
        default:
            return UnitModel(name: "Vanguard", team: .player, unitClass: .vanguard, coord: coord, maxHP: 130, initialAP: 3, attackRange: 1, attackDamage: 30)
        }
    }
    
    func regenerateTurnAP() {
        attacksThisTurn = 0
        currentAP = min(maxAP, currentAP + turnAPGain)
    }
    
    func resetFloorAP(bonusAP: Int = 0) {
        attacksThisTurn = 0
        currentAP = min(maxAP, turnAPGain + bonusAP)
        shockTurns = 0
        poisonTurns = 0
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
    
    // MARK: - Skill Metadata
    func skillTitle(slot: ActiveSkillSlot) -> String {
        switch (unitClass, slot) {
        case (.vanguard, .skill1): return "BASH (2 AP)"
        case (.vanguard, .skill2): return "CLEAVE (2 AP)"
        case (.arcanist, .skill1): return "MEND (2 AP)"
        case (.arcanist, .skill2): return "BOLT (2 AP)"
        case (.shadowblade, .skill1): return "SWAP/BLINK"
        case (.shadowblade, .skill2): return "FAN (2 AP)"
        default: return "SKILL"
        }
    }
    
    func skillDescription(slot: ActiveSkillSlot) -> String {
        switch (unitClass, slot) {
        case (.vanguard, .skill1):
            let dist = hasUnlockedMastery ? 2 : 1
            return "Shield Bash (2 AP): Push \(dist) tile(s) (25 DMG). Wall/Unit slam = 45/35!"
        case (.vanguard, .skill2):
            return "Iron Cleave (2 AP): Hits all adjacent foes (\(attackDamage) DMG) & +15 HP."
        case (.arcanist, .skill1):
            return "Aether Mend (2 AP): +35 HP to ally. Basic attacks apply SHOCK!"
        case (.arcanist, .skill2):
            let targets = hasUnlockedMastery ? 3 : 2
            return "Chain Bolt (2 AP): \(attackDamage + 10) DMG + SHOCK + Pulls (\(targets) targets)!"
        case (.shadowblade, .skill1):
            return "Shadow Blink (2 AP): Teleport OR Swap with any unit; next hit +12 & POISON!"
        case (.shadowblade, .skill2):
            return "Venom Fan (2 AP): Range-2 AoE daggers + POISON (Detonates SHOCK!)."
        default:
            return ""
        }
    }
    
    func skillRange(slot: ActiveSkillSlot) -> Int {
        switch (unitClass, slot) {
        case (.vanguard, .skill1): return 1
        case (.vanguard, .skill2): return 1
        case (.arcanist, .skill1): return 3
        case (.arcanist, .skill2): return 3
        case (.shadowblade, .skill1): return 3
        case (.shadowblade, .skill2): return 2
        default: return 1
        }
    }
    
    // MARK: - Level-Up Tactical Traits
    var masteryTitlePreview: String {
        switch unitClass {
        case .vanguard: return "[1] TITAN BASH (+20 HP)"
        case .arcanist: return "[1] STORM CONDUIT (+10 ATK)"
        case .shadowblade: return "[1] RELENTLESS FLANK (+15 HP)"
        default: return "[1] TACTICAL MASTERY"
        }
    }
    
    var masteryDescPreview: String {
        switch unitClass {
        case .vanguard: return "Shield Bash pushes 2 tiles & +20 Max HP!"
        case .arcanist: return "Chain Bolt arcs to 3 targets & +10 ATK!"
        case .shadowblade: return "Flanking Crits refund +1 AP (once/turn) & +15 HP!"
        default: return "+20 Max HP & +10 ATK"
        }
    }
    
    var skill2UnlockPreview: String {
        switch unitClass {
        case .vanguard: return "Unlock IRON CLEAVE (AoE Slash + Heal)"
        case .arcanist: return "Unlock CHAIN BOLT (Shock + Pull)"
        case .shadowblade: return "Unlock VENOM FAN (Range-2 Poison AoE)"
        default: return "Unlock Skill 2"
        }
    }
    
    var passiveUnlockPreview: String {
        switch unitClass {
        case .vanguard: return "Passive: THORNS (Reflect 12 DMG melee)"
        case .arcanist: return "Passive: SIPHON (+1 AP on every kill)"
        case .shadowblade: return "Passive: EXECUTIONER (+25% vs <50% HP)"
        default: return "Unlock Passive"
        }
    }
    
    func applyMasteryUnlock() {
        hasUnlockedMastery = true
        switch unitClass {
        case .vanguard:
            maxHP += 20
            currentHP = min(maxHP, currentHP + 20)
        case .arcanist:
            attackDamage += 10
        case .shadowblade:
            maxHP += 15
            currentHP = min(maxHP, currentHP + 15)
        default:
            maxHP += 20
            currentHP = min(maxHP, currentHP + 20)
        }
        pendingLevelUps = max(0, pendingLevelUps - 1)
    }
    
    func applySkill2Unlock() {
        hasUnlockedSkill2 = true
        pendingLevelUps = max(0, pendingLevelUps - 1)
    }
    
    func applyPassiveUnlock() {
        hasUnlockedPassive = true
        pendingLevelUps = max(0, pendingLevelUps - 1)
    }
}
