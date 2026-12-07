import Foundation

struct Pathfinder {
    /// Mengembalikan dictionary [KoordinatTujuan: BiayaAP] yang bisa dijangkau unit
    static func reachableTiles(from start: GridCoord, maxSteps: Int, grid: GridMap, occupiedCoords: Set<GridCoord>) -> [GridCoord: Int] {
        var visitedCosts: [GridCoord: Int] = [start: 0]
        var queue: [(coord: GridCoord, cost: Int)] = [(start, 0)]
        var index = 0
        
        while index < queue.count {
            let current = queue[index]
            index += 1
            
            if current.cost >= maxSteps { continue }
            
            for neighbor in current.coord.neighbors() {
                guard grid.isWalkable(neighbor), !occupiedCoords.contains(neighbor) else { continue }
                
                let newCost = current.cost + 1
                if visitedCosts[neighbor] == nil || newCost < visitedCosts[neighbor]! {
                    visitedCosts[neighbor] = newCost
                    queue.append((neighbor, newCost))
                }
            }
        }
        
        visitedCosts.removeValue(forKey: start)
        return visitedCosts
    }
    
    /// Mengembalikan urutan koordinat jalur terpendek dari start ke goal
    static func findPath(from start: GridCoord, to goal: GridCoord, grid: GridMap, occupiedCoords: Set<GridCoord>) -> [GridCoord] {
        var cameFrom: [GridCoord: GridCoord] = [:]
        var queue: [GridCoord] = [start]
        var visited: Set<GridCoord> = [start]
        var index = 0
        
        while index < queue.count {
            let current = queue[index]
            index += 1
            
            if current == goal { break }
            
            for neighbor in current.neighbors() {
                guard !visited.contains(neighbor),
                      grid.isWalkable(neighbor),
                      !occupiedCoords.contains(neighbor) else { continue }
                
                visited.insert(neighbor)
                cameFrom[neighbor] = current
                queue.append(neighbor)
            }
        }
        
        guard cameFrom[goal] != nil else { return [] }
        
        var path: [GridCoord] = [goal]
        var curr = goal
        while let prev = cameFrom[curr], prev != start {
            path.append(prev)
            curr = prev
        }
        path.append(start)
        return path.reversed()
    }
}
