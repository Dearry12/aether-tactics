import Foundation

struct EnemyDecision {
    let moveDestination: GridCoord?
    let attackTarget: UnitModel?
}

struct EnemyAI {
    static func decideAction(for enemy: UnitModel, allUnits: [UnitModel], grid: GridMap) -> EnemyDecision {
        let alivePlayers = allUnits.filter { $0.team == .player && $0.isAlive }
        guard !alivePlayers.isEmpty else {
            return EnemyDecision(moveDestination: nil, attackTarget: nil)
        }
        
        if let immediateTarget = alivePlayers
            .filter({ enemy.coord.manhattanDistance(to: $0.coord) <= enemy.attackRange })
            .min(by: { $0.currentHP < $1.currentHP }) {
            return EnemyDecision(moveDestination: nil, attackTarget: immediateTarget)
        }
        
        let maxMoveSteps = max(1, enemy.currentAP - 1)
        let occupied = Set(allUnits.filter { $0.isAlive && $0.id != enemy.id }.map { $0.coord })
        let reachable = Pathfinder.reachableTiles(from: enemy.coord, maxSteps: maxMoveSteps, grid: grid, occupiedCoords: occupied)
        
        guard let primaryTarget = alivePlayers.min(by: {
            $0.coord.manhattanDistance(to: enemy.coord) < $1.coord.manhattanDistance(to: enemy.coord)
        }) else {
            return EnemyDecision(moveDestination: nil, attackTarget: nil)
        }
        
        // Hindari petak jebakan (trap) jika ada pilihan petak aman yang sama dekatnya
        let bestTile = reachable.keys.min { a, b in
            let distA = a.manhattanDistance(to: primaryTarget.coord) + (grid.tileType(at: a) == .trap ? 2 : 0)
            let distB = b.manhattanDistance(to: primaryTarget.coord) + (grid.tileType(at: b) == .trap ? 2 : 0)
            return distA < distB
        }
        
        let finalCoord = bestTile ?? enemy.coord
        let targetAfterMove = alivePlayers
            .filter { finalCoord.manhattanDistance(to: $0.coord) <= enemy.attackRange }
            .min { $0.currentHP < $1.currentHP }
        
        return EnemyDecision(moveDestination: bestTile, attackTarget: targetAfterMove)
    }
}
