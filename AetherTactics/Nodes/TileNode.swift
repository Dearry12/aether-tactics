import SpriteKit

final class TileNode: SKShapeNode {
    let coord: GridCoord
    private let tileSize: CGFloat
    private let featureLayer = SKNode()
    private let costLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    
    enum HighlightState {
        case normal
        case selected
        case movementRange(cost: Int)
        case movePreview(cost: Int)
        case attackRange
        case skillRange
        case enemyThreat
        case enemyIntent(label: String)
        case obstacle
        case chest
        case trap
        case shrine
        case water
    }
    
    init(coord: GridCoord, size: CGFloat) {
        self.coord = coord
        self.tileSize = size
        super.init()
        
        let rect = CGRect(x: -size / 2, y: -size / 2, width: size, height: size)
        self.path = CGPath(rect: rect, transform: nil)
        self.lineWidth = 2.0
        self.strokeColor = SKColor(white: 1.0, alpha: 0.22)
        
        featureLayer.zPosition = 2
        addChild(featureLayer)
        
        costLabel.fontSize = 11.5
        costLabel.verticalAlignmentMode = .center
        costLabel.zPosition = 4
        costLabel.isHidden = true
        addChild(costLabel)
        
        setHighlight(.normal)
    }
    
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    func setHighlight(_ state: HighlightState) {
        featureLayer.removeAllChildren()
        featureLayer.removeAllActions()
        featureLayer.setScale(1.0)
        costLabel.isHidden = true
        costLabel.fontSize = 11.5
        self.lineWidth = 2.0
        
        switch state {
        case .normal:
            let isEven = (coord.x + coord.y) % 2 == 0
            self.fillColor = isEven ? SKColor(red: 0.09, green: 0.11, blue: 0.17, alpha: 1.0)
                                    : SKColor(red: 0.13, green: 0.16, blue: 0.24, alpha: 1.0)
            self.strokeColor = SKColor(red: 0.24, green: 0.30, blue: 0.42, alpha: 0.85)
            
        case .selected:
            self.fillColor = SKColor(red: 0.0, green: 0.72, blue: 0.96, alpha: 0.55)
            self.strokeColor = .white
            self.lineWidth = 2.5
            
        case .movementRange(let cost):
            self.fillColor = SKColor(red: 0.12, green: 0.65, blue: 0.38, alpha: 0.38)
            self.strokeColor = SKColor(red: 0.22, green: 0.92, blue: 0.55, alpha: 0.90)
            costLabel.text = "-\(cost)"
            costLabel.fontColor = .white
            costLabel.isHidden = false
            
        case .movePreview(let cost):
            self.fillColor = SKColor(red: 0.96, green: 0.74, blue: 0.12, alpha: 0.65)
            self.strokeColor = .white
            self.lineWidth = 3.0
            costLabel.text = "-\(cost)AP"
            costLabel.fontSize = 10.5
            costLabel.fontColor = .white
            costLabel.isHidden = false
            
        case .attackRange:
            self.fillColor = SKColor(red: 0.88, green: 0.22, blue: 0.24, alpha: 0.58)
            self.strokeColor = SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
            self.lineWidth = 2.5
            costLabel.text = "ATK"
            costLabel.fontSize = 10
            costLabel.fontColor = SKColor(red: 1.0, green: 0.92, blue: 0.40, alpha: 1.0)
            costLabel.isHidden = false
            
        case .skillRange:
            self.fillColor = SKColor(red: 0.58, green: 0.26, blue: 0.92, alpha: 0.58)
            self.strokeColor = SKColor(red: 0.85, green: 0.65, blue: 1.0, alpha: 1.0)
            self.lineWidth = 2.5
            costLabel.text = "SKILL"
            costLabel.fontSize = 9.5
            costLabel.fontColor = .white
            costLabel.isHidden = false
            
        case .enemyThreat:
            self.fillColor = SKColor(red: 0.90, green: 0.18, blue: 0.28, alpha: 0.30)
            self.strokeColor = SKColor(red: 1.0, green: 0.36, blue: 0.42, alpha: 0.85)
            
        case .enemyIntent(let label):
            self.fillColor = SKColor(red: 0.92, green: 0.16, blue: 0.14, alpha: 0.58)
            self.strokeColor = SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
            self.lineWidth = 3.0
            costLabel.text = label
            costLabel.fontSize = 8.8
            costLabel.fontColor = SKColor(red: 1.0, green: 0.92, blue: 0.35, alpha: 1.0)
            costLabel.isHidden = false
            
        case .obstacle:
            self.fillColor = SKColor(red: 0.16, green: 0.18, blue: 0.24, alpha: 1.0)
            self.strokeColor = SKColor(red: 0.45, green: 0.50, blue: 0.62, alpha: 0.9)
            addPixelFeature(.tilePillar, scale: 0.84)
            
        case .chest:
            self.fillColor = SKColor(red: 0.24, green: 0.18, blue: 0.08, alpha: 1.0)
            self.strokeColor = SKColor(red: 1.0, green: 0.82, blue: 0.22, alpha: 1.0)
            addPixelFeature(.tileChest, scale: 0.78)
            featureLayer.run(SKAction.repeatForever(SKAction.sequence([
                SKAction.moveBy(x: 0, y: 2, duration: 0.45),
                SKAction.moveBy(x: 0, y: -2, duration: 0.45)
            ])))
            
        case .trap:
            self.fillColor = SKColor(red: 0.24, green: 0.10, blue: 0.12, alpha: 1.0)
            self.strokeColor = SKColor(red: 0.95, green: 0.38, blue: 0.22, alpha: 0.9)
            addPixelFeature(.tileTrap, scale: 0.78)
            
        case .shrine:
            self.fillColor = SKColor(red: 0.06, green: 0.22, blue: 0.30, alpha: 1.0)
            self.strokeColor = SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 1.0)
            addPixelFeature(.tileShrine, scale: 0.80)
            featureLayer.run(SKAction.repeatForever(SKAction.sequence([
                SKAction.moveBy(x: 0, y: 2.5, duration: 0.40),
                SKAction.moveBy(x: 0, y: -2.5, duration: 0.40)
            ])))
            
        case .water:
            self.fillColor = SKColor(red: 0.06, green: 0.26, blue: 0.48, alpha: 1.0)
            self.strokeColor = SKColor(red: 0.20, green: 0.68, blue: 0.98, alpha: 0.9)
            addPixelFeature(.tileWater, scale: 0.86)
        }
    }
    
    private func addPixelFeature(_ key: PixelSpriteKey, scale: CGFloat) {
        let tex = PixelSpriteRenderer.shared.texture(for: key)
        let dim = tileSize * scale
        let sprite = SKSpriteNode(texture: tex, size: CGSize(width: dim, height: dim))
        featureLayer.addChild(sprite)
    }
}
