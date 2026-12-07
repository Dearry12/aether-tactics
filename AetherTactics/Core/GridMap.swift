import Foundation

enum TileType {
    case floor
    case obstacle
    case chest
    case trap
}

struct TileData {
    let coord: GridCoord
    var type: TileType = .floor
    
    var isWalkable: Bool {
        return type != .obstacle
    }
}

final class GridMap {
    let columns: Int
    let rows: Int
    private var tiles: [GridCoord: TileData] = [:]
    
    init(columns: Int = 6, rows: Int = 6) {
        self.columns = columns
        self.rows = rows
        setupGrid()
    }
    
    private func setupGrid() {
        for x in 0..<columns {
            for y in 0..<rows {
                let coord = GridCoord(x: x, y: y)
                tiles[coord] = TileData(coord: coord, type: .floor)
            }
        }
    }
    
    func isValid(_ coord: GridCoord) -> Bool {
        return coord.x >= 0 && coord.x < columns && coord.y >= 0 && coord.y < rows
    }
    
    func tileType(at coord: GridCoord) -> TileType {
        return tiles[coord]?.type ?? .obstacle
    }
    
    func setTileType(_ type: TileType, at coord: GridCoord) {
        guard isValid(coord) else { return }
        tiles[coord]?.type = type
    }
    
    func isWalkable(_ coord: GridCoord) -> Bool {
        guard isValid(coord), let tile = tiles[coord] else { return false }
        return tile.isWalkable
    }
}
