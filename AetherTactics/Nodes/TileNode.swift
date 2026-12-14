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

final class TileNode: SKNode {
    let coord: GridCoord
    private let tileSize: CGFloat
    
    private let baseBox: SKShapeNode
    private let terrainSprite: SKSpriteNode
    private let highlightOverlay: SKShapeNode
    private let costBadge: SKShapeNode
    private let costLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let intentBadge: SKShapeNode
    private let intentLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    
    private var currentTerrain: TileType = .floor
    private var activeIntentText: String?
    
    private static var cachedTextures: [TileType: SKTexture] = [:]
    
    init(coord: GridCoord, size: CGFloat) {
        self.coord = coord
        self.tileSize = size
        
        self.baseBox = SKShapeNode(rectOf: CGSize(width: size, height: size))
        self.baseBox.fillColor = SKColor(red: 0.10, green: 0.12, blue: 0.18, alpha: 1.0)
        self.baseBox.strokeColor = SKColor(white: 1.0, alpha: 0.14)
        self.baseBox.lineWidth = 1.5
        self.baseBox.zPosition = 1
        
        let iconDim = floor(size * 0.68)
        self.terrainSprite = SKSpriteNode(texture: nil, size: CGSize(width: iconDim, height: iconDim))
        self.terrainSprite.zPosition = 2
        self.terrainSprite.isHidden = true
        
        self.highlightOverlay = SKShapeNode(rectOf: CGSize(width: size - 2, height: size - 2))
        self.highlightOverlay.fillColor = .clear
        self.highlightOverlay.strokeColor = .clear
        self.highlightOverlay.lineWidth = 2.0
        self.highlightOverlay.zPosition = 3
        
        self.costBadge = SKShapeNode(rectOf: CGSize(width: 20, height: 12))
        self.costBadge.fillColor = SKColor(red: 0.05, green: 0.07, blue: 0.11, alpha: 0.88)
        self.costBadge.strokeColor = SKColor(red: 0.25, green: 0.95, blue: 0.55, alpha: 0.9)
        self.costBadge.lineWidth = 1.0
        self.costBadge.position = CGPoint(x: size / 2 - 12, y: size / 2 - 9)
        self.costBadge.zPosition = 5
        self.costBadge.isHidden = true
        
        self.intentBadge = SKShapeNode(rectOf: CGSize(width: size - 4, height: 12))
        self.intentBadge.fillColor = SKColor(red: 0.65, green: 0.10, blue: 0.16, alpha: 0.92)
        self.intentBadge.strokeColor = SKColor(red: 1.0, green: 0.35, blue: 0.40, alpha: 1.0)
        self.intentBadge.lineWidth = 1.0
        self.intentBadge.position = CGPoint(x: 0, y: -size / 2 + 8)
        self.intentBadge.zPosition = 5
        self.intentBadge.isHidden = true
        
        super.init()
        
        addChild(baseBox)
        addChild(terrainSprite)
        addChild(highlightOverlay)
        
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
    }
    
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    func setTerrain(_ type: TileType) {
        currentTerrain = type
        switch type {
        case .floor:
            terrainSprite.isHidden = true
            baseBox.fillColor = SKColor(red: 0.10, green: 0.12, blue: 0.18, alpha: 1.0)
            baseBox.strokeColor = SKColor(white: 1.0, alpha: 0.14)
        case .obstacle:
            terrainSprite.texture = Self.texture(for: .obstacle)
            terrainSprite.isHidden = false
            baseBox.fillColor = SKColor(red: 0.13, green: 0.15, blue: 0.21, alpha: 1.0)
            baseBox.strokeColor = SKColor(white: 0.65, alpha: 0.35)
        case .chest:
            terrainSprite.texture = Self.texture(for: .chest)
            terrainSprite.isHidden = false
            baseBox.fillColor = SKColor(red: 0.24, green: 0.19, blue: 0.08, alpha: 1.0)
            baseBox.strokeColor = SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 0.85)
        case .trap:
            terrainSprite.texture = Self.texture(for: .trap)
            terrainSprite.isHidden = false
            baseBox.fillColor = SKColor(red: 0.24, green: 0.10, blue: 0.10, alpha: 1.0)
            baseBox.strokeColor = SKColor(red: 0.92, green: 0.32, blue: 0.24, alpha: 0.75)
        case .shrine:
            terrainSprite.texture = Self.texture(for: .shrine)
            terrainSprite.isHidden = false
            baseBox.fillColor = SKColor(red: 0.08, green: 0.20, blue: 0.24, alpha: 1.0)
            baseBox.strokeColor = SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 0.80)
        case .water:
            terrainSprite.texture = Self.texture(for: .water)
            terrainSprite.isHidden = false
            baseBox.fillColor = SKColor(red: 0.07, green: 0.18, blue: 0.32, alpha: 1.0)
            baseBox.strokeColor = SKColor(red: 0.20, green: 0.72, blue: 1.0, alpha: 0.75)
        }
    }
    
    func setEnemyIntent(_ label: String?) {
        activeIntentText = label
        if let text = label {
            intentLabel.text = text
            intentBadge.isHidden = false
        } else {
            intentBadge.isHidden = true
        }
    }
    
    func setHighlight(_ highlight: TileHighlight) {
        costBadge.isHidden = true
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
            highlightOverlay.fillColor = SKColor(red: 0.95, green: 0.18, blue: 0.24, alpha: 0.26)
            highlightOverlay.strokeColor = SKColor(red: 1.0, green: 0.28, blue: 0.32, alpha: 0.95)
        case .movementRange(let cost):
            // Sorotan hijau semi-transparan agar elemen arena & intent di bawahnya tetap terlihat
            highlightOverlay.fillColor = SKColor(red: 0.10, green: 0.78, blue: 0.42, alpha: 0.22)
            highlightOverlay.strokeColor = activeIntentText != nil
                ? SKColor(red: 1.0, green: 0.35, blue: 0.35, alpha: 0.95)
                : SKColor(red: 0.18, green: 0.92, blue: 0.52, alpha: 0.85)
            costLabel.text = "-\(cost)"
            costLabel.fontColor = .white
            costBadge.strokeColor = SKColor(red: 0.22, green: 0.95, blue: 0.55, alpha: 0.9)
            costBadge.isHidden = false
        case .movePreview(let cost):
            highlightOverlay.fillColor = SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 0.30)
            highlightOverlay.strokeColor = SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
            highlightOverlay.lineWidth = 2.5
            costLabel.text = "-\(cost)"
            costLabel.fontColor = SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
            costBadge.strokeColor = SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
            costBadge.isHidden = false
        case .attackRange:
            highlightOverlay.fillColor = SKColor(red: 0.95, green: 0.22, blue: 0.28, alpha: 0.30)
            highlightOverlay.strokeColor = SKColor(red: 1.0, green: 0.32, blue: 0.36, alpha: 1.0)
            highlightOverlay.lineWidth = 2.5
        case .skillRange:
            highlightOverlay.fillColor = SKColor(red: 0.62, green: 0.28, blue: 0.96, alpha: 0.28)
            highlightOverlay.strokeColor = SKColor(red: 0.82, green: 0.55, blue: 1.0, alpha: 1.0)
            highlightOverlay.lineWidth = 2.5
        case .selected:
            highlightOverlay.fillColor = SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 0.16)
            highlightOverlay.strokeColor = .white
            highlightOverlay.lineWidth = 2.5
        }
    }
    
    // MARK: - 8-Bit Procedural Pixel Terrain Icons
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
