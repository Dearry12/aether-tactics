import SpriteKit

final class TileNode: SKShapeNode {
    let coord: GridCoord
    private let tileSize: CGFloat
    private let featureLayer = SKNode()
    private let costLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
    
    enum HighlightState {
        case normal
        case selected
        case movementRange(cost: Int)
        case movePreview(cost: Int)
        case attackRange
        case skillRange
        case enemyThreat
        case bossTelegraph
        case obstacle
        case chest
        case trap
        case shrine
    }
    
    init(coord: GridCoord, size: CGFloat) {
        self.coord = coord
        self.tileSize = size
        super.init()
        
        let rect = CGRect(x: -size / 2, y: -size / 2, width: size, height: size)
        self.path = CGPath(roundedRect: rect, cornerWidth: 6, cornerHeight: 6, transform: nil)
        self.lineWidth = 2.0
        self.strokeColor = SKColor(white: 1.0, alpha: 0.25)
        
        featureLayer.zPosition = 2
        addChild(featureLayer)
        
        costLabel.fontSize = 13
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
        self.lineWidth = 2.0
        
        switch state {
        case .normal:
            let isEven = (coord.x + coord.y) % 2 == 0
            self.fillColor = isEven ? SKColor(red: 0.10, green: 0.12, blue: 0.18, alpha: 1.0)
                                    : SKColor(red: 0.14, green: 0.17, blue: 0.24, alpha: 1.0)
            self.strokeColor = SKColor(white: 1.0, alpha: 0.20)
            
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
            
        case .enemyThreat:
            self.fillColor = SKColor(red: 0.95, green: 0.22, blue: 0.32, alpha: 0.28)
            self.strokeColor = SKColor(red: 1.0, green: 0.38, blue: 0.45, alpha: 0.75)
            
        case .bossTelegraph:
            self.fillColor = SKColor(red: 0.95, green: 0.18, blue: 0.15, alpha: 0.52)
            self.strokeColor = SKColor(red: 1.0, green: 0.82, blue: 0.20, alpha: 1.0)
            self.lineWidth = 2.8
            costLabel.text = "⚠ SLAM"
            costLabel.fontSize = 9.5
            costLabel.fontColor = SKColor(red: 1.0, green: 0.88, blue: 0.30, alpha: 1.0)
            costLabel.isHidden = false
            
        case .obstacle:
            self.fillColor = SKColor(red: 0.18, green: 0.20, blue: 0.25, alpha: 1.0)
            self.strokeColor = SKColor(white: 0.45, alpha: 0.5)
            buildStonePillarGraphic()
            
        case .chest:
            self.fillColor = SKColor(red: 0.22, green: 0.18, blue: 0.10, alpha: 1.0)
            self.strokeColor = SKColor(red: 1.0, green: 0.80, blue: 0.20, alpha: 0.9)
            buildTreasureChestGraphic()
            featureLayer.run(SKAction.repeatForever(SKAction.sequence([
                SKAction.scale(to: 1.12, duration: 0.65),
                SKAction.scale(to: 0.96, duration: 0.65)
            ])))
            
        case .trap:
            self.fillColor = SKColor(red: 0.22, green: 0.10, blue: 0.12, alpha: 1.0)
            self.strokeColor = SKColor(red: 0.95, green: 0.40, blue: 0.20, alpha: 0.75)
            buildSpikeTrapGraphic()
            
        case .shrine:
            self.fillColor = SKColor(red: 0.07, green: 0.20, blue: 0.28, alpha: 1.0)
            self.strokeColor = SKColor(red: 0.0, green: 0.85, blue: 1.0, alpha: 0.95)
            buildAetherShrineGraphic()
            featureLayer.run(SKAction.repeatForever(SKAction.sequence([
                SKAction.scale(to: 1.14, duration: 0.55),
                SKAction.scale(to: 0.94, duration: 0.55)
            ])))
        }
    }
    
    private func buildStonePillarGraphic() {
        let w = tileSize * 0.74
        let h = tileSize * 0.74
        let baseBlock = SKShapeNode(rectOf: CGSize(width: w, height: h), cornerRadius: 5)
        baseBlock.fillColor = SKColor(red: 0.24, green: 0.27, blue: 0.34, alpha: 1.0)
        baseBlock.strokeColor = SKColor(red: 0.42, green: 0.46, blue: 0.55, alpha: 0.8)
        baseBlock.lineWidth = 1.5
        baseBlock.position = CGPoint(x: 0, y: -1.5)
        featureLayer.addChild(baseBlock)
        
        let topCap = SKShapeNode(rectOf: CGSize(width: w * 0.76, height: h * 0.76), cornerRadius: 4)
        topCap.fillColor = SKColor(red: 0.34, green: 0.38, blue: 0.46, alpha: 1.0)
        topCap.strokeColor = SKColor(white: 0.75, alpha: 0.45)
        topCap.lineWidth = 1.2
        topCap.position = CGPoint(x: 0, y: 2.0)
        featureLayer.addChild(topCap)
        
        let crack = CGMutablePath()
        crack.move(to: CGPoint(x: -w * 0.22, y: h * 0.18))
        crack.addLine(to: CGPoint(x: 0, y: 0))
        crack.addLine(to: CGPoint(x: w * 0.18, y: -h * 0.16))
        let crackNode = SKShapeNode(path: crack)
        crackNode.strokeColor = SKColor(red: 0.14, green: 0.16, blue: 0.20, alpha: 0.85)
        crackNode.lineWidth = 1.5
        topCap.addChild(crackNode)
    }
    
    private func buildTreasureChestGraphic() {
        let w = tileSize * 0.56
        let h = tileSize * 0.44
        let box = SKShapeNode(rectOf: CGSize(width: w, height: h), cornerRadius: 3)
        box.fillColor = SKColor(red: 0.58, green: 0.30, blue: 0.12, alpha: 1.0)
        box.strokeColor = SKColor(red: 1.0, green: 0.82, blue: 0.22, alpha: 1.0)
        box.lineWidth = 2.0
        featureLayer.addChild(box)
        
        let lidLine = SKShapeNode(rectOf: CGSize(width: w, height: 2.2))
        lidLine.fillColor = SKColor(red: 1.0, green: 0.82, blue: 0.22, alpha: 1.0)
        lidLine.strokeColor = .clear
        lidLine.position = CGPoint(x: 0, y: 2)
        box.addChild(lidLine)
        
        let lock = SKShapeNode(rectOf: CGSize(width: 5.5, height: 6.5), cornerRadius: 1.5)
        lock.fillColor = .white
        lock.strokeColor = SKColor(red: 1.0, green: 0.75, blue: 0.10, alpha: 1.0)
        lock.lineWidth = 1.2
        lock.position = CGPoint(x: 0, y: 1.5)
        box.addChild(lock)
    }
    
    private func buildSpikeTrapGraphic() {
        let plate = SKShapeNode(rectOf: CGSize(width: tileSize * 0.58, height: tileSize * 0.58), cornerRadius: 4)
        plate.fillColor = SKColor(red: 0.16, green: 0.14, blue: 0.18, alpha: 0.9)
        plate.strokeColor = SKColor(red: 0.95, green: 0.42, blue: 0.18, alpha: 0.85)
        plate.lineWidth = 1.2
        featureLayer.addChild(plate)
        
        let offsets: [CGPoint] = [
            CGPoint(x: -7, y: 7), CGPoint(x: 7, y: 7),
            CGPoint(x: -7, y: -7), CGPoint(x: 7, y: -7)
        ]
        for pt in offsets {
            let spike = CGMutablePath()
            spike.move(to: CGPoint(x: pt.x, y: pt.y + 4.5))
            spike.addLine(to: CGPoint(x: pt.x + 3.5, y: pt.y - 3.5))
            spike.addLine(to: CGPoint(x: pt.x - 3.5, y: pt.y - 3.5))
            spike.closeSubpath()
            
            let spikeNode = SKShapeNode(path: spike)
            spikeNode.fillColor = SKColor(red: 0.95, green: 0.55, blue: 0.25, alpha: 1.0)
            spikeNode.strokeColor = .white
            spikeNode.lineWidth = 0.8
            featureLayer.addChild(spikeNode)
        }
    }
    
    private func buildAetherShrineGraphic() {
        let outerRune = SKShapeNode(circleOfRadius: tileSize * 0.28)
        outerRune.fillColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.18)
        outerRune.strokeColor = SKColor(red: 0.0, green: 0.88, blue: 1.0, alpha: 0.95)
        outerRune.lineWidth = 1.6
        featureLayer.addChild(outerRune)
        
        let diamond = CGMutablePath()
        diamond.move(to: CGPoint(x: 0, y: 8))
        diamond.addLine(to: CGPoint(x: 6, y: 0))
        diamond.addLine(to: CGPoint(x: 0, y: -8))
        diamond.addLine(to: CGPoint(x: -6, y: 0))
        diamond.closeSubpath()
        
        let crystal = SKShapeNode(path: diamond)
        crystal.fillColor = .white
        crystal.strokeColor = SKColor(red: 0.0, green: 0.85, blue: 1.0, alpha: 1.0)
        crystal.lineWidth = 1.5
        featureLayer.addChild(crystal)
    }
}
