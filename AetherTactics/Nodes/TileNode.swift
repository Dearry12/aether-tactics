import SpriteKit

final class TileNode: SKShapeNode {
    let coord: GridCoord
    
    enum HighlightState {
        case normal
        case selected
        case movementRange
        case attackRange
        case obstacle
    }
    
    init(coord: GridCoord, size: CGFloat) {
        self.coord = coord
        super.init()
        
        let rect = CGRect(x: -size / 2, y: -size / 2, width: size, height: size)
        self.path = CGPath(roundedRect: rect, cornerWidth: 6, cornerHeight: 6, transform: nil)
        self.lineWidth = 2.0
        self.strokeColor = SKColor(white: 1.0, alpha: 0.25)
        setHighlight(.normal)
    }
    
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    func setHighlight(_ state: HighlightState) {
        switch state {
        case .normal:
            let isEven = (coord.x + coord.y) % 2 == 0
            self.fillColor = isEven ? SKColor(red: 0.10, green: 0.12, blue: 0.18, alpha: 1.0)
                                    : SKColor(red: 0.14, green: 0.17, blue: 0.24, alpha: 1.0)
        case .selected:
            self.fillColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.55)
        case .movementRange:
            self.fillColor = SKColor(red: 0.18, green: 0.80, blue: 0.44, alpha: 0.45)
        case .attackRange:
            self.fillColor = SKColor(red: 0.90, green: 0.30, blue: 0.24, alpha: 0.45)
        case .obstacle:
            self.fillColor = SKColor(red: 0.28, green: 0.30, blue: 0.36, alpha: 1.0)
            self.strokeColor = SKColor(white: 0.5, alpha: 0.4)
        }
    }
}
