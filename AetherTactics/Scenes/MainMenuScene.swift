import SpriteKit

extension SKShapeNode {
    /// Membuat kotak dialog RPG 8-bit bertepi ganda dengan rivet sudut piksel
    static func retroPanel(size: CGSize, fillColor: SKColor, borderColor: SKColor, innerBorder: Bool = true) -> SKShapeNode {
        let box = SKShapeNode(rectOf: size)
        box.fillColor = fillColor
        box.strokeColor = borderColor
        box.lineWidth = 2.5
        
        if innerBorder {
            let inset = SKShapeNode(rectOf: CGSize(width: max(4, size.width - 7), height: max(4, size.height - 7)))
            inset.fillColor = .clear
            inset.strokeColor = SKColor(white: 1.0, alpha: 0.30)
            inset.lineWidth = 1.0
            inset.zPosition = 1
            box.addChild(inset)
            
            let rx = max(2, size.width / 2 - 4.5)
            let ry = max(2, size.height / 2 - 4.5)
            for (sx, sy) in [(-1.0, 1.0), (1.0, 1.0), (-1.0, -1.0), (1.0, -1.0)] {
                let rivet = SKShapeNode(rectOf: CGSize(width: 3, height: 3))
                rivet.fillColor = borderColor
                rivet.strokeColor = .clear
                rivet.position = CGPoint(x: rx * sx, y: ry * sy)
                rivet.zPosition = 2
                box.addChild(rivet)
            }
        }
        return box
    }
}

extension MainMenuScene {
    func setupMenuBackground() {
        childNode(withName: "menu_bg_container")?.removeFromParent()

        let container = SKNode()
        container.name = "menu_bg_container"
        container.zPosition = -20
        addChild(container)

        if let bgTex = AetherAssetHelper.texture(named: "menu_bg_ruins") {
            let bgSprite = SKSpriteNode(texture: bgTex)
            bgSprite.position = CGPoint(x: frame.midX, y: frame.midY)

            // Skala aspect-fill agar menutup layar portrait dengan rapi
            let widthRatio = frame.width / max(bgTex.size().width, 1)
            let heightRatio = frame.height / max(bgTex.size().height, 1)
            let scale = max(widthRatio, heightRatio)
            bgSprite.setScale(scale)
            container.addChild(bgSprite)

            // Scrim gelap tipis agar frame cyan/emas & teks menu tetap kontras
            let scrim = SKSpriteNode(color: UIColor(white: 0.05, alpha: 0.35), size: frame.size)
            scrim.position = CGPoint(x: frame.midX, y: frame.midY)
            scrim.zPosition = 1
            container.addChild(scrim)
        }
    }
}

final class MainMenuScene: SKScene {
    private var selectedClasses: [UnitClass] = [.vanguard, .chronomancer]
    private var isOverdriveSelected: Bool = false
    
    private var heroCards: [UnitClass: SKShapeNode] = [:]
    private var heroSlotBadges: [UnitClass: SKLabelNode] = [:]
    private var synergyBoxNode: SKShapeNode?
    private let partySummaryLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let synergySummaryLabel = SKLabelNode(fontNamed: "Menlo-Bold")

    private let overdriveButton = SKShapeNode.retroPanel(
        size: CGSize(width: 268, height: 34),
        fillColor: SKColor(red: 0.14, green: 0.18, blue: 0.26, alpha: 1.0),
        borderColor: SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 0.8),
        innerBorder: false
    )
    private let overdriveLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let startButton = SKShapeNode.retroPanel(
        size: CGSize(width: 268, height: 46),
        fillColor: SKColor(red: 0.0, green: 0.62, blue: 0.88, alpha: 1.0),
        borderColor: .white
    )
    private let continueButton = SKShapeNode.retroPanel(
        size: CGSize(width: 268, height: 40),
        fillColor: SKColor(red: 0.12, green: 0.52, blue: 0.32, alpha: 1.0),
        borderColor: SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
    )
    
    private var guideOverlay: TacticalGuideNode?
    
    override func didMove(to view: SKView) {
        backgroundColor = SKColor(red: 0.05, green: 0.06, blue: 0.10, alpha: 1.0)
        SoundEngine.shared.stopAmbientMusic()
        setupBackgroundGrid()
        startAmbientAetherMotes()
        setupHeader()
        setupStatsCard()
        setupPartySelector()
        setupOverdriveAndActionButtons()
        updatePartySelectionVisuals()
        applyRuinsBackground()
    }
    
    private func setupBackgroundGrid() {
        let gridSize: CGFloat = 40
        let cols = Int(size.width / gridSize) + 1
        let rows = Int(size.height / gridSize) + 1
        
        for c in 0..<cols {
            for r in 0..<rows {
                let cell = SKShapeNode(rectOf: CGSize(width: gridSize, height: gridSize))
                cell.fillColor = (c + r) % 2 == 0
                    ? SKColor(red: 0.07, green: 0.09, blue: 0.14, alpha: 0.55)
                    : SKColor(red: 0.09, green: 0.11, blue: 0.17, alpha: 0.55)
                cell.strokeColor = SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 0.07)
                cell.position = CGPoint(x: CGFloat(c) * gridSize + gridSize / 2, y: CGFloat(r) * gridSize + gridSize / 2)
                cell.zPosition = 0
                addChild(cell)
            }
        }
    }
    
    private func startAmbientAetherMotes() {
        let spawn = SKAction.run { [weak self] in
            guard let self = self else { return }
            let dim = CGFloat.random(in: 3...6)
            let mote = SKShapeNode(rectOf: CGSize(width: dim, height: dim))
            mote.fillColor = Bool.random()
                ? SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 0.42)
                : SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 0.35)
            mote.strokeColor = .clear
            mote.position = CGPoint(x: CGFloat.random(in: 24...(self.size.width - 24)), y: 20)
            mote.zPosition = 2
            self.addChild(mote)
            
            let rise = SKAction.moveBy(
                x: CGFloat.random(in: -22...22),
                y: self.size.height * 0.75,
                duration: Double.random(in: 4.5...7.0)
            )
            mote.run(SKAction.sequence([
                SKAction.group([rise, SKAction.fadeOut(withDuration: 5.5)]),
                SKAction.removeFromParent()
            ]))
        }
        run(SKAction.repeatForever(SKAction.sequence([spawn, SKAction.wait(forDuration: 0.38)])))
    }
    
    private func setupHeader() {
        let crest = SKShapeNode.retroPanel(
            size: CGSize(width: size.width - 42, height: 74),
            fillColor: SKColor(red: 0.08, green: 0.11, blue: 0.18, alpha: 0.95),
            borderColor: SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 0.75)
        )
        crest.position = CGPoint(x: size.width / 2, y: size.height - 86)
        crest.zPosition = 8
        addChild(crest)
        
        let badge = SKLabelNode(fontNamed: "Menlo-Bold")
        badge.text = "[ 8-BIT TACTICAL RPG • AETHER EDITION ]"
        badge.fontSize = 9.2
        badge.fontColor = SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 1.0)
        badge.position = CGPoint(x: 0, y: 18)
        badge.zPosition = 2
        crest.addChild(badge)
        
        let title = SKLabelNode(fontNamed: "Menlo-Bold")
        title.text = "AETHER TACTICS"
        title.fontSize = 25
        title.fontColor = .white
        title.position = CGPoint(x: 0, y: -12)
        title.zPosition = 2
        crest.addChild(title)
        
        let guideBtn = SKShapeNode.retroPanel(
            size: CGSize(width: 156, height: 24),
            fillColor: SKColor(red: 0.14, green: 0.20, blue: 0.30, alpha: 1.0),
            borderColor: SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 0.95),
            innerBorder: false
        )
        guideBtn.position = CGPoint(x: size.width / 2, y: size.height - 138)
        guideBtn.zPosition = 10
        guideBtn.name = "openGuideBtn"
        
        let guideLbl = SKLabelNode(fontNamed: "Menlo-Bold")
        guideLbl.text = "[? FIELD GUIDE]"
        guideLbl.fontSize = 9.5
        guideLbl.fontColor = SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
        guideLbl.verticalAlignmentMode = .center
        guideLbl.name = "openGuideBtn"
        guideBtn.addChild(guideLbl)
        addChild(guideBtn)
    }
    
    private func setupStatsCard() {
        let stats = RunStatsManager.shared
        let cardW = size.width - 42
        let card = SKShapeNode.retroPanel(
            size: CGSize(width: cardW, height: 52),
            fillColor: SKColor(red: 0.08, green: 0.10, blue: 0.16, alpha: 1.0),
            borderColor: SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 0.85)
        )
        card.position = CGPoint(x: size.width / 2, y: size.height - 182)
        card.zPosition = 10
        addChild(card)
        
        let header = SKLabelNode(fontNamed: "Menlo-Bold")
        header.text = "QUEST LOG • BEST RANK: \(stats.bestRank)"
        header.fontSize = 9.5
        header.fontColor = SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
        header.position = CGPoint(x: 0, y: 9)
        header.zPosition = 2
        card.addChild(header)
        
        let recordText = SKLabelNode(fontNamed: "Menlo-Bold")
        recordText.text = "FLR \(stats.highestFloor)/5 | \(stats.totalEnemiesDefeated) SLAIN | \(stats.dungeonClears) CLEARS"
        recordText.fontSize = 10.5
        recordText.fontColor = .white
        recordText.position = CGPoint(x: 0, y: -10)
        recordText.zPosition = 2
        card.addChild(recordText)
    }
    
    private func setupPartySelector() {
        let prompt = SKLabelNode(fontNamed: "Menlo-Bold")
        prompt.text = "SELECT 2-HERO SQUAD:"
        prompt.fontSize = 11
        prompt.fontColor = .white
        prompt.position = CGPoint(x: size.width / 2, y: size.height - 222)
        prompt.zPosition = 10
        addChild(prompt)
        
        let roster: [(UnitClass, String, String, String)] = [
            (.vanguard, "VANGUARD", "130 HP • TANK", "Push & Wall Slam"),
            (.arcanist, "ARCANIST", "85 HP • MAGE", "Shock, Pull & Heal"),
            (.shadowblade, "SHADOWBLADE", "95 HP • 4 AP", "Swap & Poison AoE"),
            (.chronomancer, "CHRONOMANCER", "85 HP • TIME", "Stasis & 2-Pull")
        ]
        
        let colGap: CGFloat = 10
        let cardW = (size.width - 42 - colGap) / 2
        let cardH: CGFloat = 74
        
        for (index, item) in roster.enumerated() {
            let col = index % 2
            let row = index / 2
            let xPos = col == 0
                ? (size.width / 2 - cardW / 2 - colGap / 2)
                : (size.width / 2 + cardW / 2 + colGap / 2)
            let yPos = size.height - 270 - CGFloat(row) * 82
            
            let card = SKShapeNode.retroPanel(
                size: CGSize(width: cardW, height: cardH),
                fillColor: SKColor(red: 0.08, green: 0.10, blue: 0.16, alpha: 1.0),
                borderColor: SKColor(white: 1.0, alpha: 0.25)
            )
            card.position = CGPoint(x: xPos, y: yPos)
            card.zPosition = 10
            card.name = "heroCard_\(item.0.rawValue)"
            
            let portraitFrame = SKShapeNode(rectOf: CGSize(width: 30, height: 30))
            portraitFrame.fillColor = SKColor(red: 0.05, green: 0.07, blue: 0.12, alpha: 1.0)
            portraitFrame.strokeColor = SKColor(white: 1.0, alpha: 0.22)
            portraitFrame.lineWidth = 1.0
            portraitFrame.position = CGPoint(x: -cardW / 2 + 22, y: 12)
            portraitFrame.zPosition = 2
            portraitFrame.name = card.name
            card.addChild(portraitFrame)
            
            let frames = PixelSpriteRenderer.shared.idleFrames(for: item.0)
            let sprite = SKSpriteNode(texture: frames.first, size: CGSize(width: 26, height: 26))
            sprite.zPosition = 2
            sprite.name = card.name
            if frames.count >= 2 {
                sprite.run(SKAction.repeatForever(SKAction.animate(with: frames, timePerFrame: 0.42)))
            }
            portraitFrame.addChild(sprite)
            
            let nameLbl = SKLabelNode(fontNamed: "Menlo-Bold")
            nameLbl.text = item.1
            nameLbl.fontSize = 10.0
            nameLbl.fontColor = .white
            nameLbl.horizontalAlignmentMode = .left
            nameLbl.position = CGPoint(x: -cardW / 2 + 42, y: 15)
            nameLbl.zPosition = 2
            nameLbl.name = card.name
            card.addChild(nameLbl)
            
            let roleLbl = SKLabelNode(fontNamed: "Menlo-Bold")
            roleLbl.text = item.2
            roleLbl.fontSize = 8.2
            roleLbl.fontColor = SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 1.0)
            roleLbl.horizontalAlignmentMode = .left
            roleLbl.position = CGPoint(x: -cardW / 2 + 42, y: 2)
            roleLbl.zPosition = 2
            roleLbl.name = card.name
            card.addChild(roleLbl)
            
            let descLbl = SKLabelNode(fontNamed: "Menlo-Bold")
            descLbl.text = item.3
            descLbl.fontSize = 8.5
            descLbl.fontColor = SKColor(white: 0.85, alpha: 1.0)
            descLbl.horizontalAlignmentMode = .left
            descLbl.position = CGPoint(x: -cardW / 2 + 12, y: -21)
            descLbl.zPosition = 2
            descLbl.name = card.name
            card.addChild(descLbl)
            
            addChild(card)
            heroCards[item.0] = card
            
            let slotBadge = SKLabelNode(fontNamed: "Menlo-Bold")
            slotBadge.text = ""
            slotBadge.fontSize = 7.8
            slotBadge.fontColor = SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
            slotBadge.horizontalAlignmentMode = .right
            slotBadge.position = CGPoint(x: cardW / 2 - 8, y: cardH / 2 - 14)
            slotBadge.zPosition = 3
            slotBadge.name = card.name
            card.addChild(slotBadge)
            heroSlotBadges[item.0] = slotBadge
        }
        
        let synergyBox = SKShapeNode.retroPanel(
            size: CGSize(width: size.width - 42, height: 42),
            fillColor: SKColor(red: 0.08, green: 0.11, blue: 0.18, alpha: 0.95),
            borderColor: SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 0.65),
            innerBorder: false
        )
        synergyBox.position = CGPoint(x: size.width / 2, y: size.height - 428)
        synergyBox.zPosition = 10
        synergyBoxNode = synergyBox
        addChild(synergyBox)
        
        partySummaryLabel.fontSize = 10.2
        partySummaryLabel.fontColor = SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 1.0)
        partySummaryLabel.position = CGPoint(x: 0, y: 6)
        partySummaryLabel.zPosition = 2
        synergyBox.addChild(partySummaryLabel)
        
        synergySummaryLabel.fontSize = 9.0
        synergySummaryLabel.fontColor = SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
        synergySummaryLabel.position = CGPoint(x: 0, y: -11)
        synergySummaryLabel.zPosition = 2
        synergyBox.addChild(synergySummaryLabel)
    }
    
    private func setupOverdriveAndActionButtons() {
        let hasSave = RunSaveManager.shared.loadSavedRun() != nil
        let baseY: CGFloat = hasSave ? 172 : 148
        
        overdriveButton.position = CGPoint(x: size.width / 2, y: baseY)
        overdriveButton.zPosition = 10
        overdriveButton.name = "overdriveBtn"
        
        overdriveLabel.fontSize = 10
        overdriveLabel.verticalAlignmentMode = .center
        overdriveLabel.zPosition = 2
        overdriveLabel.name = "overdriveBtn"
        overdriveButton.addChild(overdriveLabel)
        addChild(overdriveButton)
        refreshOverdriveVisuals()
        
        startButton.position = CGPoint(x: size.width / 2, y: baseY - 48)
        startButton.zPosition = 10
        startButton.name = "startDungeonBtn"
        
        let btnLabel = SKLabelNode(fontNamed: "Menlo-Bold")
        btnLabel.text = "▶ START QUEST"
        btnLabel.fontSize = 14
        btnLabel.fontColor = .white
        btnLabel.verticalAlignmentMode = .center
        btnLabel.zPosition = 2
        btnLabel.name = "startDungeonBtn"
        startButton.addChild(btnLabel)
        addChild(startButton)
        
        if let saved = RunSaveManager.shared.loadSavedRun() {
            continueButton.position = CGPoint(x: size.width / 2, y: baseY - 98)
            continueButton.zPosition = 10
            continueButton.name = "continueRunBtn"
            
            let odTag = saved.isOverdrive ? " [OD]" : ""
            let contLabel = SKLabelNode(fontNamed: "Menlo-Bold")
            contLabel.text = "CONTINUE (FLR \(saved.currentFloor)/5\(odTag))"
            contLabel.fontSize = 11.5
            contLabel.fontColor = .white
            contLabel.verticalAlignmentMode = .center
            contLabel.zPosition = 2
            contLabel.name = "continueRunBtn"
            continueButton.addChild(contLabel)
            addChild(continueButton)
        }
    }
    
    private func refreshOverdriveVisuals() {
        let unlocked = RunStatsManager.shared.isOverdriveUnlocked
        if !unlocked {
            overdriveButton.fillColor = SKColor(red: 0.11, green: 0.12, blue: 0.17, alpha: 1.0)
            overdriveButton.strokeColor = SKColor(white: 1.0, alpha: 0.25)
            overdriveLabel.text = "LOCKED: CLEAR FLR 5 FOR OVERDRIVE"
            overdriveLabel.fontColor = SKColor(white: 0.55, alpha: 1.0)
        } else if isOverdriveSelected {
            overdriveButton.fillColor = SKColor(red: 0.52, green: 0.12, blue: 0.18, alpha: 1.0)
            overdriveButton.strokeColor = SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
            overdriveLabel.text = "OVERDRIVE: ON (+25% ENEMY HP)"
            overdriveLabel.fontColor = SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
        } else {
            overdriveButton.fillColor = SKColor(red: 0.12, green: 0.16, blue: 0.24, alpha: 1.0)
            overdriveButton.strokeColor = SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 0.7)
            overdriveLabel.text = "OVERDRIVE: OFF (TAP TO TOGGLE)"
            overdriveLabel.fontColor = .white
        }
    }
    
    private func updatePartySelectionVisuals() {
        for (heroClass, card) in heroCards {
            let slotIndex = selectedClasses.firstIndex(of: heroClass)
            let isSelected = slotIndex != nil
            card.removeAction(forKey: "selectedPulse")

            card.strokeColor = isSelected
                ? SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 1.0)
                : SKColor(white: 1.0, alpha: 0.22)
            card.fillColor = isSelected
                ? SKColor(red: 0.12, green: 0.19, blue: 0.30, alpha: 1.0)
                : SKColor(red: 0.08, green: 0.10, blue: 0.16, alpha: 1.0)

            if let badge = heroSlotBadges[heroClass], let idx = slotIndex {
                badge.text = "SLOT \(idx + 1)"
            } else {
                heroSlotBadges[heroClass]?.text = ""
            }

            if isSelected {
                card.setScale(1.02)
                let pulse = SKAction.repeatForever(SKAction.sequence([
                    SKAction.scale(to: 1.035, duration: 0.65),
                    SKAction.scale(to: 1.015, duration: 0.65)
                ]))
                card.run(pulse, withKey: "selectedPulse")
            } else {
                card.setScale(1.0)
            }
        }

        if let box = synergyBoxNode {
            box.run(SKAction.sequence([
                SKAction.scale(to: 1.03, duration: 0.08),
                SKAction.scale(to: 1.0, duration: 0.10)
            ]))
        }

        let names = selectedClasses.map { $0.rawValue.uppercased() }.joined(separator: " + ")
        partySummaryLabel.text = "PARTY: \(names)"
        synergySummaryLabel.text = DuoSynergy.resolve(for: selectedClasses).menuBannerText
    }
    
    private func animateButtonTap(_ node: SKNode) {
        node.run(SKAction.sequence([
            SKAction.scale(to: 0.96, duration: 0.05),
            SKAction.scale(to: 1.0, duration: 0.08)
        ]))
    }

    private func shakeLockedButton(_ node: SKNode) {
        let left = SKAction.moveBy(x: -6, y: 0, duration: 0.04)
        let right = SKAction.moveBy(x: 12, y: 0, duration: 0.04)
        let back = SKAction.moveBy(x: -6, y: 0, duration: 0.04)
        node.run(SKAction.sequence([left, right, back, left, right, back]))
    }
    
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let location = touch.location(in: self)
        let tapped = nodes(at: location)
        
        if let guide = guideOverlay {
            if tapped.contains(where: { $0.name == "closeGuideBtn" }) {
                SoundEngine.shared.play(.tap)
                guide.removeFromParent()
                guideOverlay = nil
            }
            return
        }
        
        if tapped.contains(where: { $0.name == "openGuideBtn" }) {
            SoundEngine.shared.play(.tap)
            let guide = TacticalGuideNode(sceneSize: size)
            addChild(guide)
            guideOverlay = guide
            return
        }
        
        for heroClass in UnitClass.allCases {
            if tapped.contains(where: { $0.name == "heroCard_\(heroClass.rawValue)" }) {
                SoundEngine.shared.play(.tap)
                if let card = heroCards[heroClass] {
                    animateButtonTap(card)
                }
                if !selectedClasses.contains(heroClass) {
                    selectedClasses.removeFirst()
                    selectedClasses.append(heroClass)
                    updatePartySelectionVisuals()
                }
                return
            }
        }
        
        if tapped.contains(where: { $0.name == "overdriveBtn" }) {
            if RunStatsManager.shared.isOverdriveUnlocked {
                SoundEngine.shared.play(.tap)
                animateButtonTap(overdriveButton)
                isOverdriveSelected.toggle()
                refreshOverdriveVisuals()
            } else {
                SoundEngine.shared.triggerHaptic(.error)
                shakeLockedButton(overdriveButton)
            }
            return
        }
        
        if tapped.contains(where: { $0.name == "continueRunBtn" }),
           let saved = RunSaveManager.shared.loadSavedRun() {
            SoundEngine.shared.play(.tap)
            animateButtonTap(continueButton)
            let gameScene = GameScene(size: self.size)
            gameScene.scaleMode = .aspectFill
            gameScene.restoredSaveState = saved
            view?.presentScene(gameScene, transition: SKTransition.fade(withDuration: 0.30))
            return
        }
        
        if tapped.contains(where: { $0.name == "startDungeonBtn" }) {
            SoundEngine.shared.play(.tap)
            animateButtonTap(startButton)
            RunSaveManager.shared.clearSavedRun()
            let gameScene = GameScene(size: self.size)
            gameScene.scaleMode = .aspectFill
            gameScene.selectedPartyClasses = selectedClasses
            gameScene.isOverdriveMode = isOverdriveSelected
            view?.presentScene(gameScene, transition: SKTransition.fade(withDuration: 0.30))
        }
    }
}
