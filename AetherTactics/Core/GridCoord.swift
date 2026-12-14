import Foundation

struct GridCoord: Hashable, Equatable, Codable {
    let x: Int
    let y: Int
    
    func manhattanDistance(to other: GridCoord) -> Int {
        return abs(x - other.x) + abs(y - other.y)
    }
    
    func neighbors() -> [GridCoord] {
        return [
            GridCoord(x: x, y: y + 1),
            GridCoord(x: x, y: y - 1),
            GridCoord(x: x - 1, y: y),
            GridCoord(x: x + 1, y: y)
        ]
    }
}
