import Foundation

enum TileType: String, Codable {
    case floor
    case obstacle
    case chest
    case trap
    case shrine
    case water // Menghantarkan status SHOCK ke seluruh petak air yang terhubung
}

struct GridMap: Codable {
    let columns: Int
    let rows: Int
    private var tiles: [[TileType]]
    
    init(columns: Int, rows: Int) {
        self.columns = columns
        self.rows = rows
        self.tiles = Array(repeating: Array(repeating: .floor, count: columns), count: rows)
    }
    
    func isValid(_ coord: GridCoord) -> Bool {
        return coord.x >= 0 && coord.x < columns && coord.y >= 0 && coord.y < rows
    }
    
    func tileType(at coord: GridCoord) -> TileType {
        guard isValid(coord) else { return .obstacle }
        return tiles[coord.y][coord.x]
    }
    
    mutating func setTileType(_ type: TileType, at coord: GridCoord) {
        guard isValid(coord) else { return }
        tiles[coord.y][coord.x] = type
    }
    
    func isWalkable(_ coord: GridCoord) -> Bool {
        guard isValid(coord) else { return false }
        return tileType(at: coord) != .obstacle
    }
    
    /// Mencari seluruh petak air yang terhubung secara ortogonal (BFS)
    func connectedWaterTiles(from start: GridCoord) -> Set<GridCoord> {
        guard tileType(at: start) == .water else { return [] }
        var visited: Set<GridCoord> = [start]
        var queue: [GridCoord] = [start]
        var idx = 0
        
        while idx < queue.count {
            let curr = queue[idx]
            idx += 1
            for next in curr.neighbors() where !visited.contains(next) && tileType(at: next) == .water {
                visited.insert(next)
                queue.append(next)
            }
        }
        return visited
    }
}
