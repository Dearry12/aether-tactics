import Foundation

struct EnemyIntent: Codable {
    let enemyIndex: Int
    var targetCoords: [GridCoord]
    let damage: Int
    let isAoE: Bool
}

struct EnemyMovePlan {
    let moveDestination: GridCoord?
    let lockedTargets: [GridCoord]
    let damage: Int
    let isAoE: Bool
}

struct EnemyAI {
    static func planMoveAndIntent(for enemy: UnitModel, allUnits: [UnitModel], grid: GridMap) -> EnemyMovePlan {
        let alivePlayers = allUnits.filter { $0.team == .player && $0.isAlive }
        guard !alivePlayers.isEmpty else {
            return EnemyMovePlan(moveDestination: nil, lockedTargets: [], damage: enemy.attackDamage, isAoE: false)
        }
        
        // Boss Overlord Golem mengunci area silang (AoE Slam) di sekitar hero
        if enemy.unitClass == .golemBoss {
            var slamCoords: Set<GridCoord> = []
            for hero in alivePlayers {
                slamCoords.insert(hero.coord)
                let sideOffsets = [GridCoord(x: hero.coord.x + 1, y: hero.coord.y), GridCoord(x: hero.coord.x - 1, y: hero.coord.y)]
                if let extra = sideOffsets.first(where: { grid.isWalkable($0) }) {
                    slamCoords.insert(extra)
                }
            }
            return EnemyMovePlan(moveDestination: nil, lockedTargets: Array(slamCoords), damage: 35, isAoE: true)
        }
        
        // Cek apakah target sudah berada dalam jangkauan dari posisi sekarang
        if let immediateTarget = alivePlayers
            .filter({ enemy.coord.manhattanDistance(to: $0.coord) <= enemy.attackRange })
            .min(by: { $0.currentHP < $1.currentHP }) {
            return EnemyMovePlan(
                moveDestination: nil,
                lockedTargets: [immediateTarget.coord],
                damage: enemy.attackDamage,
                isAoE: false
            )
        }
        
        let maxMoveSteps = max(1, enemy.currentAP - 1)
        let occupied = Set(allUnits.filter { $0.isAlive && $0.id != enemy.id }.map { $0.coord })
        let reachable = Pathfinder.reachableTiles(from: enemy.coord, maxSteps: maxMoveSteps, grid: grid, occupiedCoords: occupied)
        
        guard let primaryTarget = alivePlayers.min(by: {
            $0.coord.manhattanDistance(to: enemy.coord) < $1.coord.manhattanDistance(to: enemy.coord)
        }) else {
            return EnemyMovePlan(moveDestination: nil, lockedTargets: [], damage: enemy.attackDamage, isAoE: false)
        }
        
        // Evaluasi posisi tujuan: dekati target, hindari jebakan, dan hindari posisi mudah di-flank
        let bestTile = reachable.keys.min { a, b in
            scoreTile(a, target: primaryTarget.coord, grid: grid, occupied: occupied) <
            scoreTile(b, target: primaryTarget.coord, grid: grid, occupied: occupied)
        }
        
        let finalCoord = bestTile ?? enemy.coord
        let targetAfterMove = alivePlayers
            .filter { finalCoord.manhattanDistance(to: $0.coord) <= enemy.attackRange }
            .min { $0.currentHP < $1.currentHP }
        
        let locked = targetAfterMove != nil ? [targetAfterMove!.coord] : []
        return EnemyMovePlan(
            moveDestination: bestTile,
            lockedTargets: locked,
            damage: enemy.attackDamage,
            isAoE: false
        )
    }
    
    private static func scoreTile(_ coord: GridCoord, target: GridCoord, grid: GridMap, occupied: Set<GridCoord>) -> Int {
        var score = coord.manhattanDistance(to: target) * 2
        if grid.tileType(at: coord) == .trap {
            score += 5
        }
        // Penalti jika kiri & kanan atau atas & bawah terbuka sekaligus (rawan Flanking Crit)
        let leftOpen = grid.isWalkable(GridCoord(x: coord.x - 1, y: coord.y)) && !occupied.contains(GridCoord(x: coord.x - 1, y: coord.y))
        let rightOpen = grid.isWalkable(GridCoord(x: coord.x + 1, y: coord.y)) && !occupied.contains(GridCoord(x: coord.x + 1, y: coord.y))
        if leftOpen && rightOpen {
            score += 2
        }
        return score
    }
}
