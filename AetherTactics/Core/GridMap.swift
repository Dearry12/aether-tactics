import Foundation

struct TileData {
    let coord: GridCoord
    var isWalkable: Bool = true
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
                tiles[coord] = TileData(coord: coord, isWalkable: true)
            }
        }
    }
    
    func isValid(_ coord: GridCoord) -> Bool {
        return coord.x >= 0 && coord.x < columns && coord.y >= 0 && coord.y < rows
    }
    
    func isWalkable(_ coord: GridCoord) -> Bool {
        guard isValid(coord), let tile = tiles[coord] else { return false }
        return tile.isWalkable
    }
    
    func setWalkable(_ isWalkable: Bool, at coord: GridCoord) {
        guard isValid(coord) else { return }
        tiles[coord]?.isWalkable = isWalkable
    }
}
