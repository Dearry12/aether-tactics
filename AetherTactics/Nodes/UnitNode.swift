import SpriteKit

enum AetherSpriteCatalog {
    static func unitAssetName(forKey rawKey: String) -> String? {
        switch rawKey.lowercased() {
        case "vanguard": return "unit_vanguard"
        case "arcanist": return "unit_arcanist"
        case "shadowblade", "rogue": return "unit_shadowblade"
        case "chronomancer", "time": return "unit_chronomancer"
        case "skeleton", "skeleton_minion": return "unit_skeleton"
        case "assassin", "shadow_assassin": return "unit_assassin"
        case "necro", "necro_mage": return "unit_necro"
        case "golem", "golem_boss", "boss": return "unit_golem"
        default: return nil
        }
    }

    static func relicAssetName(forKey rawKey: String) -> String? {
        let normalized = rawKey.lowercased().replacingOccurrences(of: " ", with: "_")
        switch normalized {
        case "mirror_shield", "mirrorshield": return "relic_mirror_shield"
        case "tesla_coil", "teslacoil": return "relic_tesla_coil"
        case "venom_vial", "venomvial": return "relic_venom_vial"
        case "aether_hourglass", "aetherhourglass", "hourglass": return "relic_aether_hourglass"
        default: return nil
        }
    }
}

extension UnitNode {
    /// Mengganti sprite prosedural bawaan dengan aset kustom (bukan menumpuk).
    func applyUnitSpriteAsset(
        unitKey: String,
        tileSize: CGSize,
        isBoss: Bool = false,
        yOffsetAboveBar: CGFloat = 4
    ) {
        childNode(withName: "unit_custom_sprite")?.removeFromParent()

        guard let assetName = AetherSpriteCatalog.unitAssetName(forKey: unitKey),
              let tex = AetherAssetHelper.texture(named: assetName) else {
            spriteNode.isHidden = false
            return
        }

        // Sembunyikan sprite prosedural agar tidak terlihat menumpuk di belakang aset kustom
        spriteNode.removeAllActions()
        spriteNode.isHidden = true

        tex.filteringMode = .nearest

        let texW = max(tex.size().width, 1)
        let texH = max(tex.size().height, 1)
        let aspect = texW / texH

        let maxHeight = min(tileSize.width, tileSize.height) * (isBoss ? 0.85 : 0.66)
        let maxWidth = tileSize.width * 0.76

        var finalHeight = maxHeight
        var finalWidth = finalHeight * aspect
        if finalWidth > maxWidth {
            finalWidth = maxWidth
            finalHeight = finalWidth / max(aspect, 0.1)
        }

        let sprite = SKSpriteNode(texture: tex, size: CGSize(width: finalWidth, height: finalHeight))
        sprite.name = "unit_custom_sprite"
        sprite.zPosition = 2
        sprite.position = CGPoint(x: 0, y: yOffsetAboveBar)

        AetherAssetHelper.applyIdleMotion(
            to: sprite,
            bobHeight: isBoss ? 0.9 : 1.2,
            period: isBoss ? 0.95 : 0.72
        )
        addChild(sprite)
    }
}




final class UnitNode: SKNode {
    let model: UnitModel
    private let tileSize: CGFloat
    
    private let groundShadow: SKShapeNode
    private let spriteNode: SKSpriteNode
    private let selectionReticle = SKNode()
    
    private let hpBarBack: SKShapeNode
    private let hpBarFill: SKShapeNode
    private let hpBarWidth: CGFloat
    private let hpTextLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    
    private var apPips: [SKShapeNode] = []
    
    private let statusBadge: SKShapeNode
    private let statusLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    
    private let intentPill: SKShapeNode
    private let intentLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    
    private let previewPill: SKShapeNode
    private let previewLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    
    init(model: UnitModel, tileSize: CGFloat) {
        self.model = model
        self.tileSize = tileSize
        
        let spriteDim = floor(tileSize * 0.72)
        self.groundShadow = SKShapeNode(rectOf: CGSize(width: spriteDim * 0.72, height: 5))
        self.groundShadow.fillColor = SKColor(white: 0.0, alpha: 0.55)
        self.groundShadow.strokeColor = .clear
        self.groundShadow.position = CGPoint(x: 0, y: -spriteDim / 2 + 2)
        self.groundShadow.zPosition = 1
        
        let frames = PixelSpriteRenderer.shared.idleFrames(for: model.unitClass)
        self.spriteNode = SKSpriteNode(texture: frames.first, size: CGSize(width: spriteDim, height: spriteDim))
        self.spriteNode.position = CGPoint(x: 0, y: 2)
        self.spriteNode.zPosition = 2
        if frames.count >= 2 {
            self.spriteNode.run(SKAction.repeatForever(SKAction.animate(with: frames, timePerFrame: 0.44)))
        }
        
        self.hpBarWidth = tileSize - 10
        self.hpBarBack = SKShapeNode(rectOf: CGSize(width: hpBarWidth, height: 5))
        self.hpBarBack.fillColor = SKColor(red: 0.12, green: 0.14, blue: 0.18, alpha: 0.95)
        self.hpBarBack.strokeColor = SKColor(white: 1.0, alpha: 0.35)
        self.hpBarBack.lineWidth = 0.8
        self.hpBarBack.position = CGPoint(x: 0, y: -tileSize / 2 + 6)
        self.hpBarBack.zPosition = 4
        
        self.hpBarFill = SKShapeNode(rectOf: CGSize(width: hpBarWidth - 2, height: 3))
        self.hpBarFill.fillColor = model.team == .player
            ? SKColor(red: 0.16, green: 0.92, blue: 0.52, alpha: 1.0)
            : SKColor(red: 0.95, green: 0.25, blue: 0.32, alpha: 1.0)
        self.hpBarFill.strokeColor = .clear
        self.hpBarFill.position = self.hpBarBack.position
        self.hpBarFill.zPosition = 5
        
        self.statusBadge = SKShapeNode(rectOf: CGSize(width: 18, height: 12))
        self.statusBadge.fillColor = SKColor(red: 0.10, green: 0.12, blue: 0.20, alpha: 0.95)
        self.statusBadge.strokeColor = .cyan
        self.statusBadge.lineWidth = 1.0
        self.statusBadge.position = CGPoint(x: -tileSize / 2 + 10, y: tileSize / 2 - 8)
        self.statusBadge.zPosition = 7
        self.statusBadge.isHidden = true
        
        self.intentPill = SKShapeNode(rectOf: CGSize(width: tileSize - 6, height: 12))
        self.intentPill.fillColor = SKColor(red: 0.68, green: 0.10, blue: 0.16, alpha: 0.95)
        self.intentPill.strokeColor = SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
        self.intentPill.lineWidth = 1.0
        self.intentPill.position = CGPoint(x: 0, y: tileSize / 2 + 6)
        self.intentPill.zPosition = 8
        self.intentPill.isHidden = true
        
        self.previewPill = SKShapeNode(rectOf: CGSize(width: tileSize + 10, height: 14))
        self.previewPill.fillColor = SKColor(red: 0.06, green: 0.08, blue: 0.14, alpha: 0.96)
        self.previewPill.strokeColor = SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
        self.previewPill.lineWidth = 1.2
        self.previewPill.position = CGPoint(x: 0, y: tileSize / 2 + 19)
        self.previewPill.zPosition = 12
        self.previewPill.isHidden = true

        
        super.init()
        
        addChild(groundShadow)
        addChild(spriteNode)
        setupSelectionReticle()
        addChild(hpBarBack)
        addChild(hpBarFill)
        
        hpTextLabel.fontSize = 7.2
        hpTextLabel.fontColor = .white
        hpTextLabel.position = CGPoint(x: 0, y: -tileSize / 2 - 4)
        hpTextLabel.zPosition = 6
        addChild(hpTextLabel)
        
        if model.team == .player {
            setupHeroAPPips()
        }
        
        statusLabel.fontSize = 8.0
        statusLabel.fontColor = .white
        statusLabel.verticalAlignmentMode = .center
        statusBadge.addChild(statusLabel)
        addChild(statusBadge)
        
        intentLabel.fontSize = 7.5
        intentLabel.fontColor = .white
        intentLabel.verticalAlignmentMode = .center
        intentPill.addChild(intentLabel)
        addChild(intentPill)
        
        previewLabel.fontSize = 8.2
        previewLabel.fontColor = SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
        previewLabel.verticalAlignmentMode = .center
        previewPill.addChild(previewLabel)
        addChild(previewPill)
        
        updateStatsDisplay()
        
        applyUnitSpriteAsset(
            unitKey: model.unitClass.rawValue,
            tileSize: CGSize(width: tileSize, height: tileSize),
            isBoss: model.unitClass == .golemBoss
        )

    }
    
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupSelectionReticle() {
        selectionReticle.zPosition = 6
        selectionReticle.isHidden = true
        let half = (tileSize - 6) / 2
        let len: CGFloat = 7
        let corners: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
            (-half, half, 1, -1),
            (half, half, -1, -1),
            (-half, -half, 1, 1),
            (half, -half, -1, 1)
        ]
        for (cx, cy, dx, dy) in corners {
            let path = CGMutablePath()
            path.move(to: CGPoint(x: cx, y: cy + dy * len))
            path.addLine(to: CGPoint(x: cx, y: cy))
            path.addLine(to: CGPoint(x: cx + dx * len, y: cy))
            let bracket = SKShapeNode(path: path)
            bracket.strokeColor = model.team == .player
                ? SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 1.0)
                : SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
            bracket.lineWidth = 2.2
            selectionReticle.addChild(bracket)
        }
        let breathe = SKAction.repeatForever(SKAction.sequence([
            SKAction.scale(to: 1.06, duration: 0.42),
            SKAction.scale(to: 0.96, duration: 0.42)
        ]))
        selectionReticle.run(breathe)
        addChild(selectionReticle)
    }
    
    private func setupHeroAPPips() {
        let pipW: CGFloat = 5.5
        let gap: CGFloat = 2.0
        let totalW = CGFloat(model.maxAP) * pipW + CGFloat(model.maxAP - 1) * gap
        let startX = -totalW / 2 + pipW / 2
        let yPos = tileSize / 2 + 4
        
        for i in 0..<model.maxAP {
            let pip = SKShapeNode(rectOf: CGSize(width: pipW, height: 4.5))
            pip.position = CGPoint(x: startX + CGFloat(i) * (pipW + gap), y: yPos)
            pip.lineWidth = 0.7
            pip.strokeColor = .white
            pip.zPosition = 6
            addChild(pip)
            apPips.append(pip)
        }
    }
    
    func updateStatsDisplay() {
        let ratio = max(0.0, min(1.0, CGFloat(model.currentHP) / CGFloat(max(1, model.maxHP))))
        hpBarFill.run(SKAction.scaleX(to: ratio, duration: 0.14))
        
        if model.team == .player {
            hpTextLabel.text = "L\(model.level) \(model.currentHP)/\(model.maxHP)"
            for (idx, pip) in apPips.enumerated() {
                if idx < model.currentAP {
                    pip.fillColor = idx >= 3
                        ? SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
                        : SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 1.0)
                } else {
                    pip.fillColor = SKColor(white: 0.15, alpha: 0.9)
                }
            }
        } else {
            hpTextLabel.text = "\(model.currentHP)/\(model.maxHP)"
        }
        
        var icons = ""
        if model.stasisTurns > 0 { icons += "❄" }
        if model.shockTurns > 0 { icons += "⚡" }
        if model.poisonTurns > 0 { icons += "☠" }
        
        if icons.isEmpty {
            statusBadge.isHidden = true
        } else {
            statusLabel.text = icons
            statusBadge.isHidden = false
            statusBadge.strokeColor = model.stasisTurns > 0 ? .cyan : (model.shockTurns > 0 ? .yellow : .green)
        }
    }
    
    func setSelectedVisual(_ selected: Bool) {
        selectionReticle.isHidden = !selected
    }
    
    func setIntentText(_ text: String?) {
        if let text = text {
            intentLabel.text = text
            intentPill.isHidden = false
        } else {
            intentPill.isHidden = true
        }
    }
    
    func setDamagePreview(_ text: String?, isCrit: Bool = false) {
        if let text = text, !text.isEmpty {
            previewLabel.text = text
            previewLabel.fontColor = isCrit
                ? SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
                : .white
            previewPill.strokeColor = isCrit
                ? SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
                : SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 1.0)
            previewPill.isHidden = false
        } else {
            previewPill.isHidden = true
        }
    }
    
    func playHitFlash() {
        let tintRed = SKAction.colorize(with: .red, colorBlendFactor: 0.85, duration: 0.06)
        let clear = SKAction.colorize(withColorBlendFactor: 0.0, duration: 0.12)
        let wobble = SKAction.sequence([
            SKAction.moveBy(x: -4, y: 0, duration: 0.03),
            SKAction.moveBy(x: 8, y: 0, duration: 0.03),
            SKAction.moveBy(x: -4, y: 0, duration: 0.03)
        ])
        spriteNode.run(SKAction.group([SKAction.sequence([tintRed, clear]), wobble]))
    }
    
    func playHealPulse() {
        let tintGreen = SKAction.colorize(with: .green, colorBlendFactor: 0.75, duration: 0.08)
        let clear = SKAction.colorize(withColorBlendFactor: 0.0, duration: 0.16)
        let hop = SKAction.sequence([
            SKAction.moveBy(x: 0, y: 5, duration: 0.09),
            SKAction.moveBy(x: 0, y: -5, duration: 0.09)
        ])
        spriteNode.run(SKAction.group([SKAction.sequence([tintGreen, clear]), hop]))
    }
}
