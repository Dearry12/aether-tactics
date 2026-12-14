import SpriteKit
import UIKit

enum TileHighlight {
    case normal
    case obstacle
    case chest
    case trap
    case shrine
    case water
    case enemyIntent(label: String)
    case movementRange(cost: Int)
    case movePreview(cost: Int)
    case attackRange
    case skillRange
    case selected
}

extension TileNode {
    /// Memasang tekstur dasar ubin arena (fallback ke tampilan bawaan jika nil).
    func applyBaseFloorAsset(useTealAccent: Bool, tileSize: CGSize) {
        childNode(withName: "base_floor_asset")?.removeFromParent()

        let assetName = useTealAccent ? "tile_floor_teal" : "tile_floor_stone"
        guard let tex = AetherAssetHelper.texture(named: assetName) else { return }

        tex.filteringMode = .nearest

        let floorNode = SKSpriteNode(texture: tex, size: tileSize)
        floorNode.name = "base_floor_asset"
        floorNode.zPosition = 1.2
        addChild(floorNode)
    }

    /// Menambahkan dekorasi halus (rubble / motes / brazier) tanpa menabrak unit & HP bar.
    func applyArenaPropAsset(
        propName: String,
        tileSize: CGSize,
        alpha: CGFloat = 0.55,
        scaleFactor: CGFloat = 0.65
    ) {
        childNode(withName: "arena_prop_asset")?.removeFromParent()

        guard let tex = AetherAssetHelper.texture(named: propName) else { return }

        tex.filteringMode = .nearest

        let propNode = SKSpriteNode(texture: tex)
        propNode.name = "arena_prop_asset"
        propNode.alpha = alpha
        propNode.zPosition = 1.5

        let targetSide = min(tileSize.width, tileSize.height) * scaleFactor
        let maxDim = max(tex.size().width, tex.size().height, 1)
        propNode.setScale(targetSide / maxDim)

        addChild(propNode)
    }

    /// Mengganti sprite obstacle/terrain dengan Aether Barrel (bukan menimpa).
    func applyAetherBarrelAsset(tileSize: CGSize) {
        guard let tex = AetherAssetHelper.texture(named: "prop_barrel") else { return }

        tex.filteringMode = .nearest

        let targetSide = min(tileSize.width, tileSize.height) * 0.72
        let maxDim = max(tex.size().width, tex.size().height, 1)
        let scale = targetSide / maxDim

        terrainSprite.removeAllActions()
        terrainSprite.texture = tex
        terrainSprite.size = CGSize(width: tex.size().width * scale, height: tex.size().height * scale)
        terrainSprite.isHidden = false

        AetherAssetHelper.applyIdleMotion(to: terrainSprite, bobHeight: 1.0, period: 0.9)
    }
}



final class TileNode: SKNode {
    let coord: GridCoord
    private let tileSize: CGFloat
    
    private let baseBox: SKShapeNode
    private let innerGridDetail: SKShapeNode
    private let terrainSprite: SKSpriteNode
    private let ambientAura: SKShapeNode
    private let highlightOverlay: SKShapeNode
    private let dangerBrackets = SKNode()
    private let costBadge: SKShapeNode
    private let costLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let intentBadge: SKShapeNode
    private let intentLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    
    private var currentTerrain: TileType = .floor
    private var activeIntentText: String?
    
    private static var cachedTextures: [TileType: SKTexture] = [:]
    private static var cachedWaterFrame2: SKTexture?
    
    init(coord: GridCoord, size: CGFloat) {
        self.coord = coord
        self.tileSize = size
        
        self.baseBox = SKShapeNode(rectOf: CGSize(width: size, height: size))
        self.baseBox.fillColor = SKColor(red: 0.10, green: 0.12, blue: 0.18, alpha: 1.0)
        self.baseBox.strokeColor = SKColor(white: 1.0, alpha: 0.16)
        self.baseBox.lineWidth = 1.5
        self.baseBox.zPosition = 1
        
        self.innerGridDetail = SKShapeNode(rectOf: CGSize(width: size - 6, height: size - 6))
        self.innerGridDetail.fillColor = .clear
        self.innerGridDetail.strokeColor = SKColor(white: 1.0, alpha: 0.05)
        self.innerGridDetail.lineWidth = 1.0
        self.innerGridDetail.zPosition = 1
        
        let iconDim = floor(size * 0.68)
        self.terrainSprite = SKSpriteNode(texture: nil, size: CGSize(width: iconDim, height: iconDim))
        self.terrainSprite.zPosition = 2
        self.terrainSprite.isHidden = true
        
        self.ambientAura = SKShapeNode(rectOf: CGSize(width: size * 0.62, height: size * 0.62))
        self.ambientAura.fillColor = .clear
        self.ambientAura.strokeColor = .clear
        self.ambientAura.lineWidth = 1.5
        self.ambientAura.zPosition = 2
        self.ambientAura.isHidden = true
        
        self.highlightOverlay = SKShapeNode(rectOf: CGSize(width: size - 2, height: size - 2))
        self.highlightOverlay.fillColor = .clear
        self.highlightOverlay.strokeColor = .clear
        self.highlightOverlay.lineWidth = 2.0
        self.highlightOverlay.zPosition = 3
        
        self.costBadge = SKShapeNode(rectOf: CGSize(width: 20, height: 12))
        self.costBadge.fillColor = SKColor(red: 0.05, green: 0.07, blue: 0.11, alpha: 0.92)
        self.costBadge.strokeColor = SKColor(red: 0.25, green: 0.95, blue: 0.55, alpha: 0.95)
        self.costBadge.lineWidth = 1.0
        self.costBadge.position = CGPoint(x: size / 2 - 12, y: size / 2 - 9)
        self.costBadge.zPosition = 6
        self.costBadge.isHidden = true
        
        self.intentBadge = SKShapeNode(rectOf: CGSize(width: size - 4, height: 12))
        self.intentBadge.fillColor = SKColor(red: 0.72, green: 0.10, blue: 0.16, alpha: 0.95)
        self.intentBadge.strokeColor = SKColor(red: 1.0, green: 0.42, blue: 0.45, alpha: 1.0)
        self.intentBadge.lineWidth = 1.0
        self.intentBadge.position = CGPoint(x: 0, y: -size / 2 + 8)
        self.intentBadge.zPosition = 6
        self.intentBadge.isHidden = true
        
        super.init()
        
        addChild(baseBox)
        addChild(innerGridDetail)
        addChild(ambientAura)
        addChild(terrainSprite)
        addChild(highlightOverlay)
        setupDangerBrackets()
        
        costLabel.fontSize = 8.5
        costLabel.fontColor = .white
        costLabel.verticalAlignmentMode = .center
        costBadge.addChild(costLabel)
        addChild(costBadge)
        
        intentLabel.fontSize = 7.5
        intentLabel.fontColor = .white
        intentLabel.verticalAlignmentMode = .center
        intentBadge.addChild(intentLabel)
        addChild(intentBadge)
        
        applyBaseFloorAsset(useTealAccent: false, tileSize: CGSize(width: size, height: size))
        applyArenaPropAsset(propName: "prop_motes", tileSize: CGSize(width: size, height: size), alpha: 0.35, scaleFactor: 0.55)

    }
    
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupDangerBrackets() {
        dangerBrackets.zPosition = 4
        dangerBrackets.isHidden = true
        let half = (tileSize - 6) / 2
        let len: CGFloat = 6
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
            let seg = SKShapeNode(path: path)
            seg.strokeColor = SKColor(red: 1.0, green: 0.35, blue: 0.38, alpha: 1.0)
            seg.lineWidth = 2.0
            dangerBrackets.addChild(seg)
        }
        let pulse = SKAction.repeatForever(SKAction.sequence([
            SKAction.fadeAlpha(to: 0.35, duration: 0.42),
            SKAction.fadeAlpha(to: 1.0, duration: 0.42)
        ]))
        dangerBrackets.run(pulse)
        addChild(dangerBrackets)
    }
    
    func setTerrain(_ type: TileType) {
        let changed = currentTerrain != type
        currentTerrain = type
        
        if changed {
            terrainSprite.removeAllActions()
            ambientAura.removeAllActions()
            ambientAura.isHidden = true
        }
        
        switch type {
        case .floor:
            terrainSprite.isHidden = true
            baseBox.fillColor = SKColor(red: 0.10, green: 0.12, blue: 0.18, alpha: 1.0)
            baseBox.strokeColor = SKColor(white: 1.0, alpha: 0.15)
        case .obstacle:
            terrainSprite.texture = Self.texture(for: .obstacle)
            terrainSprite.isHidden = false
            baseBox.fillColor = SKColor(red: 0.14, green: 0.16, blue: 0.22, alpha: 1.0)
            baseBox.strokeColor = SKColor(white: 0.72, alpha: 0.42)
        case .chest:
            terrainSprite.texture = Self.texture(for: .chest)
            terrainSprite.isHidden = false
            baseBox.fillColor = SKColor(red: 0.24, green: 0.19, blue: 0.08, alpha: 1.0)
            baseBox.strokeColor = SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 0.90)
            if changed {
                startAuraPulse(color: SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 0.75))
            }
        case .trap:
            terrainSprite.texture = Self.texture(for: .trap)
            terrainSprite.isHidden = false
            baseBox.fillColor = SKColor(red: 0.24, green: 0.10, blue: 0.10, alpha: 1.0)
            baseBox.strokeColor = SKColor(red: 0.92, green: 0.32, blue: 0.24, alpha: 0.80)
        case .shrine:
            terrainSprite.texture = Self.texture(for: .shrine)
            terrainSprite.isHidden = false
            baseBox.fillColor = SKColor(red: 0.08, green: 0.20, blue: 0.25, alpha: 1.0)
            baseBox.strokeColor = SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 0.85)
            if changed {
                startAuraPulse(color: SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 0.80))
            }
        case .water:
            let f1 = Self.texture(for: .water)
            let f2 = Self.waterAltTexture()
            terrainSprite.texture = f1
            terrainSprite.isHidden = false
            baseBox.fillColor = SKColor(red: 0.07, green: 0.19, blue: 0.34, alpha: 1.0)
            baseBox.strokeColor = SKColor(red: 0.25, green: 0.78, blue: 1.0, alpha: 0.85)
            if changed {
                terrainSprite.run(SKAction.repeatForever(SKAction.animate(with: [f1, f2], timePerFrame: 0.55)))
            }
        }
    }
    
    private func startAuraPulse(color: SKColor) {
        ambientAura.strokeColor = color
        ambientAura.isHidden = false
        ambientAura.setScale(0.92)
        ambientAura.alpha = 0.85
        let pulse = SKAction.repeatForever(SKAction.sequence([
            SKAction.group([SKAction.scale(to: 1.16, duration: 0.75), SKAction.fadeAlpha(to: 0.20, duration: 0.75)]),
            SKAction.group([SKAction.scale(to: 0.92, duration: 0.75), SKAction.fadeAlpha(to: 0.85, duration: 0.75)])
        ]))
        ambientAura.run(pulse)
    }
    
    func setEnemyIntent(_ label: String?) {
        activeIntentText = label
        if let text = label {
            intentLabel.text = text
            intentBadge.isHidden = false
            dangerBrackets.isHidden = false
        } else {
            intentBadge.isHidden = true
            dangerBrackets.isHidden = true
        }
    }
    
    func setHighlight(_ highlight: TileHighlight) {
        costBadge.isHidden = true
        highlightOverlay.removeAllActions()
        highlightOverlay.alpha = 1.0
        highlightOverlay.fillColor = .clear
        highlightOverlay.strokeColor = .clear
        highlightOverlay.lineWidth = 2.0
        
        switch highlight {
        case .normal:
            setTerrain(.floor)
        case .obstacle:
            setTerrain(.obstacle)
        case .chest:
            setTerrain(.chest)
        case .trap:
            setTerrain(.trap)
        case .shrine:
            setTerrain(.shrine)
        case .water:
            setTerrain(.water)
        case .enemyIntent(let label):
            setEnemyIntent(label)
            highlightOverlay.fillColor = SKColor(red: 0.95, green: 0.18, blue: 0.24, alpha: 0.24)
            highlightOverlay.strokeColor = SKColor(red: 1.0, green: 0.28, blue: 0.32, alpha: 0.95)
        case .movementRange(let cost):
            highlightOverlay.fillColor = SKColor(red: 0.10, green: 0.78, blue: 0.42, alpha: 0.13)
            highlightOverlay.strokeColor = activeIntentText != nil
                ? SKColor(red: 1.0, green: 0.35, blue: 0.35, alpha: 0.90)
                : SKColor(red: 0.18, green: 0.92, blue: 0.52, alpha: 0.75)
            costLabel.text = "-\(cost)"
            costLabel.fontColor = .white
            costBadge.strokeColor = SKColor(red: 0.22, green: 0.95, blue: 0.55, alpha: 0.90)
            costBadge.isHidden = false
        case .attackRange:
            highlightOverlay.fillColor = SKColor(red: 0.95, green: 0.22, blue: 0.28, alpha: 0.18)
            highlightOverlay.strokeColor = SKColor(red: 1.0, green: 0.35, blue: 0.40, alpha: 0.95)
            highlightOverlay.lineWidth = 2.2
        case .skillRange:
            highlightOverlay.fillColor = SKColor(red: 0.62, green: 0.28, blue: 0.96, alpha: 0.18)
            highlightOverlay.strokeColor = SKColor(red: 0.82, green: 0.55, blue: 1.0, alpha: 0.95)
            highlightOverlay.lineWidth = 2.2

        case .movePreview(let cost):
            highlightOverlay.fillColor = SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 0.28)
            highlightOverlay.strokeColor = SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
            highlightOverlay.lineWidth = 2.5
            highlightOverlay.run(SKAction.repeatForever(SKAction.sequence([
                SKAction.fadeAlpha(to: 0.55, duration: 0.35),
                SKAction.fadeAlpha(to: 1.0, duration: 0.35)
            ])))
            costLabel.text = "-\(cost)"
            costLabel.fontColor = SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
            costBadge.strokeColor = SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
            costBadge.isHidden = false
        case .selected:
            highlightOverlay.fillColor = SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 0.14)
            highlightOverlay.strokeColor = .white
            highlightOverlay.lineWidth = 2.5
        }
    }
    
    
    // MARK: - 8-Bit Procedural Pixel Terrain Icons
    private static func waterAltTexture() -> SKTexture {
        if let cached = cachedWaterFrame2 { return cached }
        let grid = 16
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: grid, height: grid))
        let img = renderer.image { ctx in
            let cg = ctx.cgContext
            func px(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ color: UIColor) {
                color.setFill()
                cg.fill(CGRect(x: x, y: y, width: w, height: h))
            }
            let deep = UIColor(red: 0.15, green: 0.65, blue: 1.0, alpha: 1.0)
            let foam = UIColor(red: 0.55, green: 0.95, blue: 1.0, alpha: 1.0)
            px(4, 3, 5, 2, deep)
            px(2, 4, 4, 2, foam)
            px(8, 7, 6, 2, foam)
            px(2, 8, 5, 2, deep)
            px(6, 11, 5, 2, foam)
            px(11, 12, 3, 2, deep)
        }
        let tex = SKTexture(image: img)
        tex.filteringMode = .nearest
        cachedWaterFrame2 = tex
        return tex
    }
    
    private static func texture(for type: TileType) -> SKTexture {
        if let cached = cachedTextures[type] { return cached }
        
        let grid = 16
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: grid, height: grid))
        let img = renderer.image { ctx in
            let cg = ctx.cgContext
            func px(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ color: UIColor) {
                color.setFill()
                cg.fill(CGRect(x: x, y: y, width: w, height: h))
            }
            
            switch type {
            case .obstacle:
                px(3, 1, 10, 2, UIColor(white: 0.85, alpha: 1.0))
                px(4, 3, 8, 10, UIColor(white: 0.55, alpha: 1.0))
                px(3, 13, 10, 2, UIColor(white: 0.78, alpha: 1.0))
                px(7, 5, 1, 3, UIColor(white: 0.22, alpha: 1.0))
                px(8, 8, 1, 3, UIColor(white: 0.22, alpha: 1.0))
            case .chest:
                px(2, 3, 12, 10, UIColor(red: 0.55, green: 0.30, blue: 0.08, alpha: 1.0))
                px(3, 4, 10, 8, UIColor(red: 0.95, green: 0.74, blue: 0.18, alpha: 1.0))
                px(2, 7, 12, 2, UIColor(red: 0.38, green: 0.20, blue: 0.05, alpha: 1.0))
                px(7, 6, 2, 4, UIColor(white: 0.92, alpha: 1.0))
            case .trap:
                px(2, 3, 12, 10, UIColor(white: 0.35, alpha: 1.0))
                px(4, 5, 2, 2, UIColor(white: 0.92, alpha: 1.0))
                px(10, 5, 2, 2, UIColor(white: 0.92, alpha: 1.0))
                px(4, 10, 2, 2, UIColor(white: 0.92, alpha: 1.0))
                px(10, 10, 2, 2, UIColor(white: 0.92, alpha: 1.0))
            case .shrine:
                px(4, 12, 8, 2, UIColor(white: 0.65, alpha: 1.0))
                px(6, 10, 4, 2, UIColor(white: 0.50, alpha: 1.0))
                px(7, 3, 2, 6, UIColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 1.0))
                px(5, 5, 6, 2, UIColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 1.0))
                px(7, 5, 2, 2, .white)
            case .water:
                let deep = UIColor(red: 0.15, green: 0.65, blue: 1.0, alpha: 1.0)
                let foam = UIColor(red: 0.45, green: 0.90, blue: 1.0, alpha: 1.0)
                px(2, 3, 5, 2, foam)
                px(9, 4, 5, 2, deep)
                px(3, 7, 6, 2, deep)
                px(10, 8, 4, 2, foam)
                px(2, 11, 5, 2, foam)
                px(8, 12, 6, 2, deep)
            case .floor:
                break
            }
        }
        let tex = SKTexture(image: img)
        tex.filteringMode = .nearest
        cachedTextures[type] = tex
        return tex
    }
}
