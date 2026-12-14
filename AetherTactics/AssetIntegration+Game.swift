import SpriteKit

// MARK: - Texture Cache & Crisp Pixel Helper
enum AetherAssetStore {
    private static var cache: [String: SKTexture] = [:]

    static func texture(named name: String) -> SKTexture? {
        if let cached = cache[name] {
            cached.filteringMode = .nearest
            return cached
        }
        let tex = SKTexture(imageNamed: name)
        guard tex.size().width > 1, tex.size().height > 1 else { return nil }
        tex.filteringMode = .nearest
        cache[name] = tex
        return tex
    }

    static func firstAvailableTexture(names: [String]) -> SKTexture? {
        for name in names {
            if let tex = texture(named: name) {
                return tex
            }
        }
        return nil
    }
}

// MARK: - MainMenuScene Background Integration
extension MainMenuScene {
    func applyRuinsBackground() {
        let nodeName = "integrated_menu_bg_ruins"
        childNode(withName: nodeName)?.removeFromParent()

        guard let texture = AetherAssetStore.firstAvailableTexture(names: [
            "menu_bg_ruins",
            "ruins_bg"
        ]) else { return }

        let sprite = SKSpriteNode(texture: texture)
        sprite.name = nodeName
        sprite.zPosition = -2
        sprite.alpha = 0.72

        let scaleX = size.width / max(texture.size().width, 1)
        let scaleY = size.height / max(texture.size().height, 1)
        sprite.setScale(max(scaleX, scaleY))
        sprite.position = CGPoint(x: size.width * 0.5, y: size.height * 0.5)

        addChild(sprite)
    }
}

// MARK: - TileNode Floor Asset Integration
extension TileNode {
    func applyFloorSprite(useTeal: Bool, tileSize: CGFloat) {
        let assetName = useTeal ? "tile_floor_teal" : "tile_floor_stone"
        let nodeName = "integrated_floor_sprite"

        guard let texture = AetherAssetStore.texture(named: assetName) else {
            childNode(withName: nodeName)?.removeFromParent()
            return
        }

        let targetSize = CGSize(width: tileSize, height: tileSize)
        if let existing = childNode(withName: nodeName) as? SKSpriteNode {
            existing.texture = texture
            existing.size = targetSize
            existing.isHidden = false
            return
        }

        let sprite = SKSpriteNode(texture: texture, size: targetSize)
        sprite.name = nodeName
        sprite.zPosition = 0.5
        sprite.alpha = 0.85
        addChild(sprite)
    }
}

// MARK: - UnitNode Sprite Integration
extension UnitNode {
    func applyRosterOrEnemySprite(unitKey: String, tileSize: CGFloat, isBoss: Bool) {
        let nodeName = "integrated_unit_sprite"
        let cleanKey = unitKey.lowercased().replacingOccurrences(of: " ", with: "_")

        guard let texture = AetherAssetStore.firstAvailableTexture(names: [
            "unit_\(cleanKey)",
            cleanKey
        ]) else {
            childNode(withName: nodeName)?.removeFromParent()
            return
        }

        let targetHeight = isBoss ? tileSize * 1.45 : tileSize * 1.15
        let aspect = texture.size().width / max(texture.size().height, 1)
        let targetSize = CGSize(width: targetHeight * aspect, height: targetHeight)

        if let existing = childNode(withName: nodeName) as? SKSpriteNode {
            existing.texture = texture
            existing.size = targetSize
            existing.isHidden = false
            return
        }

        let sprite = SKSpriteNode(texture: texture, size: targetSize)
        sprite.name = nodeName
        sprite.zPosition = 4
        sprite.position = CGPoint(x: 0, y: tileSize * 0.10)
        addChild(sprite)
    }
}

// MARK: - GameScene Corner Frame Integration
extension GameScene {
    func applyArenaCornerFrames(boardOrigin: CGPoint, boardSize: CGSize, tileSize: CGFloat) {
        let containerName = "integrated_corner_frames"
        childNode(withName: containerName)?.removeFromParent()

        guard let texture = AetherAssetStore.firstAvailableTexture(names: [
            "frame_corner",
            "arena_corner_frame"
        ]) else { return }

        let container = SKNode()
        container.name = containerName
        container.zPosition = 8

        let cornerDim = max(20, tileSize * 0.45)
        let minX = boardOrigin.x
        let maxX = boardOrigin.x + boardSize.width
        let minY = boardOrigin.y
        let maxY = boardOrigin.y + boardSize.height

        let corners: [(CGPoint, CGFloat, CGFloat)] = [
            (CGPoint(x: minX, y: maxY), 1, 1),
            (CGPoint(x: maxX, y: maxY), -1, 1),
            (CGPoint(x: minX, y: minY), 1, -1),
            (CGPoint(x: maxX, y: minY), -1, -1)
        ]

        for (pos, sx, sy) in corners {
            let corner = SKSpriteNode(texture: texture, size: CGSize(width: cornerDim, height: cornerDim))
            corner.position = pos
            corner.xScale = sx
            corner.yScale = sy
            container.addChild(corner)
        }

        addChild(container)
    }
}
