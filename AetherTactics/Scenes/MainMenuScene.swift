import SpriteKit

final class MainMenuScene: SKScene {
    private let guideOverlay = SKNode()
    
    override func didMove(to view: SKView) {
        backgroundColor = SKColor(red: 0.05, green: 0.06, blue: 0.09, alpha: 1.0)
        setupDecorativeGrid()
        setupTitleAndButtons()
        setupGuideOverlay()
    }
    
    private func setupDecorativeGrid() {
        let cols = 6
        let rows = 6
        let tileSize: CGFloat = 46
        let startX = (size.width - CGFloat(cols) * tileSize) / 2 + tileSize / 2
        let startY = (size.height - CGFloat(rows) * tileSize) / 2 + tileSize / 2
        
        for x in 0..<cols {
            for y in 0..<rows {
                let tile = SKShapeNode(rectOf: CGSize(width: tileSize - 4, height: tileSize - 4), cornerRadius: 6)
                tile.position = CGPoint(x: startX + CGFloat(x) * tileSize, y: startY + CGFloat(y) * tileSize)
                tile.fillColor = SKColor(red: 0.09, green: 0.11, blue: 0.17, alpha: 0.45)
                tile.strokeColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.08)
                tile.zPosition = 1
                addChild(tile)
            }
        }
    }
    
    private func setupTitleAndButtons() {
        let centerX = size.width / 2
        let centerY = size.height / 2
        
        // Badge Subjudul
        let badge = SKShapeNode(rectOf: CGSize(width: 210, height: 26), cornerRadius: 13)
        badge.fillColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.15)
        badge.strokeColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.6)
        badge.lineWidth = 1.2
        badge.position = CGPoint(x: centerX, y: centerY + 145)
        badge.zPosition = 5
        addChild(badge)
        
        let badgeLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
        badgeLabel.text = "TURN-BASED TACTICAL RPG"
        badgeLabel.fontSize = 11
        badgeLabel.fontColor = SKColor(red: 0.0, green: 0.85, blue: 1.0, alpha: 1.0)
        badgeLabel.verticalAlignmentMode = .center
        badge.addChild(badgeLabel)
        
        // Judul Utama
        let titleTop = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        titleTop.text = "AETHER"
        titleTop.fontSize = 46
        titleTop.fontColor = .white
        titleTop.position = CGPoint(x: centerX, y: centerY + 82)
        titleTop.zPosition = 5
        addChild(titleTop)
        
        let titleBottom = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        titleBottom.text = "TACTICS"
        titleBottom.fontSize = 46
        titleBottom.fontColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 1.0)
        titleBottom.position = CGPoint(x: centerX, y: centerY + 34)
        titleBottom.zPosition = 5
        addChild(titleBottom)
        
        let subtitle = SKLabelNode(fontNamed: "AvenirNext-Medium")
        subtitle.text = "3-Floor Dungeon • AP Banking • Grid Tactics"
        subtitle.fontSize = 13
        subtitle.fontColor = SKColor(white: 0.72, alpha: 1.0)
        subtitle.position = CGPoint(x: centerX, y: centerY - 2)
        subtitle.zPosition = 5
        addChild(subtitle)
        
        // Tombol START DUNGEON
        let startBtn = createButton(
            text: "START DUNGEON",
            name: "startBtn",
            width: 240,
            height: 52,
            fillColor: SKColor(red: 0.0, green: 0.72, blue: 0.96, alpha: 1.0),
            strokeColor: .white
        )
        startBtn.position = CGPoint(x: centerX, y: centerY - 75)
        addChild(startBtn)
        
        // Tombol HOW TO PLAY
        let guideBtn = createButton(
            text: "HOW TO PLAY & MECHANICS",
            name: "guideBtn",
            width: 240,
            height: 46,
            fillColor: SKColor(red: 0.14, green: 0.17, blue: 0.25, alpha: 1.0),
            strokeColor: SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.7)
        )
        guideBtn.position = CGPoint(x: centerX, y: centerY - 138)
        addChild(guideBtn)
    }
    
    private func createButton(text: String, name: String, width: CGFloat, height: CGFloat, fillColor: SKColor, strokeColor: SKColor) -> SKShapeNode {
        let btn = SKShapeNode(rectOf: CGSize(width: width, height: height), cornerRadius: 12)
        btn.fillColor = fillColor
        btn.strokeColor = strokeColor
        btn.lineWidth = 2.0
        btn.zPosition = 10
        btn.name = name
        
        let label = SKLabelNode(fontNamed: "AvenirNext-Bold")
        label.text = text
        label.fontSize = 14
        label.fontColor = .white
        label.verticalAlignmentMode = .center
        label.name = name
        btn.addChild(label)
        return btn
    }
    
    private func setupGuideOverlay() {
        guideOverlay.zPosition = 50
        guideOverlay.isHidden = true
        
        let dimBg = SKShapeNode(rectOf: size)
        dimBg.fillColor = SKColor(white: 0.0, alpha: 0.82)
        dimBg.strokeColor = .clear
        dimBg.position = CGPoint(x: size.width / 2, y: size.height / 2)
        guideOverlay.addChild(dimBg)
        
        let cardWidth = size.width - 44
        let cardHeight: CGFloat = 410
        let card = SKShapeNode(rectOf: CGSize(width: cardWidth, height: cardHeight), cornerRadius: 16)
        card.fillColor = SKColor(red: 0.10, green: 0.12, blue: 0.18, alpha: 1.0)
        card.strokeColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.85)
        card.lineWidth = 2.0
        card.position = CGPoint(x: size.width / 2, y: size.height / 2)
        guideOverlay.addChild(card)
        
        let header = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        header.text = "TACTICAL FIELD GUIDE"
        header.fontSize = 19
        header.fontColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 1.0)
        header.position = CGPoint(x: 0, y: cardHeight / 2 - 38)
        card.addChild(header)
        
        let rules = [
            "• AP BANKING: Gain +3 AP per turn. Unused AP carries over up to 5 AP max (Gold dots) for combo turns!",
            "• VANGUARD (Blue): High HP melee. Shield Bash (2 AP) knocks foes back 1 tile (+20 DMG into walls/traps).",
            "• ARCANIST (Purple): Ranged mage. Aether Mend (2 AP) heals any ally within 4 tiles for +35 HP.",
            "• RELIC CHEST (Gold Tile): Step on it for permanent +10 ATK or +20 Max HP & heal.",
            "• SPIKE TRAP (Orange Diamond): Deals 15 DMG to any unit stepping or pushed onto it."
        ]
        
        var currentY = cardHeight / 2 - 78
        for rule in rules {
            let line = SKLabelNode(fontNamed: "AvenirNext-Medium")
            line.text = rule
            line.fontSize = 12
            line.fontColor = SKColor(white: 0.90, alpha: 1.0)
            line.numberOfLines = 3
            line.preferredMaxLayoutWidth = cardWidth - 36
            line.horizontalAlignmentMode = .left
            line.verticalAlignmentMode = .top
            line.position = CGPoint(x: -cardWidth / 2 + 18, y: currentY)
            card.addChild(line)
            currentY -= 56
        }
        
        let closeBtn = createButton(
            text: "GOT IT",
            name: "closeGuideBtn",
            width: 150,
            height: 40,
            fillColor: SKColor(red: 0.0, green: 0.72, blue: 0.96, alpha: 1.0),
            strokeColor: .white
        )
        closeBtn.position = CGPoint(x: 0, y: -cardHeight / 2 + 38)
        card.addChild(closeBtn)
        
        addChild(guideOverlay)
    }
    
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let location = touch.location(in: self)
        let tapped = nodes(at: location)
        
        if !guideOverlay.isHidden {
            if tapped.contains(where: { $0.name == "closeGuideBtn" }) {
                guideOverlay.isHidden = true
            }
            return
        }
        
        if tapped.contains(where: { $0.name == "startBtn" }) {
            let gameScene = GameScene(size: self.size)
            gameScene.scaleMode = .aspectFill
            view?.presentScene(gameScene, transition: SKTransition.fade(withDuration: 0.35))
        } else if tapped.contains(where: { $0.name == "guideBtn" }) {
            guideOverlay.isHidden = false
        }
    }
}
