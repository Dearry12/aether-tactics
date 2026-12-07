import SpriteKit

final class MainMenuScene: SKScene {
    private let bgGridLayer = SKNode()
    private let particleLayer = SKNode()
    private let rosterContainer = SKNode()
    private let howToPlayOverlay = SKNode()
    private let modalContentContainer = SKNode()
    
    // Pilihan Party (2 dari 3 Hero)
    private var selectedHeroes: [UnitClass] = [.vanguard, .arcanist]
    private let heroPool: [UnitClass] = [.vanguard, .arcanist, .shadowblade]
    
    private var activeGuideTab: Int = 0
    private let tabTacticsBtn = SKShapeNode(rectOf: CGSize(width: 118, height: 28), cornerRadius: 7)
    private let tabBestiaryBtn = SKShapeNode(rectOf: CGSize(width: 118, height: 28), cornerRadius: 7)
    
    override func didMove(to view: SKView) {
        backgroundColor = SKColor(red: 0.04, green: 0.05, blue: 0.08, alpha: 1.0)
        
        addChild(bgGridLayer)
        addChild(particleLayer)
        addChild(rosterContainer)
        
        setupAnimatedBackground()
        setupHeaderEmblem()
        refreshHeroRosterCard()
        setupMenuButtons()
        setupHowToPlayOverlay()
    }
    
    private func setupAnimatedBackground() {
        let cols = 8
        let tileW = size.width / CGFloat(cols)
        let rows = Int(ceil(size.height / tileW)) + 1
        
        for x in 0..<cols {
            for y in 0..<rows {
                let isAccent = (x + y) % 3 == 0
                let cell = SKShapeNode(rectOf: CGSize(width: tileW - 4, height: tileW - 4), cornerRadius: 6)
                cell.position = CGPoint(x: (CGFloat(x) + 0.5) * tileW, y: (CGFloat(y) + 0.5) * tileW)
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
        
        let spawnMote = SKAction.run { [weak self] in self?.spawnFloatingMote() }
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
        let moveUp = SKAction.moveBy(x: CGFloat.random(in: -35...35), y: size.height + 30, duration: duration)
        let fadeOut = SKAction.sequence([SKAction.wait(forDuration: duration * 0.65), SKAction.fadeOut(withDuration: duration * 0.35)])
        mote.run(SKAction.sequence([SKAction.group([moveUp, fadeOut]), SKAction.removeFromParent()]))
    }
    
    private func setupHeaderEmblem() {
        let centerX = size.width / 2
        let topY = size.height * 0.77
        
        let outerRing = SKShapeNode(circleOfRadius: 38)
        outerRing.fillColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.08)
        outerRing.strokeColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.65)
        outerRing.lineWidth = 1.8
        outerRing.position = CGPoint(x: centerX, y: topY + 60)
        outerRing.zPosition = 5
        addChild(outerRing)
        
        let diamondPath = CGMutablePath()
        diamondPath.move(to: CGPoint(x: 0, y: 20))
        diamondPath.addLine(to: CGPoint(x: 15, y: 0))
        diamondPath.addLine(to: CGPoint(x: 0, y: -20))
        diamondPath.addLine(to: CGPoint(x: -15, y: 0))
        diamondPath.closeSubpath()
        
        let diamond = SKShapeNode(path: diamondPath)
        diamond.fillColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.92)
        diamond.strokeColor = .white
        diamond.lineWidth = 1.8
        diamond.glowWidth = 3.0
        outerRing.addChild(diamond)
        
        outerRing.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.moveBy(x: 0, y: 5, duration: 1.2),
            SKAction.moveBy(x: 0, y: -5, duration: 1.2)
        ])))
        
        let titleLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        titleLabel.text = "AETHER TACTICS"
        titleLabel.fontSize = 31
        titleLabel.fontColor = .white
        titleLabel.position = CGPoint(x: centerX, y: topY - 4)
        titleLabel.zPosition = 5
        addChild(titleLabel)
        
        let subLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
        subLabel.text = "CHOOSE 2 HEROES FOR YOUR EXPEDITION"
        subLabel.fontSize = 11.2
        subLabel.fontColor = SKColor(red: 1.0, green: 0.82, blue: 0.25, alpha: 1.0)
        subLabel.position = CGPoint(x: centerX, y: topY - 26)
        subLabel.zPosition = 5
        addChild(subLabel)
    }
    
    // MARK: - 3. Kartu Roster 3 Hero (Tap untuk Pilih 2 Hero)
    private func refreshHeroRosterCard() {
        rosterContainer.removeAllChildren()
        
        let centerX = size.width / 2
        let cardY = size.height * 0.51
        let cardW = size.width - 36
        let cardH: CGFloat = 172
        
        let card = SKShapeNode(rectOf: CGSize(width: cardW, height: cardH), cornerRadius: 16)
        card.fillColor = SKColor(red: 0.08, green: 0.10, blue: 0.16, alpha: 0.94)
        card.strokeColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.40)
        card.lineWidth = 1.5
        card.position = CGPoint(x: centerX, y: cardY)
        card.zPosition = 5
        rosterContainer.addChild(card)
        
        let slotW = (cardW - 36) / 3.0
        for (idx, heroClass) in heroPool.enumerated() {
            let isSelected = selectedHeroes.contains(heroClass)
            let xPos = -cardW / 2 + 18 + slotW * (CGFloat(idx) + 0.5)
            
            let slotCard = createHeroSelectSlot(heroClass: heroClass, isSelected: isSelected, width: slotW - 6, height: cardH - 24)
            slotCard.position = CGPoint(x: xPos, y: 0)
            card.addChild(slotCard)
        }
    }
    
    private func createHeroSelectSlot(heroClass: UnitClass, isSelected: Bool, width: CGFloat, height: CGFloat) -> SKNode {
        let nodeName = "heroSlot_\(heroClass.rawValue)"
        let slotBg = SKShapeNode(rectOf: CGSize(width: width, height: height), cornerRadius: 12)
        slotBg.fillColor = isSelected
            ? SKColor(red: 0.11, green: 0.18, blue: 0.28, alpha: 1.0)
            : SKColor(red: 0.06, green: 0.08, blue: 0.12, alpha: 0.7)
        slotBg.strokeColor = isSelected
            ? SKColor(red: 0.0, green: 0.85, blue: 1.0, alpha: 1.0)
            : SKColor(white: 1.0, alpha: 0.14)
        slotBg.lineWidth = isSelected ? 2.2 : 1.0
        slotBg.name = nodeName
        
        // Mini avatar menggunakan UnitNode asli
        let dummyModel = UnitModel.createHero(heroClass, at: GridCoord(x: 0, y: 0))
        let miniAvatar = UnitNode(model: dummyModel, tileSize: 44)
        miniAvatar.position = CGPoint(x: 0, y: 24)
        miniAvatar.name = nodeName
        slotBg.addChild(miniAvatar)
        
        let nameLbl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        nameLbl.text = heroClass.rawValue.uppercased()
        nameLbl.fontSize = 10.2
        nameLbl.fontColor = isSelected ? .white : SKColor(white: 0.55, alpha: 1.0)
        nameLbl.position = CGPoint(x: 0, y: -24)
        nameLbl.name = nodeName
        slotBg.addChild(nameLbl)
        
        let roleText: String
        switch heroClass {
        case .vanguard: roleText = "Tank • Bash"
        case .arcanist: roleText = "Mage • Heal"
        case .shadowblade: roleText = "Rogue • Blink"
        default: roleText = ""
        }
        
        let roleLbl = SKLabelNode(fontNamed: "AvenirNext-Medium")
        roleLbl.text = roleText
        roleLbl.fontSize = 9.0
        roleLbl.fontColor = isSelected ? SKColor(red: 0.0, green: 0.85, blue: 1.0, alpha: 1.0) : SKColor(white: 0.45, alpha: 1.0)
        roleLbl.position = CGPoint(x: 0, y: -37)
        roleLbl.name = nodeName
        slotBg.addChild(roleLbl)
        
        let statusPill = SKLabelNode(fontNamed: "AvenirNext-Bold")
        statusPill.text = isSelected ? "✓ ACTIVE" : "TAP TO PICK"
        statusPill.fontSize = 8.5
        statusPill.fontColor = isSelected ? SKColor(red: 1.0, green: 0.82, blue: 0.25, alpha: 1.0) : SKColor(white: 0.45, alpha: 1.0)
        statusPill.position = CGPoint(x: 0, y: -54)
        statusPill.name = nodeName
        slotBg.addChild(statusPill)
        
        return slotBg
    }
    
    private func toggleHeroSelection(_ heroClass: UnitClass) {
        if let idx = selectedHeroes.firstIndex(of: heroClass) {
            if selectedHeroes.count > 1 {
                selectedHeroes.remove(at: idx)
            }
        } else {
            if selectedHeroes.count >= 2 {
                selectedHeroes.removeFirst()
            }
            selectedHeroes.append(heroClass)
        }
        refreshHeroRosterCard()
    }
    
    // MARK: - 4. Tombol Aksi Utama & Rekor Kampanye
    private func setupMenuButtons() {
        let centerX = size.width / 2
        let startY = size.height * 0.24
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
        
        playBtn.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.scale(to: 1.03, duration: 0.8),
            SKAction.scale(to: 0.99, duration: 0.8)
        ])))
        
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
                ("1. PARTY DRAFT & AP BANKING", "Pick 2 of 3 heroes! Unused AP banks up to 5 AP for move + skill combos.", SKColor(red: 0.0, green: 0.85, blue: 1.0, alpha: 1.0)),
                ("2. UNDO MOVE & THREAT INSPECTOR", "Tap UNDO MOVE to revert a step, or tap any enemy to view its danger zone.", SKColor(red: 0.18, green: 0.85, blue: 0.45, alpha: 1.0)),
                ("3. FLANKING CRIT (+35% DMG)", "Sandwich an enemy between your two heroes to trigger critical strikes.", SKColor(red: 1.0, green: 0.82, blue: 0.25, alpha: 1.0)),
                ("4. RELIC DRAFTING & LEVEL UP", "Between floors, unlock Skill 2/Passives and draft permanent Run Relics!", SKColor(red: 0.78, green: 0.45, blue: 1.0, alpha: 1.0))
            ]
        } else {
            entries = [
                ("SKELETON & ASSASSIN", "Skeletons guard corridors (Rng 1). Pink Assassins have 4 AP and strike hard!", SKColor(red: 0.95, green: 0.30, blue: 0.45, alpha: 1.0)),
                ("FLOOR 5 OVERLORD TELEGRAPH", "Overlord Golem marks red SLAM zones at turn end—move out before next turn!", SKColor(red: 0.75, green: 0.45, blue: 1.0, alpha: 1.0)),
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
        
        for heroClass in heroPool {
            if tappedNodes.contains(where: { $0.name == "heroSlot_\(heroClass.rawValue)" }) {
                SoundEngine.shared.play(.tap)
                toggleHeroSelection(heroClass)
                return
            }
        }
        
        if tappedNodes.contains(where: { $0.name == "startGameBtn" }) {
            SoundEngine.shared.play(.tap)
            let gameScene = GameScene(size: self.size)
            gameScene.selectedPartyClasses = selectedHeroes.count == 2 ? selectedHeroes : [.vanguard, .arcanist]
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
