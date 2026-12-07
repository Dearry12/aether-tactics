import Foundation

enum TileType {
    case floor
    case obstacle
    case chest
    case trap
    case shrine // Memulihkan +25 HP & +2 AP saat diinjak hero
}

struct GridMap {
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
}
