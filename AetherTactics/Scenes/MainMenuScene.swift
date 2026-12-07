import SpriteKit

final class MainMenuScene: SKScene {
    private var selectedClasses: [UnitClass] = [.vanguard, .arcanist]
    private var isOverdriveSelected: Bool = false
    
    private var heroCards: [UnitClass: SKShapeNode] = [:]
    private let partySummaryLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
    private let overdriveButton = SKShapeNode(rectOf: CGSize(width: 240, height: 34), cornerRadius: 9)
    private let overdriveLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
    private let startButton = SKShapeNode(rectOf: CGSize(width: 240, height: 48), cornerRadius: 12)
    private let continueButton = SKShapeNode(rectOf: CGSize(width: 240, height: 42), cornerRadius: 11)
    
    override func didMove(to view: SKView) {
        backgroundColor = SKColor(red: 0.05, green: 0.06, blue: 0.09, alpha: 1.0)
        SoundEngine.shared.stopAmbientMusic()
        setupBackgroundGrid()
        setupHeader()
        setupStatsCard()
        setupPartySelector()
        setupOverdriveAndActionButtons()
        updatePartySelectionVisuals()
    }
    
    private func setupBackgroundGrid() {
        let gridSize: CGFloat = 44
        let cols = Int(size.width / gridSize) + 1
        let rows = Int(size.height / gridSize) + 1
        
        for c in 0..<cols {
            for r in 0..<rows {
                let cell = SKShapeNode(rectOf: CGSize(width: gridSize - 2, height: gridSize - 2), cornerRadius: 4)
                cell.fillColor = SKColor(red: 0.08, green: 0.10, blue: 0.15, alpha: 0.35)
                cell.strokeColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.06)
                cell.position = CGPoint(x: CGFloat(c) * gridSize + gridSize / 2, y: CGFloat(r) * gridSize + gridSize / 2)
                cell.zPosition = 0
                addChild(cell)
            }
        }
    }
    
    private func setupHeader() {
        let badge = SKLabelNode(fontNamed: "AvenirNext-Bold")
        badge.text = "TURN-BASED TACTICAL ROGUELIKE"
        badge.fontSize = 11
        badge.fontColor = SKColor(red: 0.0, green: 0.85, blue: 1.0, alpha: 1.0)
        badge.position = CGPoint(x: size.width / 2, y: size.height - 76)
        badge.zPosition = 10
        addChild(badge)
        
        let title = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        title.text = "AETHER TACTICS"
        title.fontSize = 31
        title.fontColor = .white
        title.position = CGPoint(x: size.width / 2, y: size.height - 110)
        title.zPosition = 10
        addChild(title)
    }
    
    private func setupStatsCard() {
        let stats = RunStatsManager.shared
        let cardW = size.width - 48
        let card = SKShapeNode(rectOf: CGSize(width: cardW, height: 64), cornerRadius: 12)
        card.fillColor = SKColor(red: 0.09, green: 0.11, blue: 0.17, alpha: 0.95)
        card.strokeColor = SKColor(red: 1.0, green: 0.82, blue: 0.25, alpha: 0.45)
        card.lineWidth = 1.5
        card.position = CGPoint(x: size.width / 2, y: size.height - 166)
        card.zPosition = 10
        addChild(card)
        
        let header = SKLabelNode(fontNamed: "AvenirNext-Bold")
        header.text = "LIFETIME RECORDS • BEST RANK: \(stats.bestRank)"
        header.fontSize = 10
        header.fontColor = SKColor(red: 1.0, green: 0.82, blue: 0.25, alpha: 1.0)
        header.position = CGPoint(x: 0, y: 12)
        card.addChild(header)
        
        let recordText = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        recordText.text = "FLOOR \(stats.highestFloor)/5   •   \(stats.totalEnemiesDefeated) SLAIN   •   \(stats.dungeonClears) CLEARS (\(stats.overdriveClears) OD)"
        recordText.fontSize = 11.5
        recordText.fontColor = .white
        recordText.position = CGPoint(x: 0, y: -12)
        card.addChild(recordText)
    }
    
    private func setupPartySelector() {
        let prompt = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        prompt.text = "ASSEMBLE YOUR 2-HERO PARTY"
        prompt.fontSize = 12.5
        prompt.fontColor = .white
        prompt.position = CGPoint(x: size.width / 2, y: size.height - 224)
        prompt.zPosition = 10
        addChild(prompt)
        
        let roster: [(UnitClass, String, String, SKColor)] = [
            (.vanguard, "VANGUARD", "130 HP • Frontline Tank • Bash & Cleave", SKColor(red: 0.0, green: 0.68, blue: 0.95, alpha: 1.0)),
            (.arcanist, "ARCANIST", "85 HP • Range-3 Mage • Shock & Mend", SKColor(red: 0.54, green: 0.30, blue: 0.96, alpha: 1.0)),
            (.shadowblade, "SHADOWBLADE", "95 HP • 4 AP Flanker • Blink & Poison", SKColor(red: 0.08, green: 0.78, blue: 0.54, alpha: 1.0))
        ]
        
        let cardW = size.width - 48
        for (index, item) in roster.enumerated() {
            let yPos = size.height - 276 - CGFloat(index) * 74
            let card = SKShapeNode(rectOf: CGSize(width: cardW, height: 64), cornerRadius: 12)
            card.fillColor = SKColor(red: 0.09, green: 0.11, blue: 0.17, alpha: 0.95)
            card.lineWidth = 2.0
            card.position = CGPoint(x: size.width / 2, y: yPos)
            card.zPosition = 10
            card.name = "heroCard_\(item.0.rawValue)"
            
            let dot = SKShapeNode(circleOfRadius: 14)
            dot.fillColor = item.3
            dot.strokeColor = .white
            dot.lineWidth = 1.5
            dot.position = CGPoint(x: -cardW / 2 + 28, y: 0)
            dot.name = card.name
            card.addChild(dot)
            
            let nameLbl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            nameLbl.text = item.1
            nameLbl.fontSize = 14
            nameLbl.fontColor = .white
            nameLbl.horizontalAlignmentMode = .left
            nameLbl.position = CGPoint(x: -cardW / 2 + 54, y: 6)
            nameLbl.name = card.name
            card.addChild(nameLbl)
            
            let descLbl = SKLabelNode(fontNamed: "AvenirNext-Medium")
            descLbl.text = item.2
            descLbl.fontSize = 10.5
            descLbl.fontColor = SKColor(white: 0.80, alpha: 1.0)
            descLbl.horizontalAlignmentMode = .left
            descLbl.position = CGPoint(x: -cardW / 2 + 54, y: -14)
            descLbl.name = card.name
            card.addChild(descLbl)
            
            addChild(card)
            heroCards[item.0] = card
        }
        
        partySummaryLabel.fontSize = 11.5
        partySummaryLabel.fontColor = SKColor(red: 0.0, green: 0.85, blue: 1.0, alpha: 1.0)
        partySummaryLabel.position = CGPoint(x: size.width / 2, y: size.height - 486)
        partySummaryLabel.zPosition = 10
        addChild(partySummaryLabel)
    }
    
    private func setupOverdriveAndActionButtons() {
        let hasSave = RunSaveManager.shared.loadSavedRun() != nil
        let baseY: CGFloat = hasSave ? 174 : 152
        
        // Overdrive Toggle Button
        overdriveButton.lineWidth = 1.8
        overdriveButton.position = CGPoint(x: size.width / 2, y: baseY)
        overdriveButton.zPosition = 10
        overdriveButton.name = "overdriveBtn"
        
        overdriveLabel.fontSize = 11.5
        overdriveLabel.verticalAlignmentMode = .center
        overdriveLabel.name = "overdriveBtn"
        overdriveButton.addChild(overdriveLabel)
        addChild(overdriveButton)
        refreshOverdriveVisuals()
        
        // Start New Run Button
        startButton.fillColor = SKColor(red: 0.0, green: 0.72, blue: 0.96, alpha: 1.0)
        startButton.strokeColor = .white
        startButton.lineWidth = 2.0
        startButton.position = CGPoint(x: size.width / 2, y: baseY - 52)
        startButton.zPosition = 10
        startButton.name = "startDungeonBtn"
        
        let btnLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        btnLabel.text = "NEW EXPEDITION"
        btnLabel.fontSize = 15
        btnLabel.fontColor = .white
        btnLabel.verticalAlignmentMode = .center
        btnLabel.name = "startDungeonBtn"
        startButton.addChild(btnLabel)
        addChild(startButton)
        
        let pulse = SKAction.sequence([
            SKAction.scale(to: 1.03, duration: 0.75),
            SKAction.scale(to: 0.98, duration: 0.75)
        ])
        startButton.run(SKAction.repeatForever(pulse))
        
        // Continue Saved Run Button (Jika ada save aktif)
        if let saved = RunSaveManager.shared.loadSavedRun() {
            continueButton.fillColor = SKColor(red: 0.16, green: 0.56, blue: 0.34, alpha: 1.0)
            continueButton.strokeColor = SKColor(red: 1.0, green: 0.85, blue: 0.25, alpha: 0.95)
            continueButton.lineWidth = 2.0
            continueButton.position = CGPoint(x: size.width / 2, y: baseY - 106)
            continueButton.zPosition = 10
            continueButton.name = "continueRunBtn"
            
            let odTag = saved.isOverdrive ? " [OD]" : ""
            let contLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            contLabel.text = "CONTINUE (FLOOR \(saved.currentFloor)/5\(odTag))"
            contLabel.fontSize = 13
            contLabel.fontColor = .white
            contLabel.verticalAlignmentMode = .center
            contLabel.name = "continueRunBtn"
            continueButton.addChild(contLabel)
            addChild(continueButton)
        }
    }
    
    private func refreshOverdriveVisuals() {
        let unlocked = RunStatsManager.shared.isOverdriveUnlocked
        if !unlocked {
            overdriveButton.fillColor = SKColor(red: 0.12, green: 0.13, blue: 0.18, alpha: 0.8)
            overdriveButton.strokeColor = SKColor(white: 1.0, alpha: 0.20)
            overdriveLabel.text = "🔒 OVERDRIVE (CLEAR FLOOR 5 TO UNLOCK)"
            overdriveLabel.fontColor = SKColor(white: 0.55, alpha: 1.0)
        } else if isOverdriveSelected {
            overdriveButton.fillColor = SKColor(red: 0.55, green: 0.14, blue: 0.20, alpha: 1.0)
            overdriveButton.strokeColor = SKColor(red: 1.0, green: 0.82, blue: 0.25, alpha: 1.0)
            overdriveLabel.text = "🔥 OVERDRIVE: ON (+25% FOE HP)"
            overdriveLabel.fontColor = SKColor(red: 1.0, green: 0.85, blue: 0.30, alpha: 1.0)
        } else {
            overdriveButton.fillColor = SKColor(red: 0.14, green: 0.18, blue: 0.26, alpha: 1.0)
            overdriveButton.strokeColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.55)
            overdriveLabel.text = "OVERDRIVE MODE: OFF (TAP TO ENABLE)"
            overdriveLabel.fontColor = .white
        }
    }
    
    private func updatePartySelectionVisuals() {
        for (heroClass, card) in heroCards {
            let isSelected = selectedClasses.contains(heroClass)
            card.strokeColor = isSelected
                ? SKColor(red: 0.0, green: 0.90, blue: 1.0, alpha: 1.0)
                : SKColor(white: 1.0, alpha: 0.18)
            card.fillColor = isSelected
                ? SKColor(red: 0.12, green: 0.18, blue: 0.28, alpha: 1.0)
                : SKColor(red: 0.09, green: 0.11, blue: 0.17, alpha: 0.85)
        }
        let names = selectedClasses.map { $0.rawValue.uppercased() }.joined(separator: " + ")
        partySummaryLabel.text = "ACTIVE SQUAD: \(names)"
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
            view?.presentScene(gameScene, transition: SKTransition.fade(withDuration: 0.35))
            return
        }
        
        if tapped.contains(where: { $0.name == "startDungeonBtn" }) {
            SoundEngine.shared.play(.tap)
            RunSaveManager.shared.clearSavedRun()
            let gameScene = GameScene(size: self.size)
            gameScene.scaleMode = .aspectFill
            gameScene.selectedPartyClasses = selectedClasses
            gameScene.isOverdriveMode = isOverdriveSelected
            view?.presentScene(gameScene, transition: SKTransition.fade(withDuration: 0.35))
        }
    }
}
