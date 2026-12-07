import SpriteKit

final class MainMenuScene: SKScene {
    private let bgGridLayer = SKNode()
    private let particleLayer = SKNode()
    private let howToPlayOverlay = SKNode()
    private let modalContentContainer = SKNode()
    
    private var activeGuideTab: Int = 0 // 0 = Tactics, 1 = Bestiary & Tiles
    private let tabTacticsBtn = SKShapeNode(rectOf: CGSize(width: 118, height: 28), cornerRadius: 7)
    private let tabBestiaryBtn = SKShapeNode(rectOf: CGSize(width: 118, height: 28), cornerRadius: 7)
    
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
        
        let outerRing = SKShapeNode(circleOfRadius: 40)
        outerRing.fillColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.08)
        outerRing.strokeColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.65)
        outerRing.lineWidth = 1.8
        outerRing.position = CGPoint(x: centerX, y: topY + 62)
        outerRing.zPosition = 5
        addChild(outerRing)
        
        let innerRing = SKShapeNode(circleOfRadius: 31)
        innerRing.fillColor = .clear
        innerRing.strokeColor = SKColor(red: 1.0, green: 0.82, blue: 0.25, alpha: 0.45)
        innerRing.lineWidth = 1.2
        outerRing.addChild(innerRing)
        
        let diamondPath = CGMutablePath()
        diamondPath.move(to: CGPoint(x: 0, y: 22))
        diamondPath.addLine(to: CGPoint(x: 16, y: 0))
        diamondPath.addLine(to: CGPoint(x: 0, y: -22))
        diamondPath.addLine(to: CGPoint(x: -16, y: 0))
        diamondPath.closeSubpath()
        
        let diamond = SKShapeNode(path: diamondPath)
        diamond.fillColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.92)
        diamond.strokeColor = .white
        diamond.lineWidth = 1.8
        diamond.glowWidth = 3.0
        outerRing.addChild(diamond)
        
        let floatAnim = SKAction.sequence([
            SKAction.moveBy(x: 0, y: 5, duration: 1.2),
            SKAction.moveBy(x: 0, y: -5, duration: 1.2)
        ])
        outerRing.run(SKAction.repeatForever(floatAnim))
        
        let titleLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        titleLabel.text = "AETHER TACTICS"
        titleLabel.fontSize = 31
        titleLabel.fontColor = .white
        titleLabel.position = CGPoint(x: centerX, y: topY - 4)
        titleLabel.zPosition = 5
        addChild(titleLabel)
        
        let accentLine = SKShapeNode(rectOf: CGSize(width: 170, height: 2.5), cornerRadius: 1.25)
        accentLine.fillColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.9)
        accentLine.strokeColor = .clear
        accentLine.position = CGPoint(x: centerX, y: topY - 18)
        accentLine.zPosition = 5
        addChild(accentLine)
        
        let subLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
        subLabel.text = "5-FLOOR PROCEDURAL TACTICAL RPG"
        subLabel.fontSize = 11.5
        subLabel.fontColor = SKColor(red: 1.0, green: 0.82, blue: 0.25, alpha: 1.0)
        subLabel.position = CGPoint(x: centerX, y: topY - 38)
        subLabel.zPosition = 5
        addChild(subLabel)
    }
    
    // MARK: - 3. Kartu Roster Party (Siluet Vektor Vanguard & Arcanist)
    private func setupHeroRosterCard() {
        let centerX = size.width / 2
        let cardY = size.height * 0.51
        let cardW = size.width - 48
        let cardH: CGFloat = 158
        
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
        
        let vNode = createHeroBadge(
            isVanguard: true,
            name: "VANGUARD",
            stats: "HP 130 • ATK 30 • RNG 1",
            role: "Shield Bash & Iron Cleave"
        )
        vNode.position = CGPoint(x: -cardW * 0.24, y: -12)
        card.addChild(vNode)
        
        let divider = SKShapeNode(rectOf: CGSize(width: 1.2, height: 94))
        divider.fillColor = SKColor(white: 1.0, alpha: 0.14)
        divider.strokeColor = .clear
        divider.position = CGPoint(x: 0, y: -12)
        card.addChild(divider)
        
        let aNode = createHeroBadge(
            isVanguard: false,
            name: "ARCANIST",
            stats: "HP 85 • ATK 35 • RNG 3",
            role: "Aether Mend & Chain Bolt"
        )
        aNode.position = CGPoint(x: cardW * 0.24, y: -12)
        card.addChild(aNode)
    }
    
    private func createHeroBadge(isVanguard: Bool, name: String, stats: String, role: String) -> SKNode {
        let container = SKNode()
        let r: CGFloat = 21.0
        
        let shadow = SKShapeNode(ellipseOf: CGSize(width: r * 1.8, height: r * 0.7))
        shadow.fillColor = SKColor(white: 0.0, alpha: 0.45)
        shadow.strokeColor = .clear
        shadow.position = CGPoint(x: 0, y: 22 - r * 0.85)
        container.addChild(shadow)
        
        let avatarHolder = SKNode()
        avatarHolder.position = CGPoint(x: 0, y: 24)
        container.addChild(avatarHolder)
        
        let body = SKShapeNode()
        let emblem = SKShapeNode()
        
        if isVanguard {
            let shield = CGMutablePath()
            shield.move(to: CGPoint(x: 0, y: r))
            shield.addLine(to: CGPoint(x: r * 0.92, y: r * 0.55))
            shield.addLine(to: CGPoint(x: r * 0.82, y: -r * 0.35))
            shield.addLine(to: CGPoint(x: 0, y: -r))
            shield.addLine(to: CGPoint(x: -r * 0.82, y: -r * 0.35))
            shield.addLine(to: CGPoint(x: -r * 0.92, y: r * 0.55))
            shield.closeSubpath()
            body.path = shield
            body.fillColor = SKColor(red: 0.0, green: 0.68, blue: 0.95, alpha: 1.0)
            body.strokeColor = .white
            body.lineWidth = 2.0
            
            let chevron = CGMutablePath()
            chevron.move(to: CGPoint(x: -r * 0.42, y: r * 0.15))
            chevron.addLine(to: CGPoint(x: 0, y: -r * 0.28))
            chevron.addLine(to: CGPoint(x: r * 0.42, y: r * 0.15))
            chevron.addLine(to: CGPoint(x: 0, y: r * 0.42))
            chevron.closeSubpath()
            emblem.path = chevron
            emblem.fillColor = SKColor(red: 0.82, green: 0.96, blue: 1.0, alpha: 0.95)
            emblem.strokeColor = .clear
        } else {
            let star = CGMutablePath()
            let points = 8
            for i in 0..<(points * 2) {
                let angle = CGFloat(i) * .pi / CGFloat(points) - (.pi / 2)
                let dist = (i % 2 == 0) ? r * 1.05 : r * 0.56
                let pt = CGPoint(x: cos(angle) * dist, y: sin(angle) * dist)
                if i == 0 { star.move(to: pt) } else { star.addLine(to: pt) }
            }
            star.closeSubpath()
            body.path = star
            body.fillColor = SKColor(red: 0.54, green: 0.30, blue: 0.96, alpha: 1.0)
            body.strokeColor = .white
            body.lineWidth = 2.0
            
            emblem.path = CGPath(ellipseIn: CGRect(x: -r * 0.30, y: -r * 0.30, width: r * 0.60, height: r * 0.60), transform: nil)
            emblem.fillColor = SKColor(red: 0.0, green: 0.90, blue: 1.0, alpha: 1.0)
            emblem.strokeColor = .white
            emblem.lineWidth = 1.4
        }
        
        avatarHolder.addChild(body)
        avatarHolder.addChild(emblem)
        
        let pulse = SKAction.sequence([
            SKAction.scale(to: 1.08, duration: 0.9),
            SKAction.scale(to: 0.96, duration: 0.9)
        ])
        avatarHolder.run(SKAction.repeatForever(pulse))
        
        let nameLbl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        nameLbl.text = name
        nameLbl.fontSize = 12.5
        nameLbl.fontColor = .white
        nameLbl.position = CGPoint(x: 0, y: -12)
        container.addChild(nameLbl)
        
        let statLbl = SKLabelNode(fontNamed: "AvenirNext-Bold")
        statLbl.text = stats
        statLbl.fontSize = 9.0
        statLbl.fontColor = SKColor(red: 1.0, green: 0.82, blue: 0.25, alpha: 0.95)
        statLbl.position = CGPoint(x: 0, y: -25)
        container.addChild(statLbl)
        
        let roleLbl = SKLabelNode(fontNamed: "AvenirNext-Medium")
        roleLbl.text = role
        roleLbl.fontSize = 9.5
        roleLbl.fontColor = SKColor(red: 0.0, green: 0.85, blue: 1.0, alpha: 0.95)
        roleLbl.position = CGPoint(x: 0, y: -38)
        container.addChild(roleLbl)
        
        return container
    }
    
    // MARK: - 4. Tombol Aksi Utama & Rekor Kampanye
    private func setupMenuButtons() {
        let centerX = size.width / 2
        let startY = size.height * 0.25
        let btnWidth = size.width - 64
        
        let stats = RunStatsManager.shared
        let recordBadge = SKShapeNode(rectOf: CGSize(width: btnWidth, height: 28), cornerRadius: 8)
        recordBadge.fillColor = SKColor(red: 0.08, green: 0.11, blue: 0.17, alpha: 0.9)
        recordBadge.strokeColor = SKColor(red: 1.0, green: 0.82, blue: 0.25, alpha: 0.45)
        recordBadge.lineWidth = 1.2
        recordBadge.position = CGPoint(x: centerX, y: startY + 52)
        recordBadge.zPosition = 5
        addChild(recordBadge)
        
        let recordText = SKLabelNode(fontNamed: "AvenirNext-Bold")
        recordText.text = "BEST FLOOR: \(stats.bestFloor)/5   •   CLEARS: \(stats.dungeonClears)   •   SLAIN: \(stats.enemiesDefeated)"
        recordText.fontSize = 10.2
        recordText.fontColor = SKColor(red: 1.0, green: 0.85, blue: 0.35, alpha: 1.0)
        recordText.verticalAlignmentMode = .center
        recordBadge.addChild(recordText)
        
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
        
        let guideBtn = SKShapeNode(rectOf: CGSize(width: btnWidth, height: 46), cornerRadius: 12)
        guideBtn.fillColor = SKColor(red: 0.12, green: 0.15, blue: 0.24, alpha: 0.95)
        guideBtn.strokeColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.65)
        guideBtn.lineWidth = 1.5
        guideBtn.position = CGPoint(x: centerX, y: startY - 62)
        guideBtn.zPosition = 5
        guideBtn.name = "howToPlayBtn"
        
        let guideLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
        guideLabel.text = "FIELD GUIDE & BESTIARY"
        guideLabel.fontSize = 13.5
        guideLabel.fontColor = SKColor(white: 0.92, alpha: 1.0)
        guideLabel.verticalAlignmentMode = .center
        guideLabel.name = "howToPlayBtn"
        guideBtn.addChild(guideLabel)
        addChild(guideBtn)
        
        let footerLabel = SKLabelNode(fontNamed: "AvenirNext-Medium")
        footerLabel.text = "Swift & SpriteKit • Procedural Tactical Engine"
        footerLabel.fontSize = 10.5
        footerLabel.fontColor = SKColor(white: 0.45, alpha: 1.0)
        footerLabel.position = CGPoint(x: centerX, y: 28)
        footerLabel.zPosition = 5
        addChild(footerLabel)
    }
    
    // MARK: - 5. Modal Field Guide & Enemy Bestiary
    private func setupHowToPlayOverlay() {
        howToPlayOverlay.zPosition = 50
        howToPlayOverlay.isHidden = true
        
        let dim = SKShapeNode(rectOf: size)
        dim.fillColor = SKColor(white: 0.0, alpha: 0.86)
        dim.strokeColor = .clear
        dim.position = CGPoint(x: size.width / 2, y: size.height / 2)
        howToPlayOverlay.addChild(dim)
        
        let modalW = size.width - 44
        let modalH: CGFloat = 420
        let modal = SKShapeNode(rectOf: CGSize(width: modalW, height: modalH), cornerRadius: 16)
        modal.fillColor = SKColor(red: 0.09, green: 0.11, blue: 0.18, alpha: 1.0)
        modal.strokeColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.9)
        modal.lineWidth = 2.0
        modal.position = CGPoint(x: size.width / 2, y: size.height / 2)
        howToPlayOverlay.addChild(modal)
        
        let title = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        title.text = "TACTICAL CODEX"
        title.fontSize = 17
        title.fontColor = SKColor(red: 1.0, green: 0.82, blue: 0.25, alpha: 1.0)
        title.position = CGPoint(x: 0, y: modalH / 2 - 34)
        modal.addChild(title)
        
        setupModalTab(tabTacticsBtn, text: "COMBAT RULES", name: "tabTactics", xPos: -66, yPos: modalH / 2 - 66)
        setupModalTab(tabBestiaryBtn, text: "FOES & TILES", name: "tabBestiary", xPos: 66, yPos: modalH / 2 - 66)
        modal.addChild(tabTacticsBtn)
        modal.addChild(tabBestiaryBtn)
        
        modal.addChild(modalContentContainer)
        refreshModalContent(modalW: modalW, modalH: modalH)
        
        let closeBtn = SKShapeNode(rectOf: CGSize(width: 180, height: 42), cornerRadius: 10)
        closeBtn.fillColor = SKColor(red: 0.0, green: 0.72, blue: 0.96, alpha: 1.0)
        closeBtn.strokeColor = .white
        closeBtn.lineWidth = 1.5
        closeBtn.position = CGPoint(x: 0, y: -modalH / 2 + 36)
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
    
    private func setupModalTab(_ tab: SKShapeNode, text: String, name: String, xPos: CGFloat, yPos: CGFloat) {
        tab.lineWidth = 1.4
        tab.position = CGPoint(x: xPos, y: yPos)
        tab.name = name
        
        let lbl = SKLabelNode(fontNamed: "AvenirNext-Bold")
        lbl.text = text
        lbl.fontSize = 10.5
        lbl.fontColor = .white
        lbl.verticalAlignmentMode = .center
        lbl.name = name
        tab.addChild(lbl)
    }
    
    private func refreshModalContent(modalW: CGFloat, modalH: CGFloat) {
        modalContentContainer.removeAllChildren()
        
        tabTacticsBtn.fillColor = activeGuideTab == 0
            ? SKColor(red: 0.0, green: 0.72, blue: 0.96, alpha: 1.0)
            : SKColor(red: 0.14, green: 0.17, blue: 0.25, alpha: 1.0)
        tabTacticsBtn.strokeColor = activeGuideTab == 0 ? .white : SKColor(white: 1.0, alpha: 0.25)
        
        tabBestiaryBtn.fillColor = activeGuideTab == 1
            ? SKColor(red: 0.0, green: 0.72, blue: 0.96, alpha: 1.0)
            : SKColor(red: 0.14, green: 0.17, blue: 0.25, alpha: 1.0)
        tabBestiaryBtn.strokeColor = activeGuideTab == 1 ? .white : SKColor(white: 1.0, alpha: 0.25)
        
        let entries: [(String, String, SKColor)]
        if activeGuideTab == 0 {
            entries = [
                ("1. AP BANKING (+3 AP / TURN, MAX 5)", "Unused AP carries over! Save up to 5 AP for devastating move + skill combos.", SKColor(red: 0.0, green: 0.85, blue: 1.0, alpha: 1.0)),
                ("2. UNDO MOVE & THREAT INSPECTOR", "Tap UNDO MOVE to revert a step, or tap any enemy to view its danger zone.", SKColor(red: 0.18, green: 0.85, blue: 0.45, alpha: 1.0)),
                ("3. FLANKING CRIT (+35% DMG)", "Sandwich an enemy between Vanguard and Arcanist to trigger critical strikes.", SKColor(red: 1.0, green: 0.82, blue: 0.25, alpha: 1.0)),
                ("4. XP & LEVEL-UP MASTERY", "Defeat enemies to level up between floors, unlocking Skill 2 & Passive traits.", SKColor(red: 0.78, green: 0.45, blue: 1.0, alpha: 1.0))
            ]
        } else {
            entries = [
                ("SKELETON & ASSASSIN", "Skeletons guard corridors (Rng 1). Pink Assassins have 4 AP and strike hard!", SKColor(red: 0.95, green: 0.30, blue: 0.45, alpha: 1.0)),
                ("NECROMANCER & OVERLORD GOLEM", "Purple Necros cast bolts from Rng 3. Floor 5 Overlord Golem has 280 HP.", SKColor(red: 0.75, green: 0.45, blue: 1.0, alpha: 1.0)),
                ("AETHER SHRINE & GOLD CHEST", "Blue Shrine restores +25 HP & +2 AP. Gold Chest grants permanent ATK/HP.", SKColor(red: 0.0, green: 0.85, blue: 1.0, alpha: 1.0)),
                ("STONE PILLARS & SPIKE TRAPS", "Pillars block movement (push foes into them!). Metal traps deal 15 DMG.", SKColor(red: 0.95, green: 0.55, blue: 0.25, alpha: 1.0))
            ]
        }
        
        var yOffset = modalH / 2 - 104
        for (head, desc, color) in entries {
            let hLbl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            hLbl.text = head
            hLbl.fontSize = 11.2
            hLbl.fontColor = color
            hLbl.horizontalAlignmentMode = .left
            hLbl.position = CGPoint(x: -modalW / 2 + 20, y: yOffset)
            modalContentContainer.addChild(hLbl)
            
            let dLbl = SKLabelNode(fontNamed: "AvenirNext-Medium")
            dLbl.text = desc
            dLbl.fontSize = 10.3
            dLbl.fontColor = SKColor(white: 0.86, alpha: 1.0)
            dLbl.horizontalAlignmentMode = .left
            dLbl.verticalAlignmentMode = .top
            dLbl.numberOfLines = 2
            dLbl.preferredMaxLayoutWidth = modalW - 40
            dLbl.position = CGPoint(x: -modalW / 2 + 20, y: yOffset - 8)
            modalContentContainer.addChild(dLbl)
            
            yOffset -= 62
        }
    }
    
    // MARK: - Touch Handling
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let location = touch.location(in: self)
        let tappedNodes = nodes(at: location)
        
        if !howToPlayOverlay.isHidden {
            let modalW = size.width - 44
            let modalH: CGFloat = 420
            if tappedNodes.contains(where: { $0.name == "tabTactics" }) {
                SoundEngine.shared.play(.tap)
                activeGuideTab = 0
                refreshModalContent(modalW: modalW, modalH: modalH)
            } else if tappedNodes.contains(where: { $0.name == "tabBestiary" }) {
                SoundEngine.shared.play(.tap)
                activeGuideTab = 1
                refreshModalContent(modalW: modalW, modalH: modalH)
            } else if tappedNodes.contains(where: { $0.name == "closeGuideBtn" }) {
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
            activeGuideTab = 0
            refreshModalContent(modalW: size.width - 44, modalH: 420)
            howToPlayOverlay.isHidden = false
        }
    }
}
