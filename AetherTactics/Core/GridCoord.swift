import Foundation

struct GridCoord: Hashable, Equatable {
    let x: Int
    let y: Int
    
    // Menghitung jarak langkah tanpa diagonal (Manhattan Distance)
    func manhattanDistance(to other: GridCoord) -> Int {
        return abs(x - other.x) + abs(y - other.y)
    }
    
    // Mengambil 4 arah tetangga (Atas, Bawah, Kiri, Kanan)
    func neighbors() -> [GridCoord] {
        return [
            GridCoord(x: x, y: y + 1),
            GridCoord(x: x, y: y - 1),
            GridCoord(x: x - 1, y: y),
            GridCoord(x: x + 1, y: y)
        ]
    }
}
