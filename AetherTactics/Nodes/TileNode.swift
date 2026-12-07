import SpriteKit

final class TileNode: SKShapeNode {
    let coord: GridCoord
    private let featureBadge = SKShapeNode()
    private let costLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
    
    enum HighlightState {
        case normal
        case selected
        case movementRange(cost: Int)
        case movePreview(cost: Int)
        case attackRange
        case skillRange
        case obstacle
        case chest
        case trap
        case shrine
    }
    
    init(coord: GridCoord, size: CGFloat) {
        self.coord = coord
        super.init()
        
        let rect = CGRect(x: -size / 2, y: -size / 2, width: size, height: size)
        self.path = CGPath(roundedRect: rect, cornerWidth: 6, cornerHeight: 6, transform: nil)
        self.lineWidth = 2.0
        self.strokeColor = SKColor(white: 1.0, alpha: 0.25)
        
        featureBadge.isHidden = true
        featureBadge.zPosition = 2
        addChild(featureBadge)
        
        costLabel.fontSize = 13
        costLabel.verticalAlignmentMode = .center
        costLabel.zPosition = 3
        costLabel.isHidden = true
        addChild(costLabel)
        
        setHighlight(.normal)
    }
    
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    func setHighlight(_ state: HighlightState) {
        featureBadge.removeAllActions()
        featureBadge.setScale(1.0)
        featureBadge.isHidden = true
        costLabel.isHidden = true
        self.lineWidth = 2.0
        
        switch state {
        case .normal:
            let isEven = (coord.x + coord.y) % 2 == 0
            self.fillColor = isEven ? SKColor(red: 0.10, green: 0.12, blue: 0.18, alpha: 1.0)
                                    : SKColor(red: 0.14, green: 0.17, blue: 0.24, alpha: 1.0)
            self.strokeColor = SKColor(white: 1.0, alpha: 0.22)
            
        case .selected:
            self.fillColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.55)
            self.strokeColor = .white
            
        case .movementRange(let cost):
            self.fillColor = SKColor(red: 0.18, green: 0.80, blue: 0.44, alpha: 0.35)
            self.strokeColor = SKColor(red: 0.25, green: 0.90, blue: 0.55, alpha: 0.75)
            costLabel.text = "-\(cost)"
            costLabel.fontColor = SKColor(white: 1.0, alpha: 0.88)
            costLabel.isHidden = false
            
        case .movePreview(let cost):
            self.fillColor = SKColor(red: 1.0, green: 0.80, blue: 0.15, alpha: 0.58)
            self.strokeColor = SKColor(red: 1.0, green: 0.90, blue: 0.30, alpha: 1.0)
            self.lineWidth = 3.0
            costLabel.text = "-\(cost) AP"
            costLabel.fontColor = .white
            costLabel.isHidden = false
            
        case .attackRange:
            self.fillColor = SKColor(red: 0.90, green: 0.30, blue: 0.24, alpha: 0.52)
            self.strokeColor = SKColor(red: 1.0, green: 0.40, blue: 0.35, alpha: 0.95)
            
        case .skillRange:
            self.fillColor = SKColor(red: 0.68, green: 0.32, blue: 0.95, alpha: 0.55)
            self.strokeColor = SKColor(red: 0.80, green: 0.50, blue: 1.0, alpha: 0.95)
            
        case .obstacle:
            self.fillColor = SKColor(red: 0.28, green: 0.30, blue: 0.36, alpha: 1.0)
            self.strokeColor = SKColor(white: 0.5, alpha: 0.4)
            
        case .chest:
            self.fillColor = SKColor(red: 0.24, green: 0.20, blue: 0.10, alpha: 1.0)
            self.strokeColor = SKColor(red: 1.0, green: 0.80, blue: 0.20, alpha: 0.9)
            featureBadge.path = CGPath(roundedRect: CGRect(x: -9, y: -7, width: 18, height: 14), cornerWidth: 3, cornerHeight: 3, transform: nil)
            featureBadge.fillColor = SKColor(red: 1.0, green: 0.80, blue: 0.20, alpha: 1.0)
            featureBadge.strokeColor = .white
            featureBadge.lineWidth = 1.2
            featureBadge.isHidden = false
            featureBadge.run(SKAction.repeatForever(SKAction.sequence([SKAction.scale(to: 1.15, duration: 0.6), SKAction.scale(to: 0.95, duration: 0.6)])))
            
        case .trap:
            self.fillColor = SKColor(red: 0.25, green: 0.11, blue: 0.12, alpha: 1.0)
            self.strokeColor = SKColor(red: 0.95, green: 0.40, blue: 0.20, alpha: 0.7)
            let diamond = CGMutablePath()
            diamond.move(to: CGPoint(x: 0, y: 8))
            diamond.addLine(to: CGPoint(x: 8, y: 0))
            diamond.addLine(to: CGPoint(x: 0, y: -8))
            diamond.addLine(to: CGPoint(x: -8, y: 0))
            diamond.closeSubpath()
            featureBadge.path = diamond
            featureBadge.fillColor = SKColor(red: 0.95, green: 0.45, blue: 0.15, alpha: 0.9)
            featureBadge.strokeColor = .clear
            featureBadge.isHidden = false
            
        case .shrine:
            self.fillColor = SKColor(red: 0.08, green: 0.22, blue: 0.30, alpha: 1.0)
            self.strokeColor = SKColor(red: 0.0, green: 0.85, blue: 1.0, alpha: 0.95)
            featureBadge.path = CGPath(ellipseIn: CGRect(x: -8, y: -8, width: 16, height: 16), transform: nil)
            featureBadge.fillColor = SKColor(red: 0.0, green: 0.85, blue: 1.0, alpha: 0.9)
            featureBadge.strokeColor = .white
            featureBadge.lineWidth = 1.2
            featureBadge.isHidden = false
            featureBadge.run(SKAction.repeatForever(SKAction.sequence([SKAction.scale(to: 1.18, duration: 0.5), SKAction.scale(to: 0.92, duration: 0.5)])))
        }
    }
}
