import SpriteKit

final class GameScene: SKScene {
    private let gridMap = GridMap(columns: 6, rows: 6)
    private var tileNodes: [GridCoord: TileNode] = [:]
    
    private var tileSize: CGFloat = 50.0
    private var gridOrigin: CGPoint = .zero
    private var selectedCoord: GridCoord?
    
    override func didMove(to view: SKView) {
        backgroundColor = SKColor(red: 0.05, green: 0.06, blue: 0.09, alpha: 1.0)
        calculateGridMetrics()
        renderGrid()
    }
    
    private func calculateGridMetrics() {
        let padding: CGFloat = 32.0
        let availableWidth = size.width - (padding * 2)
        tileSize = floor(availableWidth / CGFloat(gridMap.columns))
        
        let totalGridWidth = tileSize * CGFloat(gridMap.columns)
        let totalGridHeight = tileSize * CGFloat(gridMap.rows)
        
        gridOrigin = CGPoint(
            x: (size.width - totalGridWidth) / 2.0,
            y: (size.height - totalGridHeight) / 2.0
        )
    }
    
    private func renderGrid() {
        for x in 0..<gridMap.columns {
            for y in 0..<gridMap.rows {
                let coord = GridCoord(x: x, y: y)
                let tileNode = TileNode(coord: coord, size: tileSize - 4)
                tileNode.position = screenPosition(for: coord)
                addChild(tileNode)
                tileNodes[coord] = tileNode
            }
        }
    }
    
    // Konversi GridCoord -> Titik tengah layar (CGPoint)
    func screenPosition(for coord: GridCoord) -> CGPoint {
        return CGPoint(
            x: gridOrigin.x + (CGFloat(coord.x) + 0.5) * tileSize,
            y: gridOrigin.y + (CGFloat(coord.y) + 0.5) * tileSize
        )
    }
    
    // Konversi Sentuhan Layar (CGPoint) -> GridCoord
    func gridCoord(at point: CGPoint) -> GridCoord? {
        let col = Int(floor((point.x - gridOrigin.x) / tileSize))
        let row = Int(floor((point.y - gridOrigin.y) / tileSize))
        let coord = GridCoord(x: col, y: row)
        return gridMap.isValid(coord) ? coord : nil
    }
    
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let location = touch.location(in: self)
        
        if let tappedCoord = gridCoord(at: location) {
            handleTileTap(at: tappedCoord)
        }
    }
    
    private func handleTileTap(at coord: GridCoord) {
        if let prev = selectedCoord {
            tileNodes[prev]?.setHighlight(.normal)
        }
        selectedCoord = coord
        tileNodes[coord]?.setHighlight(.selected)
        print("Tapped grid coordinate: (\(coord.x), \(coord.y))")
    }
}
