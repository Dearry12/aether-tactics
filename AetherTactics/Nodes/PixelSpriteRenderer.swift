import SpriteKit
import UIKit

enum PixelSpriteKey: Hashable {
    case vanguardIdle1, vanguardIdle2
    case arcanistIdle1, arcanistIdle2
    case shadowbladeIdle1, shadowbladeIdle2
    case chronomancerIdle1, chronomancerIdle2
    case skeletonIdle1, skeletonIdle2
    case shadowAssassinIdle1, shadowAssassinIdle2
    case necroMageIdle1, necroMageIdle2
    case golemBossIdle1, golemBossIdle2
    case tileFloor, tileObstacle, tileChest, tileTrap, tileShrine, tileWater
}

enum AetherAssetHelper {
    /// Memuat tekstur dari Assets.xcassets dengan mode Nearest Neighbor agar pixel art tajam.
    static func texture(named name: String) -> SKTexture? {
        guard let image = UIImage(named: name) else { return nil }
        let tex = SKTexture(image: image)
        tex.filteringMode = .nearest
        return tex
    }

    /// Animasi idle (bobbing naik-turun + napas squash & stretch) agar PNG tunggal terasa hidup.
    static func applyIdleMotion(
        to node: SKNode,
        bobHeight: CGFloat = 1.8,
        period: TimeInterval = 0.75
    ) {
        node.removeAction(forKey: "aether_idle")

        let up = SKAction.moveBy(x: 0, y: bobHeight, duration: period * 0.5)
        up.timingMode = .easeInEaseOut
        let bob = SKAction.sequence([up, up.reversed()])

        let stretch = SKAction.scaleX(to: 1.03, y: 0.97, duration: period * 0.5)
        stretch.timingMode = .easeInEaseOut
        let squash = SKAction.scaleX(to: 0.97, y: 1.03, duration: period * 0.5)
        squash.timingMode = .easeInEaseOut
        let breath = SKAction.sequence([stretch, squash])

        node.run(SKAction.repeatForever(SKAction.group([bob, breath])), withKey: "aether_idle")
    }

    /// Gerak maju cepat (lunge) saat menyerang lalu kembali ke posisi awal.
    static func applyLunge(to node: SKNode, toward delta: CGVector) {
        let forward = SKAction.move(by: delta, duration: 0.08)
        forward.timingMode = .easeOut
        let back = SKAction.move(by: CGVector(dx: -delta.dx, dy: -delta.dy), duration: 0.12)
        back.timingMode = .easeIn
        node.run(SKAction.sequence([forward, back]), withKey: "aether_lunge")
    }

    /// Flash warna singkat saat unit menerima damage.
    static func applyHitFlash(to sprite: SKSpriteNode, color: UIColor = .white) {
        let colorize = SKAction.colorize(with: color, colorBlendFactor: 0.75, duration: 0.06)
        let restore = SKAction.colorize(withColorBlendFactor: 0.0, duration: 0.10)
        sprite.run(SKAction.sequence([colorize, restore]), withKey: "aether_flash")
    }
}

final class PixelSpriteRenderer {
    static let shared = PixelSpriteRenderer()
    
    private var frameCache: [UnitClass: [SKTexture]] = [:]
    private var keyCache: [PixelSpriteKey: SKTexture] = [:]
    
    private init() {}
    
    func texture(for unitClass: UnitClass) -> SKTexture {
        return idleFrames(for: unitClass).first ?? SKTexture()
    }
    
    func texture(for key: PixelSpriteKey) -> SKTexture {
        if let cached = keyCache[key] {
            return cached
        }
        
        let tex: SKTexture
        switch key {
        case .vanguardIdle1: tex = buildVanguardFrame(bobOffset: 0)
        case .vanguardIdle2: tex = buildVanguardFrame(bobOffset: 1)
        case .arcanistIdle1: tex = buildArcanistFrame(bobOffset: 0)
        case .arcanistIdle2: tex = buildArcanistFrame(bobOffset: 1)
        case .shadowbladeIdle1: tex = buildShadowbladeFrame(bobOffset: 0)
        case .shadowbladeIdle2: tex = buildShadowbladeFrame(bobOffset: 1)
        case .chronomancerIdle1: tex = buildChronomancerFrame(bobOffset: 0)
        case .chronomancerIdle2: tex = buildChronomancerFrame(bobOffset: 1)
        case .skeletonIdle1: tex = buildSkeletonFrame(bobOffset: 0)
        case .skeletonIdle2: tex = buildSkeletonFrame(bobOffset: 1)
        case .shadowAssassinIdle1: tex = buildShadowAssassinFrame(bobOffset: 0)
        case .shadowAssassinIdle2: tex = buildShadowAssassinFrame(bobOffset: 1)
        case .necroMageIdle1: tex = buildNecroMageFrame(bobOffset: 0)
        case .necroMageIdle2: tex = buildNecroMageFrame(bobOffset: 1)
        case .golemBossIdle1: tex = buildGolemBossFrame(bobOffset: 0)
        case .golemBossIdle2: tex = buildGolemBossFrame(bobOffset: 1)
        case .tileFloor: tex = buildTileTexture(.floor)
        case .tileObstacle: tex = buildTileTexture(.obstacle)
        case .tileChest: tex = buildTileTexture(.chest)
        case .tileTrap: tex = buildTileTexture(.trap)
        case .tileShrine: tex = buildTileTexture(.shrine)
        case .tileWater: tex = buildTileTexture(.water)
        }
        
        keyCache[key] = tex
        return tex
    }
    
    func idleFrames(for unitClass: UnitClass) -> [SKTexture] {
        if let cached = frameCache[unitClass] {
            return cached
        }
        
        let frames: [SKTexture]
        switch unitClass {
        case .vanguard:
            frames = [texture(for: .vanguardIdle1), texture(for: .vanguardIdle2)]
        case .arcanist:
            frames = [texture(for: .arcanistIdle1), texture(for: .arcanistIdle2)]
        case .shadowblade:
            frames = [texture(for: .shadowbladeIdle1), texture(for: .shadowbladeIdle2)]
        case .chronomancer:
            frames = [texture(for: .chronomancerIdle1), texture(for: .chronomancerIdle2)]
        case .skeletonMinion:
            frames = [texture(for: .skeletonIdle1), texture(for: .skeletonIdle2)]
        case .shadowAssassin:
            frames = [texture(for: .shadowAssassinIdle1), texture(for: .shadowAssassinIdle2)]
        case .necroMage:
            frames = [texture(for: .necroMageIdle1), texture(for: .necroMageIdle2)]
        case .golemBoss:
            frames = [texture(for: .golemBossIdle1), texture(for: .golemBossIdle2)]
        }
        
        frameCache[unitClass] = frames
        return frames
    }
    
    // MARK: - Helper Canvas
    private func renderGrid(_ draw: (_ px: (Int, Int, Int, Int, UIColor) -> Void) -> Void) -> SKTexture {
        let grid = 16
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: grid, height: grid))
        let img = renderer.image { ctx in
            let cg = ctx.cgContext
            let px: (Int, Int, Int, Int, UIColor) -> Void = { x, y, w, h, color in
                color.setFill()
                cg.fill(CGRect(x: x, y: y, width: w, height: h))
            }
            draw(px)
        }
        let tex = SKTexture(image: img)
        tex.filteringMode = .nearest
        return tex
    }
    
    // MARK: - Hero Sprites
    private func buildVanguardFrame(bobOffset: Int) -> SKTexture {
        return renderGrid { px in
            let steel = UIColor(red: 0.72, green: 0.82, blue: 0.92, alpha: 1.0)
            let darkSteel = UIColor(red: 0.36, green: 0.46, blue: 0.60, alpha: 1.0)
            let cyan = UIColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 1.0)
            let gold = UIColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
            
            px(7, 1 + bobOffset, 2, 1, cyan)
            px(5, 2 + bobOffset, 6, 4, steel)
            px(6, 3 + bobOffset, 4, 2, cyan)
            px(4, 6 + bobOffset, 8, 6, steel)
            px(6, 7 + bobOffset, 4, 3, darkSteel)
            px(7, 8 + bobOffset, 2, 2, gold)
            px(5, 12 + bobOffset, 2, 3, darkSteel)
            px(9, 12 + bobOffset, 2, 3, darkSteel)
            px(2, 5 + bobOffset, 2, 7, cyan)
            px(13, 3 + bobOffset, 1, 8, .white)
            px(12, 9 + bobOffset, 3, 1, gold)
        }
    }
    
    private func buildArcanistFrame(bobOffset: Int) -> SKTexture {
        return renderGrid { px in
            let violet = UIColor(red: 0.56, green: 0.26, blue: 0.92, alpha: 1.0)
            let darkViolet = UIColor(red: 0.34, green: 0.14, blue: 0.62, alpha: 1.0)
            let cyan = UIColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 1.0)
            let staffWood = UIColor(red: 0.76, green: 0.56, blue: 0.32, alpha: 1.0)
            
            px(7, 1 + bobOffset, 2, 1, violet)
            px(6, 2 + bobOffset, 4, 1, violet)
            px(4, 3 + bobOffset, 8, 2, violet)
            px(5, 5 + bobOffset, 6, 2, darkViolet)
            px(6, 5 + bobOffset, 4, 1, cyan)
            px(4, 7 + bobOffset, 8, 6, violet)
            px(7, 7 + bobOffset, 2, 6, darkViolet)
            px(5, 13 + bobOffset, 6, 2, darkViolet)
            px(2, 5 + bobOffset, 1, 10, staffWood)
            px(1, 4 + bobOffset, 3, 2, .white)
            px(2, 3 + bobOffset, 1, 1, cyan)
        }
    }
    
    private func buildShadowbladeFrame(bobOffset: Int) -> SKTexture {
        return renderGrid { px in
            let emerald = UIColor(red: 0.12, green: 0.78, blue: 0.48, alpha: 1.0)
            let darkGreen = UIColor(red: 0.08, green: 0.46, blue: 0.30, alpha: 1.0)
            let cyan = UIColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 1.0)
            let gold = UIColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
            let blade = UIColor(white: 0.88, alpha: 1.0)
            
            px(5, 2 + bobOffset, 6, 4, emerald)
            px(6, 4 + bobOffset, 4, 1, cyan)
            px(4, 6 + bobOffset, 8, 6, emerald)
            px(5, 9 + bobOffset, 6, 1, gold)
            px(6, 7 + bobOffset, 4, 2, darkGreen)
            px(5, 12 + bobOffset, 2, 3, darkGreen)
            px(9, 12 + bobOffset, 2, 3, darkGreen)
            px(2, 7 + bobOffset, 2, 1, blade)
            px(12, 7 + bobOffset, 2, 1, blade)
        }
    }
    
    private func buildChronomancerFrame(bobOffset: Int) -> SKTexture {
        return renderGrid { px in
            let robe = UIColor(red: 0.14, green: 0.42, blue: 0.78, alpha: 1.0)
            let gold = UIColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
            let cyan = UIColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 1.0)
            
            px(5, 2 + bobOffset, 6, 4, robe)
            px(6, 3 + bobOffset, 4, 2, cyan)
            px(4, 6 + bobOffset, 8, 7, robe)
            px(7, 6 + bobOffset, 2, 7, gold)
            px(5, 13 + bobOffset, 2, 2, gold)
            px(9, 13 + bobOffset, 2, 2, gold)
            px(13, 3 + bobOffset, 1, 11, gold)
            px(12, 2 + bobOffset, 3, 2, cyan)
            px(12, 5 + bobOffset, 3, 1, gold)
        }
    }
    
    // MARK: - Enemy & Boss Sprites
    private func buildSkeletonFrame(bobOffset: Int) -> SKTexture {
        return renderGrid { px in
            let bone = UIColor(white: 0.90, alpha: 1.0)
            let shade = UIColor(white: 0.65, alpha: 1.0)
            let crimson = UIColor(red: 0.90, green: 0.20, blue: 0.24, alpha: 1.0)
            
            px(5, 2 + bobOffset, 6, 4, bone)
            px(6, 4 + bobOffset, 1, 1, crimson)
            px(9, 4 + bobOffset, 1, 1, crimson)
            px(3, 6 + bobOffset, 2, 3, crimson)
            px(11, 6 + bobOffset, 2, 3, crimson)
            px(5, 6 + bobOffset, 6, 5, bone)
            px(6, 7 + bobOffset, 4, 1, shade)
            px(6, 9 + bobOffset, 4, 1, shade)
            px(5, 11 + bobOffset, 2, 4, bone)
            px(9, 11 + bobOffset, 2, 4, bone)
            px(12, 8 + bobOffset, 2, 3, shade)
        }
    }
    
    private func buildShadowAssassinFrame(bobOffset: Int) -> SKTexture {
        return renderGrid { px in
            let crimson = UIColor(red: 0.86, green: 0.16, blue: 0.22, alpha: 1.0)
            let darkRed = UIColor(red: 0.42, green: 0.08, blue: 0.12, alpha: 1.0)
            let gold = UIColor(red: 1.0, green: 0.78, blue: 0.28, alpha: 1.0)
            
            px(5, 2 + bobOffset, 6, 4, crimson)
            px(5, 3 + bobOffset, 6, 1, gold)
            px(6, 4 + bobOffset, 4, 1, darkRed)
            px(4, 6 + bobOffset, 8, 6, crimson)
            px(6, 6 + bobOffset, 4, 6, darkRed)
            px(5, 12 + bobOffset, 2, 3, darkRed)
            px(9, 12 + bobOffset, 2, 3, darkRed)
            px(2, 7 + bobOffset, 2, 1, gold)
            px(12, 7 + bobOffset, 2, 1, gold)
        }
    }
    
    private func buildNecroMageFrame(bobOffset: Int) -> SKTexture {
        return renderGrid { px in
            let cloak = UIColor(red: 0.24, green: 0.12, blue: 0.32, alpha: 1.0)
            let trim = UIColor(red: 0.75, green: 0.18, blue: 0.34, alpha: 1.0)
            let toxic = UIColor(red: 0.18, green: 0.95, blue: 0.58, alpha: 1.0)
            let bone = UIColor(white: 0.85, alpha: 1.0)
            
            px(5, 2 + bobOffset, 6, 4, cloak)
            px(6, 4 + bobOffset, 1, 1, toxic)
            px(9, 4 + bobOffset, 1, 1, toxic)
            px(4, 6 + bobOffset, 8, 8, cloak)
            px(7, 6 + bobOffset, 2, 8, trim)
            px(2, 4 + bobOffset, 1, 11, bone)
            px(1, 3 + bobOffset, 3, 2, toxic)
        }
    }
    
    private func buildGolemBossFrame(bobOffset: Int) -> SKTexture {
        return renderGrid { px in
            let stone = UIColor(red: 0.32, green: 0.36, blue: 0.44, alpha: 1.0)
            let darkStone = UIColor(red: 0.18, green: 0.20, blue: 0.26, alpha: 1.0)
            let magma = UIColor(red: 1.0, green: 0.32, blue: 0.22, alpha: 1.0)
            let gold = UIColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
            
            px(4, 1 + bobOffset, 2, 2, gold)
            px(10, 1 + bobOffset, 2, 2, gold)
            px(5, 2 + bobOffset, 6, 3, stone)
            px(6, 3 + bobOffset, 4, 1, magma)
            px(2, 5 + bobOffset, 12, 7, stone)
            px(6, 6 + bobOffset, 4, 4, darkStone)
            px(7, 7 + bobOffset, 2, 2, magma)
            px(1, 6 + bobOffset, 2, 6, darkStone)
            px(13, 6 + bobOffset, 2, 6, darkStone)
            px(4, 12 + bobOffset, 3, 3, darkStone)
            px(9, 12 + bobOffset, 3, 3, darkStone)
        }
    }
    
    // MARK: - Terrain Icons for Field Guide
    private func buildTileTexture(_ type: TileType) -> SKTexture {
        return renderGrid { px in
            switch type {
            case .floor:
                px(2, 2, 12, 12, UIColor(red: 0.12, green: 0.15, blue: 0.22, alpha: 1.0))
            case .obstacle:
                px(3, 1, 10, 2, UIColor(white: 0.85, alpha: 1.0))
                px(4, 3, 8, 10, UIColor(white: 0.55, alpha: 1.0))
                px(3, 13, 10, 2, UIColor(white: 0.78, alpha: 1.0))
            case .chest:
                px(2, 3, 12, 10, UIColor(red: 0.55, green: 0.30, blue: 0.08, alpha: 1.0))
                px(3, 4, 10, 8, UIColor(red: 0.95, green: 0.74, blue: 0.18, alpha: 1.0))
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
            case .water:
                let deep = UIColor(red: 0.15, green: 0.65, blue: 1.0, alpha: 1.0)
                let foam = UIColor(red: 0.45, green: 0.90, blue: 1.0, alpha: 1.0)
                px(2, 3, 5, 2, foam)
                px(9, 4, 5, 2, deep)
                px(3, 7, 6, 2, deep)
                px(10, 8, 4, 2, foam)
                px(2, 11, 5, 2, foam)
            }
        }
    }
}
