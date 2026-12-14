import SpriteKit

final class UnitNode: SKNode {
    let model: UnitModel
    private let shadowNode: SKShapeNode
    private let bodyContainer = SKNode()
    private let selectionRing: SKShapeNode
    private let spriteNode: SKSpriteNode
    private let hpBarBg: SKShapeNode
    private let hpBarFill: SKShapeNode
    private let hpText: SKLabelNode
    private let threatBadge: SKLabelNode
    private let statusBadge: SKLabelNode
    private let previewBadge: SKLabelNode
    private var apDots: [SKShapeNode] = []
    private let barWidth: CGFloat
    
    init(model: UnitModel, tileSize: CGFloat) {
        self.model = model
        
        let spriteDim = model.unitClass == .golemBoss ? tileSize * 0.84 : tileSize * 0.72
        self.barWidth = tileSize * 0.86
        self.shadowNode = SKShapeNode(rectOf: CGSize(width: spriteDim * 0.78, height: 6))
        self.selectionRing = SKShapeNode(rectOf: CGSize(width: tileSize - 8, height: tileSize - 8), cornerRadius: 2)
        
        let frames = PixelSpriteRenderer.shared.idleFrames(for: model.unitClass)
        self.spriteNode = SKSpriteNode(texture: frames.first, size: CGSize(width: spriteDim, height: spriteDim))
        
        self.hpBarBg = SKShapeNode(rectOf: CGSize(width: barWidth, height: 6))
        self.hpBarFill = SKShapeNode(rectOf: CGSize(width: barWidth - 2, height: 4))
        self.hpText = SKLabelNode(fontNamed: "Menlo-Bold")
        self.threatBadge = SKLabelNode(fontNamed: "Menlo-Bold")
        self.statusBadge = SKLabelNode(fontNamed: "Menlo-Bold")
        self.previewBadge = SKLabelNode(fontNamed: "Menlo-Bold")
        
        super.init()
        setupVisuals(spriteDim: spriteDim, frames: frames)
    }
    
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupVisuals(spriteDim: CGFloat, frames: [SKTexture]) {
        shadowNode.fillColor = SKColor(white: 0.0, alpha: 0.55)
        shadowNode.strokeColor = .clear
        shadowNode.position = CGPoint(x: 0, y: -spriteDim * 0.44)
        shadowNode.zPosition = 0
        addChild(shadowNode)
        
        selectionRing.fillColor = .clear
        selectionRing.strokeColor = SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 1.0)
        selectionRing.lineWidth = 2.5
        selectionRing.isHidden = true
        selectionRing.zPosition = 1
        addChild(selectionRing)
        
        bodyContainer.zPosition = 2
        addChild(bodyContainer)
        
        spriteNode.position = CGPoint(x: 0, y: 2)
        bodyContainer.addChild(spriteNode)
        
        if frames.count >= 2 {
            let animateIdle = SKAction.animate(with: frames, timePerFrame: 0.42, resize: false, restore: false)
            spriteNode.run(SKAction.repeatForever(animateIdle))
        }
        
        let blinkRing = SKAction.sequence([
            SKAction.fadeAlpha(to: 0.35, duration: 0.45),
            SKAction.fadeAlpha(to: 1.0, duration: 0.45)
        ])
        selectionRing.run(SKAction.repeatForever(blinkRing))
        
        let barY = -spriteDim * 0.52 - 3
        hpBarBg.fillColor = SKColor(red: 0.07, green: 0.08, blue: 0.12, alpha: 1.0)
        hpBarBg.strokeColor = .white
        hpBarBg.lineWidth = 1.2
        hpBarBg.position = CGPoint(x: 0, y: barY)
        hpBarBg.zPosition = 3
        addChild(hpBarBg)
        
        hpBarFill.fillColor = model.team == .player
            ? SKColor(red: 0.08, green: 0.85, blue: 0.45, alpha: 1.0)
            : SKColor(red: 0.92, green: 0.20, blue: 0.28, alpha: 1.0)
        hpBarFill.strokeColor = .clear
        hpBarFill.position = CGPoint(x: 0, y: barY)
        hpBarFill.zPosition = 4
        addChild(hpBarFill)
        
        hpText.fontSize = 8.5
        hpText.fontColor = .white
        hpText.position = CGPoint(x: 0, y: barY - 11)
        hpText.zPosition = 4
        addChild(hpText)
        
        statusBadge.fontSize = 8.5
        statusBadge.position = CGPoint(x: 0, y: spriteDim * 0.52 + 4)
        statusBadge.zPosition = 6
        statusBadge.isHidden = true
        addChild(statusBadge)
        
        previewBadge.fontSize = 9.5
        previewBadge.position = CGPoint(x: 0, y: spriteDim * 0.52 + 15)
        previewBadge.zPosition = 8
        previewBadge.isHidden = true
        addChild(previewBadge)
        
        if model.team == .player {
            let pipSize: CGFloat = 5.0
            let spacing: CGFloat = 7.0
            let startX = -CGFloat(model.maxAP - 1) * spacing / 2.0
            for i in 0..<model.maxAP {
                let pip = SKShapeNode(rectOf: CGSize(width: pipSize, height: pipSize))
                pip.position = CGPoint(x: startX + CGFloat(i) * spacing, y: spriteDim * 0.52 + 6)
                pip.lineWidth = 1.0
                pip.strokeColor = .black
                pip.zPosition = 4
                addChild(pip)
                apDots.append(pip)
            }
        } else {
            threatBadge.text = "!"
            threatBadge.fontSize = 13
            threatBadge.fontColor = SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
            threatBadge.position = CGPoint(x: spriteDim * 0.44, y: spriteDim * 0.36)
            threatBadge.zPosition = 6
            threatBadge.isHidden = true
            
            let bounce = SKAction.sequence([
                SKAction.moveBy(x: 0, y: 3, duration: 0.30),
                SKAction.moveBy(x: 0, y: -3, duration: 0.30)
            ])
            threatBadge.run(SKAction.repeatForever(bounce))
            addChild(threatBadge)
        }
        
        updateStatsDisplay()
    }
    
    func setSelectedVisual(_ selected: Bool) {
        selectionRing.isHidden = !selected
    }
    
    func setDamagePreview(_ text: String?, isCrit: Bool = false) {
        guard let text = text else {
            previewBadge.isHidden = true
            return
        }
        previewBadge.text = text
        previewBadge.fontColor = isCrit
            ? SKColor(red: 1.0, green: 0.85, blue: 0.20, alpha: 1.0)
            : .white
        previewBadge.isHidden = false
    }
    
    func setIntentText(_ text: String?) {
        guard model.team == .enemy else { return }
        if let text = text {
            threatBadge.text = text
            threatBadge.fontSize = 9.5
            threatBadge.isHidden = false
        } else {
            threatBadge.isHidden = true
        }
    }
    
    func updateStatsDisplay() {
        let ratio = max(0, min(1, CGFloat(model.currentHP) / CGFloat(model.maxHP)))
        hpBarFill.xScale = max(0.01, ratio)
        
        if model.team == .player {
            hpText.text = "L\(model.level) \(model.currentHP)/\(model.maxHP)"
        } else {
            hpText.text = "\(model.currentHP)/\(model.maxHP)"
            if model.shockTurns > 0 {
                statusBadge.isHidden = false
                statusBadge.text = "⚡SHOCK"
                statusBadge.fontColor = SKColor(red: 0.80, green: 0.62, blue: 1.0, alpha: 1.0)
            } else if model.poisonTurns > 0 {
                statusBadge.isHidden = false
                statusBadge.text = "☠POISON"
                statusBadge.fontColor = SKColor(red: 0.25, green: 0.98, blue: 0.65, alpha: 1.0)
            } else {
                statusBadge.isHidden = true
            }
        }
        
        for (index, dot) in apDots.enumerated() {
            if index < model.currentAP {
                dot.fillColor = index >= 3
                    ? SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
                    : SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 1.0)
            } else {
                dot.fillColor = SKColor(white: 0.20, alpha: 0.85)
            }
        }
    }
    
    func setThreatWarning(_ active: Bool) {
        threatBadge.isHidden = !active
    }
    
    func playHitFlash() {
        let flashWhite = SKAction.colorize(with: .white, colorBlendFactor: 1.0, duration: 0.05)
        let restore = SKAction.colorize(withColorBlendFactor: 0.0, duration: 0.08)
        let squash = SKAction.scaleX(to: 1.24, y: 0.78, duration: 0.05)
        let bounceBack = SKAction.scaleX(to: 1.0, y: 1.0, duration: 0.08)
        spriteNode.run(SKAction.sequence([flashWhite, restore]))
        bodyContainer.run(SKAction.sequence([squash, bounceBack]))
    }
    
    func playHealPulse() {
        let tintGreen = SKAction.colorize(with: .green, colorBlendFactor: 0.75, duration: 0.12)
        let restore = SKAction.colorize(withColorBlendFactor: 0.0, duration: 0.14)
        let scaleUp = SKAction.scale(to: 1.20, duration: 0.12)
        let scaleDown = SKAction.scale(to: 1.0, duration: 0.14)
        spriteNode.run(SKAction.sequence([tintGreen, restore]))
        bodyContainer.run(SKAction.sequence([scaleUp, scaleDown]))
    }
}
