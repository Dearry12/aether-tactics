import SpriteKit
import UIKit

final class PixelSpriteRenderer {
    static let shared = PixelSpriteRenderer()
    
    private var frameCache: [UnitClass: [SKTexture]] = [:]
    
    private init() {}
    
    func texture(for unitClass: UnitClass) -> SKTexture {
        return idleFrames(for: unitClass).first ?? SKTexture()
    }
    
    func idleFrames(for unitClass: UnitClass) -> [SKTexture] {
        if let cached = frameCache[unitClass] {
            return cached
        }
        
        let frames: [SKTexture]
        switch unitClass {
        case .vanguard:
            frames = [
                buildVanguardFrame(bobOffset: 0),
                buildVanguardFrame(bobOffset: 1)
            ]
        case .arcanist:
            frames = [
                buildArcanistFrame(bobOffset: 0),
                buildArcanistFrame(bobOffset: 1)
            ]
        case .shadowblade:
            frames = [
                buildShadowbladeFrame(bobOffset: 0),
                buildShadowbladeFrame(bobOffset: 1)
            ]
        case .chronomancer:
            frames = [
                buildChronomancerFrame(bobOffset: 0),
                buildChronomancerFrame(bobOffset: 1)
            ]
        case .skeletonMinion:
            frames = [
                buildSkeletonFrame(bobOffset: 0),
                buildSkeletonFrame(bobOffset: 1)
            ]
        case .shadowAssassin:
            frames = [
                buildShadowAssassinFrame(bobOffset: 0),
                buildShadowAssassinFrame(bobOffset: 1)
            ]
        case .necroMage:
            frames = [
                buildNecroMageFrame(bobOffset: 0),
                buildNecroMageFrame(bobOffset: 1)
            ]
        case .golemBoss:
            frames = [
                buildGolemBossFrame(bobOffset: 0),
                buildGolemBossFrame(bobOffset: 1)
            ]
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
            
            // Plume & Helmet
            px(7, 1 + bobOffset, 2, 1, cyan)
            px(5, 2 + bobOffset, 6, 4, steel)
            px(6, 3 + bobOffset, 4, 2, cyan)
            
            // Armor Torso
            px(4, 6 + bobOffset, 8, 6, steel)
            px(6, 7 + bobOffset, 4, 3, darkSteel)
            px(7, 8 + bobOffset, 2, 2, gold)
            
            // Boots
            px(5, 12 + bobOffset, 2, 3, darkSteel)
            px(9, 12 + bobOffset, 2, 3, darkSteel)
            
            // Tower Shield (Left) & Broadsword (Right)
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
            
            // Wizard Hat
            px(7, 1 + bobOffset, 2, 1, violet)
            px(6, 2 + bobOffset, 4, 1, violet)
            px(4, 3 + bobOffset, 8, 2, violet)
            
            // Face & Glowing Eyes
            px(5, 5 + bobOffset, 6, 2, darkViolet)
            px(6, 5 + bobOffset, 4, 1, cyan)
            
            // Robe
            px(4, 7 + bobOffset, 8, 6, violet)
            px(7, 7 + bobOffset, 2, 6, darkViolet)
            px(5, 13 + bobOffset, 6, 2, darkViolet)
            
            // Aether Staff (Left)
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
            
            // Ninja Hood & Visor
            px(5, 2 + bobOffset, 6, 4, emerald)
            px(6, 4 + bobOffset, 4, 1, cyan)
            
            // Tunic & Gold Sash
            px(4, 6 + bobOffset, 8, 6, emerald)
            px(5, 9 + bobOffset, 6, 1, gold)
            px(6, 7 + bobOffset, 4, 2, darkGreen)
            
            // Legs
            px(5, 12 + bobOffset, 2, 3, darkGreen)
            px(9, 12 + bobOffset, 2, 3, darkGreen)
            
            // Twin Daggers
            px(2, 7 + bobOffset, 2, 1, blade)
            px(12, 7 + bobOffset, 2, 1, blade)
        }
    }
    
    private func buildChronomancerFrame(bobOffset: Int) -> SKTexture {
        return renderGrid { px in
            let robe = UIColor(red: 0.14, green: 0.42, blue: 0.78, alpha: 1.0)
            let gold = UIColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
            let cyan = UIColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 1.0)
            
            // Hood & Visor
            px(5, 2 + bobOffset, 6, 4, robe)
            px(6, 3 + bobOffset, 4, 2, cyan)
            
            // Robe & Gold Trim
            px(4, 6 + bobOffset, 8, 7, robe)
            px(7, 6 + bobOffset, 2, 7, gold)
            px(5, 13 + bobOffset, 2, 2, gold)
            px(9, 13 + bobOffset, 2, 2, gold)
            
            // Hourglass Staff (Right)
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
            
            // Skull
            px(5, 2 + bobOffset, 6, 4, bone)
            px(6, 4 + bobOffset, 1, 1, crimson)
            px(9, 4 + bobOffset, 1, 1, crimson)
            
            // Pauldrons & Ribcage
            px(3, 6 + bobOffset, 2, 3, crimson)
            px(11, 6 + bobOffset, 2, 3, crimson)
            px(5, 6 + bobOffset, 6, 5, bone)
            px(6, 7 + bobOffset, 4, 1, shade)
            px(6, 9 + bobOffset, 4, 1, shade)
            
            // Legs & Shield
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
            
            // Cowl & Headband
            px(5, 2 + bobOffset, 6, 4, crimson)
            px(5, 3 + bobOffset, 6, 1, gold)
            px(6, 4 + bobOffset, 4, 1, darkRed)
            
            // Stealth Armor
            px(4, 6 + bobOffset, 8, 6, crimson)
            px(6, 6 + bobOffset, 4, 6, darkRed)
            
            // Boots & Blades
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
            
            // Hood
            px(5, 2 + bobOffset, 6, 4, cloak)
            px(6, 4 + bobOffset, 1, 1, toxic)
            px(9, 4 + bobOffset, 1, 1, toxic)
            
            // Robe
            px(4, 6 + bobOffset, 8, 8, cloak)
            px(7, 6 + bobOffset, 2, 8, trim)
            
            // Soul Staff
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
            
            // Crown Horns & Head
            px(4, 1 + bobOffset, 2, 2, gold)
            px(10, 1 + bobOffset, 2, 2, gold)
            px(5, 2 + bobOffset, 6, 3, stone)
            px(6, 3 + bobOffset, 4, 1, magma)
            
            // Massive Torso & Molten Core
            px(2, 5 + bobOffset, 12, 7, stone)
            px(6, 6 + bobOffset, 4, 4, darkStone)
            px(7, 7 + bobOffset, 2, 2, magma)
            
            // Heavy Fists & Pillars
            px(1, 6 + bobOffset, 2, 6, darkStone)
            px(13, 6 + bobOffset, 2, 6, darkStone)
            px(4, 12 + bobOffset, 3, 3, darkStone)
            px(9, 12 + bobOffset, 3, 3, darkStone)
        }
    }
}
