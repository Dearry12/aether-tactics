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
                // Pastikan petak valid, bisa dilewati, dan tidak ditempati unit lain
                guard grid.isWalkable(neighbor), !occupiedCoords.contains(neighbor) else { continue }
                
                let newCost = current.cost + 1
                if visitedCosts[neighbor] == nil || newCost < visitedCosts[neighbor]! {
                    visitedCosts[neighbor] = newCost
                    queue.append((neighbor, newCost))
                }
            }
        }
        
        visitedCosts.removeValue(forKey: start) // Hapus posisi awal dari daftar tujuan
        return visitedCosts
    }
}//
//  Pathfinder.swift
//  AetherTactics
//
//  Created by Derry Meiraldy on 12/7/26.
//

