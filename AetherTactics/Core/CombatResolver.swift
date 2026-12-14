import Foundation

struct AttackPreview {
    let damage: Int
    let isFlanking: Bool
    let triggersResonance: Bool
    
    var badgeText: String {
        if triggersResonance {
            return "⚡-\(damage)+28"
        } else if isFlanking {
            return "CRIT -\(damage)!"
        } else {
            return "-\(damage)"
        }
    }
}

struct CombatResolver {
    static func isFlanking(attacker: UnitModel, target: UnitModel, allUnits: [UnitModel]) -> Bool {
        let dx = target.coord.x - attacker.coord.x
        let dy = target.coord.y - attacker.coord.y
        guard abs(dx) + abs(dy) == 1 else { return false }
        let oppositeCoord = GridCoord(x: target.coord.x + dx, y: target.coord.y + dy)
        return allUnits.contains {
            $0.isAlive && $0.team == attacker.team && $0.id != attacker.id && $0.coord == oppositeCoord
        }
    }
    
    static func previewBasicAttack(
        attacker: UnitModel,
        target: UnitModel,
        allUnits: [UnitModel],
        activeRelics: [RunRelic],
        isBlinkEmpowered: Bool
    ) -> AttackPreview {
        var rawDamage = attacker.attackDamage
        if isBlinkEmpowered {
            rawDamage += 12
        }
        if target.shockTurns > 0 {
            rawDamage = Int(Double(rawDamage) * 1.20)
        }
        if attacker.unitClass == .shadowblade && attacker.hasUnlockedPassive && target.currentHP < (target.maxHP / 2) {
            rawDamage = Int(Double(rawDamage) * 1.25)
        }
        
        let flanked = isFlanking(attacker: attacker, target: target, allUnits: allUnits)
        let critMultiplier = activeRelics.contains(.aetherLens) ? 1.50 : 1.35
        let finalDamage = flanked ? Int(Double(rawDamage) * critMultiplier) : rawDamage
        
        let willApplyShock = (attacker.team == .player && attacker.unitClass == .arcanist)
        let willApplyPoison = (attacker.team == .player && attacker.unitClass == .shadowblade && isBlinkEmpowered)
        let triggersResonance = (willApplyShock && target.poisonTurns > 0) || (willApplyPoison && target.shockTurns > 0)
        
        return AttackPreview(
            damage: finalDamage,
            isFlanking: flanked,
            triggersResonance: triggersResonance
        )
    }
}
