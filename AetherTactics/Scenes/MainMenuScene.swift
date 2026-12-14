import SpriteKit

extension SKShapeNode {
    /// Membuat kotak dialog RPG 8-bit bertepi ganda tanpa sudut melengkung
    static func retroPanel(size: CGSize, fillColor: SKColor, borderColor: SKColor, innerBorder: Bool = true) -> SKShapeNode {
        let box = SKShapeNode(rectOf: size)
        box.fillColor = fillColor
        box.strokeColor = borderColor
        box.lineWidth = 2.5
        
        if innerBorder {
            let inset = SKShapeNode(rectOf: CGSize(width: max(4, size.width - 7), height: max(4, size.height - 7)))
            inset.fillColor = .clear
            inset.strokeColor = SKColor(white: 1.0, alpha: 0.35)
            inset.lineWidth = 1.0
            inset.zPosition = 1
            box.addChild(inset)
        }
        return box
    }
}

final class MainMenuScene: SKScene {
    private var selectedClasses: [UnitClass] = [.vanguard, .arcanist]
    private var isOverdriveSelected: Bool = false
    
    private var heroCards: [UnitClass: SKShapeNode] = [:]
    private let partySummaryLabel = SKLabelNode(fontNamed: "Menlo-Bold")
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
    
    override func didMove(to view: SKView) {
        backgroundColor = SKColor(red: 0.05, green: 0.06, blue: 0.10, alpha: 1.0)
        SoundEngine.shared.stopAmbientMusic()
        setupBackgroundGrid()
        setupHeader()
        setupStatsCard()
        setupPartySelector()
        setupOverdriveAndActionButtons()
        updatePartySelectionVisuals()
    }
    
    private func setupBackgroundGrid() {
        let gridSize: CGFloat = 40
        let cols = Int(size.width / gridSize) + 1
        let rows = Int(size.height / gridSize) + 1
        
        for c in 0..<cols {
            for r in 0..<rows {
                let cell = SKShapeNode(rectOf: CGSize(width: gridSize, height: gridSize))
                cell.fillColor = (c + r) % 2 == 0
                    ? SKColor(red: 0.07, green: 0.09, blue: 0.14, alpha: 0.5)
                    : SKColor(red: 0.09, green: 0.11, blue: 0.17, alpha: 0.5)
                cell.strokeColor = SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 0.06)
                cell.position = CGPoint(x: CGFloat(c) * gridSize + gridSize / 2, y: CGFloat(r) * gridSize + gridSize / 2)
                cell.zPosition = 0
                addChild(cell)
            }
        }
    }
    
    private func setupHeader() {
        let badge = SKLabelNode(fontNamed: "Menlo-Bold")
        badge.text = "[ 8-BIT TACTICAL RPG ]"
        badge.fontSize = 10.5
        badge.fontColor = SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 1.0)
        badge.position = CGPoint(x: size.width / 2, y: size.height - 68)
        badge.zPosition = 10
        addChild(badge)
        
        let title = SKLabelNode(fontNamed: "Menlo-Bold")
        title.text = "AETHER TACTICS"
        title.fontSize = 27
        title.fontColor = .white
        title.position = CGPoint(x: size.width / 2, y: size.height - 98)
        title.zPosition = 10
        addChild(title)
    }
    
    private func setupStatsCard() {
        let stats = RunStatsManager.shared
        let cardW = size.width - 42
        let card = SKShapeNode.retroPanel(
            size: CGSize(width: cardW, height: 60),
            fillColor: SKColor(red: 0.08, green: 0.10, blue: 0.16, alpha: 1.0),
            borderColor: SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 0.85)
        )
        card.position = CGPoint(x: size.width / 2, y: size.height - 148)
        card.zPosition = 10
        addChild(card)
        
        let header = SKLabelNode(fontNamed: "Menlo-Bold")
        header.text = "QUEST LOG • BEST RANK: \(stats.bestRank)"
        header.fontSize = 9.5
        header.fontColor = SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
        header.position = CGPoint(x: 0, y: 11)
        header.zPosition = 2
        card.addChild(header)
        
        let recordText = SKLabelNode(fontNamed: "Menlo-Bold")
        recordText.text = "FLR \(stats.highestFloor)/5 | \(stats.totalEnemiesDefeated) SLAIN | \(stats.dungeonClears) CLEARS"
        recordText.fontSize = 10.5
        recordText.fontColor = .white
        recordText.position = CGPoint(x: 0, y: -11)
        recordText.zPosition = 2
        card.addChild(recordText)
    }
    
    private func setupPartySelector() {
        let prompt = SKLabelNode(fontNamed: "Menlo-Bold")
        prompt.text = "SELECT 2-HERO SQUAD:"
        prompt.fontSize = 11.5
        prompt.fontColor = .white
        prompt.position = CGPoint(x: size.width / 2, y: size.height - 198)
        prompt.zPosition = 10
        addChild(prompt)
        
        let roster: [(UnitClass, String, String)] = [
            (.vanguard, "VANGUARD [TANK]", "130 HP • Push foes into walls/allies!"),
            (.arcanist, "ARCANIST [MAGE]", "85 HP  • Rng-3 Shock, Pull & Heal!"),
            (.shadowblade, "SHADOWBLADE", "95 HP  • 4 AP, Swap & Poison AoE!")
        ]
        
        let cardW = size.width - 42
        for (index, item) in roster.enumerated() {
            let yPos = size.height - 246 - CGFloat(index) * 68
            let card = SKShapeNode.retroPanel(
                size: CGSize(width: cardW, height: 58),
                fillColor: SKColor(red: 0.08, green: 0.10, blue: 0.16, alpha: 1.0),
                borderColor: SKColor(white: 1.0, alpha: 0.25)
            )
            card.position = CGPoint(x: size.width / 2, y: yPos)
            card.zPosition = 10
            card.name = "heroCard_\(item.0.rawValue)"
            
            let frames = PixelSpriteRenderer.shared.idleFrames(for: item.0)
            let sprite = SKSpriteNode(texture: frames.first, size: CGSize(width: 36, height: 36))
            sprite.position = CGPoint(x: -cardW / 2 + 28, y: 0)
            sprite.zPosition = 2
            sprite.name = card.name
            if frames.count >= 2 {
                sprite.run(SKAction.repeatForever(SKAction.animate(with: frames, timePerFrame: 0.42)))
            }
            card.addChild(sprite)
            
            let nameLbl = SKLabelNode(fontNamed: "Menlo-Bold")
            nameLbl.text = item.1
            nameLbl.fontSize = 12
            nameLbl.fontColor = .white
            nameLbl.horizontalAlignmentMode = .left
            nameLbl.position = CGPoint(x: -cardW / 2 + 54, y: 6)
            nameLbl.zPosition = 2
            nameLbl.name = card.name
            card.addChild(nameLbl)
            
            let descLbl = SKLabelNode(fontNamed: "Menlo-Bold")
            descLbl.text = item.2
            descLbl.fontSize = 9.5
            descLbl.fontColor = SKColor(white: 0.80, alpha: 1.0)
            descLbl.horizontalAlignmentMode = .left
            descLbl.position = CGPoint(x: -cardW / 2 + 54, y: -12)
            descLbl.zPosition = 2
            descLbl.name = card.name
            card.addChild(descLbl)
            
            addChild(card)
            heroCards[item.0] = card
        }
        
        partySummaryLabel.fontSize = 10.5
        partySummaryLabel.fontColor = SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 1.0)
        partySummaryLabel.position = CGPoint(x: size.width / 2, y: size.height - 442)
        partySummaryLabel.zPosition = 10
        addChild(partySummaryLabel)
        
        let tipLabel = SKLabelNode(fontNamed: "Menlo-Bold")
        tipLabel.text = "TIP: PUSH FOES INTO RED ZONES OR COMBO SHOCK+POISON!"
        tipLabel.fontSize = 8.8
        tipLabel.fontColor = SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 0.95)
        tipLabel.position = CGPoint(x: size.width / 2, y: size.height - 462)
        tipLabel.zPosition = 10
        addChild(tipLabel)
    }
    
    private func setupOverdriveAndActionButtons() {
        let hasSave = RunSaveManager.shared.loadSavedRun() != nil
        let baseY: CGFloat = hasSave ? 168 : 146
        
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
            let isSelected = selectedClasses.contains(heroClass)
            card.strokeColor = isSelected
                ? SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 1.0)
                : SKColor(white: 1.0, alpha: 0.22)
            card.fillColor = isSelected
                ? SKColor(red: 0.12, green: 0.18, blue: 0.28, alpha: 1.0)
                : SKColor(red: 0.08, green: 0.10, blue: 0.16, alpha: 1.0)
        }
        let names = selectedClasses.map { $0.rawValue.uppercased() }.joined(separator: " + ")
        partySummaryLabel.text = "PARTY: \(names)"
    }
    
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let location = touch.location(in: self)
        let tapped = nodes(at: location)
        
        for heroClass in UnitClass.allCases {
            if tapped.contains(where: { $0.name == "heroCard_\(heroClass.rawValue)" }) {
                SoundEngine.shared.play(.tap)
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
                isOverdriveSelected.toggle()
                refreshOverdriveVisuals()
            } else {
                SoundEngine.shared.triggerHaptic(.error)
            }
            return
        }
        
        if tapped.contains(where: { $0.name == "continueRunBtn" }),
           let saved = RunSaveManager.shared.loadSavedRun() {
            SoundEngine.shared.play(.tap)
            let gameScene = GameScene(size: self.size)
            gameScene.scaleMode = .aspectFill
            gameScene.restoredSaveState = saved
            view?.presentScene(gameScene, transition: SKTransition.fade(withDuration: 0.30))
            return
        }
        
        if tapped.contains(where: { $0.name == "startDungeonBtn" }) {
            SoundEngine.shared.play(.tap)
            RunSaveManager.shared.clearSavedRun()
            let gameScene = GameScene(size: self.size)
            gameScene.scaleMode = .aspectFill
            gameScene.selectedPartyClasses = selectedClasses
            gameScene.isOverdriveMode = isOverdriveSelected
            view?.presentScene(gameScene, transition: SKTransition.fade(withDuration: 0.30))
        }
    }
}
