import SpriteKit

final class UnitNode: SKNode {
    let model: UnitModel
    private let shadowNode: SKShapeNode
    private let bodyContainer = SKNode()
    private let selectionRing: SKShapeNode
    private let bodyShape: SKShapeNode
    private let emblemShape: SKShapeNode
    private let hpBarBg: SKShapeNode
    private let hpBarFill: SKShapeNode
    private let hpText: SKLabelNode
    private let threatBadge: SKLabelNode
    private let statusBadge: SKLabelNode
    private var apDots: [SKShapeNode] = []
    private let barWidth: CGFloat
    
    init(model: UnitModel, tileSize: CGFloat) {
        self.model = model
        
        let radius = model.unitClass == .golemBoss ? tileSize * 0.36 : tileSize * 0.31
        self.barWidth = tileSize * 0.84
        self.shadowNode = SKShapeNode(ellipseOf: CGSize(width: radius * 1.9, height: radius * 0.85))
        self.selectionRing = SKShapeNode(circleOfRadius: radius + 6.0)
        self.bodyShape = SKShapeNode()
        self.emblemShape = SKShapeNode()
        self.hpBarBg = SKShapeNode(rectOf: CGSize(width: barWidth, height: 5.5), cornerRadius: 2.5)
        self.hpBarFill = SKShapeNode(rectOf: CGSize(width: barWidth, height: 5.5), cornerRadius: 2.5)
        self.hpText = SKLabelNode(fontNamed: "AvenirNext-Bold")
        self.threatBadge = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        self.statusBadge = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        
        super.init()
        setupVisuals(radius: radius)
        startIdleAnimation()
    }
    
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupVisuals(radius: CGFloat) {
        shadowNode.fillColor = SKColor(white: 0.0, alpha: 0.45)
        shadowNode.strokeColor = .clear
        shadowNode.position = CGPoint(x: 0, y: -radius * 0.72)
        shadowNode.zPosition = 0
        addChild(shadowNode)
        
        selectionRing.fillColor = .clear
        selectionRing.strokeColor = SKColor(red: 0.0, green: 0.90, blue: 1.0, alpha: 0.95)
        selectionRing.lineWidth = 2.0
        selectionRing.isHidden = true
        selectionRing.zPosition = 1
        addChild(selectionRing)
        
        bodyContainer.zPosition = 2
        addChild(bodyContainer)
        
        buildClassSilhouette(radius: radius)
        applyDefaultColor()
        
        bodyShape.lineWidth = model.unitClass == .golemBoss ? 3.0 : 2.2
        bodyShape.lineJoin = .round
        bodyContainer.addChild(bodyShape)
        
        emblemShape.lineWidth = 1.6
        emblemShape.lineJoin = .round
        bodyContainer.addChild(emblemShape)
        
        let barY = -radius - 8
        hpBarBg.fillColor = SKColor(white: 0.12, alpha: 0.92)
        hpBarBg.strokeColor = SKColor(white: 1.0, alpha: 0.35)
        hpBarBg.lineWidth = 1.0
        hpBarBg.position = CGPoint(x: 0, y: barY)
        hpBarBg.zPosition = 3
        addChild(hpBarBg)
        
        hpBarFill.fillColor = model.team == .player
            ? SKColor(red: 0.18, green: 0.85, blue: 0.45, alpha: 1.0)
            : SKColor(red: 0.95, green: 0.25, blue: 0.30, alpha: 1.0)
        hpBarFill.strokeColor = .clear
        hpBarFill.position = CGPoint(x: 0, y: barY)
        hpBarFill.zPosition = 4
        addChild(hpBarFill)
        
        hpText.fontSize = 8.8
        hpText.fontColor = .white
        hpText.position = CGPoint(x: 0, y: barY - 11)
        hpText.zPosition = 4
        addChild(hpText)
        
        statusBadge.fontSize = 9.2
        statusBadge.position = CGPoint(x: 0, y: radius + 6)
        statusBadge.zPosition = 6
        statusBadge.isHidden = true
        addChild(statusBadge)
        
        if model.team == .player {
            let dotSpacing: CGFloat = 7.5
            let startX = -CGFloat(model.maxAP - 1) * dotSpacing / 2.0
            for i in 0..<model.maxAP {
                let dot = SKShapeNode(circleOfRadius: 2.4)
                dot.position = CGPoint(x: startX + CGFloat(i) * dotSpacing, y: radius + 7.5)
                dot.lineWidth = 0.8
                dot.strokeColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.85)
                dot.zPosition = 4
                addChild(dot)
                apDots.append(dot)
            }
        } else {
            threatBadge.text = "!"
            threatBadge.fontSize = 14
            threatBadge.fontColor = SKColor(red: 1.0, green: 0.82, blue: 0.20, alpha: 1.0)
            threatBadge.position = CGPoint(x: radius + 4, y: radius - 2)
            threatBadge.zPosition = 5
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
    
    private func buildClassSilhouette(radius r: CGFloat) {
        switch model.unitClass {
        case .vanguard:
            let shield = CGMutablePath()
            shield.move(to: CGPoint(x: 0, y: r))
            shield.addLine(to: CGPoint(x: r * 0.92, y: r * 0.55))
            shield.addLine(to: CGPoint(x: r * 0.82, y: -r * 0.35))
            shield.addLine(to: CGPoint(x: 0, y: -r))
            shield.addLine(to: CGPoint(x: -r * 0.82, y: -r * 0.35))
            shield.addLine(to: CGPoint(x: -r * 0.92, y: r * 0.55))
            shield.closeSubpath()
            bodyShape.path = shield
            
            let chevron = CGMutablePath()
            chevron.move(to: CGPoint(x: -r * 0.42, y: r * 0.15))
            chevron.addLine(to: CGPoint(x: 0, y: -r * 0.28))
            chevron.addLine(to: CGPoint(x: r * 0.42, y: r * 0.15))
            chevron.addLine(to: CGPoint(x: 0, y: r * 0.42))
            chevron.closeSubpath()
            emblemShape.path = chevron
            
        case .arcanist:
            let star = CGMutablePath()
            let points = 8
            for i in 0..<(points * 2) {
                let angle = CGFloat(i) * .pi / CGFloat(points) - (.pi / 2)
                let dist = (i % 2 == 0) ? r * 1.05 : r * 0.56
                let pt = CGPoint(x: cos(angle) * dist, y: sin(angle) * dist)
                if i == 0 { star.move(to: pt) } else { star.addLine(to: pt) }
            }
            star.closeSubpath()
            bodyShape.path = star
            emblemShape.path = CGPath(ellipseIn: CGRect(x: -r * 0.30, y: -r * 0.30, width: r * 0.60, height: r * 0.60), transform: nil)
            
        case .shadowblade:
            let blade = CGMutablePath()
            blade.move(to: CGPoint(x: 0, y: r * 1.05))
            blade.addLine(to: CGPoint(x: r * 0.98, y: r * 0.10))
            blade.addLine(to: CGPoint(x: r * 0.35, y: -r * 0.15))
            blade.addLine(to: CGPoint(x: r * 0.65, y: -r * 0.95))
            blade.addLine(to: CGPoint(x: 0, y: -r * 0.45))
            blade.addLine(to: CGPoint(x: -r * 0.65, y: -r * 0.95))
            blade.addLine(to: CGPoint(x: -r * 0.35, y: -r * 0.15))
            blade.addLine(to: CGPoint(x: -r * 0.98, y: r * 0.10))
            blade.closeSubpath()
            bodyShape.path = blade
            
            let visor = CGMutablePath()
            visor.move(to: CGPoint(x: -r * 0.36, y: r * 0.18))
            visor.addLine(to: CGPoint(x: 0, y: r * 0.04))
            visor.addLine(to: CGPoint(x: r * 0.36, y: r * 0.18))
            visor.addLine(to: CGPoint(x: 0, y: r * 0.36))
            visor.closeSubpath()
            emblemShape.path = visor
            
        case .skeletonMinion:
            let skull = CGMutablePath()
            skull.move(to: CGPoint(x: -r * 0.85, y: r * 0.95))
            skull.addLine(to: CGPoint(x: -r * 0.45, y: r * 0.55))
            skull.addLine(to: CGPoint(x: r * 0.45, y: r * 0.55))
            skull.addLine(to: CGPoint(x: r * 0.85, y: r * 0.95))
            skull.addLine(to: CGPoint(x: r * 0.78, y: -r * 0.25))
            skull.addLine(to: CGPoint(x: r * 0.42, y: -r * 0.88))
            skull.addLine(to: CGPoint(x: -r * 0.42, y: -r * 0.88))
            skull.addLine(to: CGPoint(x: -r * 0.78, y: -r * 0.25))
            skull.closeSubpath()
            bodyShape.path = skull
            
            let eyes = CGMutablePath()
            eyes.addRect(CGRect(x: -r * 0.42, y: -r * 0.05, width: r * 0.28, height: r * 0.22))
            eyes.addRect(CGRect(x: r * 0.14, y: -r * 0.05, width: r * 0.28, height: r * 0.22))
            emblemShape.path = eyes
            
        case .shadowAssassin:
            let blade = CGMutablePath()
            let tips = 4
            for i in 0..<(tips * 2) {
                let angle = CGFloat(i) * .pi / CGFloat(tips)
                let dist = (i % 2 == 0) ? r * 1.12 : r * 0.34
                let pt = CGPoint(x: cos(angle) * dist, y: sin(angle) * dist)
                if i == 0 { blade.move(to: pt) } else { blade.addLine(to: pt) }
            }
            blade.closeSubpath()
            bodyShape.path = blade
            
            let core = CGMutablePath()
            core.move(to: CGPoint(x: 0, y: r * 0.32))
            core.addLine(to: CGPoint(x: r * 0.32, y: 0))
            core.addLine(to: CGPoint(x: 0, y: -r * 0.32))
            core.addLine(to: CGPoint(x: -r * 0.32, y: 0))
            core.closeSubpath()
            emblemShape.path = core
            
        case .necroMage:
            let hood = CGMutablePath()
            hood.move(to: CGPoint(x: 0, y: r * 1.08))
            hood.addLine(to: CGPoint(x: r * 0.88, y: -r * 0.45))
            hood.addLine(to: CGPoint(x: r * 0.48, y: -r * 0.90))
            hood.addLine(to: CGPoint(x: -r * 0.48, y: -r * 0.90))
            hood.addLine(to: CGPoint(x: -r * 0.88, y: -r * 0.45))
            hood.closeSubpath()
            bodyShape.path = hood
            emblemShape.path = CGPath(ellipseIn: CGRect(x: -r * 0.28, y: -r * 0.32, width: r * 0.56, height: r * 0.56), transform: nil)
            
        case .golemBoss:
            let oct = CGMutablePath()
            for i in 0..<8 {
                let angle = CGFloat(i) * (.pi / 4.0) + (.pi / 8.0)
                let pt = CGPoint(x: cos(angle) * r, y: sin(angle) * r)
                if i == 0 { oct.move(to: pt) } else { oct.addLine(to: pt) }
            }
            oct.closeSubpath()
            bodyShape.path = oct
            
            let core = CGMutablePath()
            core.move(to: CGPoint(x: 0, y: r * 0.52))
            core.addLine(to: CGPoint(x: r * 0.48, y: 0))
            core.addLine(to: CGPoint(x: 0, y: -r * 0.52))
            core.addLine(to: CGPoint(x: -r * 0.48, y: 0))
            core.closeSubpath()
            emblemShape.path = core
        }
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
            bodyShape.fillColor = SKColor(red: 0.0, green: 0.68, blue: 0.95, alpha: 1.0)
            bodyShape.strokeColor = model.level > 1 ? SKColor(red: 1.0, green: 0.85, blue: 0.25, alpha: 1.0) : .white
            emblemShape.fillColor = SKColor(red: 0.82, green: 0.96, blue: 1.0, alpha: 0.95)
            emblemShape.strokeColor = .clear
        case .arcanist:
            bodyShape.fillColor = SKColor(red: 0.54, green: 0.30, blue: 0.96, alpha: 1.0)
            bodyShape.strokeColor = model.level > 1 ? SKColor(red: 1.0, green: 0.85, blue: 0.25, alpha: 1.0) : .white
            emblemShape.fillColor = SKColor(red: 0.0, green: 0.90, blue: 1.0, alpha: 1.0)
            emblemShape.strokeColor = .white
        case .shadowblade:
            bodyShape.fillColor = SKColor(red: 0.08, green: 0.78, blue: 0.54, alpha: 1.0)
            bodyShape.strokeColor = model.level > 1 ? SKColor(red: 1.0, green: 0.85, blue: 0.25, alpha: 1.0) : .white
            emblemShape.fillColor = SKColor(red: 0.85, green: 1.0, blue: 0.92, alpha: 1.0)
            emblemShape.strokeColor = .clear
        case .skeletonMinion:
            bodyShape.fillColor = SKColor(red: 0.82, green: 0.20, blue: 0.24, alpha: 1.0)
            bodyShape.strokeColor = SKColor(red: 1.0, green: 0.80, blue: 0.25, alpha: 0.9)
            emblemShape.fillColor = SKColor(red: 1.0, green: 0.92, blue: 0.35, alpha: 1.0)
            emblemShape.strokeColor = .clear
        case .shadowAssassin:
            bodyShape.fillColor = SKColor(red: 0.85, green: 0.14, blue: 0.48, alpha: 1.0)
            bodyShape.strokeColor = .white
            emblemShape.fillColor = SKColor(red: 1.0, green: 0.75, blue: 0.90, alpha: 1.0)
            emblemShape.strokeColor = .clear
        case .necroMage:
            bodyShape.fillColor = SKColor(red: 0.34, green: 0.14, blue: 0.56, alpha: 1.0)
            bodyShape.strokeColor = SKColor(red: 0.25, green: 0.95, blue: 0.62, alpha: 1.0)
            emblemShape.fillColor = SKColor(red: 0.25, green: 0.98, blue: 0.65, alpha: 1.0)
            emblemShape.strokeColor = .white
        case .golemBoss:
            bodyShape.fillColor = SKColor(red: 0.55, green: 0.12, blue: 0.14, alpha: 1.0)
            bodyShape.strokeColor = SKColor(red: 1.0, green: 0.82, blue: 0.20, alpha: 1.0)
            emblemShape.fillColor = SKColor(red: 1.0, green: 0.55, blue: 0.10, alpha: 1.0)
            emblemShape.strokeColor = SKColor(red: 1.0, green: 0.90, blue: 0.30, alpha: 1.0)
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
            if model.shockTurns > 0 {
                statusBadge.isHidden = false
                statusBadge.text = "⚡SHOCK"
                statusBadge.fontColor = SKColor(red: 0.78, green: 0.48, blue: 1.0, alpha: 1.0)
            } else if model.poisonTurns > 0 {
                statusBadge.isHidden = false
                statusBadge.text = "☠POISON"
                statusBadge.fontColor = SKColor(red: 0.18, green: 0.95, blue: 0.62, alpha: 1.0)
            } else {
                statusBadge.isHidden = true
            }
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
