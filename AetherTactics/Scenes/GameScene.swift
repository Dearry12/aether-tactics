import SpriteKit

final class GameScene: SKScene {
    private struct MoveSnapshot {
        let unitID: UUID
        let fromCoord: GridCoord
        let restoredAP: Int
    }
    
    private enum ElementalTag {
        case shock
        case poison
    }
    
    var selectedPartyClasses: [UnitClass] = [.vanguard, .arcanist]
    var isOverdriveMode: Bool = false
    var restoredSaveState: SavedRunState?
    
    private var activeRelics: [RunRelic] = []
    private var shadowBlinkEmpowerIDs: Set<UUID> = []
    private var bossTelegraphCoords: Set<GridCoord> = []
    private var totalTurns: Int = 1
    private var finalRunRank: String = "A"
    
    private var gridMap = GridMap(columns: 6, rows: 6)
    private var tileNodes: [GridCoord: TileNode] = [:]
    
    private var units: [UnitModel] = []
    private var unitNodes: [UUID: UnitNode] = [:]
    
    private var tileSize: CGFloat = 50.0
    private var gridOrigin: CGPoint = .zero
    
    // Dungeon State (5 Floors)
    private var currentFloor: Int = 1
    private let maxFloors: Int = 5
    
    // Turn & FSM State
    private var currentPhase: TurnPhase = .playerTurn {
        didSet { updateHUD() }
    }
    private var selectedUnit: UnitModel? {
        didSet {
            selectedSkillSlot = .skill1
            isSkillMode = false
            previewMoveCoord = nil
            updateSelectionRings()
            updateHUD()
        }
    }
    private var inspectedEnemy: UnitModel? {
        didSet {
            updateSelectionRings()
            updateHUD()
        }
    }
    private var lastMoveSnapshot: MoveSnapshot? {
        didSet { updateHUD() }
    }
    
    private var selectedSkillSlot: ActiveSkillSlot = .skill1 {
        didSet { updateHUD() }
    }
    private var isSkillMode: Bool = false {
        didSet {
            previewMoveCoord = nil
            updateHUD()
        }
    }
    private var previewMoveCoord: GridCoord? {
        didSet { updateHUD() }
    }
    
    private var reachableTiles: [GridCoord: Int] = [:]
    private var actionTargetCoords: Set<GridCoord> = []
    private var isAnimating: Bool = false
    
    private let pathPreviewLine = SKShapeNode()
    
    // Top Header UI
    private let floorLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
    private let phaseLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
    private let menuButton = SKShapeNode(rectOf: CGSize(width: 72, height: 32), cornerRadius: 8)
    
    // Bottom Tactical Inspector Card UI
    private let inspectorCard = SKShapeNode()
    private let unitTitleLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
    private let unitStatsLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
    private let skillDescLabel = SKLabelNode(fontNamed: "AvenirNext-Medium")
    private var hudApPips: [SKShapeNode] = []
    
    private let skill1Tab = SKShapeNode(rectOf: CGSize(width: 72, height: 22), cornerRadius: 6)
    private let skill2Tab = SKShapeNode(rectOf: CGSize(width: 72, height: 22), cornerRadius: 6)
    
    private let skillButton = SKShapeNode(rectOf: CGSize(width: 156, height: 42), cornerRadius: 10)
    private let skillButtonLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
    
    private let actionButton = SKShapeNode(rectOf: CGSize(width: 156, height: 42), cornerRadius: 10)
    private let actionButtonLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
    
    // Overlays
    private let pauseOverlay = SKNode()
    private let soundToggleLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
    private let levelUpOverlay = SKNode()
    private var unitPendingUpgrade: UnitModel?
    private let relicOverlay = SKNode()
    private var offeredRelics: [RunRelic] = []
    
    override func didMove(to view: SKView) {
        backgroundColor = SKColor(red: 0.05, green: 0.06, blue: 0.09, alpha: 1.0)
        calculateGridMetrics()
        setupPathPreviewNode()
        setupHUD()
        setupPauseOverlay()
        
        if let saved = restoredSaveState {
            resumeFromSavedRun(saved)
        } else {
            startNewRun()
        }
    }
    
    private func calculateGridMetrics() {
        let padding: CGFloat = 34.0
        let availableWidth = size.width - (padding * 2)
        tileSize = floor(availableWidth / CGFloat(gridMap.columns))
        
        let totalGridWidth = tileSize * CGFloat(gridMap.columns)
        let totalGridHeight = tileSize * CGFloat(gridMap.rows)
        
        gridOrigin = CGPoint(
            x: (size.width - totalGridWidth) / 2.0,
            y: (size.height - totalGridHeight) / 2.0 + 42
        )
    }
    
    private func setupPathPreviewNode() {
        pathPreviewLine.strokeColor = SKColor(red: 1.0, green: 0.85, blue: 0.2, alpha: 0.9)
        pathPreviewLine.lineWidth = 4.0
        pathPreviewLine.lineCap = .round
        pathPreviewLine.lineJoin = .round
        pathPreviewLine.zPosition = 5
        addChild(pathPreviewLine)
    }
    
    private func setupHUD() {
        let gridTopY = gridOrigin.y + (tileSize * CGFloat(gridMap.rows))
        let headerY = gridTopY + 34
        
        let headerWidth = tileSize * CGFloat(gridMap.columns)
        let headerCard = SKShapeNode(rectOf: CGSize(width: headerWidth, height: 52), cornerRadius: 12)
        headerCard.fillColor = SKColor(red: 0.09, green: 0.11, blue: 0.17, alpha: 1.0)
        headerCard.strokeColor = SKColor(white: 1.0, alpha: 0.15)
        headerCard.lineWidth = 1.5
        headerCard.position = CGPoint(x: size.width / 2, y: headerY)
        headerCard.zPosition = 20
        addChild(headerCard)
        
        floorLabel.fontSize = 10.5
        floorLabel.fontColor = SKColor(red: 1.0, green: 0.80, blue: 0.25, alpha: 1.0)
        floorLabel.horizontalAlignmentMode = .left
        floorLabel.position = CGPoint(x: -headerWidth / 2 + 14, y: 6)
        headerCard.addChild(floorLabel)
        
        phaseLabel.fontSize = 17
        phaseLabel.horizontalAlignmentMode = .left
        phaseLabel.position = CGPoint(x: -headerWidth / 2 + 14, y: -15)
        headerCard.addChild(phaseLabel)
        
        menuButton.fillColor = SKColor(red: 0.16, green: 0.20, blue: 0.29, alpha: 1.0)
        menuButton.strokeColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.6)
        menuButton.lineWidth = 1.5
        menuButton.position = CGPoint(x: headerWidth / 2 - 48, y: 0)
        menuButton.name = "menuButton"
        headerCard.addChild(menuButton)
        
        let menuLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
        menuLabel.text = "MENU"
        menuLabel.fontSize = 12
        menuLabel.fontColor = .white
        menuLabel.verticalAlignmentMode = .center
        menuLabel.name = "menuButton"
        menuButton.addChild(menuLabel)
        
        let cardWidth = headerWidth
        let cardHeight: CGFloat = 116
        let cardY = gridOrigin.y - 68
        
        let cardPath = CGPath(roundedRect: CGRect(x: -cardWidth / 2, y: -cardHeight / 2, width: cardWidth, height: cardHeight), cornerWidth: 12, cornerHeight: 12, transform: nil)
        inspectorCard.path = cardPath
        inspectorCard.fillColor = SKColor(red: 0.09, green: 0.11, blue: 0.17, alpha: 1.0)
        inspectorCard.strokeColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.35)
        inspectorCard.lineWidth = 1.5
        inspectorCard.position = CGPoint(x: size.width / 2, y: cardY)
        inspectorCard.zPosition = 20
        addChild(inspectorCard)
        
        unitTitleLabel.fontSize = 13.5
        unitTitleLabel.fontColor = .white
        unitTitleLabel.horizontalAlignmentMode = .left
        unitTitleLabel.position = CGPoint(x: -cardWidth / 2 + 14, y: cardHeight / 2 - 21)
        inspectorCard.addChild(unitTitleLabel)
        
        unitStatsLabel.fontSize = 11.5
        unitStatsLabel.fontColor = SKColor(red: 0.0, green: 0.85, blue: 1.0, alpha: 1.0)
        unitStatsLabel.horizontalAlignmentMode = .left
        unitStatsLabel.position = CGPoint(x: -cardWidth / 2 + 14, y: cardHeight / 2 - 38)
        inspectorCard.addChild(unitStatsLabel)
        
        for i in 0..<5 {
            let pip = SKShapeNode(rectOf: CGSize(width: 13, height: 9), cornerRadius: 2.5)
            pip.position = CGPoint(x: cardWidth / 2 - 86 + CGFloat(i) * 17, y: cardHeight / 2 - 18)
            pip.lineWidth = 1.2
            pip.strokeColor = SKColor(white: 1.0, alpha: 0.4)
            inspectorCard.addChild(pip)
            hudApPips.append(pip)
        }
        
        setupSkillTab(skill1Tab, text: "SKILL 1", name: "skill1Tab", xPos: -cardWidth / 2 + 50, yPos: cardHeight / 2 - 58)
        setupSkillTab(skill2Tab, text: "SKILL 2", name: "skill2Tab", xPos: -cardWidth / 2 + 130, yPos: cardHeight / 2 - 58)
        
        skillDescLabel.fontSize = 11
        skillDescLabel.fontColor = SKColor(white: 0.86, alpha: 1.0)
        skillDescLabel.numberOfLines = 2
        skillDescLabel.preferredMaxLayoutWidth = cardWidth - 28
        skillDescLabel.horizontalAlignmentMode = .left
        skillDescLabel.verticalAlignmentMode = .top
        skillDescLabel.position = CGPoint(x: -cardWidth / 2 + 14, y: cardHeight / 2 - 74)
        inspectorCard.addChild(skillDescLabel)
        
        let buttonsY = cardY - cardHeight / 2 - 30
        
        skillButton.lineWidth = 2.0
        skillButton.position = CGPoint(x: size.width / 2 - 84, y: buttonsY)
        skillButton.zPosition = 20
        skillButton.name = "skillButton"
        
        skillButtonLabel.fontSize = 12
        skillButtonLabel.fontColor = .white
        skillButtonLabel.verticalAlignmentMode = .center
        skillButtonLabel.name = "skillButton"
        skillButton.addChild(skillButtonLabel)
        addChild(skillButton)
        
        actionButton.fillColor = SKColor(red: 0.14, green: 0.22, blue: 0.34, alpha: 1.0)
        actionButton.strokeColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.9)
        actionButton.lineWidth = 2.0
        actionButton.position = CGPoint(x: size.width / 2 + 84, y: buttonsY)
        actionButton.zPosition = 20
        actionButton.name = "actionButton"
        
        actionButtonLabel.fontSize = 12.5
        actionButtonLabel.fontColor = .white
        actionButtonLabel.verticalAlignmentMode = .center
        actionButtonLabel.name = "actionButton"
        actionButton.addChild(actionButtonLabel)
        addChild(actionButton)
    }
    
    private func setupSkillTab(_ tab: SKShapeNode, text: String, name: String, xPos: CGFloat, yPos: CGFloat) {
        tab.lineWidth = 1.2
        tab.position = CGPoint(x: xPos, y: yPos)
        tab.name = name
        tab.isHidden = true
        
        let lbl = SKLabelNode(fontNamed: "AvenirNext-Bold")
        lbl.text = text
        lbl.fontSize = 10
        lbl.fontColor = .white
        lbl.verticalAlignmentMode = .center
        lbl.name = name
        tab.addChild(lbl)
        inspectorCard.addChild(tab)
    }
    
    private func setupPauseOverlay() {
        pauseOverlay.zPosition = 60
        pauseOverlay.isHidden = true
        
        let dim = SKShapeNode(rectOf: size)
        dim.fillColor = SKColor(white: 0.0, alpha: 0.82)
        dim.strokeColor = .clear
        dim.position = CGPoint(x: size.width / 2, y: size.height / 2)
        pauseOverlay.addChild(dim)
        
        let modal = SKShapeNode(rectOf: CGSize(width: 260, height: 320), cornerRadius: 16)
        modal.fillColor = SKColor(red: 0.10, green: 0.12, blue: 0.18, alpha: 1.0)
        modal.strokeColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.85)
        modal.lineWidth = 2.0
        modal.position = CGPoint(x: size.width / 2, y: size.height / 2)
        pauseOverlay.addChild(modal)
        
        let title = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        title.text = "GAME MENU"
        title.fontSize = 20
        title.fontColor = .white
        title.position = CGPoint(x: 0, y: 118)
        modal.addChild(title)
        
        let items: [(String, String, CGFloat, SKColor)] = [
            ("RESUME BATTLE", "resumeBtn", 62, SKColor(red: 0.0, green: 0.72, blue: 0.96, alpha: 1.0)),
            ("AUDIO & MUSIC: ON", "soundBtn", 6, SKColor(red: 0.16, green: 0.25, blue: 0.34, alpha: 1.0)),
            ("RESTART DUNGEON", "restartRunBtn", -50, SKColor(red: 0.18, green: 0.22, blue: 0.30, alpha: 1.0)),
            ("SAVE & EXIT TO HOME", "homeBtn", -106, SKColor(red: 0.35, green: 0.16, blue: 0.20, alpha: 1.0))
        ]
        
        for (label, name, yPos, color) in items {
            let btn = SKShapeNode(rectOf: CGSize(width: 205, height: 42), cornerRadius: 10)
            btn.fillColor = color
            btn.strokeColor = SKColor(white: 1.0, alpha: 0.4)
            btn.lineWidth = 1.5
            btn.position = CGPoint(x: 0, y: yPos)
            btn.name = name
            
            let txt = name == "soundBtn" ? soundToggleLabel : SKLabelNode(fontNamed: "AvenirNext-Bold")
            txt.text = label
            txt.fontSize = 12.5
            txt.fontColor = .white
            txt.verticalAlignmentMode = .center
            txt.name = name
            btn.addChild(txt)
            modal.addChild(btn)
        }
        
        addChild(pauseOverlay)
        levelUpOverlay.zPosition = 70
        levelUpOverlay.isHidden = true
        addChild(levelUpOverlay)
        
        relicOverlay.zPosition = 75
        relicOverlay.isHidden = true
        addChild(relicOverlay)
    }
    
    // MARK: - Persistence (Auto-Save & Resume)
    private func persistCurrentFloorProgress() {
        let aliveHeroes = units.filter { $0.team == .player && $0.isAlive }
        guard !aliveHeroes.isEmpty else { return }
        
        let heroSnapshots = aliveHeroes.map {
            SavedHeroData(
                unitClassRaw: $0.unitClass.rawValue,
                maxHP: $0.maxHP,
                currentHP: $0.currentHP,
                attackDamage: $0.attackDamage,
                level: $0.level,
                currentXP: $0.currentXP,
                pendingLevelUps: $0.pendingLevelUps,
                hasUnlockedSkill2: $0.hasUnlockedSkill2,
                hasUnlockedPassive: $0.hasUnlockedPassive
            )
        }
        
        let state = SavedRunState(
            currentFloor: currentFloor,
            totalTurns: totalTurns,
            isOverdrive: isOverdriveMode,
            activeRelicRaws: activeRelics.map { $0.rawValue },
            heroes: heroSnapshots
        )
        RunSaveManager.shared.saveRun(state)
    }
    
    private func resumeFromSavedRun(_ saved: SavedRunState) {
        currentFloor = saved.currentFloor
        totalTurns = saved.totalTurns
        isOverdriveMode = saved.isOverdrive
        activeRelics = saved.activeRelicRaws.compactMap { RunRelic(rawValue: $0) }
        shadowBlinkEmpowerIDs.removeAll()
        bossTelegraphCoords.removeAll()
        units.removeAll()
        
        for (idx, hData) in saved.heroes.enumerated() {
            let uClass = UnitClass(rawValue: hData.unitClassRaw) ?? .vanguard
            let startCoord = idx == 0 ? GridCoord(x: 1, y: 0) : GridCoord(x: 4, y: 0)
            let hero = UnitModel.createHero(uClass, at: startCoord)
            hero.maxHP = hData.maxHP
            hero.currentHP = hData.currentHP
            hero.attackDamage = hData.attackDamage
            hero.level = hData.level
            hero.currentXP = hData.currentXP
            hero.pendingLevelUps = hData.pendingLevelUps
            hero.hasUnlockedSkill2 = hData.hasUnlockedSkill2
            hero.hasUnlockedPassive = hData.hasUnlockedPassive
            units.append(hero)
        }
        
        setupFloor(currentFloor)
    }
    
    // MARK: - Micro-Hitstop Juice
    private func triggerMicroHitstop(duration: TimeInterval = 0.045) {
        self.speed = 0.05
        DispatchQueue.main.asyncAfter(deadline: .now() + duration) { [weak self] in
            self?.speed = 1.0
        }
    }
    
    // MARK: - Level Up & Relic Drafting Modals
    private func checkAndShowPendingLevelUp() -> Bool {
        guard let unit = units.first(where: { $0.team == .player && $0.isAlive && $0.pendingLevelUps > 0 }) else {
            levelUpOverlay.isHidden = true
            unitPendingUpgrade = nil
            return false
        }
        
        SoundEngine.shared.play(.levelUp)
        unitPendingUpgrade = unit
        levelUpOverlay.removeAllChildren()
        levelUpOverlay.isHidden = false
        
        let dim = SKShapeNode(rectOf: size)
        dim.fillColor = SKColor(white: 0.0, alpha: 0.85)
        dim.strokeColor = .clear
        dim.position = CGPoint(x: size.width / 2, y: size.height / 2)
        levelUpOverlay.addChild(dim)
        
        let cardW = size.width - 48
        let cardH: CGFloat = 310
        let modal = SKShapeNode(rectOf: CGSize(width: cardW, height: cardH), cornerRadius: 16)
        modal.fillColor = SKColor(red: 0.10, green: 0.12, blue: 0.18, alpha: 1.0)
        modal.strokeColor = SKColor(red: 1.0, green: 0.82, blue: 0.20, alpha: 0.95)
        modal.lineWidth = 2.5
        modal.position = CGPoint(x: size.width / 2, y: size.height / 2)
        levelUpOverlay.addChild(modal)
        
        let badge = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        badge.text = "LEVEL UP! • \(unit.name.uppercased()) REACHED LV.\(unit.level)"
        badge.fontSize = 14
        badge.fontColor = SKColor(red: 1.0, green: 0.85, blue: 0.25, alpha: 1.0)
        badge.position = CGPoint(x: 0, y: cardH / 2 - 36)
        modal.addChild(badge)
        
        let prompt = SKLabelNode(fontNamed: "AvenirNext-Medium")
        prompt.text = "Choose 1 permanent enhancement:"
        prompt.fontSize = 12
        prompt.fontColor = SKColor(white: 0.80, alpha: 1.0)
        prompt.position = CGPoint(x: 0, y: cardH / 2 - 58)
        modal.addChild(prompt)
        
        let statCard = createUpgradeOptionCard(
            title: "OPTION 1: ATTRIBUTE BOOST",
            subtitle: unit.statUpgradePreview,
            name: "upgradeStatBtn",
            width: cardW - 36,
            fillColor: SKColor(red: 0.12, green: 0.24, blue: 0.36, alpha: 1.0),
            strokeColor: SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.9)
        )
        statCard.position = CGPoint(x: 0, y: 22)
        modal.addChild(statCard)
        
        let opt2Title: String
        let opt2Sub: String
        if !unit.hasUnlockedSkill2 {
            opt2Title = "OPTION 2: NEW TACTICAL SKILL"
            opt2Sub = unit.skill2UnlockPreview
        } else if !unit.hasUnlockedPassive {
            opt2Title = "OPTION 2: PASSIVE MASTERY"
            opt2Sub = unit.passiveUnlockPreview
        } else {
            opt2Title = "OPTION 2: APEX COMBAT (+18 ATK)"
            opt2Sub = "Massive attack boost & +20 Max HP"
        }
        
        let skillCard = createUpgradeOptionCard(
            title: opt2Title,
            subtitle: opt2Sub,
            name: "upgradeSkillBtn",
            width: cardW - 36,
            fillColor: SKColor(red: 0.24, green: 0.14, blue: 0.38, alpha: 1.0),
            strokeColor: SKColor(red: 0.78, green: 0.45, blue: 1.0, alpha: 0.95)
        )
        skillCard.position = CGPoint(x: 0, y: -68)
        modal.addChild(skillCard)
        
        return true
    }
    
    private func showRelicDraftOrProceed() {
        let available = RunRelic.allCases.filter { !activeRelics.contains($0) }.shuffled()
        guard available.count >= 2 else {
            proceedToNextFloorAfterVictory()
            return
        }
        
        SoundEngine.shared.play(.buffOrChest)
        offeredRelics = Array(available.prefix(2))
        relicOverlay.removeAllChildren()
        relicOverlay.isHidden = false
        
        let dim = SKShapeNode(rectOf: size)
        dim.fillColor = SKColor(white: 0.0, alpha: 0.85)
        dim.strokeColor = .clear
        dim.position = CGPoint(x: size.width / 2, y: size.height / 2)
        relicOverlay.addChild(dim)
        
        let cardW = size.width - 48
        let cardH: CGFloat = 310
        let modal = SKShapeNode(rectOf: CGSize(width: cardW, height: cardH), cornerRadius: 16)
        modal.fillColor = SKColor(red: 0.10, green: 0.12, blue: 0.18, alpha: 1.0)
        modal.strokeColor = SKColor(red: 0.0, green: 0.85, blue: 1.0, alpha: 0.95)
        modal.lineWidth = 2.5
        modal.position = CGPoint(x: size.width / 2, y: size.height / 2)
        relicOverlay.addChild(modal)
        
        let badge = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        badge.text = "AETHER VAULT • CHOOSE 1 RUN RELIC"
        badge.fontSize = 14
        badge.fontColor = SKColor(red: 0.0, green: 0.88, blue: 1.0, alpha: 1.0)
        badge.position = CGPoint(x: 0, y: cardH / 2 - 36)
        modal.addChild(badge)
        
        let prompt = SKLabelNode(fontNamed: "AvenirNext-Medium")
        prompt.text = "Blesses your entire party for the rest of this run:"
        prompt.fontSize = 11.5
        prompt.fontColor = SKColor(white: 0.82, alpha: 1.0)
        prompt.position = CGPoint(x: 0, y: cardH / 2 - 58)
        modal.addChild(prompt)
        
        for (idx, relic) in offeredRelics.enumerated() {
            let optCard = createUpgradeOptionCard(
                title: "RELIC: \(relic.rawValue.uppercased())",
                subtitle: relic.description,
                name: "pickRelic_\(idx)",
                width: cardW - 36,
                fillColor: SKColor(red: 0.14, green: 0.20, blue: 0.28, alpha: 1.0),
                strokeColor: SKColor(red: 1.0, green: 0.82, blue: 0.25, alpha: 0.95)
            )
            optCard.position = CGPoint(x: 0, y: idx == 0 ? 22 : -68)
            modal.addChild(optCard)
        }
    }
    
    private func applySelectedRelic(_ relic: RunRelic) {
        activeRelics.append(relic)
        if relic == .ironHeart {
            for hero in units where hero.team == .player && hero.isAlive {
                hero.maxHP += 25
                hero.currentHP = min(hero.maxHP, hero.currentHP + 25)
            }
        }
        relicOverlay.isHidden = true
        proceedToNextFloorAfterVictory()
    }
    
    private func createUpgradeOptionCard(title: String, subtitle: String, name: String, width: CGFloat, fillColor: SKColor, strokeColor: SKColor) -> SKShapeNode {
        let card = SKShapeNode(rectOf: CGSize(width: width, height: 72), cornerRadius: 12)
        card.fillColor = fillColor
        card.strokeColor = strokeColor
        card.lineWidth = 2.0
        card.name = name
        
        let tLbl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        tLbl.text = title
        tLbl.fontSize = 13
        tLbl.fontColor = .white
        tLbl.position = CGPoint(x: 0, y: 10)
        tLbl.name = name
        card.addChild(tLbl)
        
        let sLbl = SKLabelNode(fontNamed: "AvenirNext-Medium")
        sLbl.text = subtitle
        sLbl.fontSize = 10.5
        sLbl.fontColor = SKColor(white: 0.90, alpha: 1.0)
        sLbl.position = CGPoint(x: 0, y: -14)
        sLbl.name = name
        card.addChild(sLbl)
        
        return card
    }
    
    private func startNewRun() {
        currentFloor = 1
        totalTurns = 1
        activeRelics.removeAll()
        shadowBlinkEmpowerIDs.removeAll()
        bossTelegraphCoords.removeAll()
        units.removeAll()
        
        let hero1Class = selectedPartyClasses.first ?? .vanguard
        let hero2Class = selectedPartyClasses.count > 1 ? selectedPartyClasses[1] : .arcanist
        
        let hero1 = UnitModel.createHero(hero1Class, at: GridCoord(x: 1, y: 0))
        let hero2 = UnitModel.createHero(hero2Class, at: GridCoord(x: 4, y: 0))
        units = [hero1, hero2]
        
        setupFloor(currentFloor)
    }
    
    private func setupFloor(_ floorNum: Int) {
        RunStatsManager.shared.recordFloorReached(floorNum)
        SoundEngine.shared.startAmbientMusic(isBossFloor: floorNum == maxFloors)
        
        tileNodes.values.forEach { $0.removeFromParent() }
        unitNodes.values.forEach { $0.removeFromParent() }
        tileNodes.removeAll()
        unitNodes.removeAll()
        pathPreviewLine.path = nil
        lastMoveSnapshot = nil
        bossTelegraphCoords.removeAll()
        
        units.removeAll { $0.team == .enemy }
        let startCoords = [GridCoord(x: 1, y: 0), GridCoord(x: 4, y: 0)]
        let bonusAP = activeRelics.contains(.chronoBoots) ? 1 : 0
        for (idx, player) in units.enumerated() where player.isAlive {
            player.coord = startCoords[idx % startCoords.count]
            player.resetFloorAP(bonusAP: bonusAP)
        }
        
        switch floorNum {
        case 1:
            units.append(UnitModel(name: "Skel-A", team: .enemy, unitClass: .skeletonMinion, coord: GridCoord(x: 1, y: 4), maxHP: 75, initialAP: 3, attackRange: 1, attackDamage: 20))
            units.append(UnitModel(name: "Skel-B", team: .enemy, unitClass: .skeletonMinion, coord: GridCoord(x: 4, y: 4), maxHP: 75, initialAP: 3, attackRange: 1, attackDamage: 20))
        case 2:
            units.append(UnitModel(name: "Skel", team: .enemy, unitClass: .skeletonMinion, coord: GridCoord(x: 1, y: 4), maxHP: 85, initialAP: 3, attackRange: 1, attackDamage: 24))
            units.append(UnitModel(name: "Assassin", team: .enemy, unitClass: .shadowAssassin, coord: GridCoord(x: 4, y: 5), maxHP: 65, initialAP: 4, attackRange: 1, attackDamage: 34))
            units.append(UnitModel(name: "Skel-2", team: .enemy, unitClass: .skeletonMinion, coord: GridCoord(x: 5, y: 4), maxHP: 85, initialAP: 3, attackRange: 1, attackDamage: 24))
        case 3:
            units.append(UnitModel(name: "Necro", team: .enemy, unitClass: .necroMage, coord: GridCoord(x: 3, y: 5), maxHP: 120, initialAP: 3, attackRange: 3, attackDamage: 30))
            units.append(UnitModel(name: "Guard-A", team: .enemy, unitClass: .skeletonMinion, coord: GridCoord(x: 1, y: 4), maxHP: 95, initialAP: 3, attackRange: 1, attackDamage: 25))
            units.append(UnitModel(name: "Guard-B", team: .enemy, unitClass: .skeletonMinion, coord: GridCoord(x: 4, y: 4), maxHP: 95, initialAP: 3, attackRange: 1, attackDamage: 25))
        case 4:
            units.append(UnitModel(name: "Assassin", team: .enemy, unitClass: .shadowAssassin, coord: GridCoord(x: 0, y: 4), maxHP: 75, initialAP: 4, attackRange: 1, attackDamage: 38))
            units.append(UnitModel(name: "Necro", team: .enemy, unitClass: .necroMage, coord: GridCoord(x: 5, y: 5), maxHP: 110, initialAP: 3, attackRange: 3, attackDamage: 32))
            units.append(UnitModel(name: "Skel", team: .enemy, unitClass: .skeletonMinion, coord: GridCoord(x: 2, y: 4), maxHP: 105, initialAP: 3, attackRange: 1, attackDamage: 26))
        default:
            units.append(UnitModel(name: "Golem", team: .enemy, unitClass: .golemBoss, coord: GridCoord(x: 2, y: 5), maxHP: 280, initialAP: 3, attackRange: 1, attackDamage: 42))
            units.append(UnitModel(name: "Assassin", team: .enemy, unitClass: .shadowAssassin, coord: GridCoord(x: 0, y: 4), maxHP: 75, initialAP: 4, attackRange: 1, attackDamage: 36))
            units.append(UnitModel(name: "Necro", team: .enemy, unitClass: .necroMage, coord: GridCoord(x: 5, y: 5), maxHP: 105, initialAP: 3, attackRange: 3, attackDamage: 30))
        }
        
        // Skala HP musuh +25% jika Overdrive Mode aktif
        if isOverdriveMode {
            for enemy in units where enemy.team == .enemy {
                enemy.maxHP = Int(Double(enemy.maxHP) * 1.25)
                enemy.currentHP = enemy.maxHP
            }
        }
        
        persistCurrentFloorProgress()
        generateDungeonLayout()
        renderGrid()
        renderUnits()
        updateEnemyThreatIndicators()
        
        let odBanner = isOverdriveMode ? " 🔥[OVERDRIVE]" : ""
        showFloorEntryBanner(title: floorTitle(for: floorNum) + odBanner)
        
        isAnimating = false
        selectedUnit = nil
        inspectedEnemy = nil
        currentPhase = .playerTurn
    }
    
    private func showFloorEntryBanner(title: String) {
        let banner = SKShapeNode(rectOf: CGSize(width: size.width - 54, height: 42), cornerRadius: 10)
        banner.fillColor = SKColor(red: 0.08, green: 0.11, blue: 0.18, alpha: 0.95)
        banner.strokeColor = isOverdriveMode
            ? SKColor(red: 1.0, green: 0.35, blue: 0.30, alpha: 0.95)
            : SKColor(red: 1.0, green: 0.82, blue: 0.25, alpha: 0.9)
        banner.lineWidth = 2.0
        banner.position = CGPoint(x: size.width / 2, y: gridOrigin.y + (tileSize * 3))
        banner.zPosition = 45
        banner.alpha = 0
        banner.setScale(0.88)
        
        let lbl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        lbl.text = title
        lbl.fontSize = 12.5
        lbl.fontColor = SKColor(red: 1.0, green: 0.85, blue: 0.30, alpha: 1.0)
        lbl.verticalAlignmentMode = .center
        banner.addChild(lbl)
        addChild(banner)
        
        let appear = SKAction.group([SKAction.fadeIn(withDuration: 0.18), SKAction.scale(to: 1.0, duration: 0.18)])
        let hold = SKAction.wait(forDuration: 0.85)
        let vanish = SKAction.group([SKAction.fadeOut(withDuration: 0.25), SKAction.moveBy(x: 0, y: 15, duration: 0.25)])
        banner.run(SKAction.sequence([appear, hold, vanish, SKAction.removeFromParent()]))
    }
    
    private func generateDungeonLayout() {
        gridMap = GridMap(columns: 6, rows: 6)
        let occupied = Set(units.map { $0.coord })
        
        var candidates: [GridCoord] = []
        for x in 0..<6 {
            for y in 1...4 {
                let c = GridCoord(x: x, y: y)
                if !occupied.contains(c) { candidates.append(c) }
            }
        }
        candidates.shuffle()
        
        let obstacleCount = currentFloor >= 3 ? 4 : 3
        let extraTraps = isOverdriveMode ? 1 : 0
        let totalFeatures = obstacleCount + 3 + extraTraps
        
        for (i, coord) in candidates.prefix(totalFeatures).enumerated() {
            if i < obstacleCount {
                gridMap.setTileType(.obstacle, at: coord)
            } else if i == obstacleCount {
                gridMap.setTileType(.chest, at: coord)
            } else if i == obstacleCount + 1 {
                gridMap.setTileType(.shrine, at: coord)
            } else {
                gridMap.setTileType(.trap, at: coord)
            }
        }
    }
    
    private func renderGrid() {
        for x in 0..<gridMap.columns {
            for y in 0..<gridMap.rows {
                let coord = GridCoord(x: x, y: y)
                let tileNode = TileNode(coord: coord, size: tileSize - 4)
                tileNode.position = screenPosition(for: coord)
                tileNode.zPosition = 1
                applyBaseTileVisual(tileNode, at: coord)
                addChild(tileNode)
                tileNodes[coord] = tileNode
            }
        }
    }
    
    private func applyBaseTileVisual(_ node: TileNode, at coord: GridCoord) {
        if bossTelegraphCoords.contains(coord) {
            node.setHighlight(.bossTelegraph)
            return
        }
        switch gridMap.tileType(at: coord) {
        case .floor: node.setHighlight(.normal)
        case .obstacle: node.setHighlight(.obstacle)
        case .chest: node.setHighlight(.chest)
        case .trap: node.setHighlight(.trap)
        case .shrine: node.setHighlight(.shrine)
        }
    }
    
    private func renderUnits() {
        for unit in units where unit.isAlive {
            let node = UnitNode(model: unit, tileSize: tileSize)
            node.position = screenPosition(for: unit.coord)
            node.zPosition = 10
            node.alpha = 0
            node.setScale(0.7)
            addChild(node)
            unitNodes[unit.id] = node
            node.run(SKAction.group([SKAction.fadeIn(withDuration: 0.25), SKAction.scale(to: 1.0, duration: 0.25)]))
        }
    }
    
    private func updateSelectionRings() {
        for (id, node) in unitNodes {
            let isSelectedHero = (selectedUnit?.id == id)
            let isInspectedFoe = (inspectedEnemy?.id == id)
            node.setSelectedVisual(isSelectedHero || isInspectedFoe)
        }
    }
    
    private func updateEnemyThreatIndicators() {
        let alivePlayers = units.filter { $0.team == .player && $0.isAlive }
        for enemy in units where enemy.team == .enemy && enemy.isAlive {
            let threatRange = enemy.attackRange + (enemy.unitClass == .shadowAssassin ? 3 : 2)
            let canStrikeSoon = alivePlayers.contains { $0.coord.manhattanDistance(to: enemy.coord) <= threatRange }
            unitNodes[enemy.id]?.setThreatWarning(canStrikeSoon)
        }
    }
    
    private func floorTitle(for floor: Int) -> String {
        switch floor {
        case 1: return "FLOOR 1/5 • CRYPT ENTRANCE"
        case 2: return "FLOOR 2/5 • SHADOW HALL"
        case 3: return "FLOOR 3/5 • NECRO RELIQUARY"
        case 4: return "FLOOR 4/5 • OBSIDIAN GAUNTLET"
        default: return "FLOOR 5/5 • OVERLORD THRONE"
        }
    }
    
    private func enemyIntelDescription(for enemy: UnitModel) -> String {
        var statusPrefix = ""
        if enemy.shockTurns > 0 {
            statusPrefix = "[⚡SHOCKED: +20% DMG taken, -1 AP] "
        } else if enemy.poisonTurns > 0 {
            statusPrefix = "[☠POISONED: 12 DoT/turn — Hit w/ Shock for Resonance!] "
        }
        
        switch enemy.unitClass {
        case .skeletonMinion:
            return statusPrefix + "Corridor Guard (Rng 1). Sandwich with both heroes for Flanking Crit!"
        case .shadowAssassin:
            return statusPrefix + "High-mobility flanker (4 AP). Push into pillars with Bash for slam DMG!"
        case .necroMage:
            return statusPrefix + "Ranged caster (Rng 3). Fragile up close—close the gap or Shadow Blink!"
        case .golemBoss:
            return statusPrefix + "Overlord Boss. Marks red SLAM zones at turn end—evacuate!"
        default:
            return statusPrefix + "Hostile dungeon unit."
        }
    }
    
    private func computeFinalRunRank() -> String {
        let aliveHeroesCount = units.filter { $0.team == .player && $0.isAlive }.count
        if totalTurns <= 18 && aliveHeroesCount == 2 {
            return "S"
        } else if totalTurns <= 25 {
            return "A"
        } else {
            return "B"
        }
    }
    
    private func updateHUD() {
        let odSuffix = isOverdriveMode ? " [OD]" : ""
        floorLabel.text = "\(floorTitle(for: currentFloor))\(odSuffix) • T\(totalTurns)"
        
        hudApPips.forEach { $0.isHidden = true }
        skill1Tab.isHidden = true
        skill2Tab.isHidden = true
        skillButton.isHidden = false
        inspectorCard.strokeColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.35)
        
        switch currentPhase {
        case .playerTurn:
            phaseLabel.text = "PLAYER TURN"
            phaseLabel.fontColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 1.0)
            
            if let enemy = inspectedEnemy {
                inspectorCard.strokeColor = SKColor(red: 0.95, green: 0.25, blue: 0.35, alpha: 0.9)
                unitTitleLabel.text = "ENEMY INTEL • \(enemy.name.uppercased())"
                unitStatsLabel.text = "HP \(enemy.currentHP)/\(enemy.maxHP)  |  ATK \(enemy.attackDamage)  |  RNG \(enemy.attackRange)  |  AP \(enemy.maxAP)"
                unitStatsLabel.fontColor = SKColor(red: 1.0, green: 0.45, blue: 0.50, alpha: 1.0)
                skillDescLabel.text = enemyIntelDescription(for: enemy)
                
                skillButton.isHidden = true
                actionButtonLabel.text = "END TURN"
                actionButton.fillColor = SKColor(red: 0.14, green: 0.22, blue: 0.34, alpha: 1.0)
                actionButton.strokeColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.9)
                actionButton.alpha = 1.0
                return
            }
            
            unitStatsLabel.fontColor = SKColor(red: 0.0, green: 0.85, blue: 1.0, alpha: 1.0)
            
            if let unit = selectedUnit {
                let passiveTag = unit.hasUnlockedPassive ? " ★" : ""
                let empowerTag = shadowBlinkEmpowerIDs.contains(unit.id) ? " [BLINK +12]" : ""
                unitTitleLabel.text = "\(unit.name.uppercased())\(passiveTag)\(empowerTag) • LV.\(unit.level)"
                unitStatsLabel.text = "HP \(unit.currentHP)/\(unit.maxHP)  |  ATK \(unit.attackDamage) (Rng \(unit.attackRange))  |  AP \(unit.currentAP)/\(unit.maxAP)"
                
                for (idx, pip) in hudApPips.enumerated() {
                    pip.isHidden = false
                    if idx < unit.currentAP {
                        pip.fillColor = idx >= 3
                            ? SKColor(red: 1.0, green: 0.82, blue: 0.20, alpha: 1.0)
                            : SKColor(red: 0.0, green: 0.85, blue: 1.0, alpha: 1.0)
                    } else {
                        pip.fillColor = SKColor(white: 0.18, alpha: 0.8)
                    }
                }
                
                if unit.hasUnlockedSkill2 && previewMoveCoord == nil {
                    skill1Tab.isHidden = false
                    skill2Tab.isHidden = false
                    
                    skill1Tab.fillColor = selectedSkillSlot == .skill1
                        ? SKColor(red: 0.68, green: 0.32, blue: 0.95, alpha: 0.95)
                        : SKColor(red: 0.16, green: 0.19, blue: 0.28, alpha: 1.0)
                    skill1Tab.strokeColor = selectedSkillSlot == .skill1 ? .white : SKColor(white: 1.0, alpha: 0.3)
                    
                    skill2Tab.fillColor = selectedSkillSlot == .skill2
                        ? SKColor(red: 0.68, green: 0.32, blue: 0.95, alpha: 0.95)
                        : SKColor(red: 0.16, green: 0.19, blue: 0.28, alpha: 1.0)
                    skill2Tab.strokeColor = selectedSkillSlot == .skill2 ? .white : SKColor(white: 1.0, alpha: 0.3)
                }
                
                if let previewCoord = previewMoveCoord, let cost = reachableTiles[previewCoord] {
                    let remainingAP = unit.currentAP - cost
                    let tileType = gridMap.tileType(at: previewCoord)
                    let tacticalAdvice: String
                    if bossTelegraphCoords.contains(previewCoord) {
                        tacticalAdvice = "DANGER: Overlord Slam Zone! Avoid ending turn here!"
                    } else if tileType == .trap {
                        tacticalAdvice = "WARNING: Spike Trap (-15 HP)! Tap again to confirm."
                    } else if tileType == .shrine {
                        tacticalAdvice = "AETHER SHRINE: Restores +25 HP & +2 AP! Tap to confirm."
                    } else if remainingAP == 0 {
                        tacticalAdvice = "Uses ALL AP (0 left for Attack/Skill). Tap again to confirm."
                    } else if remainingAP == 1 {
                        tacticalAdvice = "Leaves 1 AP (Enough for Basic Attack, not 2 AP Skill)."
                    } else {
                        tacticalAdvice = "Leaves \(remainingAP) AP (Enough for Skill or Attack!)."
                    }
                    
                    inspectorCard.strokeColor = SKColor(red: 1.0, green: 0.82, blue: 0.20, alpha: 0.9)
                    skillDescLabel.text = "MOVE COST: \(cost) AP • \(tacticalAdvice)"
                    
                    skillButtonLabel.text = "CANCEL MOVE"
                    skillButton.fillColor = SKColor(red: 0.32, green: 0.16, blue: 0.20, alpha: 1.0)
                    skillButton.strokeColor = SKColor(red: 0.95, green: 0.35, blue: 0.35, alpha: 0.9)
                    skillButton.alpha = 1.0
                    
                    actionButtonLabel.text = "CONFIRM (-\(cost) AP)"
                    actionButton.fillColor = SKColor(red: 0.16, green: 0.58, blue: 0.35, alpha: 1.0)
                    actionButton.strokeColor = SKColor(red: 0.30, green: 0.95, blue: 0.55, alpha: 1.0)
                    actionButton.alpha = 1.0
                } else {
                    skillDescLabel.text = unit.skillDescription(slot: selectedSkillSlot)
                    
                    skillButtonLabel.text = isSkillMode ? "CANCEL SKILL" : unit.skillTitle(slot: selectedSkillSlot)
                    skillButton.fillColor = isSkillMode
                        ? SKColor(red: 0.68, green: 0.32, blue: 0.95, alpha: 0.95)
                        : SKColor(red: 0.22, green: 0.16, blue: 0.34, alpha: 1.0)
                    skillButton.strokeColor = SKColor(red: 0.75, green: 0.45, blue: 1.0, alpha: 1.0)
                    skillButton.alpha = unit.currentAP >= 2 ? 1.0 : 0.4
                    
                    actionButtonLabel.text = "END TURN"
                    actionButton.fillColor = SKColor(red: 0.14, green: 0.22, blue: 0.34, alpha: 1.0)
                    actionButton.strokeColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.9)
                    actionButton.alpha = 1.0
                }
            } else {
                unitTitleLabel.text = "SELECT A HERO OR ENEMY"
                unitStatsLabel.text = "Combine SHOCK + POISON for Aether Resonance AoE!"
                skillDescLabel.text = activeRelics.isEmpty
                    ? "Blue Orb = Aether Shrine (+25 HP & +2 AP). Gold Chest = Relic Buff."
                    : "Active Relics: " + activeRelics.map { $0.rawValue }.joined(separator: ", ")
                
                if lastMoveSnapshot != nil {
                    skillButton.isHidden = false
                    skillButtonLabel.text = "UNDO MOVE"
                    skillButton.fillColor = SKColor(red: 0.38, green: 0.26, blue: 0.10, alpha: 1.0)
                    skillButton.strokeColor = SKColor(red: 1.0, green: 0.82, blue: 0.25, alpha: 0.95)
                    skillButton.alpha = 1.0
                } else {
                    skillButton.isHidden = true
                }
                
                actionButtonLabel.text = "END TURN"
                actionButton.fillColor = SKColor(red: 0.14, green: 0.22, blue: 0.34, alpha: 1.0)
                actionButton.strokeColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.9)
                actionButton.alpha = 1.0
            }
            
        case .enemyTurn:
            phaseLabel.text = "ENEMY TURN..."
            phaseLabel.fontColor = SKColor(red: 0.95, green: 0.30, blue: 0.30, alpha: 1.0)
            actionButtonLabel.text = "ENEMY ACTING"
            actionButton.alpha = 0.4
            skillButton.isHidden = true
            unitTitleLabel.text = "ENEMY PHASE"
            unitStatsLabel.text = "Monsters are executing tactical moves..."
            skillDescLabel.text = "Shocked enemies lose 1 AP; Poisoned enemies suffer 12 DoT."
            
        case .victory:
            skillButton.isHidden = true
            actionButton.alpha = 1.0
            actionButton.fillColor = SKColor(red: 0.14, green: 0.55, blue: 0.32, alpha: 1.0)
            if currentFloor < maxFloors {
                phaseLabel.text = "FLOOR \(currentFloor) CLEARED!"
                phaseLabel.fontColor = SKColor(red: 0.18, green: 0.85, blue: 0.45, alpha: 1.0)
                actionButtonLabel.text = "NEXT FLOOR (\(currentFloor + 1))"
                unitTitleLabel.text = "STAIRWAY UNLOCKED (+50 XP)"
                unitStatsLabel.text = "Level Up & Aether Relic Vault ready!"
                skillDescLabel.text = "Tap NEXT FLOOR to claim your rewards and descend."
            } else {
                phaseLabel.text = "RANK \(finalRunRank) • VICTORY!"
                phaseLabel.fontColor = SKColor(red: 1.0, green: 0.82, blue: 0.20, alpha: 1.0)
                actionButtonLabel.text = "BACK TO HOME"
                unitTitleLabel.text = "DUNGEON CONQUERED • RANK \(finalRunRank)"
                unitStatsLabel.text = "Cleared in \(totalTurns) Turns\(isOverdriveMode ? " (OVERDRIVE)" : "")"
                skillDescLabel.text = "Run complete & recorded! Tap BACK TO HOME to try Overdrive Mode."
            }
            
        case .defeat:
            skillButton.isHidden = true
            phaseLabel.text = "PARTY FALLEN"
            phaseLabel.fontColor = SKColor(red: 0.95, green: 0.25, blue: 0.30, alpha: 1.0)
            actionButtonLabel.text = "RETRY RUN"
            actionButton.fillColor = SKColor(red: 0.55, green: 0.18, blue: 0.22, alpha: 1.0)
            actionButton.alpha = 1.0
            unitTitleLabel.text = "DEFEATED ON FLOOR \(currentFloor) (TURN \(totalTurns))"
            unitStatsLabel.text = "Your party was wiped out"
            skillDescLabel.text = "Tip: Combine Shock + Poison for Resonance AoE and dodge red Boss Slam tiles."
        }
    }
    
    func screenPosition(for coord: GridCoord) -> CGPoint {
        return CGPoint(
            x: gridOrigin.x + (CGFloat(coord.x) + 0.5) * tileSize,
            y: gridOrigin.y + (CGFloat(coord.y) + 0.5) * tileSize
        )
    }
    
    func gridCoord(at point: CGPoint) -> GridCoord? {
        let col = Int(floor((point.x - gridOrigin.x) / tileSize))
        let row = Int(floor((point.y - gridOrigin.y) / tileSize))
        let coord = GridCoord(x: col, y: row)
        return gridMap.isValid(coord) ? coord : nil
    }
    
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let location = touch.location(in: self)
        let tappedNodes = nodes(at: location)
        
        if !relicOverlay.isHidden {
            for (idx, relic) in offeredRelics.enumerated() {
                if tappedNodes.contains(where: { $0.name == "pickRelic_\(idx)" }) {
                    SoundEngine.shared.play(.levelUp)
                    applySelectedRelic(relic)
                    return
                }
            }
            return
        }
        
        if !levelUpOverlay.isHidden, let unit = unitPendingUpgrade {
            if tappedNodes.contains(where: { $0.name == "upgradeStatBtn" }) {
                SoundEngine.shared.play(.tap)
                unit.applyStatUpgrade()
                unitNodes[unit.id]?.updateStatsDisplay()
                if !checkAndShowPendingLevelUp() {
                    showRelicDraftOrProceed()
                }
            } else if tappedNodes.contains(where: { $0.name == "upgradeSkillBtn" }) {
                SoundEngine.shared.play(.tap)
                if !unit.hasUnlockedSkill2 {
                    unit.applySkill2Unlock()
                } else if !unit.hasUnlockedPassive {
                    unit.applyPassiveUnlock()
                } else {
                    unit.attackDamage += 18
                    unit.maxHP += 20
                    unit.currentHP = min(unit.maxHP, unit.currentHP + 20)
                    unit.pendingLevelUps = max(0, unit.pendingLevelUps - 1)
                }
                unitNodes[unit.id]?.updateStatsDisplay()
                if !checkAndShowPendingLevelUp() {
                    showRelicDraftOrProceed()
                }
            }
            return
        }
        
        if !pauseOverlay.isHidden {
            if tappedNodes.contains(where: { $0.name == "resumeBtn" }) {
                SoundEngine.shared.play(.tap)
                pauseOverlay.isHidden = true
            } else if tappedNodes.contains(where: { $0.name == "soundBtn" }) {
                SoundEngine.shared.isMuted.toggle()
                soundToggleLabel.text = SoundEngine.shared.isMuted ? "AUDIO & MUSIC: OFF" : "AUDIO & MUSIC: ON"
                SoundEngine.shared.play(.tap)
            } else if tappedNodes.contains(where: { $0.name == "restartRunBtn" }) {
                SoundEngine.shared.play(.tap)
                pauseOverlay.isHidden = true
                RunSaveManager.shared.clearSavedRun()
                startNewRun()
            } else if tappedNodes.contains(where: { $0.name == "homeBtn" }) {
                SoundEngine.shared.play(.tap)
                SoundEngine.shared.stopAmbientMusic()
                let menuScene = MainMenuScene(size: self.size)
                menuScene.scaleMode = .aspectFill
                view?.presentScene(menuScene, transition: SKTransition.fade(withDuration: 0.35))
            }
            return
        }
        
        guard !isAnimating else { return }
        
        if tappedNodes.contains(where: { $0.name == "menuButton" }) {
            SoundEngine.shared.play(.tap)
            pauseOverlay.isHidden = false
            return
        }
        
        if tappedNodes.contains(where: { $0.name == "actionButton" }) {
            SoundEngine.shared.play(.tap)
            if currentPhase == .victory {
                if currentFloor < maxFloors {
                    if !checkAndShowPendingLevelUp() {
                        showRelicDraftOrProceed()
                    }
                } else {
                    SoundEngine.shared.stopAmbientMusic()
                    let menuScene = MainMenuScene(size: self.size)
                    menuScene.scaleMode = .aspectFill
                    view?.presentScene(menuScene, transition: SKTransition.fade(withDuration: 0.35))
                }
            } else if currentPhase == .defeat {
                startNewRun()
            } else if currentPhase == .playerTurn {
                if let unit = selectedUnit, let dest = previewMoveCoord, let cost = reachableTiles[dest] {
                    moveUnit(unit, to: dest, apCost: cost) { [weak self] in
                        if unit.isAlive { self?.selectUnit(unit) }
                        else { self?.clearSelection() }
                    }
                } else {
                    executeEnemyTurn()
                }
            }
            return
        }
        
        guard currentPhase == .playerTurn else { return }
        
        if tappedNodes.contains(where: { $0.name == "skill1Tab" }), selectedUnit != nil {
            SoundEngine.shared.play(.tap)
            selectedSkillSlot = .skill1
            refreshHighlightsForSelectedUnit()
            return
        }
        if tappedNodes.contains(where: { $0.name == "skill2Tab" }), selectedUnit != nil {
            SoundEngine.shared.play(.tap)
            selectedSkillSlot = .skill2
            refreshHighlightsForSelectedUnit()
            return
        }
        
        if tappedNodes.contains(where: { $0.name == "skillButton" }) {
            SoundEngine.shared.play(.tap)
            if selectedUnit == nil, let snapshot = lastMoveSnapshot {
                undoLastMove(snapshot)
                return
            }
            if let unit = selectedUnit {
                if previewMoveCoord != nil {
                    previewMoveCoord = nil
                    refreshHighlightsForSelectedUnit()
                } else if unit.currentAP >= 2 {
                    isSkillMode.toggle()
                    refreshHighlightsForSelectedUnit()
                }
            }
            return
        }
        
        if let tappedCoord = gridCoord(at: location) {
            handleTileTap(at: tappedCoord)
        }
    }
    
    private func undoLastMove(_ snapshot: MoveSnapshot) {
        guard let unit = units.first(where: { $0.id == snapshot.unitID && $0.isAlive }),
              let node = unitNodes[unit.id] else {
            lastMoveSnapshot = nil
            return
        }
        
        SoundEngine.shared.play(.step)
        unit.coord = snapshot.fromCoord
        unit.currentAP = snapshot.restoredAP
        lastMoveSnapshot = nil
        
        node.updateStatsDisplay()
        node.run(SKAction.move(to: screenPosition(for: snapshot.fromCoord), duration: 0.16)) { [weak self] in
            self?.updateEnemyThreatIndicators()
            self?.selectUnit(unit)
            if let pos = self?.unitNodes[unit.id]?.position {
                self?.showFloatingText("UNDO", color: .yellow, at: pos)
            }
        }
    }
    
    private func proceedToNextFloorAfterVictory() {
        currentFloor += 1
        setupFloor(currentFloor)
    }
    
    private func handleTileTap(at coord: GridCoord) {
        if let unit = selectedUnit, isSkillMode, actionTargetCoords.contains(coord) {
            lastMoveSnapshot = nil
            switch (unit.unitClass, selectedSkillSlot) {
            case (.vanguard, .skill1):
                if let enemy = units.first(where: { $0.coord == coord && $0.isAlive && $0.team == .enemy }) {
                    performShieldBash(attacker: unit, target: enemy)
                }
            case (.vanguard, .skill2):
                performIronCleave(attacker: unit)
            case (.arcanist, .skill1):
                if let ally = units.first(where: { $0.coord == coord && $0.isAlive && $0.team == .player }) {
                    performAetherMend(caster: unit, target: ally)
                }
            case (.arcanist, .skill2):
                if let enemy = units.first(where: { $0.coord == coord && $0.isAlive && $0.team == .enemy }) {
                    performChainBolt(caster: unit, primaryTarget: enemy)
                }
            case (.shadowblade, .skill1):
                performShadowBlink(rogue: unit, to: coord)
            case (.shadowblade, .skill2):
                performVenomFan(rogue: unit)
            default: break
            }
            return
        }
        
        if let unit = selectedUnit, !isSkillMode,
           actionTargetCoords.contains(coord),
           let targetEnemy = units.first(where: { $0.coord == coord && $0.isAlive && $0.team == .enemy }) {
            lastMoveSnapshot = nil
            previewMoveCoord = nil
            performAttack(attacker: unit, target: targetEnemy) { [weak self] in
                self?.selectUnit(unit)
            }
            return
        }
        
        if let tappedHero = units.first(where: { $0.coord == coord && $0.isAlive && $0.team == .player }) {
            SoundEngine.shared.play(.tap)
            inspectedEnemy = nil
            selectUnit(tappedHero)
            return
        }
        
        if let tappedEnemy = units.first(where: { $0.coord == coord && $0.isAlive && $0.team == .enemy }) {
            SoundEngine.shared.play(.tap)
            inspectEnemy(tappedEnemy)
            return
        }
        
        if let unit = selectedUnit, !isSkillMode, let apCost = reachableTiles[coord] {
            SoundEngine.shared.play(.tap)
            if previewMoveCoord == coord {
                moveUnit(unit, to: coord, apCost: apCost) { [weak self] in
                    if unit.isAlive {
                        self?.selectUnit(unit)
                    } else {
                        self?.clearSelection()
                    }
                }
            } else {
                previewMoveCoord = coord
                refreshHighlightsForSelectedUnit()
            }
            return
        }
        
        clearSelection()
    }
    
    private func inspectEnemy(_ enemy: UnitModel) {
        clearHighlights()
        pathPreviewLine.path = nil
        selectedUnit = nil
        inspectedEnemy = enemy
        
        tileNodes[enemy.coord]?.setHighlight(.selected)
        
        let moveSteps = enemy.unitClass == .shadowAssassin ? 3 : 2
        let occupied = Set(units.filter { $0.isAlive && $0.id != enemy.id }.map { $0.coord })
        let moveArea = Pathfinder.reachableTiles(from: enemy.coord, maxSteps: moveSteps, grid: gridMap, occupiedCoords: occupied)
        
        var threatCoords = Set(moveArea.keys)
        threatCoords.insert(enemy.coord)
        
        for origin in Array(threatCoords) {
            for x in 0..<gridMap.columns {
                for y in 0..<gridMap.rows {
                    let c = GridCoord(x: x, y: y)
                    if origin.manhattanDistance(to: c) <= enemy.attackRange && gridMap.tileType(at: c) != .obstacle {
                        threatCoords.insert(c)
                    }
                }
            }
        }
        
        for c in threatCoords where c != enemy.coord {
            tileNodes[c]?.setHighlight(.enemyThreat)
        }
    }
    
    private func selectUnit(_ unit: UnitModel) {
        guard currentPhase == .playerTurn, unit.isAlive else { return }
        inspectedEnemy = nil
        clearHighlights()
        pathPreviewLine.path = nil
        selectedUnit = unit
        refreshHighlightsForSelectedUnit()
    }
    
    private func refreshHighlightsForSelectedUnit() {
        clearHighlights()
        pathPreviewLine.path = nil
        reachableTiles.removeAll()
        actionTargetCoords.removeAll()
        
        guard let unit = selectedUnit else { return }
        tileNodes[unit.coord]?.setHighlight(.selected)
        
        if isSkillMode {
            let range = unit.skillRange(slot: selectedSkillSlot)
            if unit.unitClass == .arcanist && selectedSkillSlot == .skill1 {
                for ally in units where ally.isAlive && ally.team == .player {
                    if unit.coord.manhattanDistance(to: ally.coord) <= range {
                        actionTargetCoords.insert(ally.coord)
                        tileNodes[ally.coord]?.setHighlight(.skillRange)
                    }
                }
            } else if unit.unitClass == .shadowblade && selectedSkillSlot == .skill1 {
                let occupied = Set(units.filter { $0.isAlive }.map { $0.coord })
                for x in 0..<gridMap.columns {
                    for y in 0..<gridMap.rows {
                        let c = GridCoord(x: x, y: y)
                        if unit.coord.manhattanDistance(to: c) <= range && gridMap.isWalkable(c) && !occupied.contains(c) {
                            actionTargetCoords.insert(c)
                            tileNodes[c]?.setHighlight(.skillRange)
                        }
                    }
                }
            } else {
                for enemy in units where enemy.isAlive && enemy.team == .enemy {
                    if unit.coord.manhattanDistance(to: enemy.coord) <= range {
                        actionTargetCoords.insert(enemy.coord)
                        tileNodes[enemy.coord]?.setHighlight(.skillRange)
                    }
                }
            }
            return
        }
        
        guard unit.currentAP > 0 else { return }
        
        let occupied = Set(units.filter { $0.isAlive && $0.id != unit.id }.map { $0.coord })
        reachableTiles = Pathfinder.reachableTiles(from: unit.coord, maxSteps: unit.currentAP, grid: gridMap, occupiedCoords: occupied)
        
        for (coord, cost) in reachableTiles {
            if coord == previewMoveCoord {
                tileNodes[coord]?.setHighlight(.movePreview(cost: cost))
            } else {
                tileNodes[coord]?.setHighlight(.movementRange(cost: cost))
            }
        }
        
        if let targetCoord = previewMoveCoord {
            let pathCoords = Pathfinder.findPath(from: unit.coord, to: targetCoord, grid: gridMap, occupiedCoords: occupied)
            if pathCoords.count >= 2 {
                let path = CGMutablePath()
                path.move(to: screenPosition(for: pathCoords[0]))
                for step in pathCoords.dropFirst() {
                    path.addLine(to: screenPosition(for: step))
                }
                pathPreviewLine.path = path
            }
        }
        
        for enemy in units where enemy.isAlive && enemy.team == .enemy {
            if unit.coord.manhattanDistance(to: enemy.coord) <= unit.attackRange {
                actionTargetCoords.insert(enemy.coord)
                tileNodes[enemy.coord]?.setHighlight(.attackRange)
            }
        }
    }
    
    // MARK: - Elemental Status & Aether Resonance Combo Engine
    private func applyElementalEffect(to target: UnitModel, element: ElementalTag, sourceHero: UnitModel) {
        guard target.isAlive, target.team == .enemy, let tNode = unitNodes[target.id] else { return }
        let pos = tNode.position
        
        if (element == .shock && target.poisonTurns > 0) || (element == .poison && target.shockTurns > 0) {
            target.shockTurns = 0
            target.poisonTurns = 0
            
            SoundEngine.shared.play(.levelUp)
            SoundEngine.shared.triggerHaptic(.heavy)
            triggerMicroHitstop(duration: 0.055)
            spawnShockwaveRing(at: pos, color: .yellow)
            spawnImpactParticles(at: pos, color: .yellow)
            shakeScreen(intensity: 10)
            showFloatingText("⚡AETHER RESONANCE!⚡", color: SKColor(red: 1.0, green: 0.85, blue: 0.20, alpha: 1.0), at: CGPoint(x: pos.x, y: pos.y + 18), isCrit: true)
            
            let blastTargets = units.filter { $0.isAlive && $0.team == .enemy && $0.coord.manhattanDistance(to: target.coord) <= 1 }
            for foe in blastTargets {
                foe.currentHP = max(0, foe.currentHP - 28)
                if let fNode = unitNodes[foe.id] {
                    fNode.updateStatsDisplay()
                    fNode.playHitFlash()
                    showFloatingText("-28 RESONANCE!", color: .yellow, at: fNode.position)
                }
                if !foe.isAlive {
                    handleUnitDefeated(foe, killer: sourceHero)
                }
            }
            return
        }
        
        switch element {
        case .shock:
            target.shockTurns = 2
            tNode.updateStatsDisplay()
            showFloatingText("⚡SHOCKED!", color: SKColor(red: 0.80, green: 0.50, blue: 1.0, alpha: 1.0), at: CGPoint(x: pos.x, y: pos.y + 14))
        case .poison:
            target.poisonTurns = 2
            tNode.updateStatsDisplay()
            showFloatingText("☠POISONED!", color: SKColor(red: 0.18, green: 0.95, blue: 0.62, alpha: 1.0), at: CGPoint(x: pos.x, y: pos.y + 14))
        }
    }
    
    // MARK: - Step-by-Step Tactical Hop & Afterimage Trail
    private func moveUnit(_ unit: UnitModel, to destination: GridCoord, apCost: Int, completion: @escaping () -> Void) {
        guard let node = unitNodes[unit.id] else { return }
        isAnimating = true
        previewMoveCoord = nil
        pathPreviewLine.path = nil
        clearHighlights()
        
        let startCoord = unit.coord
        let preMoveAP = unit.currentAP
        let occupied = Set(units.filter { $0.isAlive && $0.id != unit.id }.map { $0.coord })
        var steps = Pathfinder.findPath(from: startCoord, to: destination, grid: gridMap, occupiedCoords: occupied)
        if steps.isEmpty { steps = [startCoord, destination] }
        
        unit.coord = destination
        unit.currentAP -= apCost
        node.updateStatsDisplay()
        
        if unit.team == .player {
            let destTile = gridMap.tileType(at: destination)
            if destTile == .floor {
                lastMoveSnapshot = MoveSnapshot(unitID: unit.id, fromCoord: startCoord, restoredAP: preMoveAP)
            } else {
                lastMoveSnapshot = nil
            }
            updateHUD()
        }
        
        var stepActions: [SKAction] = []
        for i in 1..<steps.count {
            let prevPos = screenPosition(for: steps[i - 1])
            let nextPos = screenPosition(for: steps[i])
            
            let spawnTrail = SKAction.run { [weak self] in
                SoundEngine.shared.play(.step)
                self?.spawnGhostTrail(at: prevPos, team: unit.team)
            }
            let hopUp = SKAction.scale(to: 1.15, duration: 0.06)
            let hopDown = SKAction.scale(to: 1.0, duration: 0.06)
            let slide = SKAction.move(to: nextPos, duration: 0.12)
            slide.timingMode = .easeOut
            
            stepActions.append(SKAction.group([spawnTrail, slide, SKAction.sequence([hopUp, hopDown])]))
        }
        
        node.run(SKAction.sequence(stepActions)) { [weak self] in
            guard let self = self else { return }
            self.triggerTileEffect(at: destination, for: unit)
            self.updateEnemyThreatIndicators()
            self.isAnimating = false
            if self.checkWinOrLoseCondition() { return }
            completion()
        }
    }
    
    private func spawnGhostTrail(at pos: CGPoint, team: Team) {
        let ghost = SKShapeNode(circleOfRadius: tileSize * 0.24)
        ghost.fillColor = team == .player
            ? SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.35)
            : SKColor(red: 0.95, green: 0.25, blue: 0.35, alpha: 0.35)
        ghost.strokeColor = .clear
        ghost.position = pos
        ghost.zPosition = 6
        addChild(ghost)
        
        ghost.run(SKAction.sequence([
            SKAction.group([SKAction.fadeOut(withDuration: 0.25), SKAction.scale(to: 0.4, duration: 0.25)]),
            SKAction.removeFromParent()
        ]))
    }
    
    private func triggerTileEffect(at coord: GridCoord, for unit: UnitModel) {
        guard let unitNode = unitNodes[unit.id] else { return }
        let type = gridMap.tileType(at: coord)
        
        if type == .chest && unit.team == .player {
            SoundEngine.shared.play(.buffOrChest)
            gridMap.setTileType(.floor, at: coord)
            tileNodes[coord]?.setHighlight(.normal)
            spawnImpactParticles(at: unitNode.position, color: .yellow)
            spawnShockwaveRing(at: unitNode.position, color: .yellow)
            
            if Bool.random() {
                unit.attackDamage += 10
                showFloatingText("RELIC: +10 ATK!", color: .yellow, at: unitNode.position)
            } else {
                unit.maxHP += 20
                unit.currentHP = min(unit.maxHP, unit.currentHP + 30)
                unitNode.updateStatsDisplay()
                showFloatingText("RELIC: +30 HP!", color: .green, at: unitNode.position)
            }
            if currentPhase == .playerTurn { updateHUD() }
            
        } else if type == .shrine && unit.team == .player {
            SoundEngine.shared.play(.heal)
            gridMap.setTileType(.floor, at: coord)
            tileNodes[coord]?.setHighlight(.normal)
            unit.currentHP = min(unit.maxHP, unit.currentHP + 25)
            unit.currentAP = min(unit.maxAP, unit.currentAP + 2)
            unitNode.updateStatsDisplay()
            unitNode.playHealPulse()
            spawnImpactParticles(at: unitNode.position, color: .cyan)
            spawnShockwaveRing(at: unitNode.position, color: .cyan)
            showFloatingText("SHRINE: +25 HP & +2 AP!", color: .cyan, at: unitNode.position)
            if currentPhase == .playerTurn { updateHUD() }
            
        } else if type == .trap {
            SoundEngine.shared.play(.trapDamage)
            let trapDamage = 15
            unit.currentHP = max(0, unit.currentHP - trapDamage)
            unitNode.updateStatsDisplay()
            unitNode.playHitFlash()
            spawnImpactParticles(at: unitNode.position, color: .orange)
            showFloatingText("TRAP -\(trapDamage)!", color: .orange, at: unitNode.position)
            shakeScreen(intensity: 6)
            
            if !unit.isAlive {
                handleUnitDefeated(unit)
            }
        }
    }
    
    private func awardXP(to killer: UnitModel?, amount: Int) {
        guard let hero = killer, hero.team == .player, hero.isAlive else { return }
        
        if hero.unitClass == .arcanist && hero.hasUnlockedPassive {
            hero.currentAP = min(hero.maxAP, hero.currentAP + 1)
        }
        if activeRelics.contains(.vampiricFang) {
            hero.currentHP = min(hero.maxHP, hero.currentHP + 12)
        }
        
        let prevLevel = hero.level
        hero.gainXP(amount)
        unitNodes[hero.id]?.updateStatsDisplay()
        
        if let pos = unitNodes[hero.id]?.position {
            if hero.level > prevLevel {
                SoundEngine.shared.play(.levelUp)
                spawnImpactParticles(at: pos, color: .yellow)
                spawnShockwaveRing(at: pos, color: .yellow)
                showFloatingText("LEVEL UP! LV.\(hero.level)", color: .yellow, at: CGPoint(x: pos.x, y: pos.y + 14))
            } else {
                showFloatingText("+\(amount) XP", color: .cyan, at: CGPoint(x: pos.x, y: pos.y + 14))
            }
        }
    }
    
    private func handleUnitDefeated(_ target: UnitModel, killer: UnitModel? = nil) {
        if let targetNode = unitNodes[target.id] {
            spawnImpactParticles(at: targetNode.position, color: .white)
            let shrink = SKAction.group([
                SKAction.fadeOut(withDuration: 0.28),
                SKAction.scale(to: 0.2, duration: 0.28)
            ])
            targetNode.run(SKAction.sequence([shrink, SKAction.removeFromParent()]))
        }
        if target.team == .enemy {
            RunStatsManager.shared.recordEnemyDefeated()
            awardXP(to: killer, amount: 55)
        }
    }
    
    private func isFlankingAttack(attacker: UnitModel, target: UnitModel) -> Bool {
        let dx = target.coord.x - attacker.coord.x
        let dy = target.coord.y - attacker.coord.y
        guard abs(dx) + abs(dy) == 1 else { return false }
        let oppositeCoord = GridCoord(x: target.coord.x + dx, y: target.coord.y + dy)
        return units.contains { $0.isAlive && $0.team == attacker.team && $0.id != attacker.id && $0.coord == oppositeCoord }
    }
    
    // MARK: - Attack Execution
    private func performAttack(attacker: UnitModel, target: UnitModel, completion: @escaping () -> Void) {
        guard attacker.currentAP >= 1,
              let attackerNode = unitNodes[attacker.id],
              let targetNode = unitNodes[target.id] else {
            completion()
            return
        }
        
        isAnimating = true
        clearHighlights()
        attacker.currentAP -= 1
        attackerNode.updateStatsDisplay()
        if currentPhase == .playerTurn { updateHUD() }
        
        let originalPos = attackerNode.position
        let targetPos = targetNode.position
        let isRanged = attacker.attackRange > 1
        
        let resolveDamage = { [weak self] in
            guard let self = self else { return }
            
            var rawDamage = attacker.attackDamage
            let hadBlinkEmpower = self.shadowBlinkEmpowerIDs.remove(attacker.id) != nil
            if hadBlinkEmpower {
                rawDamage += 12
            }
            if target.shockTurns > 0 {
                rawDamage = Int(Double(rawDamage) * 1.20)
            }
            if attacker.unitClass == .shadowblade && attacker.hasUnlockedPassive && target.currentHP < (target.maxHP / 2) {
                rawDamage = Int(Double(rawDamage) * 1.25)
            }
            
            let flanked = self.isFlankingAttack(attacker: attacker, target: target)
            let critMultiplier = self.activeRelics.contains(.aetherLens) ? 1.50 : 1.35
            let finalDamage = flanked ? Int(Double(rawDamage) * critMultiplier) : rawDamage
            
            target.currentHP = max(0, target.currentHP - finalDamage)
            targetNode.updateStatsDisplay()
            targetNode.playHitFlash()
            self.spawnImpactParticles(at: targetPos, color: flanked ? .yellow : (isRanged ? .purple : .orange))
            
            if flanked {
                SoundEngine.shared.triggerHaptic(.heavy)
                self.triggerMicroHitstop(duration: 0.045)
                self.spawnShockwaveRing(at: targetPos, color: .yellow)
            }
            
            let dmgLabel = flanked ? "FLANK -\(finalDamage)!" : "-\(finalDamage)"
            self.showFloatingText(dmgLabel, color: SKColor(red: 1.0, green: 0.85, blue: 0.2, alpha: 1.0), at: targetPos, isCrit: flanked)
            self.shakeScreen(intensity: flanked ? 8 : 5)
            
            if !target.isAlive {
                self.handleUnitDefeated(target, killer: attacker)
            } else if attacker.team == .player {
                if attacker.unitClass == .arcanist {
                    self.applyElementalEffect(to: target, element: .shock, sourceHero: attacker)
                } else if attacker.unitClass == .shadowblade && hadBlinkEmpower {
                    self.applyElementalEffect(to: target, element: .poison, sourceHero: attacker)
                }
            }
            
            if target.unitClass == .vanguard && target.hasUnlockedPassive && target.isAlive && attacker.isAlive && !isRanged {
                attacker.currentHP = max(0, attacker.currentHP - 12)
                attackerNode.updateStatsDisplay()
                self.showFloatingText("THORNS -12", color: .cyan, at: originalPos)
                if !attacker.isAlive {
                    self.handleUnitDefeated(attacker)
                }
            }
            
            self.isAnimating = false
            if self.checkWinOrLoseCondition() { return }
            completion()
        }
        
        if isRanged {
            SoundEngine.shared.play(.magicBolt)
            let orbColor = attacker.team == .player
                ? SKColor(red: 0.72, green: 0.42, blue: 1.0, alpha: 1.0)
                : SKColor(red: 0.25, green: 0.95, blue: 0.62, alpha: 1.0)
            fireMagicProjectile(from: originalPos, to: targetPos, color: orbColor, completion: resolveDamage)
        } else {
            let midPos = CGPoint(
                x: originalPos.x + (targetPos.x - originalPos.x) * 0.42,
                y: originalPos.y + (targetPos.y - originalPos.y) * 0.42
            )
            attackerNode.run(SKAction.sequence([
                SKAction.move(to: midPos, duration: 0.09),
                SKAction.run { SoundEngine.shared.play(.meleeHit) },
                SKAction.move(to: originalPos, duration: 0.12)
            ])) {
                resolveDamage()
            }
        }
    }
    
    private func fireMagicProjectile(from start: CGPoint, to end: CGPoint, color: SKColor, completion: @escaping () -> Void) {
        let orb = SKShapeNode(circleOfRadius: 6.5)
        orb.fillColor = .white
        orb.strokeColor = color
        orb.lineWidth = 3.0
        orb.glowWidth = 4.0
        orb.position = start
        orb.zPosition = 28
        addChild(orb)
        
        let flight = SKAction.move(to: end, duration: 0.22)
        flight.timingMode = .easeIn
        orb.run(SKAction.sequence([flight, SKAction.removeFromParent()])) {
            completion()
        }
    }
    
    private func spawnLightningArc(from start: CGPoint, to end: CGPoint, color: SKColor) {
        let path = CGMutablePath()
        path.move(to: start)
        let segments = 5
        for i in 1..<segments {
            let t = CGFloat(i) / CGFloat(segments)
            let baseX = start.x + (end.x - start.x) * t + CGFloat.random(in: -14...14)
            let baseY = start.y + (end.y - start.y) * t + CGFloat.random(in: -14...14)
            path.addLine(to: CGPoint(x: baseX, y: baseY))
        }
        path.addLine(to: end)
        
        let bolt = SKShapeNode(path: path)
        bolt.strokeColor = color
        bolt.lineWidth = 3.5
        bolt.glowWidth = 5.0
        bolt.zPosition = 32
        addChild(bolt)
        
        bolt.run(SKAction.sequence([SKAction.wait(forDuration: 0.14), SKAction.fadeOut(withDuration: 0.14), SKAction.removeFromParent()]))
    }
    
    private func spawnShockwaveRing(at position: CGPoint, color: SKColor) {
        let ring = SKShapeNode(circleOfRadius: tileSize * 0.25)
        ring.fillColor = .clear
        ring.strokeColor = color
        ring.lineWidth = 3.0
        ring.position = position
        ring.zPosition = 24
        addChild(ring)
        
        let expand = SKAction.scale(to: 2.3, duration: 0.28)
        expand.timingMode = .easeOut
        ring.run(SKAction.sequence([SKAction.group([expand, SKAction.fadeOut(withDuration: 0.28)]), SKAction.removeFromParent()]))
    }
    
    // MARK: - Special Skills
    private func performShieldBash(attacker: UnitModel, target: UnitModel) {
        guard attacker.currentAP >= 2,
              let attackerNode = unitNodes[attacker.id],
              let targetNode = unitNodes[target.id] else { return }
        
        isAnimating = true
        isSkillMode = false
        clearHighlights()
        
        attacker.currentAP -= 2
        attackerNode.updateStatsDisplay()
        updateHUD()
        
        let dx = target.coord.x - attacker.coord.x
        let dy = target.coord.y - attacker.coord.y
        let pushCoord = GridCoord(x: target.coord.x + dx, y: target.coord.y + dy)
        
        let canPush = gridMap.isWalkable(pushCoord) && !units.contains(where: { $0.isAlive && $0.coord == pushCoord })
        let totalDamage = canPush ? 25 : 45
        
        let originalPos = attackerNode.position
        let targetPos = targetNode.position
        
        attackerNode.run(SKAction.sequence([
            SKAction.move(to: targetPos, duration: 0.11),
            SKAction.run { SoundEngine.shared.play(.meleeHit) },
            SKAction.move(to: originalPos, duration: 0.12)
        ])) { [weak self] in
            guard let self = self else { return }
            
            if !canPush {
                SoundEngine.shared.triggerHaptic(.heavy)
                self.triggerMicroHitstop(duration: 0.045)
            }
            
            target.currentHP = max(0, target.currentHP - totalDamage)
            targetNode.updateStatsDisplay()
            targetNode.playHitFlash()
            self.spawnImpactParticles(at: targetNode.position, color: .cyan)
            self.spawnShockwaveRing(at: targetNode.position, color: .cyan)
            
            let labelText = canPush ? "-\(totalDamage) BASH!" : "-\(totalDamage) SLAM!"
            self.showFloatingText(labelText, color: .cyan, at: targetNode.position, isCrit: true)
            self.shakeScreen(intensity: 7)
            
            if canPush && target.isAlive {
                target.coord = pushCoord
                targetNode.run(SKAction.move(to: self.screenPosition(for: pushCoord), duration: 0.18)) {
                    self.triggerTileEffect(at: pushCoord, for: target)
                    self.finishPlayerSkill(attacker: attacker)
                }
            } else {
                if !target.isAlive {
                    self.handleUnitDefeated(target, killer: attacker)
                }
                self.finishPlayerSkill(attacker: attacker)
            }
        }
    }
    
    private func performIronCleave(attacker: UnitModel) {
        guard attacker.currentAP >= 2, let attackerNode = unitNodes[attacker.id] else { return }
        
        SoundEngine.shared.play(.meleeHit)
        SoundEngine.shared.triggerHaptic(.heavy)
        isAnimating = true
        isSkillMode = false
        clearHighlights()
        
        attacker.currentAP -= 2
        attacker.currentHP = min(attacker.maxHP, attacker.currentHP + 15)
        attackerNode.updateStatsDisplay()
        attackerNode.playHealPulse()
        updateHUD()
        
        let adjacentEnemies = units.filter { $0.isAlive && $0.team == .enemy && $0.coord.manhattanDistance(to: attacker.coord) <= 1 }
        spawnImpactParticles(at: attackerNode.position, color: .cyan)
        spawnShockwaveRing(at: attackerNode.position, color: .cyan)
        showFloatingText("CLEAVE! +15 HP", color: .cyan, at: attackerNode.position, isCrit: true)
        shakeScreen(intensity: 7)
        
        for enemy in adjacentEnemies {
            enemy.currentHP = max(0, enemy.currentHP - attacker.attackDamage)
            if let eNode = unitNodes[enemy.id] {
                eNode.updateStatsDisplay()
                eNode.playHitFlash()
                showFloatingText("-\(attacker.attackDamage)", color: .yellow, at: eNode.position)
            }
            if !enemy.isAlive {
                handleUnitDefeated(enemy, killer: attacker)
            }
        }
        
        run(SKAction.wait(forDuration: 0.28)) { [weak self] in
            self?.finishPlayerSkill(attacker: attacker)
        }
    }
    
    private func performAetherMend(caster: UnitModel, target: UnitModel) {
        guard caster.currentAP >= 2,
              let casterNode = unitNodes[caster.id],
              let targetNode = unitNodes[target.id] else { return }
        
        SoundEngine.shared.play(.heal)
        isAnimating = true
        isSkillMode = false
        clearHighlights()
        
        caster.currentAP -= 2
        casterNode.updateStatsDisplay()
        updateHUD()
        
        let healAmount = 35
        target.currentHP = min(target.maxHP, target.currentHP + healAmount)
        targetNode.updateStatsDisplay()
        targetNode.playHealPulse()
        
        spawnImpactParticles(at: targetNode.position, color: .green)
        spawnShockwaveRing(at: targetNode.position, color: .green)
        showFloatingText("+\(healAmount) HP", color: SKColor(red: 0.2, green: 0.95, blue: 0.5, alpha: 1.0), at: targetNode.position, isCrit: true)
        
        run(SKAction.wait(forDuration: 0.25)) { [weak self] in
            self?.finishPlayerSkill(attacker: caster)
        }
    }
    
    private func performChainBolt(caster: UnitModel, primaryTarget: UnitModel) {
        guard caster.currentAP >= 2,
              let casterNode = unitNodes[caster.id],
              let primaryNode = unitNodes[primaryTarget.id] else { return }
        
        SoundEngine.shared.play(.magicBolt)
        SoundEngine.shared.triggerHaptic(.medium)
        isAnimating = true
        isSkillMode = false
        clearHighlights()
        
        caster.currentAP -= 2
        casterNode.updateStatsDisplay()
        updateHUD()
        
        spawnLightningArc(from: casterNode.position, to: primaryNode.position, color: SKColor(red: 0.82, green: 0.50, blue: 1.0, alpha: 1.0))
        
        let mainDmg = caster.attackDamage + 10
        primaryTarget.currentHP = max(0, primaryTarget.currentHP - mainDmg)
        primaryNode.updateStatsDisplay()
        primaryNode.playHitFlash()
        spawnImpactParticles(at: primaryNode.position, color: .purple)
        showFloatingText("-\(mainDmg) BOLT!", color: SKColor(red: 0.80, green: 0.50, blue: 1.0, alpha: 1.0), at: primaryNode.position, isCrit: true)
        shakeScreen(intensity: 7)
        
        if !primaryTarget.isAlive {
            handleUnitDefeated(primaryTarget, killer: caster)
        } else {
            applyElementalEffect(to: primaryTarget, element: .shock, sourceHero: caster)
        }
        
        if let secondary = units.first(where: { $0.isAlive && $0.team == .enemy && $0.id != primaryTarget.id && $0.coord.manhattanDistance(to: primaryTarget.coord) <= 3 }),
           let secNode = unitNodes[secondary.id] {
            spawnLightningArc(from: primaryNode.position, to: secNode.position, color: .cyan)
            let arcDmg = 25
            secondary.currentHP = max(0, secondary.currentHP - arcDmg)
            secNode.updateStatsDisplay()
            secNode.playHitFlash()
            spawnImpactParticles(at: secNode.position, color: .cyan)
            showFloatingText("-\(arcDmg) ARC!", color: .cyan, at: secNode.position)
            if !secondary.isAlive {
                handleUnitDefeated(secondary, killer: caster)
            } else {
                applyElementalEffect(to: secondary, element: .shock, sourceHero: caster)
            }
        }
        
        run(SKAction.wait(forDuration: 0.3)) { [weak self] in
            self?.finishPlayerSkill(attacker: caster)
        }
    }
    
    // MARK: - Shadowblade Skills (Shadow Blink & Venom Fan)
    private func performShadowBlink(rogue: UnitModel, to destination: GridCoord) {
        guard rogue.currentAP >= 2, let rogueNode = unitNodes[rogue.id] else { return }
        
        SoundEngine.shared.play(.magicBolt)
        SoundEngine.shared.triggerHaptic(.medium)
        isAnimating = true
        isSkillMode = false
        clearHighlights()
        
        rogue.currentAP -= 2
        rogue.coord = destination
        shadowBlinkEmpowerIDs.insert(rogue.id)
        rogueNode.updateStatsDisplay()
        updateHUD()
        
        let startPos = rogueNode.position
        let destPos = screenPosition(for: destination)
        let emerald = SKColor(red: 0.10, green: 0.92, blue: 0.60, alpha: 1.0)
        
        spawnImpactParticles(at: startPos, color: emerald)
        spawnShockwaveRing(at: startPos, color: emerald)
        
        rogueNode.run(SKAction.sequence([
            SKAction.fadeAlpha(to: 0.15, duration: 0.08),
            SKAction.move(to: destPos, duration: 0.04),
            SKAction.fadeAlpha(to: 1.0, duration: 0.08)
        ])) { [weak self] in
            guard let self = self else { return }
            self.spawnImpactParticles(at: destPos, color: emerald)
            self.spawnShockwaveRing(at: destPos, color: emerald)
            self.showFloatingText("BLINK! +12 & POISON", color: emerald, at: destPos, isCrit: true)
            self.triggerTileEffect(at: destination, for: rogue)
            self.finishPlayerSkill(attacker: rogue)
        }
    }
    
    private func performVenomFan(rogue: UnitModel) {
        guard rogue.currentAP >= 2, let rogueNode = unitNodes[rogue.id] else { return }
        
        SoundEngine.shared.play(.meleeHit)
        SoundEngine.shared.triggerHaptic(.medium)
        isAnimating = true
        isSkillMode = false
        clearHighlights()
        
        rogue.currentAP -= 2
        rogueNode.updateStatsDisplay()
        updateHUD()
        
        let emerald = SKColor(red: 0.10, green: 0.92, blue: 0.60, alpha: 1.0)
        let targets = units.filter { $0.isAlive && $0.team == .enemy && $0.coord.manhattanDistance(to: rogue.coord) <= 2 }
        let fanDmg = max(15, rogue.attackDamage - 6)
        
        spawnShockwaveRing(at: rogueNode.position, color: emerald)
        showFloatingText("VENOM FAN!", color: emerald, at: rogueNode.position, isCrit: true)
        shakeScreen(intensity: 6)
        
        for enemy in targets {
            enemy.currentHP = max(0, enemy.currentHP - fanDmg)
            if let eNode = unitNodes[enemy.id] {
                eNode.updateStatsDisplay()
                eNode.playHitFlash()
                spawnImpactParticles(at: eNode.position, color: emerald)
                showFloatingText("-\(fanDmg)", color: emerald, at: eNode.position)
            }
            if !enemy.isAlive {
                handleUnitDefeated(enemy, killer: rogue)
            } else {
                applyElementalEffect(to: enemy, element: .poison, sourceHero: rogue)
            }
        }
        
        run(SKAction.wait(forDuration: 0.28)) { [weak self] in
            self?.finishPlayerSkill(attacker: rogue)
        }
    }
    
    private func finishPlayerSkill(attacker: UnitModel) {
        isAnimating = false
        updateEnemyThreatIndicators()
        if checkWinOrLoseCondition() { return }
        if attacker.isAlive {
            selectUnit(attacker)
        } else {
            clearSelection()
        }
    }
    
    // MARK: - Enemy Turn, Elemental DoT & Boss Telegraphed Slam
    private func executeEnemyTurn() {
        lastMoveSnapshot = nil
        clearSelection()
        currentPhase = .enemyTurn
        
        for enemy in units where enemy.team == .enemy && enemy.isAlive && enemy.poisonTurns > 0 {
            enemy.poisonTurns -= 1
            enemy.currentHP = max(0, enemy.currentHP - 12)
            if let eNode = unitNodes[enemy.id] {
                eNode.updateStatsDisplay()
                eNode.playHitFlash()
                showFloatingText("☠ -12 POISON", color: SKColor(red: 0.18, green: 0.95, blue: 0.62, alpha: 1.0), at: eNode.position)
            }
            if !enemy.isAlive {
                handleUnitDefeated(enemy)
            }
        }
        if checkWinOrLoseCondition() { return }
        
        if !bossTelegraphCoords.isEmpty {
            SoundEngine.shared.play(.trapDamage)
            SoundEngine.shared.triggerHaptic(.heavy)
            triggerMicroHitstop(duration: 0.05)
            shakeScreen(intensity: 10)
            for c in bossTelegraphCoords {
                let pos = screenPosition(for: c)
                spawnImpactParticles(at: pos, color: .red)
                spawnShockwaveRing(at: pos, color: .orange)
                if let hero = units.first(where: { $0.isAlive && $0.team == .player && $0.coord == c }),
                   let hNode = unitNodes[hero.id] {
                    hero.currentHP = max(0, hero.currentHP - 35)
                    hNode.updateStatsDisplay()
                    hNode.playHitFlash()
                    showFloatingText("SLAM -35!", color: .red, at: hNode.position, isCrit: true)
                    if !hero.isAlive {
                        handleUnitDefeated(hero)
                    }
                }
            }
            bossTelegraphCoords.removeAll()
            clearHighlights()
            if checkWinOrLoseCondition() { return }
        }
        
        let aliveEnemies = units.filter { $0.team == .enemy && $0.isAlive }
        for enemy in aliveEnemies {
            let baseAP = enemy.unitClass == .shadowAssassin ? 4 : 3
            if enemy.shockTurns > 0 {
                enemy.shockTurns -= 1
                enemy.currentAP = max(1, baseAP - 1)
                unitNodes[enemy.id]?.updateStatsDisplay()
            } else {
                enemy.currentAP = baseAP
            }
        }
        
        processNextEnemy(index: 0, enemies: aliveEnemies)
    }
    
    private func processNextEnemy(index: Int, enemies: [UnitModel]) {
        if checkWinOrLoseCondition() { return }
        
        guard index < enemies.count else {
            if let boss = units.first(where: { $0.isAlive && $0.unitClass == .golemBoss }) {
                var dangerSet: Set<GridCoord> = []
                for hero in units where hero.isAlive && hero.team == .player {
                    dangerSet.insert(hero.coord)
                    let neighbors = [
                        GridCoord(x: hero.coord.x + 1, y: hero.coord.y),
                        GridCoord(x: hero.coord.x - 1, y: hero.coord.y)
                    ].filter { gridMap.isWalkable($0) }
                    if let extra = neighbors.randomElement() {
                        dangerSet.insert(extra)
                    }
                }
                bossTelegraphCoords = dangerSet
                if let bPos = unitNodes[boss.id]?.position {
                    showFloatingText("OVERLORD CHARGING SLAM!", color: .orange, at: bPos, isCrit: true)
                }
            }
            
            run(SKAction.wait(forDuration: 0.35)) { [weak self] in
                self?.startPlayerTurn()
            }
            return
        }
        
        let enemy = enemies[index]
        guard enemy.isAlive else {
            processNextEnemy(index: index + 1, enemies: enemies)
            return
        }
        
        run(SKAction.wait(forDuration: 0.32)) { [weak self] in
            guard let self = self else { return }
            let decision = EnemyAI.decideAction(for: enemy, allUnits: self.units, grid: self.gridMap)
            
            let nextStep = {
                self.processNextEnemy(index: index + 1, enemies: enemies)
            }
            
            if let dest = decision.moveDestination {
                let cost = enemy.coord.manhattanDistance(to: dest)
                self.moveUnit(enemy, to: dest, apCost: max(1, cost)) {
                    if let target = decision.attackTarget, enemy.isAlive, target.isAlive {
                        self.performAttack(attacker: enemy, target: target, completion: nextStep)
                    } else {
                        nextStep()
                    }
                }
            } else if let target = decision.attackTarget, target.isAlive {
                self.performAttack(attacker: enemy, target: target, completion: nextStep)
            } else {
                nextStep()
            }
        }
    }
    
    private func startPlayerTurn() {
        totalTurns += 1
        lastMoveSnapshot = nil
        clearHighlights()
        for player in units where player.isAlive && player.team == .player {
            let previousAP = player.currentAP
            player.regenerateTurnAP()
            
            if let node = unitNodes[player.id] {
                node.updateStatsDisplay()
                let gained = player.currentAP - previousAP
                let msg = previousAP > 0 ? "+\(gained) AP (BANKED!)" : "+\(gained) AP"
                showFloatingText(msg, color: previousAP > 0 ? .yellow : .cyan, at: node.position)
            }
        }
        updateEnemyThreatIndicators()
        currentPhase = .playerTurn
    }
    
    private func spawnImpactParticles(at position: CGPoint, color: SKColor) {
        for _ in 0..<10 {
            let spark = SKShapeNode(circleOfRadius: 3.5)
            spark.fillColor = color
            spark.strokeColor = .clear
            spark.position = position
            spark.zPosition = 25
            addChild(spark)
            
            let angle = CGFloat.random(in: 0...(2 * .pi))
            let dist = CGFloat.random(in: 20...42)
            let move = SKAction.moveBy(x: cos(angle) * dist, y: sin(angle) * dist, duration: 0.28)
            move.timingMode = .easeOut
            spark.run(SKAction.sequence([SKAction.group([move, SKAction.fadeOut(withDuration: 0.28)]), SKAction.removeFromParent()]))
        }
    }
    
    private func showFloatingText(_ text: String, color: SKColor, at position: CGPoint, isCrit: Bool = false) {
        let label = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        label.text = text
        label.fontSize = isCrit ? 16.5 : 14
        label.fontColor = color
        label.position = CGPoint(x: position.x, y: position.y + 20)
        label.zPosition = 30
        label.setScale(isCrit ? 0.6 : 0.85)
        addChild(label)
        
        let pop = SKAction.scale(to: isCrit ? 1.15 : 1.0, duration: 0.12)
        let settle = SKAction.scale(to: 1.0, duration: 0.08)
        let floatUp = SKAction.moveBy(x: 0, y: 28, duration: 0.62)
        label.run(SKAction.sequence([
            SKAction.group([SKAction.sequence([pop, settle]), floatUp, SKAction.fadeOut(withDuration: 0.62)]),
            SKAction.removeFromParent()
        ]))
    }
    
    private func shakeScreen(intensity: CGFloat = 5) {
        let left = SKAction.moveBy(x: -intensity, y: 0, duration: 0.035)
        let right = SKAction.moveBy(x: intensity * 2, y: 0, duration: 0.035)
        let center = SKAction.moveBy(x: -intensity, y: 0, duration: 0.035)
        self.run(SKAction.sequence([left, right, center]))
    }
    
    private func checkWinOrLoseCondition() -> Bool {
        if !units.contains(where: { $0.team == .enemy && $0.isAlive }) {
            SoundEngine.shared.play(.victory)
            bossTelegraphCoords.removeAll()
            clearHighlights()
            
            if currentFloor == maxFloors {
                finalRunRank = computeFinalRunRank()
                RunStatsManager.shared.recordDungeonClear(isOverdrive: isOverdriveMode, rank: finalRunRank)
                RunSaveManager.shared.clearSavedRun()
            }
            
            for hero in units where hero.team == .player && hero.isAlive {
                awardXP(to: hero, amount: 50)
            }
            currentPhase = .victory
            clearSelection()
            return true
        }
        if !units.contains(where: { $0.team == .player && $0.isAlive }) {
            SoundEngine.shared.play(.defeat)
            RunSaveManager.shared.clearSavedRun()
            currentPhase = .defeat
            clearSelection()
            return true
        }
        return false
    }
    
    private func clearSelection() {
        selectedUnit = nil
        inspectedEnemy = nil
        isSkillMode = false
        previewMoveCoord = nil
        pathPreviewLine.path = nil
        reachableTiles.removeAll()
        actionTargetCoords.removeAll()
        clearHighlights()
    }
    
    private func clearHighlights() {
        for (coord, node) in tileNodes {
            applyBaseTileVisual(node, at: coord)
        }
    }
}
