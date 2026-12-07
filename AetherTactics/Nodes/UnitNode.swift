import SpriteKit

final class UnitNode: SKNode {
    let model: UnitModel
    private let bodyShape: SKShapeNode
    private let labelNode: SKLabelNode
    private let hpLabel: SKLabelNode
    
    init(model: UnitModel, tileSize: CGFloat) {
        self.model = model
        
        let radius = tileSize * 0.34
        self.bodyShape = SKShapeNode(circleOfRadius: radius)
        self.labelNode = SKLabelNode(fontNamed: "AvenirNext-Bold")
        self.hpLabel = SKLabelNode(fontNamed: "AvenirNext-Medium")
        
        super.init()
        
        setupVisuals(radius: radius)
    }
    
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupVisuals(radius: CGFloat) {
        // Warna berdasarkan tim
        if model.team == .player {
            bodyShape.fillColor = model.unitClass == .vanguard
                ? SKColor(red: 0.0, green: 0.75, blue: 1.0, alpha: 1.0)
                : SKColor(red: 0.55, green: 0.35, blue: 1.0, alpha: 1.0)
            bodyShape.strokeColor = .white
        } else {
            bodyShape.fillColor = SKColor(red: 0.95, green: 0.25, blue: 0.30, alpha: 1.0)
            bodyShape.strokeColor = SKColor(red: 1.0, green: 0.8, blue: 0.2, alpha: 1.0)
        }
        bodyShape.lineWidth = 2.5
        addChild(bodyShape)
        
        // Inisial Unit (V, A, G)
        labelNode.text = String(model.name.prefix(1))
        labelNode.fontSize = radius * 0.95
        labelNode.fontColor = .white
        labelNode.verticalAlignmentMode = .center
        addChild(labelNode)
        
        // Teks HP di bawah lingkaran unit
        hpLabel.fontSize = 11
        hpLabel.fontColor = .white
        hpLabel.position = CGPoint(x: 0, y: -radius - 12)
        updateHPDisplay()
        addChild(hpLabel)
    }
    
    func updateHPDisplay() {
        hpLabel.text = "HP \(model.currentHP)/\(model.maxHP)"
    }
}
