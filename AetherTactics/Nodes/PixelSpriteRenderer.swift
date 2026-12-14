import SpriteKit
import UIKit

enum PixelSpriteKey: String {
    case vanguardIdle1, vanguardIdle2
    case arcanistIdle1, arcanistIdle2
    case shadowbladeIdle1, shadowbladeIdle2
    case skeletonIdle1, skeletonIdle2
    case assassinIdle1, assassinIdle2
    case necroIdle1, necroIdle2
    case golemIdle1, golemIdle2
    case tilePillar
    case tileChest
    case tileTrap
    case tileShrine
    case tileWater
}

final class PixelSpriteRenderer {
    static let shared = PixelSpriteRenderer()
    private var textureCache: [PixelSpriteKey: SKTexture] = [:]
    
    private init() {}
    
    func texture(for key: PixelSpriteKey) -> SKTexture {
        if let cached = textureCache[key] {
            return cached
        }
        let tex = buildTexture(from: pixelRows(for: key))
        tex.filteringMode = .nearest
        textureCache[key] = tex
        return tex
    }
    
    func idleFrames(for unitClass: UnitClass) -> [SKTexture] {
        switch unitClass {
        case .vanguard:
            return [texture(for: .vanguardIdle1), texture(for: .vanguardIdle2)]
        case .arcanist:
            return [texture(for: .arcanistIdle1), texture(for: .arcanistIdle2)]
        case .shadowblade:
            return [texture(for: .shadowbladeIdle1), texture(for: .shadowbladeIdle2)]
        case .skeletonMinion:
            return [texture(for: .skeletonIdle1), texture(for: .skeletonIdle2)]
        case .shadowAssassin:
            return [texture(for: .assassinIdle1), texture(for: .assassinIdle2)]
        case .necroMage:
            return [texture(for: .necroIdle1), texture(for: .necroIdle2)]
        case .golemBoss:
            return [texture(for: .golemIdle1), texture(for: .golemIdle2)]
        }
    }
    
    private func buildTexture(from rows: [String]) -> SKTexture {
        let width = 16
        let height = 16
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        
        for y in 0..<height {
            let rowChars = y < rows.count ? Array(rows[y]) : []
            for x in 0..<width {
                let symbol = x < rowChars.count ? rowChars[x] : "."
                let rgba = colorRGBA(for: symbol)
                let offset = (y * width + x) * 4
                pixels[offset] = rgba.0
                pixels[offset + 1] = rgba.1
                pixels[offset + 2] = rgba.2
                pixels[offset + 3] = rgba.3
            }
        }
        
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue)
        let data = Data(pixels)
        
        guard let provider = CGDataProvider(data: data as CFData),
              let cgImage = CGImage(
                width: width,
                height: height,
                bitsPerComponent: 8,
                bitsPerPixel: 32,
                bytesPerRow: width * 4,
                space: colorSpace,
                bitmapInfo: bitmapInfo,
                provider: provider,
                decode: nil,
                shouldInterpolate: false,
                intent: .defaultIntent
              ) else {
            return SKTexture()
        }
        
        return SKTexture(cgImage: cgImage)
    }
    
    private func colorRGBA(for symbol: Character) -> (UInt8, UInt8, UInt8, UInt8) {
        switch symbol {
        case "K": return (18, 20, 30, 255)      // Outline hitam retro
        case "W": return (255, 255, 255, 255)   // Putih murni
        case "S": return (192, 208, 226, 255)   // Baja terang
        case "D": return (92, 108, 138, 255)    // Baja gelap
        case "B": return (0, 168, 243, 255)     // Biru Vanguard
        case "C": return (56, 242, 255, 255)    // Cyan Aether
        case "P": return (139, 76, 246, 255)    // Ungu Arcanist
        case "L": return (204, 162, 255, 255)   // Lavender terang
        case "G": return (20, 200, 138, 255)    // Hijau Shadowblade
        case "M": return (128, 248, 198, 255)   // Mint terang
        case "R": return (232, 46, 62, 255)     // Merah musuh
        case "O": return (255, 126, 28, 255)    // Oranye magma
        case "Y": return (255, 214, 56, 255)    // Emas
        case "N": return (236, 228, 210, 255)   // Tulang / gading
        case "U": return (126, 70, 36, 255)     // Kayu / cokelat
        case "E": return (38, 44, 68, 255)      // Bayangan dalam
        default:  return (0, 0, 0, 0)           // Transparan
        }
    }
    
    private func pixelRows(for key: PixelSpriteKey) -> [String] {
        switch key {
        case .vanguardIdle1:
            return [
                ".....KKKKKK.....",
                "....KBBBBBBK....",
                "...KBSSSSSSBK...",
                "...KBSKKKKBSK...",
                "...KBSCWWCBSK...",
                "....KSSSSSSK....",
                "..KKKBBBBBBKKK..",
                ".KYYKBBBBBBKSWK.",
                ".KYBKBBBBBBKSWK.",
                ".KYBKBYYYYBKSWK.",
                ".KYBKBBBBBBKSWK.",
                "..KKKBBBBBBKKK..",
                "....KDDKKDDK....",
                "....KDD..DDK....",
                "...KSSK..KSSK...",
                "...KKKK..KKKK..."
            ]
        case .vanguardIdle2:
            return [
                "................",
                ".....KKKKKK.....",
                "....KBBBBBBK....",
                "...KBSSSSSSBK...",
                "...KBSKKKKBSK...",
                "...KBSCWWCBSK...",
                "....KSSSSSSK....",
                "..KKKBBBBBBKKK..",
                ".KYYKBBBBBBKSWK.",
                ".KYBKBBBBBBKSWK.",
                ".KYBKBYYYYBKSWK.",
                ".KYBKBBBBBBKSWK.",
                "..KKKBBBBBBKKK..",
                "....KDDKKDDK....",
                "...KSSK..KSSK...",
                "...KKKK..KKKK..."
            ]
        case .arcanistIdle1:
            return [
                ".......KK.......",
                "......KPPK......",
                ".....KPLLPK.....",
                "....KPPLPPPK....",
                "...KPPPPPPPPK...",
                "..KKYYYYYYYYKK..",
                "....KEEEEEEEK...",
                "....KECWWCEK....",
                "....KEEEEEEK....",
                "..KKKPPPPPPKKK..",
                ".KCCKPLLLLPKPPK.",
                ".KCCKPPPPPPKPPK.",
                "..UUKPPPPPPKKK..",
                "..UUKPPPPPPK....",
                "..UUKPP..PPK....",
                "..KKKKKKKKKK...."
            ]
        case .arcanistIdle2:
            return [
                ".......KK.......",
                "......KPPK......",
                ".....KPLLPK.....",
                "....KPPLPPPK....",
                "...KPPPPPPPPK...",
                "..KKYYYYYYYYKK..",
                "....KEEEEEEEK...",
                "....KECWWCEK....",
                ".KW.KEEEEEEK....",
                "KWWWKPPPPPPKKK..",
                ".KCCKPLLLLPKPPK.",
                ".KCCKPPPPPPKPPK.",
                "..UUKPPPPPPKKK..",
                "..UUKPPPPPPK....",
                "..UUKPP..PPK....",
                "..KKKKKKKKKK...."
            ]
        case .shadowbladeIdle1:
            return [
                ".....KKKKKK.....",
                "....KGGGGGGK....",
                "...KGMGGGGMGK...",
                "...KGEEKKGEGK...",
                "...KGEMWWMEGK...",
                "....KGGGGGGK....",
                "..KKKGGGGGGKKK..",
                ".KSSKGMGGMGKSSK.",
                ".KWSKGYYYYGKWSK.",
                "..KKKGGGGGGKKK..",
                "....KGGGGGGK....",
                "....KEEEEEEEK...",
                "....KEE..EEK....",
                "....KGG..GGK....",
                "...KGGK..KGGK...",
                "...KKKK..KKKK..."
            ]
        case .shadowbladeIdle2:
            return [
                "................",
                ".....KKKKKK.....",
                "....KGGGGGGK....",
                "...KGMGGGGMGK...",
                "...KGEEKKGEGK...",
                "...KGEMWWMEGK...",
                "....KGGGGGGK....",
                "..KKKGGGGGGKKK..",
                ".KWSKGMGGMGKWSK.",
                ".KSSKGYYYYGKSSK.",
                "..KKKGGGGGGKKK..",
                "....KGGGGGGK....",
                "....KEE..EEK....",
                "....KGG..GGK....",
                "...KGGK..KGGK...",
                "...KKKK..KKKK..."
            ]
        case .skeletonIdle1:
            return [
                ".....KKKKKK.....",
                "....KNNNNNNK....",
                "...KNNNNNNNNK...",
                "...KNRRKKRRNK...",
                "...KNNNKKNNNK...",
                "....KNNNNNNK....",
                ".....KNKKNK.....",
                "...KKRRRRRRKK...",
                "..KRRKNNNNKRRK..",
                "..KRRKNNNNKSSK..",
                "...KKKNNNNKWSK..",
                ".....KNNNNKSSK..",
                ".....KN..NK.....",
                "....KNN..NNK....",
                "....KNN..NNK....",
                "....KKKK.KKKK..."
            ]
        case .skeletonIdle2:
            return [
                "................",
                ".....KKKKKK.....",
                "....KNNNNNNK....",
                "...KNNNNNNNNK...",
                "...KNRRKKRRNK...",
                "...KNNNKKNNNK...",
                "....KNNNNNNK....",
                ".....KNKKNK.....",
                "...KKRRRRRRKK...",
                "..KRRKNNNNKSSK..",
                "..KRRKNNNNKWSK..",
                "...KKKNNNNKSSK..",
                ".....KNNNNK.....",
                "....KNN..NNK....",
                "....KNN..NNK....",
                "....KKKK.KKKK..."
            ]
        case .assassinIdle1:
            return [
                ".....KKKKKK.....",
                "....KRRRRRRK....",
                "...KROORROORK...",
                "...KREEEEEERK...",
                "...KREYWEYERK...",
                "....KRRRRRRK....",
                "..KKKEEEEEEKKK..",
                ".KSSKRRRRRRKSSK.",
                ".KRRKEEEEEERKRRK",
                "..KKKRRRRRRKKK..",
                "....KEEEEEEK....",
                "....KRR..RRK....",
                "....KEE..EEK....",
                "...KRRK..KRRK...",
                "...KKKK..KKKK...",
                "................"
            ]
        case .assassinIdle2:
            return [
                "................",
                ".....KKKKKK.....",
                "....KRRRRRRK....",
                "...KROORROORK...",
                "...KREEEEEERK...",
                "...KREYWEYERK...",
                "....KRRRRRRK....",
                "..KKKEEEEEEKKK..",
                ".KRRKRRRRRRKRRK.",
                ".KSSKEEEEEERKSSK",
                "..KKKRRRRRRKKK..",
                "....KEEEEEEK....",
                "....KRR..RRK....",
                "...KRRK..KRRK...",
                "...KKKK..KKKK...",
                "................"
            ]
        case .necroIdle1:
            return [
                ".....KKKKKK.....",
                "....KPPPPPPK....",
                "...KPPEEEEPPK...",
                "...KPEGMGMEPK...",
                "...KPEEEEEEPK...",
                "....KPPPPPPK....",
                "..KKKPPPPPPKKK..",
                ".KGGKPYYYYPKPPK.",
                ".KMMKPPPPPPKPPK.",
                "..NNKPPPPPPKKK..",
                "..NNKPPPPPPK....",
                "..NNKPPPPPPK....",
                "..NNKPP..PPK....",
                "..KKKKKKKKKK....",
                "................",
                "................"
            ]
        case .necroIdle2:
            return [
                ".....KKKKKK.....",
                "....KPPPPPPK....",
                "...KPPEEEEPPK...",
                "...KPEGMGMEPK...",
                "...KPEEEEEEPK...",
                "....KPPPPPPK....",
                ".KMK.PPPPPPKKK..",
                "KMWMKPYYYYPKPPK.",
                ".KGGKPPPPPPKPPK.",
                "..NNKPPPPPPKKK..",
                "..NNKPPPPPPK....",
                "..NNKPPPPPPK....",
                "..NNKPP..PPK....",
                "..KKKKKKKKKK....",
                "................",
                "................"
            ]
        case .golemIdle1:
            return [
                "..KK..KKKK..KK..",
                ".KYYKKRRRRKKYYK.",
                ".KYRRRRRRRRRRYK.",
                "KRRRRKOOOOOKRRRK",
                "KRRRRKOWWWOKRRRK",
                "KRRRRKOOOOOKRRRK",
                "KRRRRRRRRRRRRRRK",
                "KKKRRRRRRRRRRKKK",
                "KDDKRRYYYYRRKDDK",
                "KDDKRRYYYYRRKDDK",
                "KDDKRRRRRRRRKDDK",
                "KKKKRRRRRRRRKKKK",
                "...KRRKKKKRRK...",
                "..KRRK....KRRK..",
                ".KDDDK....KDDDK.",
                ".KKKKK....KKKKK."
            ]
        case .golemIdle2:
            return [
                "................",
                "..KK..KKKK..KK..",
                ".KYYKKRRRRKKYYK.",
                ".KYRRRRRRRRRRYK.",
                "KRRRRKOOOOOKRRRK",
                "KRRRRKOWWWOKRRRK",
                "KRRRRKOOOOOKRRRK",
                "KRRRRRRRRRRRRRRK",
                "KKKRRRRRRRRRRKKK",
                "KDDKRRYYYYRRKDDK",
                "KDDKRRYYYYRRKDDK",
                "KDDKRRRRRRRRKDDK",
                "KKKKRRRRRRRRKKKK",
                "..KRRK....KRRK..",
                ".KDDDK....KDDDK.",
                ".KKKKK....KKKKK."
            ]
        case .tilePillar:
            return [
                "..KKKKKKKKKKKK..",
                ".KSSSSSSSSSSSSK.",
                ".KSWWWWWWWWWWWK.",
                ".KSSSSSSSSSSSSK.",
                "..KKDDDDDDDDKK..",
                "...KDDDDDDDDK...",
                "...KDDKDDDDDK...",
                "...KDDDKDDDDK...",
                "...KDDDDKDDDK...",
                "...KDDDDDDDDK...",
                "...KDDDDKDDDK...",
                "..KKDDDDDDDDKK..",
                ".KDDDDDDDDDDDDK.",
                ".KSSSSSSSSSSSSK.",
                ".KKKKKKKKKKKKKK.",
                "................"
            ]
        case .tileChest:
            return [
                "................",
                "................",
                "..KKKKKKKKKKKK..",
                ".KYYYYYYYYYYYYK.",
                ".KYUUUUUUUUUUYK.",
                ".KYUUUUUUUUUUYK.",
                ".KYYYYYWWYYYYYK.",
                ".KYYYYYWWYYYYYK.",
                ".KYUUUUUUUUUUYK.",
                ".KYUUUUUUUUUUYK.",
                ".KYUUUUUUUUUUYK.",
                ".KYYYYYYYYYYYYK.",
                "..KKKKKKKKKKKK..",
                "................",
                "................",
                "................"
            ]
        case .tileTrap:
            return [
                "................",
                ".KKKKKKKKKKKKKK.",
                ".KDDDDDDDDDDDDK.",
                ".KDDWDDDDDDWDDK.",
                ".KDWSWDDDDWSWDK.",
                ".KDDDDDDDDDDDDK.",
                ".KDDDDDDDDDDDDK.",
                ".KDDWDDDDDDWDDK.",
                ".KDWSWDDDDWSWDK.",
                ".KDDDDDDDDDDDDK.",
                ".KKKKKKKKKKKKKK.",
                "................",
                "................",
                "................",
                "................",
                "................"
            ]
        case .tileShrine:
            return [
                ".......KK.......",
                "......KCCK......",
                ".....KCWWCK.....",
                "....KCWWWWCK....",
                "...KCWWCCWWCK...",
                "....KCWWWWCK....",
                ".....KCWWCK.....",
                "......KCCK......",
                ".......KK.......",
                "....KKKKKKKK....",
                "...KDDDDDDDDK...",
                "..KSSSSSSSSSSK..",
                "..KKKKKKKKKKKK..",
                "................",
                "................",
                "................"
            ]
        case .tileWater:
            return [
                "................",
                "................",
                "..BBBB....BBBB..",
                ".BCCCCB..BCCCCB.",
                "................",
                "....BBBB....BBBB",
                "...BCCCCB..BCCCB",
                "................",
                "..BBBB....BBBB..",
                ".BCCCCB..BCCCCB.",
                "................",
                "....BBBB....BBBB",
                "...BCCCCB..BCCCB",
                "................",
                "................",
                "................"
            ]
        }
    }
}
//
//  PixelSpriteRenderer.swift
//  AetherTactics
//
//  Created by Derry Meiraldy on 12/14/26.
//

