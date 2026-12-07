import Foundation

enum Team {
    case player
    case enemy
}

enum UnitClass {
    case vanguard   // Tank / Melee
    case arcanist   // Ranged / Mage
    case golemBoss  // Boss Musuh
}

final class UnitModel: Identifiable {
    let id = UUID()
    let name: String
    let team: Team
    let unitClass: UnitClass
    var coord: GridCoord
    
    var maxHP: Int
    var currentHP: Int
    var maxAP: Int
    var currentAP: Int
    var attackRange: Int
    var attackDamage: Int
    
    var isAlive: Bool { currentHP > 0 }
    
    init(name: String, team: Team, unitClass: UnitClass, coord: GridCoord, maxHP: Int, maxAP: Int = 3, attackRange: Int, attackDamage: Int) {
        self.name = name
        self.team = team
        self.unitClass = unitClass
        self.coord = coord
        self.maxHP = maxHP
        self.currentHP = maxHP
        self.maxAP = maxAP
        self.currentAP = maxAP
        self.attackRange = attackRange
        self.attackDamage = attackDamage
    }
    
    func resetAP() {
        currentAP = maxAP
    }
}//
//  UnitModel.swift
//  AetherTactics
//
//  Created by Derry Meiraldy on 12/7/26.
//

