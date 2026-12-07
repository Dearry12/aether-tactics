import SpriteKit

final class UnitNode: SKNode {
    let model: UnitModel
    private let bodyContainer = SKNode()
    private let selectionRing: SKShapeNode
    private let bodyShape: SKShapeNode
    private let innerCore: SKShapeNode
    private let labelNode: SKLabelNode
    private let hpBarBg: SKShapeNode
    private let hpBarFill: SKShapeNode
    private let hpText: SKLabelNode
    private let threatBadge: SKLabelNode
    private var apDots: [SKShapeNode] = []
    private let barWidth: CGFloat
    
    init(model: UnitModel, tileSize: CGFloat) {
        self.model = model
        
        let radius = model.unitClass == .golemBoss ? tileSize * 0.35 : tileSize * 0.30
        self.barWidth = tileSize * 0.82
        self.selectionRing = SKShapeNode(circleOfRadius: radius + 5.5)
        self.bodyShape = SKShapeNode(circleOfRadius: radius)
        self.innerCore = SKShapeNode(circleOfRadius: radius * 0.68)
        self.labelNode = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        self.hpBarBg = SKShapeNode(rectOf: CGSize(width: barWidth, height: 5), cornerRadius: 2.5)
        self.hpBarFill = SKShapeNode(rectOf: CGSize(width: barWidth, height: 5), cornerRadius: 2.5)
        self.hpText = SKLabelNode(fontNamed: "AvenirNext-Bold")
        self.threatBadge = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        
        super.init()
        setupVisuals(radius: radius)
        startIdleAnimation()
    }
    
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupVisuals(radius: CGFloat) {
        // Cincin seleksi taktis berdenyut
        selectionRing.fillColor = .clear
        selectionRing.strokeColor = SKColor(red: 0.0, green: 0.90, blue: 1.0, alpha: 0.95)
        selectionRing.lineWidth = 2.0
        selectionRing.isHidden = true
        addChild(selectionRing)
        
        addChild(bodyContainer)
        
        applyDefaultColor()
        bodyShape.lineWidth = model.unitClass == .golemBoss ? 3.5 : 2.5
        bodyContainer.addChild(bodyShape)
        
        innerCore.fillColor = SKColor(white: 1.0, alpha: 0.14)
        innerCore.strokeColor = .clear
        bodyContainer.addChild(innerCore)
        
        labelNode.text = String(model.name.prefix(1))
        labelNode.fontSize = radius * 0.95
        labelNode.fontColor = .white
        labelNode.verticalAlignmentMode = .center
        bodyContainer.addChild(labelNode)
        
        let barY = -radius - 7
        hpBarBg.fillColor = SKColor(white: 0.15, alpha: 0.9)
        hpBarBg.strokeColor = SKColor(white: 1.0, alpha: 0.3)
        hpBarBg.lineWidth = 1.0
        hpBarBg.position = CGPoint(x: 0, y: barY)
        addChild(hpBarBg)
        
        hpBarFill.fillColor = model.team == .player
            ? SKColor(red: 0.18, green: 0.85, blue: 0.45, alpha: 1.0)
            : SKColor(red: 0.95, green: 0.25, blue: 0.30, alpha: 1.0)
        hpBarFill.strokeColor = .clear
        hpBarFill.position = CGPoint(x: 0, y: barY)
        addChild(hpBarFill)
        
        hpText.fontSize = 9.0
        hpText.fontColor = .white
        hpText.position = CGPoint(x: 0, y: barY - 11)
        addChild(hpText)
        
        if model.team == .player {
            let dotSpacing: CGFloat = 7.5
            let startX = -CGFloat(model.maxAP - 1) * dotSpacing / 2.0
            for i in 0..<model.maxAP {
                let dot = SKShapeNode(circleOfRadius: 2.4)
                dot.position = CGPoint(x: startX + CGFloat(i) * dotSpacing, y: radius + 7)
                dot.lineWidth = 0.8
                dot.strokeColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.8)
                addChild(dot)
                apDots.append(dot)
            }
        } else {
            threatBadge.text = "!"
            threatBadge.fontSize = 14
            threatBadge.fontColor = SKColor(red: 1.0, green: 0.82, blue: 0.20, alpha: 1.0)
            threatBadge.position = CGPoint(x: radius + 4, y: radius - 2)
            threatBadge.isHidden = true
            
            let bounce = SKAction.sequence([
                SKAction.moveBy(x: 0, y: 3, duration: 0.35),
                SKAction.moveBy(x: 0, y: -3, duration: 0.35)
            ])
            threatBadge.run(SKAction.repeatForever(bounce))
            addChild(threatBadge)
        }
        
        updateStatsDisplay()
    }
    
    private func startIdleAnimation() {
        let breatheUp = SKAction.scale(to: 1.06, duration: 0.85)
        breatheUp.timingMode = .easeInEaseOut
        let breatheDown = SKAction.scale(to: 0.96, duration: 0.85)
        breatheDown.timingMode = .easeInEaseOut
        bodyContainer.run(SKAction.repeatForever(SKAction.sequence([breatheUp, breatheDown])))
        
        let ringPulse = SKAction.sequence([
            SKAction.scale(to: 1.14, duration: 0.55),
            SKAction.scale(to: 0.96, duration: 0.55)
        ])
        selectionRing.run(SKAction.repeatForever(ringPulse))
    }
    
    func setSelectedVisual(_ selected: Bool) {
        selectionRing.isHidden = !selected
    }
    
    private func applyDefaultColor() {
        switch model.unitClass {
        case .vanguard:
            bodyShape.fillColor = SKColor(red: 0.0, green: 0.72, blue: 0.98, alpha: 1.0)
            bodyShape.strokeColor = model.level > 1 ? SKColor(red: 1.0, green: 0.85, blue: 0.25, alpha: 1.0) : .white
        case .arcanist:
            bodyShape.fillColor = SKColor(red: 0.56, green: 0.34, blue: 0.98, alpha: 1.0)
            bodyShape.strokeColor = model.level > 1 ? SKColor(red: 1.0, green: 0.85, blue: 0.25, alpha: 1.0) : .white
        case .skeletonMinion:
            bodyShape.fillColor = SKColor(red: 0.88, green: 0.24, blue: 0.28, alpha: 1.0)
            bodyShape.strokeColor = SKColor(red: 1.0, green: 0.80, blue: 0.20, alpha: 0.85)
        case .shadowAssassin:
            bodyShape.fillColor = SKColor(red: 0.85, green: 0.18, blue: 0.52, alpha: 1.0)
            bodyShape.strokeColor = .white
        case .necroMage:
            bodyShape.fillColor = SKColor(red: 0.42, green: 0.18, blue: 0.65, alpha: 1.0)
            bodyShape.strokeColor = SKColor(red: 0.30, green: 0.95, blue: 0.65, alpha: 1.0)
        case .golemBoss:
            bodyShape.fillColor = SKColor(red: 0.62, green: 0.14, blue: 0.16, alpha: 1.0)
            bodyShape.strokeColor = SKColor(red: 1.0, green: 0.82, blue: 0.20, alpha: 1.0)
        }
    }
    
    func updateStatsDisplay() {
        applyDefaultColor()
        let ratio = max(0, min(1, CGFloat(model.currentHP) / CGFloat(model.maxHP)))
        hpBarFill.xScale = max(0.01, ratio)
        
        if model.team == .player {
            hpText.text = "Lv\(model.level) • \(model.currentHP)/\(model.maxHP)"
        } else {
            hpText.text = "\(model.currentHP)/\(model.maxHP)"
        }
        
        for (index, dot) in apDots.enumerated() {
            if index < model.currentAP {
                dot.fillColor = index >= 3
                    ? SKColor(red: 1.0, green: 0.82, blue: 0.20, alpha: 1.0)
                    : SKColor(red: 0.0, green: 0.85, blue: 1.0, alpha: 1.0)
            } else {
                dot.fillColor = SKColor(white: 0.2, alpha: 0.6)
            }
        }
    }
    
    func setThreatWarning(_ active: Bool) {
        threatBadge.isHidden = !active
    }
    
    func playHitFlash() {
        let flashWhite = SKAction.run { [weak self] in self?.bodyShape.fillColor = .white }
        let squash = SKAction.scaleX(to: 1.25, y: 0.78, duration: 0.06)
        let restore = SKAction.run { [weak self] in self?.applyDefaultColor() }
        let bounceBack = SKAction.scaleX(to: 1.0, y: 1.0, duration: 0.10)
        bodyContainer.run(SKAction.sequence([flashWhite, squash, restore, bounceBack]))
    }
    
    func playHealPulse() {
        let scaleUp = SKAction.scale(to: 1.24, duration: 0.14)
        let scaleDown = SKAction.scale(to: 1.0, duration: 0.16)
        bodyShape.strokeColor = SKColor(red: 0.2, green: 0.95, blue: 0.5, alpha: 1.0)
        bodyContainer.run(SKAction.sequence([scaleUp, scaleDown])) { [weak self] in
            self?.applyDefaultColor()
        }
    }
}
