import SpriteKit

final class MainMenuScene: SKScene {
    private let bgGridLayer = SKNode()
    private let particleLayer = SKNode()
    private let howToPlayOverlay = SKNode()
    
    override func didMove(to view: SKView) {
        backgroundColor = SKColor(red: 0.04, green: 0.05, blue: 0.08, alpha: 1.0)
        
        addChild(bgGridLayer)
        addChild(particleLayer)
        
        setupAnimatedBackground()
        setupHeaderEmblem()
        setupHeroRosterCard()
        setupMenuButtons()
        setupHowToPlayOverlay()
    }
    
    // MARK: - 1. Latar Belakang Grid Taktis & Partikel Aether
    private func setupAnimatedBackground() {
        let cols = 8
        let tileW = size.width / CGFloat(cols)
        let rows = Int(ceil(size.height / tileW)) + 1
        
        for x in 0..<cols {
            for y in 0..<rows {
                let isAccent = (x + y) % 3 == 0
                let cell = SKShapeNode(rectOf: CGSize(width: tileW - 4, height: tileW - 4), cornerRadius: 6)
                cell.position = CGPoint(
                    x: (CGFloat(x) + 0.5) * tileW,
                    y: (CGFloat(y) + 0.5) * tileW
                )
                cell.fillColor = isAccent
                    ? SKColor(red: 0.07, green: 0.10, blue: 0.16, alpha: 0.55)
                    : SKColor(red: 0.05, green: 0.07, blue: 0.11, alpha: 0.35)
                cell.strokeColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: isAccent ? 0.12 : 0.05)
                cell.lineWidth = 1.0
                bgGridLayer.addChild(cell)
                
                if isAccent {
                    let delay = Double.random(in: 0...2.0)
                    let pulse = SKAction.sequence([
                        SKAction.wait(forDuration: delay),
                        SKAction.fadeAlpha(to: 0.25, duration: 1.4),
                        SKAction.fadeAlpha(to: 0.85, duration: 1.4)
                    ])
                    cell.run(SKAction.repeatForever(pulse))
                }
            }
        }
        
        // Spawn partikel cahaya Aether melayang ke atas secara berkala
        let spawnMote = SKAction.run { [weak self] in
            self?.spawnFloatingMote()
        }
        run(SKAction.repeatForever(SKAction.sequence([spawnMote, SKAction.wait(forDuration: 0.35)])))
    }
    
    private func spawnFloatingMote() {
        let isGold = Bool.random() && Bool.random()
        let mote = SKShapeNode(circleOfRadius: CGFloat.random(in: 1.8...3.5))
        mote.fillColor = isGold
            ? SKColor(red: 1.0, green: 0.82, blue: 0.25, alpha: 0.75)
            : SKColor(red: 0.0, green: 0.85, blue: 1.0, alpha: 0.70)
        mote.strokeColor = .clear
        mote.position = CGPoint(x: CGFloat.random(in: 20...(size.width - 20)), y: -10)
        mote.zPosition = 2
        particleLayer.addChild(mote)
        
        let duration = Double.random(in: 4.5...7.5)
        let driftX = CGFloat.random(in: -35...35)
        let moveUp = SKAction.moveBy(x: driftX, y: size.height + 30, duration: duration)
        let fadeOut = SKAction.sequence([
            SKAction.wait(forDuration: duration * 0.65),
            SKAction.fadeOut(withDuration: duration * 0.35)
        ])
        mote.run(SKAction.sequence([SKAction.group([moveUp, fadeOut]), SKAction.removeFromParent()]))
    }
    
    // MARK: - 2. Emblem & Judul Utama
    private func setupHeaderEmblem() {
        let centerX = size.width / 2
        let topY = size.height * 0.77
        
        // Cincin orbit luar berputar
        let outerRing = SKShapeNode(circleOfRadius: 38)
        outerRing.fillColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.08)
        outerRing.strokeColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.65)
        outerRing.lineWidth = 1.8
        outerRing.position = CGPoint(x: centerX, y: topY + 62)
        outerRing.zPosition = 5
        addChild(outerRing)
        
        // Kristal berlian di tengah emblem
        let diamondPath = CGMutablePath()
        diamondPath.move(to: CGPoint(x: 0, y: 22))
        diamondPath.addLine(to: CGPoint(x: 16, y: 0))
        diamondPath.addLine(to: CGPoint(x: 0, y: -22))
        diamondPath.addLine(to: CGPoint(x: -16, y: 0))
        diamondPath.closeSubpath()
        
        let diamond = SKShapeNode(path: diamondPath)
        diamond.fillColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.9)
        diamond.strokeColor = .white
        diamond.lineWidth = 1.8
        diamond.glowWidth = 3.0
        outerRing.addChild(diamond)
        
        let floatAnim = SKAction.sequence([
            SKAction.moveBy(x: 0, y: 5, duration: 1.2),
            SKAction.moveBy(x: 0, y: -5, duration: 1.2)
        ])
        outerRing.run(SKAction.repeatForever(floatAnim))
        
        // Judul Game
        let titleLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        titleLabel.text = "AETHER TACTICS"
        titleLabel.fontSize = 31
        titleLabel.fontColor = .white
        titleLabel.position = CGPoint(x: centerX, y: topY - 4)
        titleLabel.zPosition = 5
        addChild(titleLabel)
        
        // Garis aksen pemisah
        let accentLine = SKShapeNode(rectOf: CGSize(width: 170, height: 2.5), cornerRadius: 1.25)
        accentLine.fillColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.9)
        accentLine.strokeColor = .clear
        accentLine.position = CGPoint(x: centerX, y: topY - 18)
        accentLine.zPosition = 5
        addChild(accentLine)
        
        // Subjudul
        let subLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
        subLabel.text = "5-FLOOR PROCEDURAL TACTICAL RPG"
        subLabel.fontSize = 11.5
        subLabel.fontColor = SKColor(red: 1.0, green: 0.82, blue: 0.25, alpha: 1.0)
        subLabel.position = CGPoint(x: centerX, y: topY - 38)
        subLabel.zPosition = 5
        addChild(subLabel)
    }
    
    // MARK: - 3. Kartu Roster Party (Vanguard & Arcanist)
    private func setupHeroRosterCard() {
        let centerX = size.width / 2
        let cardY = size.height * 0.50
        let cardW = size.width - 48
        let cardH: CGFloat = 156
        
        let card = SKShapeNode(rectOf: CGSize(width: cardW, height: cardH), cornerRadius: 16)
        card.fillColor = SKColor(red: 0.08, green: 0.10, blue: 0.16, alpha: 0.94)
        card.strokeColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.40)
        card.lineWidth = 1.5
        card.position = CGPoint(x: centerX, y: cardY)
        card.zPosition = 5
        addChild(card)
        
        let header = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        header.text = "YOUR EXPEDITION PARTY"
        header.fontSize = 11
        header.fontColor = SKColor(white: 0.72, alpha: 1.0)
        header.position = CGPoint(x: 0, y: cardH / 2 - 22)
        card.addChild(header)
        
        // Kolom Kiri: Vanguard
        let vNode = createHeroBadge(
            initial: "V",
            name: "VANGUARD",
            role: "Melee Tank • Knockback & AoE",
            color: SKColor(red: 0.0, green: 0.72, blue: 0.98, alpha: 1.0)
        )
        vNode.position = CGPoint(x: -cardW * 0.24, y: -10)
        card.addChild(vNode)
        
        // Divider vertikal tipis
        let divider = SKShapeNode(rectOf: CGSize(width: 1.2, height: 88))
        divider.fillColor = SKColor(white: 1.0, alpha: 0.14)
        divider.strokeColor = .clear
        divider.position = CGPoint(x: 0, y: -12)
        card.addChild(divider)
        
        // Kolom Kanan: Arcanist
        let aNode = createHeroBadge(
            initial: "A",
            name: "ARCANIST",
            role: "Ranged Mage • Heal & Chain Bolt",
            color: SKColor(red: 0.56, green: 0.34, blue: 0.98, alpha: 1.0)
        )
        aNode.position = CGPoint(x: cardW * 0.24, y: -10)
        card.addChild(aNode)
    }
    
    private func createHeroBadge(initial: String, name: String, role: String, color: SKColor) -> SKNode {
        let container = SKNode()
        
        let avatar = SKShapeNode(circleOfRadius: 21)
        avatar.fillColor = color
        avatar.strokeColor = .white
        avatar.lineWidth = 2.0
        avatar.position = CGPoint(x: 0, y: 22)
        container.addChild(avatar)
        
        let letter = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        letter.text = initial
        letter.fontSize = 18
        letter.fontColor = .white
        letter.verticalAlignmentMode = .center
        avatar.addChild(letter)
        
        let pulse = SKAction.sequence([
            SKAction.scale(to: 1.08, duration: 0.9),
            SKAction.scale(to: 0.96, duration: 0.9)
        ])
        avatar.run(SKAction.repeatForever(pulse))
        
        let nameLbl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        nameLbl.text = name
        nameLbl.fontSize = 12.5
        nameLbl.fontColor = .white
        nameLbl.position = CGPoint(x: 0, y: -14)
        container.addChild(nameLbl)
        
        let roleLbl = SKLabelNode(fontNamed: "AvenirNext-Medium")
        roleLbl.text = role
        roleLbl.fontSize = 9.8
        roleLbl.fontColor = SKColor(red: 0.0, green: 0.85, blue: 1.0, alpha: 0.95)
        roleLbl.numberOfLines = 2
        roleLbl.preferredMaxLayoutWidth = 125
        roleLbl.verticalAlignmentMode = .top
        roleLbl.position = CGPoint(x: 0, y: -22)
        container.addChild(roleLbl)
        
        return container
    }
    
    // MARK: - 4. Tombol Aksi Utama
    private func setupMenuButtons() {
        let centerX = size.width / 2
        let startY = size.height * 0.28
        let btnWidth = size.width - 64
        
        // Tombol Utama: ENTER DUNGEON
        let playBtn = SKShapeNode(rectOf: CGSize(width: btnWidth, height: 54), cornerRadius: 14)
        playBtn.fillColor = SKColor(red: 0.0, green: 0.72, blue: 0.96, alpha: 1.0)
        playBtn.strokeColor = .white
        playBtn.lineWidth = 2.0
        playBtn.position = CGPoint(x: centerX, y: startY)
        playBtn.zPosition = 5
        playBtn.name = "startGameBtn"
        
        let playLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        playLabel.text = "ENTER DUNGEON"
        playLabel.fontSize = 16
        playLabel.fontColor = .white
        playLabel.verticalAlignmentMode = .center
        playLabel.name = "startGameBtn"
        playBtn.addChild(playLabel)
        addChild(playBtn)
        
        let btnPulse = SKAction.sequence([
            SKAction.scale(to: 1.03, duration: 0.8),
            SKAction.scale(to: 0.99, duration: 0.8)
        ])
        playBtn.run(SKAction.repeatForever(btnPulse))
        
        // Tombol Kedua: HOW TO PLAY
        let guideBtn = SKShapeNode(rectOf: CGSize(width: btnWidth, height: 46), cornerRadius: 12)
        guideBtn.fillColor = SKColor(red: 0.12, green: 0.15, blue: 0.24, alpha: 0.95)
        guideBtn.strokeColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.65)
        guideBtn.lineWidth = 1.5
        guideBtn.position = CGPoint(x: centerX, y: startY - 64)
        guideBtn.zPosition = 5
        guideBtn.name = "howToPlayBtn"
        
        let guideLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
        guideLabel.text = "TACTICAL FIELD GUIDE"
        guideLabel.fontSize = 13.5
        guideLabel.fontColor = SKColor(white: 0.92, alpha: 1.0)
        guideLabel.verticalAlignmentMode = .center
        guideLabel.name = "howToPlayBtn"
        guideBtn.addChild(guideLabel)
        addChild(guideBtn)
        
        // Footer Credit
        let footerLabel = SKLabelNode(fontNamed: "AvenirNext-Medium")
        footerLabel.text = "Built with Swift & SpriteKit • No External Assets"
        footerLabel.fontSize = 10.5
        footerLabel.fontColor = SKColor(white: 0.45, alpha: 1.0)
        footerLabel.position = CGPoint(x: centerX, y: 28)
        footerLabel.zPosition = 5
        addChild(footerLabel)
    }
    
    // MARK: - 5. Modal Panduan Taktik (How To Play)
    private func setupHowToPlayOverlay() {
        howToPlayOverlay.zPosition = 50
        howToPlayOverlay.isHidden = true
        
        let dim = SKShapeNode(rectOf: size)
        dim.fillColor = SKColor(white: 0.0, alpha: 0.85)
        dim.strokeColor = .clear
        dim.position = CGPoint(x: size.width / 2, y: size.height / 2)
        howToPlayOverlay.addChild(dim)
        
        let modalW = size.width - 44
        let modalH: CGFloat = 390
        let modal = SKShapeNode(rectOf: CGSize(width: modalW, height: modalH), cornerRadius: 16)
        modal.fillColor = SKColor(red: 0.09, green: 0.11, blue: 0.18, alpha: 1.0)
        modal.strokeColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.9)
        modal.lineWidth = 2.0
        modal.position = CGPoint(x: size.width / 2, y: size.height / 2)
        howToPlayOverlay.addChild(modal)
        
        let title = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        title.text = "TACTICAL FIELD GUIDE"
        title.fontSize = 17
        title.fontColor = SKColor(red: 1.0, green: 0.82, blue: 0.25, alpha: 1.0)
        title.position = CGPoint(x: 0, y: modalH / 2 - 36)
        modal.addChild(title)
        
        let tips: [(String, String)] = [
            ("1. AP BANKING (+3 AP / TURN, MAX 5)", "Unused AP carries over! Save up to 5 AP for devastating move + skill combos."),
            ("2. TWO-STEP MOVEMENT", "Tap a green tile once to preview AP cost & path; tap again to confirm movement."),
            ("3. FLANKING CRIT (+35% DMG)", "Sandwich an enemy between Vanguard and Arcanist to trigger critical strikes."),
            ("4. DUNGEON TILES & LEVEL UP", "Step on Blue Shrines (+25 HP & +2 AP) or Gold Chests. Defeat foes to unlock Skill 2!")
        ]
        
        var yOffset = modalH / 2 - 76
        for (head, desc) in tips {
            let hLbl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            hLbl.text = head
            hLbl.fontSize = 11.5
            hLbl.fontColor = SKColor(red: 0.0, green: 0.85, blue: 1.0, alpha: 1.0)
            hLbl.horizontalAlignmentMode = .left
            hLbl.position = CGPoint(x: -modalW / 2 + 20, y: yOffset)
            modal.addChild(hLbl)
            
            let dLbl = SKLabelNode(fontNamed: "AvenirNext-Medium")
            dLbl.text = desc
            dLbl.fontSize = 10.5
            dLbl.fontColor = SKColor(white: 0.85, alpha: 1.0)
            dLbl.horizontalAlignmentMode = .left
            dLbl.verticalAlignmentMode = .top
            dLbl.numberOfLines = 2
            dLbl.preferredMaxLayoutWidth = modalW - 40
            dLbl.position = CGPoint(x: -modalW / 2 + 20, y: yOffset - 8)
            modal.addChild(dLbl)
            
            yOffset -= 64
        }
        
        let closeBtn = SKShapeNode(rectOf: CGSize(width: 180, height: 42), cornerRadius: 10)
        closeBtn.fillColor = SKColor(red: 0.0, green: 0.72, blue: 0.96, alpha: 1.0)
        closeBtn.strokeColor = .white
        closeBtn.lineWidth = 1.5
        closeBtn.position = CGPoint(x: 0, y: -modalH / 2 + 38)
        closeBtn.name = "closeGuideBtn"
        
        let closeLbl = SKLabelNode(fontNamed: "AvenirNext-Bold")
        closeLbl.text = "GOT IT"
        closeLbl.fontSize = 14
        closeLbl.fontColor = .white
        closeLbl.verticalAlignmentMode = .center
        closeLbl.name = "closeGuideBtn"
        closeBtn.addChild(closeLbl)
        modal.addChild(closeBtn)
        
        addChild(howToPlayOverlay)
    }
    
    // MARK: - Touch Handling
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let location = touch.location(in: self)
        let tappedNodes = nodes(at: location)
        
        if !howToPlayOverlay.isHidden {
            if tappedNodes.contains(where: { $0.name == "closeGuideBtn" }) {
                SoundEngine.shared.play(.tap)
                howToPlayOverlay.isHidden = true
            }
            return
        }
        
        if tappedNodes.contains(where: { $0.name == "startGameBtn" }) {
            SoundEngine.shared.play(.tap)
            let gameScene = GameScene(size: self.size)
            gameScene.scaleMode = .aspectFill
            view?.presentScene(gameScene, transition: SKTransition.push(with: .left, duration: 0.35))
        } else if tappedNodes.contains(where: { $0.name == "howToPlayBtn" }) {
            SoundEngine.shared.play(.tap)
            howToPlayOverlay.isHidden = false
        }
    }
}
