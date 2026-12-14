import SpriteKit
import UIKit

extension GameScene {
    /// Memasang frame_corner di 4 sudut papan grid.
    func applyBoardCornerFrames(boardOrigin: CGPoint, boardSize: CGSize, cornerSize: CGFloat = 22) {
        childNode(withName: "board_corner_frames")?.removeFromParent()

        guard let tex = AetherAssetHelper.texture(named: "frame_corner") else { return }

        let holder = SKNode()
        holder.name = "board_corner_frames"
        holder.zPosition = 3

        let halfW = cornerSize * 0.5
        let halfH = cornerSize * 0.5

        let corners: [(CGPoint, CGFloat)] = [
            (CGPoint(x: boardOrigin.x + halfW, y: boardOrigin.y + boardSize.height - halfH), 0),
            (CGPoint(x: boardOrigin.x + boardSize.width - halfW, y: boardOrigin.y + boardSize.height - halfH), -.pi / 2),
            (CGPoint(x: boardOrigin.x + boardSize.width - halfW, y: boardOrigin.y + halfH), .pi),
            (CGPoint(x: boardOrigin.x + halfW, y: boardOrigin.y + halfH), .pi / 2)
        ]

        for (pos, angle) in corners {
            let corner = SKSpriteNode(texture: tex, size: CGSize(width: cornerSize, height: cornerSize))
            corner.position = pos
            corner.zRotation = angle
            holder.addChild(corner)
        }

        addChild(holder)
    }
}

final class GameScene: SKScene {
    private struct MoveSnapshot {
        let unitID: UUID
        let fromCoord: GridCoord
        let restoredAP: Int
    }
    
    private struct ActiveEnemyIntent {
        let enemyID: UUID
        let indexNumber: Int
        var targetCoords: [GridCoord]
        var damage: Int
        let isAoE: Bool
    }
    
    private enum ElementalTag {
        case shock
        case poison
    }
    
    var selectedPartyClasses: [UnitClass] = [.vanguard, .chronomancer]
    var isOverdriveMode: Bool = false
    var restoredSaveState: SavedRunState?
    
    private var activeSynergy: DuoSynergy = .tacticalSquad
    private var activeRelics: [RunRelic] = []
    private var shadowBlinkEmpowerIDs: Set<UUID> = []
    private var flankingRefundUsedIDs: Set<UUID> = []
    private var shadowWarpRefundUsed: Bool = false
    private var enemyIntents: [UUID: ActiveEnemyIntent] = [:]
    private var spawnPortals: [GridCoord: SKNode] = [:]
    private var hasBossEnraged: Bool = false
    private var isStartingRelicDraft: Bool = false
    
    // Run Telemetry for Victory Summary
    private var totalTurns: Int = 1
    private var friendlyFireCount: Int = 0
    private var resonanceCount: Int = 0
    private var heroDamageDealt: [UUID: Int] = [:]
    private var finalRunRank: String = "A"
    
    private var gridMap = GridMap(columns: 6, rows: 6)
    private var tileNodes: [GridCoord: TileNode] = [:]
    
    private var units: [UnitModel] = []
    private var unitNodes: [UUID: UnitNode] = [:]
    
    private var tileSize: CGFloat = 50.0
    private var gridOrigin: CGPoint = .zero
    
    private var currentFloor: Int = 1
    private let maxFloors: Int = 5
    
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
    private var crtOverlayNode: SKSpriteNode?
    private var isCRTEnabled: Bool = true
    
    // Top Header & Telemetry Strip UI
    private let floorLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let phaseLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private var floorProgressPips: [SKShapeNode] = []
    private let telemetrySynergyLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let telemetryRelicLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let menuButton = SKShapeNode.retroPanel(
        size: CGSize(width: 68, height: 30),
        fillColor: SKColor(red: 0.14, green: 0.18, blue: 0.28, alpha: 1.0),
        borderColor: SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 0.9),
        innerBorder: false
    )
    
    // Bottom Tactical Inspector Card UI
    private var inspectorCard = SKShapeNode()
    private var inspectorCardWidth: CGFloat = 320
    private let inspectorCardHeight: CGFloat = 120
    private var portraitFrame = SKShapeNode()
    private let portraitSprite = SKSpriteNode()
    private let unitTitleLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let unitStatsLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let skillDescLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private var hudApPips: [SKShapeNode] = []
    
    private let skill1Tab = SKShapeNode(rectOf: CGSize(width: 72, height: 20))
    private let skill2Tab = SKShapeNode(rectOf: CGSize(width: 72, height: 20))
    
    private let skillButton = SKShapeNode.retroPanel(
        size: CGSize(width: 156, height: 40),
        fillColor: SKColor(red: 0.22, green: 0.16, blue: 0.34, alpha: 1.0),
        borderColor: SKColor(red: 0.78, green: 0.55, blue: 1.0, alpha: 1.0)
    )
    private let skillButtonLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    
    private let actionButton = SKShapeNode.retroPanel(
        size: CGSize(width: 156, height: 40),
        fillColor: SKColor(red: 0.14, green: 0.22, blue: 0.34, alpha: 1.0),
        borderColor: SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 1.0)
    )
    private let actionButtonLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    
    // Overlays
    private let pauseOverlay = SKNode()
    private let soundToggleLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let crtToggleLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let levelUpOverlay = SKNode()
    private var unitPendingUpgrade: UnitModel?
    private let relicOverlay = SKNode()
    private var offeredRelics: [RunRelic] = []
    private let summaryOverlay = SKNode()
    private var guideOverlay: TacticalGuideNode?
    
    override func didMove(to view: SKView) {
        backgroundColor = SKColor(red: 0.05, green: 0.06, blue: 0.10, alpha: 1.0)
        calculateGridMetrics()
        setupArenaBackdrop()
        
        applyBoardCornerFrames(
            boardOrigin: gridOrigin,
            boardSize: CGSize(
                width: tileSize * CGFloat(gridMap.columns),
                height: tileSize * CGFloat(gridMap.rows)
            )
        )

        setupPathPreviewNode()
        setupHUD()
        setupPauseOverlay()
        setupCRTOverlay()
        
        if let saved = restoredSaveState {
            resumeFromSavedRun(saved)
        } else {
            startNewRun()
        }
    }
    
    private func setupArenaBackdrop() {
        let boardW = tileSize * CGFloat(gridMap.columns) + 10
        let boardH = tileSize * CGFloat(gridMap.rows) + 10
        let arenaFrame = SKShapeNode.retroPanel(
            size: CGSize(width: boardW, height: boardH),
            fillColor: SKColor(red: 0.06, green: 0.08, blue: 0.13, alpha: 1.0),
            borderColor: SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 0.32)
        )
        arenaFrame.position = CGPoint(
            x: gridOrigin.x + (tileSize * CGFloat(gridMap.columns)) / 2,
            y: gridOrigin.y + (tileSize * CGFloat(gridMap.rows)) / 2
        )
        arenaFrame.zPosition = 0
        addChild(arenaFrame)
    }
    
    private func setupCRTOverlay() {
        let renderer = UIGraphicsImageRenderer(size: size)
        let img = renderer.image { ctx in
            UIColor(white: 0.0, alpha: 0.07).setFill()
            var y: CGFloat = 0
            while y < size.height {
                ctx.fill(CGRect(x: 0, y: y, width: size.width, height: 1.0))
                y += 3.5
            }
        }
        let tex = SKTexture(image: img)
        let crt = SKSpriteNode(texture: tex, size: size)
        crt.position = CGPoint(x: size.width / 2, y: size.height / 2)
        crt.zPosition = 95
        crt.isUserInteractionEnabled = false
        addChild(crt)
        crtOverlayNode = crt
    }
    
    private func calculateGridMetrics() {
        let padding: CGFloat = 32.0
        let availableWidth = size.width - (padding * 2)
        tileSize = floor(availableWidth / CGFloat(gridMap.columns))
        
        let totalGridWidth = tileSize * CGFloat(gridMap.columns)
        let totalGridHeight = tileSize * CGFloat(gridMap.rows)
        
        gridOrigin = CGPoint(
            x: (size.width - totalGridWidth) / 2.0,
            y: (size.height - totalGridHeight) / 2.0 + 26
        )
    }

    private func setupPathPreviewNode() {
        pathPreviewLine.strokeColor = SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 0.95)
        pathPreviewLine.lineWidth = 3.5
        pathPreviewLine.zPosition = 5
        addChild(pathPreviewLine)
    }
    
    private func setupHUD() {
        let gridTopY = gridOrigin.y + (tileSize * CGFloat(gridMap.rows))
        let headerWidth = tileSize * CGFloat(gridMap.columns)
        inspectorCardWidth = headerWidth
        
        // Top Telemetry Strip (Synergy + Relics)
        let telemetryY = gridTopY + 74
        let telemetryStrip = SKShapeNode.retroPanel(
            size: CGSize(width: headerWidth, height: 24),
            fillColor: SKColor(red: 0.07, green: 0.09, blue: 0.15, alpha: 1.0),
            borderColor: SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 0.55),
            innerBorder: false
        )
        telemetryStrip.position = CGPoint(x: size.width / 2, y: telemetryY)
        telemetryStrip.zPosition = 20
        telemetryStrip.name = "telemetryStrip"
        addChild(telemetryStrip)
        
        telemetrySynergyLabel.fontSize = 8.4
        telemetrySynergyLabel.fontColor = SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 1.0)
        telemetrySynergyLabel.horizontalAlignmentMode = .left
        telemetrySynergyLabel.verticalAlignmentMode = .center
        telemetrySynergyLabel.position = CGPoint(x: -headerWidth / 2 + 10, y: 0)
        telemetrySynergyLabel.zPosition = 2
        telemetrySynergyLabel.name = "telemetryStrip"
        telemetryStrip.addChild(telemetrySynergyLabel)
        
        telemetryRelicLabel.fontSize = 8.4
        telemetryRelicLabel.fontColor = SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
        telemetryRelicLabel.horizontalAlignmentMode = .right
        telemetryRelicLabel.verticalAlignmentMode = .center
        telemetryRelicLabel.position = CGPoint(x: headerWidth / 2 - 10, y: 0)
        telemetryRelicLabel.zPosition = 2
        telemetryRelicLabel.name = "telemetryStrip"
        telemetryStrip.addChild(telemetryRelicLabel)
        
        // Main Top Header Card
        let headerY = gridTopY + 34
        let headerCard = SKShapeNode.retroPanel(
            size: CGSize(width: headerWidth, height: 50),
            fillColor: SKColor(red: 0.08, green: 0.10, blue: 0.16, alpha: 1.0),
            borderColor: SKColor(white: 1.0, alpha: 0.35)
        )
        headerCard.position = CGPoint(x: size.width / 2, y: headerY)
        headerCard.zPosition = 20
        addChild(headerCard)
        
        floorLabel.fontSize = 9.5
        floorLabel.fontColor = SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
        floorLabel.horizontalAlignmentMode = .left
        floorLabel.position = CGPoint(x: -headerWidth / 2 + 12, y: 7)
        floorLabel.zPosition = 2
        headerCard.addChild(floorLabel)
        
        phaseLabel.fontSize = 14.5
        phaseLabel.horizontalAlignmentMode = .left
        phaseLabel.position = CGPoint(x: -headerWidth / 2 + 12, y: -14)
        phaseLabel.zPosition = 2
        headerCard.addChild(phaseLabel)
        
        // 5-Floor Progress Track
        floorProgressPips.removeAll()
        for f in 1...maxFloors {
            let pipW: CGFloat = f == maxFloors ? 14 : 11
            let pip = SKShapeNode(rectOf: CGSize(width: pipW, height: 7))
            pip.position = CGPoint(x: headerWidth / 2 - 154 + CGFloat(f - 1) * 16, y: -10)
            pip.lineWidth = 1.0
            pip.strokeColor = .white
            pip.zPosition = 2
            headerCard.addChild(pip)
            floorProgressPips.append(pip)
        }
        
        menuButton.position = CGPoint(x: headerWidth / 2 - 44, y: 0)
        menuButton.zPosition = 2
        menuButton.name = "menuButton"
        headerCard.addChild(menuButton)
        
        let menuLabel = SKLabelNode(fontNamed: "Menlo-Bold")
        menuLabel.text = "MENU"
        menuLabel.fontSize = 11
        menuLabel.fontColor = .white
        menuLabel.verticalAlignmentMode = .center
        menuLabel.name = "menuButton"
        menuButton.addChild(menuLabel)
        
        // Bottom Tactical Inspector Card
        let cardY = gridOrigin.y - 68
        inspectorCard = SKShapeNode.retroPanel(
            size: CGSize(width: headerWidth, height: inspectorCardHeight),
            fillColor: SKColor(red: 0.08, green: 0.10, blue: 0.16, alpha: 1.0),
            borderColor: SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 0.75)
        )
        inspectorCard.position = CGPoint(x: size.width / 2, y: cardY)
        inspectorCard.zPosition = 20
        addChild(inspectorCard)
        
        // Unit Mini-Portrait Frame inside Inspector Card
        portraitFrame = SKShapeNode.retroPanel(
            size: CGSize(width: 40, height: 40),
            fillColor: SKColor(red: 0.05, green: 0.07, blue: 0.12, alpha: 1.0),
            borderColor: SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 0.85),
            innerBorder: false
        )
        portraitFrame.position = CGPoint(x: -headerWidth / 2 + 30, y: inspectorCardHeight / 2 - 30)
        portraitFrame.zPosition = 2
        portraitFrame.isHidden = true
        portraitSprite.size = CGSize(width: 32, height: 32)
        portraitSprite.zPosition = 2
        portraitFrame.addChild(portraitSprite)
        inspectorCard.addChild(portraitFrame)
        
        unitTitleLabel.fontSize = 11.5
        unitTitleLabel.fontColor = .white
        unitTitleLabel.horizontalAlignmentMode = .left
        unitTitleLabel.position = CGPoint(x: -headerWidth / 2 + 12, y: inspectorCardHeight / 2 - 20)
        unitTitleLabel.zPosition = 2
        inspectorCard.addChild(unitTitleLabel)
        
        unitStatsLabel.fontSize = 9.6
        unitStatsLabel.fontColor = SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 1.0)
        unitStatsLabel.horizontalAlignmentMode = .left
        unitStatsLabel.position = CGPoint(x: -headerWidth / 2 + 12, y: inspectorCardHeight / 2 - 36)
        unitStatsLabel.zPosition = 2
        inspectorCard.addChild(unitStatsLabel)
        
        for i in 0..<5 {
            let pip = SKShapeNode(rectOf: CGSize(width: 11, height: 8))
            pip.position = CGPoint(x: headerWidth / 2 - 78 + CGFloat(i) * 15, y: inspectorCardHeight / 2 - 17)
            pip.lineWidth = 1.0
            pip.strokeColor = .white
            pip.zPosition = 2
            inspectorCard.addChild(pip)
            hudApPips.append(pip)
        }
        
        setupSkillTab(skill1Tab, text: "SKILL 1", name: "skill1Tab", xPos: -headerWidth / 2 + 48, yPos: inspectorCardHeight / 2 - 56)
        setupSkillTab(skill2Tab, text: "SKILL 2", name: "skill2Tab", xPos: -headerWidth / 2 + 126, yPos: inspectorCardHeight / 2 - 56)
        
        skillDescLabel.fontSize = 9.8
        skillDescLabel.fontColor = SKColor(white: 0.90, alpha: 1.0)
        skillDescLabel.numberOfLines = 2
        skillDescLabel.preferredMaxLayoutWidth = headerWidth - 24
        skillDescLabel.horizontalAlignmentMode = .left
        skillDescLabel.verticalAlignmentMode = .top
        skillDescLabel.position = CGPoint(x: -headerWidth / 2 + 12, y: inspectorCardHeight / 2 - 71)
        skillDescLabel.zPosition = 2
        inspectorCard.addChild(skillDescLabel)
        
        let buttonsY = cardY - inspectorCardHeight / 2 - 28
        
        skillButton.position = CGPoint(x: size.width / 2 - 84, y: buttonsY)
        skillButton.zPosition = 20
        skillButton.name = "skillButton"
        
        skillButtonLabel.fontSize = 11
        skillButtonLabel.fontColor = .white
        skillButtonLabel.verticalAlignmentMode = .center
        skillButtonLabel.zPosition = 2
        skillButtonLabel.name = "skillButton"
        skillButton.addChild(skillButtonLabel)
        addChild(skillButton)
        
        actionButton.position = CGPoint(x: size.width / 2 + 84, y: buttonsY)
        actionButton.zPosition = 20
        actionButton.name = "actionButton"
        
        actionButtonLabel.fontSize = 11.5
        actionButtonLabel.fontColor = .white
        actionButtonLabel.verticalAlignmentMode = .center
        actionButtonLabel.zPosition = 2
        actionButtonLabel.name = "actionButton"
        actionButton.addChild(actionButtonLabel)
        addChild(actionButton)
        layoutActionButtons(buttonsY: buttonsY)
    }
    
    private func layoutActionButtons(buttonsY: CGFloat) {
        let singleButton = skillButton.isHidden
        actionButton.position = CGPoint(
            x: singleButton ? size.width / 2 : size.width / 2 + 84,
            y: buttonsY
        )
        skillButton.position = CGPoint(x: size.width / 2 - 84, y: buttonsY)
    }
    
    private func setupSkillTab(_ tab: SKShapeNode, text: String, name: String, xPos: CGFloat, yPos: CGFloat) {
        tab.lineWidth = 1.2
        tab.position = CGPoint(x: xPos, y: yPos)
        tab.zPosition = 2
        tab.name = name
        tab.isHidden = true
        
        let lbl = SKLabelNode(fontNamed: "Menlo-Bold")
        lbl.text = text
        lbl.fontSize = 9.5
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
        dim.fillColor = SKColor(white: 0.0, alpha: 0.85)
        dim.strokeColor = .clear
        dim.position = CGPoint(x: size.width / 2, y: size.height / 2)
        pauseOverlay.addChild(dim)
        
        let modal = SKShapeNode.retroPanel(
            size: CGSize(width: 264, height: 398),
            fillColor: SKColor(red: 0.08, green: 0.10, blue: 0.16, alpha: 1.0),
            borderColor: SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 1.0)
        )
        modal.position = CGPoint(x: size.width / 2, y: size.height / 2)
        modal.name = "modalCard"
        pauseOverlay.addChild(modal)
        
        let title = SKLabelNode(fontNamed: "Menlo-Bold")
        title.text = "== PAUSE MENU =="
        title.fontSize = 16
        title.fontColor = .white
        title.position = CGPoint(x: 0, y: 162)
        title.zPosition = 2
        modal.addChild(title)
        
        let items: [(String, String, CGFloat, SKColor)] = [
            ("RESUME QUEST", "resumeBtn", 112, SKColor(red: 0.0, green: 0.62, blue: 0.88, alpha: 1.0)),
            ("FIELD GUIDE (?)", "guideMenuBtn", 62, SKColor(red: 0.18, green: 0.26, blue: 0.36, alpha: 1.0)),
            ("CHIPTUNE: ON", "soundBtn", 12, SKColor(red: 0.14, green: 0.22, blue: 0.32, alpha: 1.0)),
            ("CRT FILTER: ON", "crtBtn", -38, SKColor(red: 0.14, green: 0.22, blue: 0.32, alpha: 1.0)),
            ("RESTART RUN", "restartRunBtn", -88, SKColor(red: 0.18, green: 0.20, blue: 0.28, alpha: 1.0)),
            ("SAVE & TITLE", "homeBtn", -138, SKColor(red: 0.45, green: 0.14, blue: 0.18, alpha: 1.0))
        ]
        
        for (label, name, yPos, color) in items {
            let btn = SKShapeNode.retroPanel(
                size: CGSize(width: 210, height: 36),
                fillColor: color,
                borderColor: .white,
                innerBorder: false
            )
            btn.position = CGPoint(x: 0, y: yPos)
            btn.zPosition = 2
            btn.name = name
            
            let txt: SKLabelNode
            if name == "soundBtn" {
                txt = soundToggleLabel
            } else if name == "crtBtn" {
                txt = crtToggleLabel
            } else {
                txt = SKLabelNode(fontNamed: "Menlo-Bold")
            }
            txt.text = label
            txt.fontSize = 11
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
        
        summaryOverlay.zPosition = 80
        summaryOverlay.isHidden = true
        addChild(summaryOverlay)
    }
    
    private func presentOverlayWithSpring(_ overlay: SKNode, modal: SKNode? = nil) {
        overlay.isHidden = false
        overlay.alpha = 0
        overlay.run(SKAction.fadeIn(withDuration: 0.14))
        if let target = modal ?? overlay.childNode(withName: "modalCard") {
            target.setScale(0.88)
            target.run(SKAction.sequence([
                SKAction.scale(to: 1.02, duration: 0.11),
                SKAction.scale(to: 1.0, duration: 0.07)
            ]))
        }
    }
    
    // MARK: - Persistence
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
                hasUnlockedPassive: $0.hasUnlockedPassive,
                hasUnlockedMastery: $0.hasUnlockedMastery
            )
        }
        
        let state = SavedRunState(
            currentFloor: currentFloor,
            totalTurns: totalTurns,
            isOverdrive: isOverdriveMode,
            activeRelicRaws: activeRelics.map { $0.rawValue },
            heroes: heroSnapshots,
            savedGrid: gridMap
        )
        RunSaveManager.shared.saveRun(state)
    }
    
    private func resumeFromSavedRun(_ saved: SavedRunState) {
        currentFloor = saved.currentFloor
        totalTurns = saved.totalTurns
        friendlyFireCount = 0
        resonanceCount = 0
        heroDamageDealt.removeAll()
        isOverdriveMode = saved.isOverdrive
        activeRelics = saved.activeRelicRaws.compactMap { RunRelic(rawValue: $0) }
        shadowBlinkEmpowerIDs.removeAll()
        flankingRefundUsedIDs.removeAll()
        shadowWarpRefundUsed = false
        enemyIntents.removeAll()
        units.removeAll()
        
        var loadedClasses: [UnitClass] = []
        for (idx, hData) in saved.heroes.enumerated() {
            let uClass = UnitClass(rawValue: hData.unitClassRaw) ?? .vanguard
            loadedClasses.append(uClass)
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
            hero.hasUnlockedMastery = hData.hasUnlockedMastery ?? false
            units.append(hero)
        }
        activeSynergy = DuoSynergy.resolve(for: loadedClasses)
        
        setupFloor(currentFloor, existingMap: saved.savedGrid)
    }
    
    private func recordHeroDamage(_ hero: UnitModel, amount: Int) {
        guard hero.team == .player, amount > 0 else { return }
        heroDamageDealt[hero.id, default: 0] += amount
    }
    
    private func triggerMicroHitstop(duration: TimeInterval = 0.045) {
        self.speed = 0.05
        DispatchQueue.main.asyncAfter(deadline: .now() + duration) { [weak self] in
            self?.speed = 1.0
        }
    }
    
    private func triggerScreenFlash(color: SKColor, duration: TimeInterval = 0.18) {
        let flash = SKShapeNode(rectOf: size)
        flash.fillColor = color
        flash.strokeColor = .clear
        flash.position = CGPoint(x: size.width / 2, y: size.height / 2)
        flash.zPosition = 55
        addChild(flash)
        flash.run(SKAction.sequence([
            SKAction.fadeOut(withDuration: duration),
            SKAction.removeFromParent()
        ]))
    }
    
    // MARK: - Run Victory Summary Chronicle
    private func showRunSummaryOverlay() {
        summaryOverlay.removeAllChildren()
        
        let dim = SKShapeNode(rectOf: size)
        dim.fillColor = SKColor(white: 0.0, alpha: 0.88)
        dim.strokeColor = .clear
        dim.position = CGPoint(x: size.width / 2, y: size.height / 2)
        summaryOverlay.addChild(dim)
        
        let cardW = size.width - 42
        let cardH: CGFloat = 330
        let modal = SKShapeNode.retroPanel(
            size: CGSize(width: cardW, height: cardH),
            fillColor: SKColor(red: 0.08, green: 0.10, blue: 0.16, alpha: 1.0),
            borderColor: SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
        )
        modal.position = CGPoint(x: size.width / 2, y: size.height / 2)
        summaryOverlay.addChild(modal)
        
        let header = SKLabelNode(fontNamed: "Menlo-Bold")
        header.text = "== VICTORY CHRONICLE =="
        header.fontSize = 14
        header.fontColor = SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
        header.position = CGPoint(x: 0, y: cardH / 2 - 34)
        header.zPosition = 2
        modal.addChild(header)
        
        let odTag = isOverdriveMode ? " [OVERDRIVE]" : ""
        let rankLbl = SKLabelNode(fontNamed: "Menlo-Bold")
        rankLbl.text = "FINAL RANK: \(finalRunRank)\(odTag)"
        rankLbl.fontSize = 13
        rankLbl.fontColor = SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 1.0)
        rankLbl.position = CGPoint(x: 0, y: cardH / 2 - 60)
        rankLbl.zPosition = 2
        modal.addChild(rankLbl)
        
        let heroes = units.filter { $0.team == .player }
        let mvp = heroes.max(by: { heroDamageDealt[$0.id, default: 0] < heroDamageDealt[$1.id, default: 0] })
        let mvpText = mvp != nil
            ? "\(mvp!.name.uppercased()) (\(heroDamageDealt[mvp!.id, default: 0]) DMG)"
            : "SQUAD"
        
        let rows: [(String, String)] = [
            ("DUO SYNERGY", activeSynergy.rawValue),
            ("MVP HERO", mvpText),
            ("TOTAL TURNS", "\(totalTurns) TURNS"),
            ("FRIENDLY FIRE", "\(friendlyFireCount) TRIGGERS"),
            ("RESONANCES", "\(resonanceCount) DETONATED")
        ]
        
        for (idx, row) in rows.enumerated() {
            let yPos = cardH / 2 - 98 - CGFloat(idx) * 28
            let kLbl = SKLabelNode(fontNamed: "Menlo-Bold")
            kLbl.text = row.0 + ":"
            kLbl.fontSize = 10.5
            kLbl.fontColor = SKColor(white: 0.78, alpha: 1.0)
            kLbl.horizontalAlignmentMode = .left
            kLbl.position = CGPoint(x: -cardW / 2 + 22, y: yPos)
            kLbl.zPosition = 2
            modal.addChild(kLbl)
            
            let vLbl = SKLabelNode(fontNamed: "Menlo-Bold")
            vLbl.text = row.1
            vLbl.fontSize = 10.5
            vLbl.fontColor = .white
            vLbl.horizontalAlignmentMode = .right
            vLbl.position = CGPoint(x: cardW / 2 - 22, y: yPos)
            vLbl.zPosition = 2
            modal.addChild(vLbl)
        }
        
        let closeBtn = SKShapeNode.retroPanel(
            size: CGSize(width: 220, height: 40),
            fillColor: SKColor(red: 0.0, green: 0.62, blue: 0.88, alpha: 1.0),
            borderColor: .white,
            innerBorder: false
        )
        closeBtn.position = CGPoint(x: 0, y: -cardH / 2 + 42)
        closeBtn.zPosition = 2
        closeBtn.name = "summaryTitleBtn"
        
        let btnTxt = SKLabelNode(fontNamed: "Menlo-Bold")
        btnTxt.text = "▶ RETURN TO TITLE"
        btnTxt.fontSize = 11.5
        btnTxt.fontColor = .white
        btnTxt.verticalAlignmentMode = .center
        btnTxt.name = "summaryTitleBtn"
        closeBtn.addChild(btnTxt)
        modal.addChild(closeBtn)
        
        presentOverlayWithSpring(summaryOverlay, modal: modal)
    }
    
    // MARK: - Spawn Portals & Boss Enrage Mechanics
    private func spawnTelegraphPortals(count: Int) {
        var candidates: [GridCoord] = []
        for x in 0..<gridMap.columns {
            for y in 2..<gridMap.rows {
                let c = GridCoord(x: x, y: y)
                if gridMap.tileType(at: c) == .floor,
                   spawnPortals[c] == nil,
                   !units.contains(where: { $0.isAlive && $0.coord == c }) {
                    candidates.append(c)
                }
            }
        }
        candidates.shuffle()
        guard !candidates.isEmpty else { return }
        
        SoundEngine.shared.play(.magicBolt)
        let magenta = SKColor(red: 0.88, green: 0.25, blue: 0.98, alpha: 1.0)
        
        for coord in candidates.prefix(count) {
            let pos = screenPosition(for: coord)
            let portal = SKShapeNode(rectOf: CGSize(width: tileSize - 10, height: tileSize - 10))
            portal.fillColor = SKColor(red: 0.55, green: 0.12, blue: 0.72, alpha: 0.42)
            portal.strokeColor = magenta
            portal.lineWidth = 2.0
            portal.position = pos
            portal.zPosition = 4
            
            let runeDim = (tileSize - 18) * 0.68
            let innerRune = SKShapeNode(rectOf: CGSize(width: runeDim, height: runeDim))
            innerRune.fillColor = .clear
            innerRune.strokeColor = .cyan
            innerRune.lineWidth = 1.4
            innerRune.run(SKAction.repeatForever(SKAction.rotate(byAngle: .pi * 2, duration: 2.6)))
            portal.addChild(innerRune)
            
            let lbl = SKLabelNode(fontNamed: "Menlo-Bold")
            lbl.text = "PORTAL"
            lbl.fontSize = 8.0
            lbl.fontColor = .white
            lbl.verticalAlignmentMode = .center
            portal.addChild(lbl)
            
            let pulse = SKAction.repeatForever(SKAction.sequence([
                SKAction.fadeAlpha(to: 0.45, duration: 0.35),
                SKAction.fadeAlpha(to: 1.0, duration: 0.35)
            ]))
            portal.run(pulse)
            
            addChild(portal)
            spawnPortals[coord] = portal
            spawnShockwaveRing(at: pos, color: magenta)
            showFloatingText("SPAWN PORTAL!", color: magenta, at: pos)
        }
    }
    
    private func resolveSpawnPortals() {
        guard !spawnPortals.isEmpty else { return }
        let entries = spawnPortals
        for node in entries.values {
            node.removeFromParent()
        }
        spawnPortals.removeAll()
        
        let magenta = SKColor(red: 0.88, green: 0.25, blue: 0.98, alpha: 1.0)
        
        for (coord, _) in entries {
            let pos = screenPosition(for: coord)
            if let blocker = units.first(where: { $0.isAlive && $0.coord == coord }),
               let bNode = unitNodes[blocker.id] {
                SoundEngine.shared.play(.trapDamage)
                blocker.currentHP = max(0, blocker.currentHP - 10)
                bNode.updateStatsDisplay()
                bNode.playHitFlash()
                spawnShockwaveRing(at: pos, color: .cyan)
                let msg = blocker.team == .player ? "PORTAL BLOCKED -10!" : "CRUSHED -10!"
                showFloatingText(msg, color: .cyan, at: pos, isCrit: true)
                if !blocker.isAlive {
                    handleUnitDefeated(blocker)
                }
            } else {
                SoundEngine.shared.play(.magicBolt)
                let minion: UnitModel
                if currentFloor == 3 {
                    minion = UnitModel(name: "Rift-Skel", team: .enemy, unitClass: .skeletonMinion, coord: coord, maxHP: 75, initialAP: 3, attackRange: 1, attackDamage: 22)
                } else {
                    minion = UnitModel(name: "Rift-Blade", team: .enemy, unitClass: .shadowAssassin, coord: coord, maxHP: 65, initialAP: 4, attackRange: 1, attackDamage: 30)
                }
                if isOverdriveMode {
                    minion.maxHP = Int(Double(minion.maxHP) * 1.25)
                    minion.currentHP = minion.maxHP
                }
                units.append(minion)
                
                let node = UnitNode(model: minion, tileSize: tileSize)
                node.position = pos
                node.zPosition = 10
                node.alpha = 0
                addChild(node)
                unitNodes[minion.id] = node
                node.run(SKAction.fadeIn(withDuration: 0.20))
                
                spawnImpactParticles(at: pos, color: magenta)
                spawnShockwaveRing(at: pos, color: magenta)
                showFloatingText("REINFORCEMENT!", color: magenta, at: pos, isCrit: true)
            }
        }
    }
    
    private func checkBossEnrageTrigger() {
        guard !hasBossEnraged,
              let golem = units.first(where: { $0.team == .enemy && $0.isAlive && $0.unitClass == .golemBoss }),
              golem.currentHP <= (golem.maxHP / 2) else {
            return
        }
        
        hasBossEnraged = true
        golem.attackDamage += 10
        if var intent = enemyIntents[golem.id] {
            intent.damage += 10
            enemyIntents[golem.id] = intent
            unitNodes[golem.id]?.setIntentText("[\(intent.indexNumber)]⚔\(intent.damage)")
        }
        
        SoundEngine.shared.play(.levelUp)
        SoundEngine.shared.triggerHaptic(.heavy)
        triggerMicroHitstop(duration: 0.055)
        triggerScreenFlash(color: SKColor(red: 0.95, green: 0.18, blue: 0.22, alpha: 0.42))
        shakeScreen(intensity: 11)
        
        if let gNode = unitNodes[golem.id] {
            gNode.updateStatsDisplay()
            spawnShockwaveRing(at: gNode.position, color: .red)
            showFloatingText("BOSS ENRAGED! +10 ATK", color: .red, at: CGPoint(x: gNode.position.x, y: gNode.position.y + 18), isCrit: true)
        }
        
        var floorCandidates: [GridCoord] = []
        for x in 0..<gridMap.columns {
            for y in 0..<gridMap.rows {
                let c = GridCoord(x: x, y: y)
                if gridMap.tileType(at: c) == .floor,
                   spawnPortals[c] == nil,
                   !units.contains(where: { $0.isAlive && $0.coord == c }) {
                    floorCandidates.append(c)
                }
            }
        }
        floorCandidates.shuffle()
        for trapCoord in floorCandidates.prefix(2) {
            gridMap.setTileType(.trap, at: trapCoord)
            tileNodes[trapCoord]?.setTerrain(.trap)
            tileNodes[trapCoord]?.setHighlight(.trap)
            let tPos = screenPosition(for: trapCoord)
            spawnImpactParticles(at: tPos, color: .orange)
            showFloatingText("NEW TRAP!", color: .orange, at: tPos)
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
        
        let dim = SKShapeNode(rectOf: size)
        dim.fillColor = SKColor(white: 0.0, alpha: 0.88)
        dim.strokeColor = .clear
        dim.position = CGPoint(x: size.width / 2, y: size.height / 2)
        levelUpOverlay.addChild(dim)
        
        let cardW = size.width - 42
        let cardH: CGFloat = 290
        let modal = SKShapeNode.retroPanel(
            size: CGSize(width: cardW, height: cardH),
            fillColor: SKColor(red: 0.08, green: 0.10, blue: 0.16, alpha: 1.0),
            borderColor: SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
        )
        modal.position = CGPoint(x: size.width / 2, y: size.height / 2)
        levelUpOverlay.addChild(modal)
        
        let badge = SKLabelNode(fontNamed: "Menlo-Bold")
        badge.text = "LEVEL UP! \(unit.name.uppercased()) LV.\(unit.level)"
        badge.fontSize = 13
        badge.fontColor = SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
        badge.position = CGPoint(x: 0, y: cardH / 2 - 34)
        badge.zPosition = 2
        modal.addChild(badge)
        
        let prompt = SKLabelNode(fontNamed: "Menlo-Bold")
        prompt.text = "CHOOSE 1 TACTICAL TRAIT:"
        prompt.fontSize = 10.5
        prompt.fontColor = .white
        prompt.position = CGPoint(x: 0, y: cardH / 2 - 54)
        prompt.zPosition = 2
        modal.addChild(prompt)
        
        let opt1Title = !unit.hasUnlockedMastery ? unit.masteryTitlePreview : "[1] COMBAT VITALITY"
        let opt1Sub = !unit.hasUnlockedMastery ? unit.masteryDescPreview : "+25 Max HP & +8 ATK"
        let statCard = createUpgradeOptionCard(
            title: opt1Title,
            subtitle: opt1Sub,
            name: "upgradeStatBtn",
            width: cardW - 32,
            fillColor: SKColor(red: 0.10, green: 0.22, blue: 0.34, alpha: 1.0),
            strokeColor: SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 1.0)
        )
        statCard.position = CGPoint(x: 0, y: 18)
        modal.addChild(statCard)
        
        let opt2Title: String
        let opt2Sub: String
        if !unit.hasUnlockedSkill2 {
            opt2Title = "[2] NEW TACTICAL SKILL"
            opt2Sub = unit.skill2UnlockPreview
        } else if !unit.hasUnlockedPassive {
            opt2Title = "[2] PASSIVE MASTERY"
            opt2Sub = unit.passiveUnlockPreview
        } else {
            opt2Title = "[2] APEX POWER (+16 ATK)"
            opt2Sub = "+16 ATK & +20 Max HP"
        }
        
        let skillCard = createUpgradeOptionCard(
            title: opt2Title,
            subtitle: opt2Sub,
            name: "upgradeSkillBtn",
            width: cardW - 32,
            fillColor: SKColor(red: 0.22, green: 0.12, blue: 0.36, alpha: 1.0),
            strokeColor: SKColor(red: 0.80, green: 0.52, blue: 1.0, alpha: 1.0)
        )
        skillCard.position = CGPoint(x: 0, y: -66)
        modal.addChild(skillCard)
        
        presentOverlayWithSpring(levelUpOverlay, modal: modal)
        return true
    }
    
    private func showRelicDraftOrProceed(isStartingDraft: Bool = false) {
        let available = RunRelic.allCases.filter { !activeRelics.contains($0) }.shuffled()
        guard available.count >= 2 else {
            if !isStartingDraft { proceedToNextFloorAfterVictory() }
            return
        }
        
        isStartingRelicDraft = isStartingDraft
        SoundEngine.shared.play(.buffOrChest)
        offeredRelics = Array(available.prefix(2))
        relicOverlay.removeAllChildren()
        
        let dim = SKShapeNode(rectOf: size)
        dim.fillColor = SKColor(white: 0.0, alpha: 0.88)
        dim.strokeColor = .clear
        dim.position = CGPoint(x: size.width / 2, y: size.height / 2)
        relicOverlay.addChild(dim)
        
        let cardW = size.width - 42
        let cardH: CGFloat = 290
        let modal = SKShapeNode.retroPanel(
            size: CGSize(width: cardW, height: cardH),
            fillColor: SKColor(red: 0.08, green: 0.10, blue: 0.16, alpha: 1.0),
            borderColor: SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 1.0)
        )
        modal.position = CGPoint(x: size.width / 2, y: size.height / 2)
        relicOverlay.addChild(modal)
        
        let badge = SKLabelNode(fontNamed: "Menlo-Bold")
        badge.text = isStartingDraft ? "CHAMPION BOON • PICK 1 RELIC" : "AETHER VAULT • PICK 1 RELIC"
        badge.fontSize = 12.5
        badge.fontColor = SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 1.0)
        badge.position = CGPoint(x: 0, y: cardH / 2 - 34)
        badge.zPosition = 2
        modal.addChild(badge)
        
        let prompt = SKLabelNode(fontNamed: "Menlo-Bold")
        prompt.text = "PARTY BUFF FOR THIS RUN:"
        prompt.fontSize = 10.5
        prompt.fontColor = .white
        prompt.position = CGPoint(x: 0, y: cardH / 2 - 54)
        prompt.zPosition = 2
        modal.addChild(prompt)
        
        for (idx, relic) in offeredRelics.enumerated() {
            let optCard = createUpgradeOptionCard(
                title: "RELIC: \(relic.rawValue.uppercased())",
                subtitle: relic.description,
                name: "pickRelic_\(idx)",
                width: cardW - 32,
                fillColor: SKColor(red: 0.12, green: 0.18, blue: 0.26, alpha: 1.0),
                strokeColor: SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
            )
            optCard.position = CGPoint(x: 0, y: idx == 0 ? 18 : -66)
            modal.addChild(optCard)
        }
        
        presentOverlayWithSpring(relicOverlay, modal: modal)
    }
    
    private func applySelectedRelic(_ relic: RunRelic) {
        activeRelics.append(relic)
        if relic == .ironHeart {
            for hero in units where hero.team == .player && hero.isAlive {
                hero.maxHP += 25
                hero.currentHP = min(hero.maxHP, hero.currentHP + 25)
                unitNodes[hero.id]?.updateStatsDisplay()
            }
        } else if relic == .chronoBoots && isStartingRelicDraft {
            for hero in units where hero.team == .player && hero.isAlive {
                hero.currentAP = min(hero.maxAP, hero.currentAP + 1)
                unitNodes[hero.id]?.updateStatsDisplay()
            }
        }
        relicOverlay.isHidden = true
        if isStartingRelicDraft {
            isStartingRelicDraft = false
            persistCurrentFloorProgress()
            updateHUD()
        } else {
            proceedToNextFloorAfterVictory()
        }
    }
    
    private func createUpgradeOptionCard(title: String, subtitle: String, name: String, width: CGFloat, fillColor: SKColor, strokeColor: SKColor) -> SKShapeNode {
        let card = SKShapeNode.retroPanel(
            size: CGSize(width: width, height: 68),
            fillColor: fillColor,
            borderColor: strokeColor,
            innerBorder: false
        )
        card.zPosition = 2
        card.name = name
        
        let tLbl = SKLabelNode(fontNamed: "Menlo-Bold")
        tLbl.text = title
        tLbl.fontSize = 11.5
        tLbl.fontColor = .white
        tLbl.position = CGPoint(x: 0, y: 10)
        tLbl.name = name
        card.addChild(tLbl)
        
        let sLbl = SKLabelNode(fontNamed: "Menlo-Bold")
        sLbl.text = subtitle
        sLbl.fontSize = 9.5
        sLbl.fontColor = SKColor(white: 0.92, alpha: 1.0)
        sLbl.position = CGPoint(x: 0, y: -12)
        sLbl.name = name
        card.addChild(sLbl)
        
        return card
    }
    
    private func startNewRun() {
        currentFloor = 1
        totalTurns = 1
        friendlyFireCount = 0
        resonanceCount = 0
        heroDamageDealt.removeAll()
        activeRelics.removeAll()
        shadowBlinkEmpowerIDs.removeAll()
        flankingRefundUsedIDs.removeAll()
        shadowWarpRefundUsed = false
        enemyIntents.removeAll()
        units.removeAll()
        
        let hero1Class = selectedPartyClasses.first ?? .vanguard
        let hero2Class = selectedPartyClasses.count > 1 ? selectedPartyClasses[1] : .chronomancer
        activeSynergy = DuoSynergy.resolve(for: [hero1Class, hero2Class])
        
        let hero1 = UnitModel.createHero(hero1Class, at: GridCoord(x: 1, y: 0))
        let hero2 = UnitModel.createHero(hero2Class, at: GridCoord(x: 4, y: 0))
        units = [hero1, hero2]
        
        setupFloor(currentFloor, existingMap: nil)
        
        if RunStatsManager.shared.dungeonClears > 0 {
            showRelicDraftOrProceed(isStartingDraft: true)
        }
    }
    
    private func setupFloor(_ floorNum: Int, existingMap: GridMap?) {
        RunStatsManager.shared.recordFloorReached(floorNum)
        SoundEngine.shared.startAmbientMusic(isBossFloor: floorNum == maxFloors)
        
        tileNodes.values.forEach { $0.removeFromParent() }
        unitNodes.values.forEach { $0.removeFromParent() }
        spawnPortals.values.forEach { $0.removeFromParent() }
        tileNodes.removeAll()
        unitNodes.removeAll()
        spawnPortals.removeAll()
        pathPreviewLine.path = nil
        lastMoveSnapshot = nil
        enemyIntents.removeAll()
        flankingRefundUsedIDs.removeAll()
        shadowWarpRefundUsed = false
        hasBossEnraged = false
        
        units.removeAll { $0.team == .enemy }
        let startCoords = [GridCoord(x: 1, y: 0), GridCoord(x: 4, y: 0)]
        let bonusAP = activeRelics.contains(.chronoBoots) ? 1 : 0
        for (idx, player) in units.enumerated() where player.isAlive {
            player.coord = startCoords[idx % startCoords.count]
            player.resetFloorAP(bonusAP: bonusAP)
        }
        
        switch floorNum {
        case 1:
            units.append(UnitModel(name: "Skel-A", team: .enemy, unitClass: .skeletonMinion, coord: GridCoord(x: 1, y: 3), maxHP: 75, initialAP: 3, attackRange: 1, attackDamage: 20))
            units.append(UnitModel(name: "Skel-B", team: .enemy, unitClass: .skeletonMinion, coord: GridCoord(x: 4, y: 3), maxHP: 75, initialAP: 3, attackRange: 1, attackDamage: 20))
        case 2:
            units.append(UnitModel(name: "Skel", team: .enemy, unitClass: .skeletonMinion, coord: GridCoord(x: 1, y: 4), maxHP: 85, initialAP: 3, attackRange: 1, attackDamage: 24))
            units.append(UnitModel(name: "Assassin", team: .enemy, unitClass: .shadowAssassin, coord: GridCoord(x: 4, y: 5), maxHP: 65, initialAP: 4, attackRange: 1, attackDamage: 32))
            units.append(UnitModel(name: "Skel-2", team: .enemy, unitClass: .skeletonMinion, coord: GridCoord(x: 5, y: 4), maxHP: 85, initialAP: 3, attackRange: 1, attackDamage: 24))
        case 3:
            units.append(UnitModel(name: "Necro", team: .enemy, unitClass: .necroMage, coord: GridCoord(x: 3, y: 5), maxHP: 120, initialAP: 3, attackRange: 3, attackDamage: 28))
            units.append(UnitModel(name: "Guard-A", team: .enemy, unitClass: .skeletonMinion, coord: GridCoord(x: 1, y: 4), maxHP: 95, initialAP: 3, attackRange: 1, attackDamage: 25))
            units.append(UnitModel(name: "Guard-B", team: .enemy, unitClass: .skeletonMinion, coord: GridCoord(x: 4, y: 4), maxHP: 95, initialAP: 3, attackRange: 1, attackDamage: 25))
        case 4:
            units.append(UnitModel(name: "Assassin", team: .enemy, unitClass: .shadowAssassin, coord: GridCoord(x: 0, y: 4), maxHP: 75, initialAP: 4, attackRange: 1, attackDamage: 35))
            units.append(UnitModel(name: "Necro", team: .enemy, unitClass: .necroMage, coord: GridCoord(x: 5, y: 5), maxHP: 110, initialAP: 3, attackRange: 3, attackDamage: 30))
            units.append(UnitModel(name: "Skel", team: .enemy, unitClass: .skeletonMinion, coord: GridCoord(x: 2, y: 4), maxHP: 105, initialAP: 3, attackRange: 1, attackDamage: 26))
        default:
            units.append(UnitModel(name: "Golem", team: .enemy, unitClass: .golemBoss, coord: GridCoord(x: 2, y: 5), maxHP: 280, initialAP: 3, attackRange: 1, attackDamage: 40))
            units.append(UnitModel(name: "Assassin", team: .enemy, unitClass: .shadowAssassin, coord: GridCoord(x: 0, y: 4), maxHP: 75, initialAP: 4, attackRange: 1, attackDamage: 34))
            units.append(UnitModel(name: "Necro", team: .enemy, unitClass: .necroMage, coord: GridCoord(x: 5, y: 5), maxHP: 105, initialAP: 3, attackRange: 3, attackDamage: 28))
        }
        
        if isOverdriveMode {
            for enemy in units where enemy.team == .enemy {
                enemy.maxHP = Int(Double(enemy.maxHP) * 1.25)
                enemy.currentHP = enemy.maxHP
            }
        }
        
        if let savedGrid = existingMap {
            gridMap = savedGrid
        } else {
            generateDungeonLayout()
        }
        
        persistCurrentFloorProgress()
        renderGrid()
        renderUnits()
        lockInitialEnemyIntents()
        refreshIntentAndThreatVisuals()
        
        let odBanner = isOverdriveMode ? " [OVERDRIVE]" : ""
        showFloorEntryBanner(title: floorTitle(for: floorNum) + odBanner)
        
        isAnimating = false
        selectedUnit = nil
        inspectedEnemy = nil
        currentPhase = .playerTurn
    }
    
    private func showFloorEntryBanner(title: String) {
        let banner = SKShapeNode.retroPanel(
            size: CGSize(width: size.width - 48, height: 38),
            fillColor: SKColor(red: 0.08, green: 0.10, blue: 0.16, alpha: 0.96),
            borderColor: isOverdriveMode
                ? SKColor(red: 1.0, green: 0.32, blue: 0.28, alpha: 1.0)
                : SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
        )
        banner.position = CGPoint(x: size.width / 2, y: gridOrigin.y + (tileSize * 3))
        banner.zPosition = 45
        banner.alpha = 0
        banner.setScale(0.90)
        
        let lbl = SKLabelNode(fontNamed: "Menlo-Bold")
        lbl.text = title
        lbl.fontSize = 11
        lbl.fontColor = SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
        lbl.verticalAlignmentMode = .center
        lbl.zPosition = 2
        banner.addChild(lbl)
        addChild(banner)
        
        banner.run(SKAction.sequence([
            SKAction.group([SKAction.fadeIn(withDuration: 0.14), SKAction.scale(to: 1.0, duration: 0.14)]),
            SKAction.wait(forDuration: 0.85),
            SKAction.fadeOut(withDuration: 0.20),
            SKAction.removeFromParent()
        ]))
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
        let totalFeatures = obstacleCount + 5 + extraTraps
        
        for (i, coord) in candidates.prefix(totalFeatures).enumerated() {
            if i < obstacleCount {
                gridMap.setTileType(.obstacle, at: coord)
            } else if i == obstacleCount {
                gridMap.setTileType(.chest, at: coord)
            } else if i == obstacleCount + 1 {
                gridMap.setTileType(.shrine, at: coord)
            } else if i == obstacleCount + 2 || i == obstacleCount + 3 {
                gridMap.setTileType(.water, at: coord)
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
    
    private func intentLabel(at coord: GridCoord) -> String? {
        let hasUnitOnTile = units.contains(where: { $0.isAlive && $0.coord == coord })
        for (enemyID, intent) in enemyIntents {
            if let enemy = units.first(where: { $0.id == enemyID && $0.isAlive }),
               intent.targetCoords.contains(coord) {
                if hasUnitOnTile {
                    return "[\(intent.indexNumber)]-\(intent.damage)"
                }
                let prefix = enemy.stasisTurns > 0 ? "❄" : "⚠"
                return "\(prefix)[\(intent.indexNumber)]-\(intent.damage)"
            }
        }
        return nil
    }
    
    private func applyBaseTileVisual(_ node: TileNode, at coord: GridCoord) {
        let terrain = gridMap.tileType(at: coord)
        node.setTerrain(terrain)
        
        if let label = intentLabel(at: coord) {
            node.setEnemyIntent(label)
            node.setHighlight(.enemyIntent(label: label))
        } else {
            node.setEnemyIntent(nil)
            switch terrain {
            case .floor: node.setHighlight(.normal)
            case .obstacle: node.setHighlight(.obstacle)
            case .chest: node.setHighlight(.chest)
            case .trap: node.setHighlight(.trap)
            case .shrine: node.setHighlight(.shrine)
            case .water: node.setHighlight(.water)
            }
        }
    }
    
    private func renderUnits() {
        for unit in units where unit.isAlive {
            let node = UnitNode(model: unit, tileSize: tileSize)
            node.position = screenPosition(for: unit.coord)
            node.zPosition = 10
            node.alpha = 0
            addChild(node)
            unitNodes[unit.id] = node
            node.run(SKAction.fadeIn(withDuration: 0.20))
        }
    }
    
    private func updateSelectionRings() {
        for (id, node) in unitNodes {
            let isSelectedHero = (selectedUnit?.id == id)
            let isInspectedFoe = (inspectedEnemy?.id == id)
            node.setSelectedVisual(isSelectedHero || isInspectedFoe)
        }
    }
    
    private func lockInitialEnemyIntents() {
        enemyIntents.removeAll()
        var nextIndex = 1
        for enemy in units where enemy.team == .enemy && enemy.isAlive {
            let plan = EnemyAI.planMoveAndIntent(for: enemy, allUnits: units, grid: gridMap)
            if !plan.lockedTargets.isEmpty {
                enemyIntents[enemy.id] = ActiveEnemyIntent(
                    enemyID: enemy.id,
                    indexNumber: nextIndex,
                    targetCoords: plan.lockedTargets,
                    damage: plan.damage,
                    isAoE: plan.isAoE
                )
                nextIndex += 1
            }
        }
    }
    
    private func refreshIntentAndThreatVisuals() {
        for enemy in units where enemy.team == .enemy && enemy.isAlive {
            if let intent = enemyIntents[enemy.id], !intent.targetCoords.isEmpty {
                let tag = enemy.stasisTurns > 0 ? "❄[\(intent.indexNumber)]" : "[\(intent.indexNumber)]⚔\(intent.damage)"
                unitNodes[enemy.id]?.setIntentText(tag)
            } else {
                unitNodes[enemy.id]?.setIntentText(nil)
            }
        }
        clearHighlights()
    }
    
    private func clearAllDamagePreviews() {
        for node in unitNodes.values {
            node.setDamagePreview(nil)
        }
    }
    
    private func floorTitle(for floor: Int) -> String {
        switch floor {
        case 1: return "FLR 1/5 • CRYPT GATE"
        case 2: return "FLR 2/5 • SHADOW HALL"
        case 3: return "FLR 3/5 • NECRO VAULT"
        case 4: return "FLR 4/5 • OBSIDIAN KEEP"
        default: return "FLR 5/5 • OVERLORD THRONE"
        }
    }
    
    private func enemyIntelDescription(for enemy: UnitModel) -> String {
        var statusPrefix = ""
        if enemy.stasisTurns > 0 {
            statusPrefix = "[❄STASIS: Intent Frozen 1 Turn!] "
        } else if enemy.shockTurns > 0 {
            statusPrefix = "[⚡SHOCK: +20% DMG, -1 AP] "
        } else if enemy.poisonTurns > 0 {
            statusPrefix = "[☠POISON: 12 DoT — Hit w/ Shock!] "
        }
        
        if let intent = enemyIntents[enemy.id], !intent.targetCoords.isEmpty {
            return statusPrefix + "TARGET [\(intent.indexNumber)]: Strikes ⚠[\(intent.indexNumber)] for \(intent.damage) DMG! Push/Warp/Stasis!"
        }
        
        switch enemy.unitClass {
        case .skeletonMinion:
            return statusPrefix + "Melee Guard. Sandwich with both heroes for Flanking Crit!"
        case .shadowAssassin:
            return statusPrefix + "Fast Flanker (4 AP). Push into walls or allies with Bash!"
        case .necroMage:
            return statusPrefix + "Ranged Caster (Rng 3). Swap or Blink behind to flank!"
        case .golemBoss:
            return statusPrefix + "Overlord Boss (Enrages at 50% HP!). Evacuate red ⚠ tiles!"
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
    
    private func configureInspectorPortrait(for unit: UnitModel?) {
        guard let unit = unit else {
            portraitFrame.isHidden = true
            unitTitleLabel.position = CGPoint(x: -inspectorCardWidth / 2 + 12, y: inspectorCardHeight / 2 - 20)
            unitStatsLabel.position = CGPoint(x: -inspectorCardWidth / 2 + 12, y: inspectorCardHeight / 2 - 36)
            skillDescLabel.position = CGPoint(x: -inspectorCardWidth / 2 + 12, y: inspectorCardHeight / 2 - 71)
            skillDescLabel.preferredMaxLayoutWidth = inspectorCardWidth - 24
            return
        }
        
        portraitFrame.isHidden = false
        portraitFrame.strokeColor = unit.team == .player
            ? SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 0.90)
            : SKColor(red: 0.95, green: 0.28, blue: 0.35, alpha: 0.95)
        
        portraitSprite.removeAllActions()
        let frames = PixelSpriteRenderer.shared.idleFrames(for: unit.unitClass)
        portraitSprite.texture = frames.first
        if frames.count >= 2 {
            portraitSprite.run(SKAction.repeatForever(SKAction.animate(with: frames, timePerFrame: 0.42)))
        }
        
        let leftOffset = -inspectorCardWidth / 2 + 58
        unitTitleLabel.position = CGPoint(x: leftOffset, y: inspectorCardHeight / 2 - 20)
        unitStatsLabel.position = CGPoint(x: leftOffset, y: inspectorCardHeight / 2 - 36)
        skill1Tab.position = CGPoint(x: leftOffset + 36, y: inspectorCardHeight / 2 - 56)
        skill2Tab.position = CGPoint(x: leftOffset + 114, y: inspectorCardHeight / 2 - 56)
        skillDescLabel.position = CGPoint(x: leftOffset, y: inspectorCardHeight / 2 - 71)
        skillDescLabel.preferredMaxLayoutWidth = inspectorCardWidth - 72
    }
    
    private func updateHUD() {
        let odSuffix = isOverdriveMode ? "[OD]" : ""
        floorLabel.text = "\(floorTitle(for: currentFloor))\(odSuffix) • T\(totalTurns)"
        
        // Update Top Telemetry Strip
        telemetrySynergyLabel.text = "DUO: \(activeSynergy.rawValue)"
        if activeRelics.isEmpty {
            telemetryRelicLabel.text = "RELICS: NONE"
        } else {
            telemetryRelicLabel.text = "RELICS (\(activeRelics.count)): " + activeRelics.map { $0.rawValue }.joined(separator: " • ")
        }
        
        // Update 5-Floor Progress Pips
        for (idx, pip) in floorProgressPips.enumerated() {
            let floorIdx = idx + 1
            if floorIdx < currentFloor {
                pip.fillColor = SKColor(red: 0.14, green: 0.88, blue: 0.48, alpha: 1.0)
            } else if floorIdx == currentFloor {
                pip.fillColor = SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 1.0)
            } else if floorIdx == maxFloors {
                pip.fillColor = SKColor(red: 0.55, green: 0.14, blue: 0.20, alpha: 1.0)
            } else {
                pip.fillColor = SKColor(white: 0.18, alpha: 0.9)
            }
        }
        
        hudApPips.forEach { $0.isHidden = true }
        skill1Tab.isHidden = true
        skill2Tab.isHidden = true
        skillButton.isHidden = false
        inspectorCard.strokeColor = SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 0.75)
        
        switch currentPhase {
        case .playerTurn:
            phaseLabel.text = "PLAYER TURN"
            phaseLabel.fontColor = SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 1.0)
            
            if let enemy = inspectedEnemy {
                configureInspectorPortrait(for: enemy)
                inspectorCard.strokeColor = SKColor(red: 0.95, green: 0.25, blue: 0.35, alpha: 1.0)
                unitTitleLabel.text = "FOE: \(enemy.name.uppercased())"
                unitStatsLabel.text = "HP \(enemy.currentHP)/\(enemy.maxHP) | ATK \(enemy.attackDamage) | RNG \(enemy.attackRange)"
                unitStatsLabel.fontColor = SKColor(red: 1.0, green: 0.45, blue: 0.50, alpha: 1.0)
                skillDescLabel.text = enemyIntelDescription(for: enemy)
                
                skillButton.isHidden = true
                actionButtonLabel.text = "END TURN"
                actionButton.fillColor = SKColor(red: 0.14, green: 0.22, blue: 0.34, alpha: 1.0)
                actionButton.strokeColor = SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 1.0)
                actionButton.alpha = 1.0
                
                let inspectorCardY = gridOrigin.y - 68
                let buttonsY = inspectorCardY - inspectorCardHeight / 2 - 28
                layoutActionButtons(buttonsY: buttonsY)
                return
            }
            
            unitStatsLabel.fontColor = SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 1.0)
            
            if let unit = selectedUnit {
                configureInspectorPortrait(for: unit)
                let passiveTag = (unit.hasUnlockedPassive || unit.hasUnlockedMastery) ? "★" : ""
                let empowerTag = shadowBlinkEmpowerIDs.contains(unit.id) ? "[+12]" : ""
                let atkCost = unit.basicAttackAPCost
                unitTitleLabel.text = "\(unit.name.uppercased())\(passiveTag)\(empowerTag) LV.\(unit.level)"
                unitStatsLabel.text = "HP \(unit.currentHP)/\(unit.maxHP) | ATK \(unit.attackDamage) (\(atkCost)AP) | AP \(unit.currentAP)/\(unit.maxAP)"
                
                for (idx, pip) in hudApPips.enumerated() {
                    pip.isHidden = false
                    if idx < unit.currentAP {
                        pip.fillColor = idx >= 3
                            ? SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
                            : SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 1.0)
                    } else {
                        pip.fillColor = SKColor(white: 0.18, alpha: 0.9)
                    }
                }
                
                if unit.hasUnlockedSkill2 && previewMoveCoord == nil {
                    skill1Tab.isHidden = false
                    skill2Tab.isHidden = false
                    
                    skill1Tab.fillColor = selectedSkillSlot == .skill1
                        ? SKColor(red: 0.58, green: 0.26, blue: 0.92, alpha: 1.0)
                        : SKColor(red: 0.14, green: 0.18, blue: 0.26, alpha: 1.0)
                    skill1Tab.strokeColor = selectedSkillSlot == .skill1 ? .white : SKColor(white: 1.0, alpha: 0.3)
                    
                    skill2Tab.fillColor = selectedSkillSlot == .skill2
                        ? SKColor(red: 0.58, green: 0.26, blue: 0.92, alpha: 1.0)
                        : SKColor(red: 0.14, green: 0.18, blue: 0.26, alpha: 1.0)
                    skill2Tab.strokeColor = selectedSkillSlot == .skill2 ? .white : SKColor(white: 1.0, alpha: 0.3)
                }
                
                if let previewCoord = previewMoveCoord, let cost = reachableTiles[previewCoord] {
                    let remainingAP = unit.currentAP - cost
                    let tileType = gridMap.tileType(at: previewCoord)
                    let tacticalAdvice: String
                    if spawnPortals[previewCoord] != nil {
                        tacticalAdvice = "PORTAL: End turn here to BLOCK spawn (-10 HP)!"
                    } else if intentLabel(at: previewCoord) != nil {
                        tacticalAdvice = "DANGER: Enemy will strike here! Avoid ending turn here!"
                    } else if tileType == .trap {
                        tacticalAdvice = "WARNING: Spike Trap (-15 HP)! Tap again to confirm."
                    } else if tileType == .shrine {
                        tacticalAdvice = "SHRINE: +25 HP & +2 AP! Tap again to confirm."
                    } else if tileType == .water {
                        tacticalAdvice = "WATER: Conducts SHOCK! Tap again to confirm."
                    } else {
                        tacticalAdvice = "Leaves \(remainingAP) AP (Next Basic Atk costs \(atkCost) AP)."
                    }
                    
                    inspectorCard.strokeColor = SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
                    skillDescLabel.text = "MOVE (\(cost) AP): \(tacticalAdvice)"
                    
                    skillButtonLabel.text = "CANCEL MOVE"
                    skillButton.fillColor = SKColor(red: 0.42, green: 0.14, blue: 0.18, alpha: 1.0)
                    skillButton.strokeColor = .white
                    skillButton.alpha = 1.0
                    
                    actionButtonLabel.text = "MOVE (-\(cost) AP)"
                    actionButton.fillColor = SKColor(red: 0.12, green: 0.54, blue: 0.34, alpha: 1.0)
                    actionButton.strokeColor = SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
                    actionButton.alpha = 1.0
                } else {
                    skillDescLabel.text = unit.skillDescription(slot: selectedSkillSlot)
                    
                    skillButtonLabel.text = isSkillMode ? "CANCEL SKILL" : unit.skillTitle(slot: selectedSkillSlot)
                    skillButton.fillColor = isSkillMode
                        ? SKColor(red: 0.58, green: 0.26, blue: 0.92, alpha: 1.0)
                        : SKColor(red: 0.22, green: 0.16, blue: 0.34, alpha: 1.0)
                    skillButton.strokeColor = SKColor(red: 0.80, green: 0.55, blue: 1.0, alpha: 1.0)
                    skillButton.alpha = unit.currentAP >= 2 ? 1.0 : 0.4
                    
                    actionButtonLabel.text = "END TURN"
                    actionButton.fillColor = SKColor(red: 0.14, green: 0.22, blue: 0.34, alpha: 1.0)
                    actionButton.strokeColor = SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 1.0)
                    actionButton.alpha = 1.0
                }
            } else {
                configureInspectorPortrait(for: nil)
                let readyCount = readyHeroesCount()
                unitTitleLabel.text = "TAP HERO TO ACT • READY: \(readyCount)"
                unitStatsLabel.text = activeSynergy.hudSummary
                if !spawnPortals.isEmpty {
                    skillDescLabel.text = "PURPLE PORTAL: Stand on portal before End Turn to block spawn (-10 HP)!"
                } else if activeRelics.isEmpty {
                    skillDescLabel.text = "Match [1] Foe to ⚠[1] Red Tile Intent & shift for Friendly Fire!"
                } else {
                    skillDescLabel.text = activeRelics.map { "\($0.rawValue): \($0.description)" }.joined(separator: " | ")
                }
                
                if lastMoveSnapshot != nil {
                    skillButton.isHidden = false
                    skillButtonLabel.text = "UNDO MOVE"
                    skillButton.fillColor = SKColor(red: 0.42, green: 0.28, blue: 0.08, alpha: 1.0)
                    skillButton.strokeColor = SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
                    skillButton.alpha = 1.0
                } else {
                    skillButton.isHidden = true
                }
                
                actionButtonLabel.text = "END TURN"
                actionButton.fillColor = SKColor(red: 0.14, green: 0.22, blue: 0.34, alpha: 1.0)
                actionButton.strokeColor = SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 1.0)
                actionButton.alpha = 1.0
            }
            
        case .enemyTurn:
            configureInspectorPortrait(for: nil)
            phaseLabel.text = "ENEMY TURN"
            phaseLabel.fontColor = SKColor(red: 0.95, green: 0.28, blue: 0.32, alpha: 1.0)
            actionButtonLabel.text = "WAIT..."
            actionButton.alpha = 0.4
            skillButton.isHidden = true
            unitTitleLabel.text = "ENEMY PHASE"
            unitStatsLabel.text = "Resolving portals, intents & movement..."
            skillDescLabel.text = "Shocked foes lose 1 AP; Poisoned foes take 12 DoT."
            
        case .victory:
            configureInspectorPortrait(for: nil)
            skillButton.isHidden = true
            actionButton.alpha = 1.0
            actionButton.fillColor = SKColor(red: 0.12, green: 0.54, blue: 0.34, alpha: 1.0)
            if currentFloor < maxFloors {
                phaseLabel.text = "FLOOR \(currentFloor) CLEAR!"
                phaseLabel.fontColor = SKColor(red: 0.12, green: 0.88, blue: 0.48, alpha: 1.0)
                actionButtonLabel.text = "NEXT FLOOR ▶"
                unitTitleLabel.text = "VICTORY! (+50 XP)"
                unitStatsLabel.text = "Tactical Traits & Relic Vault ready!"
                skillDescLabel.text = "Tap NEXT FLOOR to claim rewards."
            } else {
                phaseLabel.text = "RANK \(finalRunRank) CLEAR!"
                phaseLabel.fontColor = SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
                actionButtonLabel.text = "VIEW SUMMARY"
                unitTitleLabel.text = "QUEST COMPLETE • RANK \(finalRunRank)"
                unitStatsLabel.text = "Cleared in \(totalTurns) Turns\(isOverdriveMode ? " [OD]" : "")"
                skillDescLabel.text = "Tap VIEW SUMMARY to open your Victory Chronicle!"
            }
            
        case .defeat:
            configureInspectorPortrait(for: nil)
            skillButton.isHidden = true
            phaseLabel.text = "PARTY FALLEN"
            phaseLabel.fontColor = SKColor(red: 0.95, green: 0.25, blue: 0.30, alpha: 1.0)
            actionButtonLabel.text = "RETRY QUEST"
            actionButton.fillColor = SKColor(red: 0.52, green: 0.14, blue: 0.18, alpha: 1.0)
            actionButton.alpha = 1.0
            unitTitleLabel.text = "DEFEATED ON FLR \(currentFloor) (TURN \(totalTurns))"
            unitStatsLabel.text = "Your party was wiped out"
            skillDescLabel.text = "Tip: Block purple Spawn Portals or shift enemy intents!"
        }
        
        let inspectorCardY = gridOrigin.y - 68
        let buttonsY = inspectorCardY - inspectorCardHeight / 2 - 28
        layoutActionButtons(buttonsY: buttonsY)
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
        
        if let guide = guideOverlay {
            if tappedNodes.contains(where: { $0.name == "closeGuideBtn" }) {
                SoundEngine.shared.play(.tap)
                guide.removeFromParent()
                guideOverlay = nil
            }
            return
        }
        
        if !summaryOverlay.isHidden {
            if tappedNodes.contains(where: { $0.name == "summaryTitleBtn" }) {
                SoundEngine.shared.play(.tap)
                SoundEngine.shared.stopAmbientMusic()
                let menuScene = MainMenuScene(size: self.size)
                menuScene.scaleMode = .aspectFill
                view?.presentScene(menuScene, transition: SKTransition.fade(withDuration: 0.30))
            }
            return
        }
        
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
                if !unit.hasUnlockedMastery {
                    unit.applyMasteryUnlock()
                } else {
                    unit.maxHP += 25
                    unit.currentHP = min(unit.maxHP, unit.currentHP + 25)
                    unit.attackDamage += 8
                    unit.pendingLevelUps = max(0, unit.pendingLevelUps - 1)
                }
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
                    unit.attackDamage += 16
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
            } else if tappedNodes.contains(where: { $0.name == "guideMenuBtn" }) {
                SoundEngine.shared.play(.tap)
                let guide = TacticalGuideNode(sceneSize: size)
                addChild(guide)
                guideOverlay = guide
            } else if tappedNodes.contains(where: { $0.name == "soundBtn" }) {
                SoundEngine.shared.isMuted.toggle()
                soundToggleLabel.text = SoundEngine.shared.isMuted ? "CHIPTUNE: OFF" : "CHIPTUNE: ON"
                SoundEngine.shared.play(.tap)
            } else if tappedNodes.contains(where: { $0.name == "crtBtn" }) {
                isCRTEnabled.toggle()
                crtOverlayNode?.isHidden = !isCRTEnabled
                crtToggleLabel.text = isCRTEnabled ? "CRT FILTER: ON" : "CRT FILTER: OFF"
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
                view?.presentScene(menuScene, transition: SKTransition.fade(withDuration: 0.30))
            }
            return
        }
        
        guard !isAnimating else { return }
        
        if tappedNodes.contains(where: { $0.name == "telemetryStrip" }), currentPhase == .playerTurn {
            SoundEngine.shared.play(.tap)
            clearSelection()
            return
        }
        
        if tappedNodes.contains(where: { $0.name == "menuButton" }) {
            SoundEngine.shared.play(.tap)
            presentOverlayWithSpring(pauseOverlay)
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
                    showRunSummaryOverlay()
                }
            } else if currentPhase == .defeat {
                startNewRun()
            } else if currentPhase == .playerTurn {
                if let unit = validatedSelectedUnit(), let dest = previewMoveCoord, let cost = reachableTiles[dest] {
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
        
        if tappedNodes.contains(where: { $0.name == "skill1Tab" }), validatedSelectedUnit() != nil {
            SoundEngine.shared.play(.tap)
            selectedSkillSlot = .skill1
            refreshHighlightsForSelectedUnit()
            return
        }
        if tappedNodes.contains(where: { $0.name == "skill2Tab" }), validatedSelectedUnit() != nil {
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
            if let unit = validatedSelectedUnit() {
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
        node.run(SKAction.move(to: screenPosition(for: snapshot.fromCoord), duration: 0.14)) { [weak self] in
            self?.selectUnit(unit)
            if let pos = self?.unitNodes[unit.id]?.position {
                self?.showFloatingText("UNDO", color: .yellow, at: pos)
            }
        }
    }
    
    private func proceedToNextFloorAfterVictory() {
        currentFloor += 1
        setupFloor(currentFloor, existingMap: nil)
    }
    
    private func handleTileTap(at coord: GridCoord) {
        if let unit = validatedSelectedUnit(), isSkillMode, actionTargetCoords.contains(coord) {
            lastMoveSnapshot = nil
            clearAllDamagePreviews()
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
                } else if gridMap.tileType(at: coord) == .water {
                    performWaterConductStrike(caster: unit, waterCoord: coord, isSkillCast: true)
                }
            case (.shadowblade, .skill1):
                performShadowBlink(rogue: unit, to: coord)
            case (.shadowblade, .skill2):
                performVenomFan(rogue: unit)
            case (.chronomancer, .skill1):
                if let enemy = units.first(where: { $0.coord == coord && $0.isAlive && $0.team == .enemy }) {
                    performChronoStasis(caster: unit, target: enemy)
                }
            case (.chronomancer, .skill2):
                if let enemy = units.first(where: { $0.coord == coord && $0.isAlive && $0.team == .enemy }) {
                    performTimeWarp(caster: unit, target: enemy)
                }
            default: break
            }
            return
        }
        
        if let unit = validatedSelectedUnit(), !isSkillMode, actionTargetCoords.contains(coord) {
            if let targetEnemy = units.first(where: { $0.coord == coord && $0.isAlive && $0.team == .enemy }) {
                lastMoveSnapshot = nil
                previewMoveCoord = nil
                clearAllDamagePreviews()
                performAttack(attacker: unit, target: targetEnemy) { [weak self] in
                    self?.selectUnit(unit)
                }
                return
            } else if unit.unitClass == .arcanist && gridMap.tileType(at: coord) == .water {
                lastMoveSnapshot = nil
                previewMoveCoord = nil
                clearAllDamagePreviews()
                performWaterConductStrike(caster: unit, waterCoord: coord, isSkillCast: false)
                return
            }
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
        
        if let unit = validatedSelectedUnit(), !isSkillMode, let apCost = reachableTiles[coord] {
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
        clearAllDamagePreviews()
        pathPreviewLine.path = nil
        selectedUnit = nil
        inspectedEnemy = enemy
        
        tileNodes[enemy.coord]?.setHighlight(.selected)
        
        if let intent = enemyIntents[enemy.id] {
            let prefix = enemy.stasisTurns > 0 ? "❄" : "⚠"
            for targetCoord in intent.targetCoords {
                tileNodes[targetCoord]?.setHighlight(.enemyIntent(label: "\(prefix)[\(intent.indexNumber)]-\(intent.damage)"))
            }
        }
    }
    
    private func selectUnit(_ unit: UnitModel) {
        guard currentPhase == .playerTurn, unit.isAlive else { return }
        inspectedEnemy = nil
        clearHighlights()
        clearAllDamagePreviews()
        pathPreviewLine.path = nil
        selectedUnit = unit
        refreshHighlightsForSelectedUnit()
    }
    
    private func refreshHighlightsForSelectedUnit() {
        clearHighlights()
        clearAllDamagePreviews()
        pathPreviewLine.path = nil
        reachableTiles.removeAll()
        actionTargetCoords.removeAll()
        
        guard let unit = validatedSelectedUnit() else { return }
        tileNodes[unit.coord]?.setHighlight(.selected)
        
        if isSkillMode {
            let range = unit.skillRange(slot: selectedSkillSlot)
            if unit.unitClass == .arcanist && selectedSkillSlot == .skill1 {
                for ally in units where ally.isAlive && ally.team == .player {
                    if unit.coord.manhattanDistance(to: ally.coord) <= range {
                        actionTargetCoords.insert(ally.coord)
                        tileNodes[ally.coord]?.setHighlight(.skillRange)
                        unitNodes[ally.id]?.setDamagePreview("+35 HP", isCrit: true)
                    }
                }
            } else if unit.unitClass == .shadowblade && selectedSkillSlot == .skill1 {
                for x in 0..<gridMap.columns {
                    for y in 0..<gridMap.rows {
                        let c = GridCoord(x: x, y: y)
                        guard c != unit.coord, unit.coord.manhattanDistance(to: c) <= range, gridMap.isWalkable(c) else { continue }
                        actionTargetCoords.insert(c)
                        tileNodes[c]?.setHighlight(.skillRange)
                        if let occupant = units.first(where: { $0.isAlive && $0.coord == c }) {
                            let shiftOutcome = evaluateIntentShiftOutcome(caster: unit, slot: .skill1, target: occupant)
                            let label = shiftOutcome.badgeSuffix.isEmpty ? "SWAP" : "SWAP\(shiftOutcome.badgeSuffix)"
                            unitNodes[occupant.id]?.setDamagePreview(label, isCrit: true)
                            for (victimID, dmg) in shiftOutcome.friendlyFireVictims {
                                unitNodes[victimID]?.setDamagePreview("FF! -\(dmg)", isCrit: true)
                            }
                        }
                    }
                }
            } else {
                for enemy in units where enemy.isAlive && enemy.team == .enemy {
                    if unit.coord.manhattanDistance(to: enemy.coord) <= range {
                        actionTargetCoords.insert(enemy.coord)
                        tileNodes[enemy.coord]?.setHighlight(.skillRange)
                        let shiftOutcome = evaluateIntentShiftOutcome(caster: unit, slot: selectedSkillSlot, target: enemy)
                        let previewTxt = skillPreviewText(for: unit, slot: selectedSkillSlot, target: enemy) + shiftOutcome.badgeSuffix
                        unitNodes[enemy.id]?.setDamagePreview(previewTxt, isCrit: true)
                        for (victimID, dmg) in shiftOutcome.friendlyFireVictims {
                            unitNodes[victimID]?.setDamagePreview("FF! -\(dmg)", isCrit: true)
                        }
                    }
                }
                if unit.unitClass == .arcanist && selectedSkillSlot == .skill2 {
                    highlightConductiveWaterTargets(for: unit, range: range, isSkill: true)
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
        
        let atkCost = unit.basicAttackAPCost
        if unit.currentAP >= atkCost {
            for enemy in units where enemy.isAlive && enemy.team == .enemy {
                if unit.coord.manhattanDistance(to: enemy.coord) <= unit.attackRange {
                    actionTargetCoords.insert(enemy.coord)
                    tileNodes[enemy.coord]?.setHighlight(.attackRange)
                    
                    let preview = CombatResolver.previewBasicAttack(
                        attacker: unit,
                        target: enemy,
                        allUnits: units,
                        activeRelics: activeRelics,
                        isBlinkEmpowered: shadowBlinkEmpowerIDs.contains(unit.id)
                    )
                    unitNodes[enemy.id]?.setDamagePreview(preview.badgeText, isCrit: preview.isFlanking || preview.triggersResonance)
                }
            }
            if unit.unitClass == .arcanist {
                highlightConductiveWaterTargets(for: unit, range: unit.attackRange, isSkill: false)
            }
        }
    }
    
    private func highlightConductiveWaterTargets(for unit: UnitModel, range: Int, isSkill: Bool) {
        let waterShockDmg = activeSynergy == .aetherFlux ? 25 : 15
        for x in 0..<gridMap.columns {
            for y in 0..<gridMap.rows {
                let c = GridCoord(x: x, y: y)
                guard gridMap.tileType(at: c) == .water,
                      unit.coord.manhattanDistance(to: c) <= range,
                      !units.contains(where: { $0.isAlive && $0.coord == c }) else { continue }
                
                let network = gridMap.connectedWaterTiles(from: c)
                let wetEnemies = units.filter { $0.isAlive && $0.team == .enemy && network.contains($0.coord) }
                if !wetEnemies.isEmpty {
                    actionTargetCoords.insert(c)
                    tileNodes[c]?.setHighlight(isSkill ? .skillRange : .attackRange)
                    for foe in wetEnemies {
                        unitNodes[foe.id]?.setDamagePreview("⚡H2O -\(waterShockDmg)", isCrit: true)
                    }
                }
            }
        }
    }
    
    // MARK: - Real-Time Intent Shift & Friendly Fire Simulation
    private struct IntentShiftOutcome {
        let badgeSuffix: String
        let friendlyFireVictims: [(UUID, Int)]
    }
    
    private func evaluateIntentShiftOutcome(caster: UnitModel, slot: ActiveSkillSlot, target: UnitModel) -> IntentShiftOutcome {
        guard target.team == .enemy,
              let intent = enemyIntents[target.id],
              !intent.isAoE,
              !intent.targetCoords.isEmpty else {
            return IntentShiftOutcome(badgeSuffix: "", friendlyFireVictims: [])
        }
        
        var delta: GridCoord?
        switch (caster.unitClass, slot) {
        case (.vanguard, .skill1):
            let dx = target.coord.x - caster.coord.x
            let dy = target.coord.y - caster.coord.y
            let maxPush = caster.hasUnlockedMastery ? 2 : 1
            var cursor = target.coord
            var steps = 0
            for _ in 0..<maxPush {
                let next = GridCoord(x: cursor.x + dx, y: cursor.y + dy)
                if !gridMap.isWalkable(next) || units.contains(where: { $0.isAlive && $0.id != target.id && $0.coord == next }) {
                    break
                }
                cursor = next
                steps += 1
            }
            if steps > 0 {
                delta = GridCoord(x: dx * steps, y: dy * steps)
            }
        case (.arcanist, .skill2):
            let stepX = (caster.coord.x - target.coord.x).signum()
            let stepY = (caster.coord.y - target.coord.y).signum()
            let candidateDelta = abs(caster.coord.x - target.coord.x) >= abs(caster.coord.y - target.coord.y)
                ? GridCoord(x: stepX, y: 0)
                : GridCoord(x: 0, y: stepY)
            let pullCoord = GridCoord(x: target.coord.x + candidateDelta.x, y: target.coord.y + candidateDelta.y)
            if gridMap.isWalkable(pullCoord) && !units.contains(where: { $0.isAlive && $0.coord == pullCoord }) {
                delta = candidateDelta
            }
        case (.shadowblade, .skill1):
            delta = GridCoord(x: caster.coord.x - target.coord.x, y: caster.coord.y - target.coord.y)
        case (.chronomancer, .skill2):
            let stepX = (caster.coord.x - target.coord.x).signum()
            let stepY = (caster.coord.y - target.coord.y).signum()
            let axisDelta = abs(caster.coord.x - target.coord.x) >= abs(caster.coord.y - target.coord.y)
                ? GridCoord(x: stepX, y: 0)
                : GridCoord(x: 0, y: stepY)
            var cursor = target.coord
            var steps = 0
            for _ in 0..<2 {
                let next = GridCoord(x: cursor.x + axisDelta.x, y: cursor.y + axisDelta.y)
                if next == caster.coord || !gridMap.isWalkable(next) || units.contains(where: { $0.isAlive && $0.id != target.id && $0.coord == next }) {
                    break
                }
                cursor = next
                steps += 1
            }
            if steps > 0 {
                delta = GridCoord(x: axisDelta.x * steps, y: axisDelta.y * steps)
            }
        default:
            break
        }
        
        guard let d = delta else {
            return IntentShiftOutcome(badgeSuffix: "", friendlyFireVictims: [])
        }
        
        let shiftedTargets = intent.targetCoords.map { GridCoord(x: $0.x + d.x, y: $0.y + d.y) }
        var ffVictims: [(UUID, Int)] = []
        for foe in units where foe.isAlive && foe.team == .enemy && foe.id != target.id {
            if shiftedTargets.contains(foe.coord) {
                ffVictims.append((foe.id, intent.damage))
            }
        }
        
        if !ffVictims.isEmpty {
            return IntentShiftOutcome(badgeSuffix: "->FF!", friendlyFireVictims: ffVictims)
        }
        
        let wasHittingHero = units.contains { $0.isAlive && $0.team == .player && intent.targetCoords.contains($0.coord) }
        let willHitHero = units.contains { $0.isAlive && $0.team == .player && shiftedTargets.contains($0.coord) }
        if wasHittingHero && !willHitHero {
            return IntentShiftOutcome(badgeSuffix: "->SAVE!", friendlyFireVictims: [])
        }
        
        return IntentShiftOutcome(badgeSuffix: "", friendlyFireVictims: [])
    }
    
    private func skillPreviewText(for unit: UnitModel, slot: ActiveSkillSlot, target: UnitModel) -> String {
        switch (unit.unitClass, slot) {
        case (.vanguard, .skill1):
            let dx = target.coord.x - unit.coord.x
            let dy = target.coord.y - unit.coord.y
            let pushCoord = GridCoord(x: target.coord.x + dx, y: target.coord.y + dy)
            if !gridMap.isWalkable(pushCoord) { return "WALL -45!" }
            if units.contains(where: { $0.isAlive && $0.coord == pushCoord }) { return "SLAM -35x2!" }
            return unit.hasUnlockedMastery ? "PUSH2 -25" : "PUSH -25"
        case (.vanguard, .skill2):
            return "-\(unit.attackDamage)"
        case (.arcanist, .skill2):
            let dmg = unit.attackDamage + 10
            let resDmg = activeSynergy == .toxicConduit ? 38 : 28
            return target.poisonTurns > 0 ? "⚡-\(dmg)+\(resDmg)" : "-\(dmg) PULL"
        case (.shadowblade, .skill2):
            let dmg = max(15, unit.attackDamage - 6)
            let resDmg = activeSynergy == .toxicConduit ? 38 : 28
            return target.shockTurns > 0 ? "⚡-\(dmg)+\(resDmg)" : "-\(dmg) PSN"
        case (.chronomancer, .skill1):
            return "-24 STASIS"
        case (.chronomancer, .skill2):
            return "-25 WARP"
        default:
            return ""
        }
    }
    
    // MARK: - Elemental Status, Water Conductivity & Aether Resonance
    private func conductShockThroughWater(from originCoord: GridCoord, excludingEnemyID: UUID?, sourceHero: UnitModel) {
        let waterNetwork = gridMap.connectedWaterTiles(from: originCoord)
        guard !waterNetwork.isEmpty else { return }
        
        let waterShockDmg = activeSynergy == .aetherFlux ? 25 : 15
        var conductedAny = false
        
        for foe in units where foe.isAlive && foe.team == .enemy && foe.id != excludingEnemyID && waterNetwork.contains(foe.coord) {
            conductedAny = true
            if foe.poisonTurns > 0 {
                applyElementalEffect(to: foe, element: .shock, sourceHero: sourceHero)
            } else {
                foe.shockTurns = 2
                foe.currentHP = max(0, foe.currentHP - waterShockDmg)
                recordHeroDamage(sourceHero, amount: waterShockDmg)
                if let fNode = unitNodes[foe.id] {
                    fNode.updateStatsDisplay()
                    fNode.playHitFlash()
                    showFloatingText("⚡WATER -\(waterShockDmg)!", color: .cyan, at: fNode.position)
                }
                if !foe.isAlive {
                    handleUnitDefeated(foe, killer: sourceHero)
                }
            }
        }
        
        if conductedAny && activeSynergy == .aetherFlux && sourceHero.isAlive {
            sourceHero.currentAP = min(sourceHero.maxAP, sourceHero.currentAP + 1)
            unitNodes[sourceHero.id]?.updateStatsDisplay()
        }
        checkBossEnrageTrigger()
    }
    
    private func applyElementalEffect(to target: UnitModel, element: ElementalTag, sourceHero: UnitModel) {
        guard target.isAlive, target.team == .enemy, let tNode = unitNodes[target.id] else { return }
        let pos = tNode.position
        
        if (element == .shock && target.poisonTurns > 0) || (element == .poison && target.shockTurns > 0) {
            target.shockTurns = 0
            target.poisonTurns = 0
            resonanceCount += 1
            
            let resonanceDmg = activeSynergy == .toxicConduit ? 38 : 28
            SoundEngine.shared.play(.levelUp)
            SoundEngine.shared.triggerHaptic(.heavy)
            triggerMicroHitstop(duration: 0.055)
            triggerScreenFlash(color: SKColor(red: 1.0, green: 0.94, blue: 0.55, alpha: 0.42))
            spawnShockwaveRing(at: pos, color: .yellow)
            spawnImpactParticles(at: pos, color: .yellow)
            shakeScreen(intensity: 10)
            showFloatingText("⚡RESONANCE!⚡", color: SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0), at: CGPoint(x: pos.x, y: pos.y + 18), isCrit: true)
            
            let blastTargets = units.filter { $0.isAlive && $0.team == .enemy && $0.coord.manhattanDistance(to: target.coord) <= 1 }
            for foe in blastTargets {
                foe.currentHP = max(0, foe.currentHP - resonanceDmg)
                recordHeroDamage(sourceHero, amount: resonanceDmg)
                if let fNode = unitNodes[foe.id] {
                    fNode.updateStatsDisplay()
                    fNode.playHitFlash()
                    showFloatingText("-\(resonanceDmg)", color: .yellow, at: fNode.position)
                }
                if !foe.isAlive {
                    handleUnitDefeated(foe, killer: sourceHero)
                }
            }
            checkBossEnrageTrigger()
            return
        }
        
        switch element {
        case .shock:
            target.shockTurns = 2
            tNode.updateStatsDisplay()
            showFloatingText("⚡SHOCK!", color: SKColor(red: 0.80, green: 0.55, blue: 1.0, alpha: 1.0), at: CGPoint(x: pos.x, y: pos.y + 14))
            conductShockThroughWater(from: target.coord, excludingEnemyID: target.id, sourceHero: sourceHero)
        case .poison:
            target.poisonTurns = 2
            tNode.updateStatsDisplay()
            showFloatingText("☠POISON!", color: SKColor(red: 0.18, green: 0.95, blue: 0.62, alpha: 1.0), at: CGPoint(x: pos.x, y: pos.y + 14))
        }
    }
    
    // MARK: - Step-by-Step Movement
    private func moveUnit(_ unit: UnitModel, to destination: GridCoord, apCost: Int, completion: @escaping () -> Void) {
        guard let node = unitNodes[unit.id] else { return }
        isAnimating = true
        previewMoveCoord = nil
        pathPreviewLine.path = nil
        clearHighlights()
        clearAllDamagePreviews()
        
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
            if destTile == .floor || destTile == .water {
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
            let slide = SKAction.move(to: nextPos, duration: 0.11)
            stepActions.append(SKAction.group([spawnTrail, slide]))
        }
        
        node.run(SKAction.sequence(stepActions)) { [weak self] in
            guard let self = self else { return }
            self.triggerTileEffect(at: destination, for: unit)
            self.refreshIntentAndThreatVisuals()
            self.isAnimating = false
            if self.checkWinOrLoseCondition() { return }
            completion()
        }
    }
    
    private func spawnGhostTrail(at pos: CGPoint, team: Team) {
        let ghost = SKShapeNode(rectOf: CGSize(width: tileSize * 0.42, height: tileSize * 0.42))
        ghost.fillColor = team == .player
            ? SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 0.35)
            : SKColor(red: 0.95, green: 0.25, blue: 0.35, alpha: 0.35)
        ghost.strokeColor = .clear
        ghost.position = pos
        ghost.zPosition = 6
        addChild(ghost)
        
        ghost.run(SKAction.sequence([
            SKAction.fadeOut(withDuration: 0.22),
            SKAction.removeFromParent()
        ]))
    }
    
    private func triggerTileEffect(at coord: GridCoord, for unit: UnitModel) {
        guard let unitNode = unitNodes[unit.id] else { return }
        let type = gridMap.tileType(at: coord)
        
        if type == .chest && unit.team == .player {
            SoundEngine.shared.play(.buffOrChest)
            gridMap.setTileType(.floor, at: coord)
            tileNodes[coord]?.setTerrain(.floor)
            tileNodes[coord]?.setHighlight(.normal)
            spawnImpactParticles(at: unitNode.position, color: .yellow)
            spawnShockwaveRing(at: unitNode.position, color: .yellow)
            
            unit.attackDamage += 8
            unit.maxHP += 15
            unit.currentHP = min(unit.maxHP, unit.currentHP + 25)
            unitNode.updateStatsDisplay()
            showFloatingText("BOON: +8 ATK & +25 HP!", color: .yellow, at: unitNode.position, isCrit: true)
            if currentPhase == .playerTurn { updateHUD() }
            
        } else if type == .shrine && unit.team == .player {
            SoundEngine.shared.play(.heal)
            gridMap.setTileType(.floor, at: coord)
            tileNodes[coord]?.setTerrain(.floor)
            tileNodes[coord]?.setHighlight(.normal)
            unit.currentHP = min(unit.maxHP, unit.currentHP + 25)
            unit.currentAP = min(unit.maxAP, unit.currentAP + 2)
            unitNode.updateStatsDisplay()
            unitNode.playHealPulse()
            spawnImpactParticles(at: unitNode.position, color: .cyan)
            spawnShockwaveRing(at: unitNode.position, color: .cyan)
            showFloatingText("SHRINE: +25HP +2AP!", color: .cyan, at: unitNode.position)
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
            } else {
                checkBossEnrageTrigger()
            }
        } else if type == .water && unit.team == .enemy && unit.shockTurns > 0 {
            if let hero = units.first(where: { $0.team == .player && $0.isAlive }) {
                conductShockThroughWater(from: coord, excludingEnemyID: unit.id, sourceHero: hero)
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
        enemyIntents.removeValue(forKey: target.id)
        if let targetNode = unitNodes[target.id] {
            spawnImpactParticles(at: targetNode.position, color: .white)
            targetNode.run(SKAction.sequence([
                SKAction.fadeOut(withDuration: 0.24),
                SKAction.removeFromParent()
            ]))
        }
        if target.team == .enemy {
            RunStatsManager.shared.recordEnemyDefeated()
            awardXP(to: killer, amount: 55)
        }
        refreshIntentAndThreatVisuals()
    }
    
    // MARK: - Direct Water Terrain Strike (Arcanist)
    private func performWaterConductStrike(caster: UnitModel, waterCoord: GridCoord, isSkillCast: Bool) {
        let apCost = isSkillCast ? 2 : caster.basicAttackAPCost
        guard caster.currentAP >= apCost, let casterNode = unitNodes[caster.id] else { return }
        
        isAnimating = true
        isSkillMode = false
        clearHighlights()
        clearAllDamagePreviews()
        
        caster.currentAP -= apCost
        if !isSkillCast {
            caster.attacksThisTurn += 1
        }
        casterNode.updateStatsDisplay()
        updateHUD()
        
        let targetPos = screenPosition(for: waterCoord)
        SoundEngine.shared.play(.magicBolt)
        
        fireMagicProjectile(from: casterNode.position, to: targetPos, color: .cyan) { [weak self] in
            guard let self = self else { return }
            self.spawnShockwaveRing(at: targetPos, color: .cyan)
            self.spawnImpactParticles(at: targetPos, color: .cyan)
            self.conductShockThroughWater(from: waterCoord, excludingEnemyID: nil, sourceHero: caster)
            self.finishPlayerSkill(attacker: caster)
        }
    }
    
    // MARK: - Basic Attack Execution
    private func performAttack(attacker: UnitModel, target: UnitModel, completion: @escaping () -> Void) {
        let apCost = attacker.team == .player ? attacker.basicAttackAPCost : 1
        guard attacker.currentAP >= apCost,
              let attackerNode = unitNodes[attacker.id],
              let targetNode = unitNodes[target.id] else {
            completion()
            return
        }
        
        isAnimating = true
        clearHighlights()
        clearAllDamagePreviews()
        attacker.currentAP -= apCost
        if attacker.team == .player {
            attacker.attacksThisTurn += 1
        }
        attackerNode.updateStatsDisplay()
        if currentPhase == .playerTurn { updateHUD() }
        
        let originalPos = attackerNode.position
        let targetPos = targetNode.position
        let isRanged = attacker.attackRange > 1
        
        let resolveDamage = { [weak self] in
            guard let self = self, attacker.isAlive, target.isAlive else {
                self?.isAnimating = false
                completion()
                return
            }
            
            let hadBlinkEmpower = self.shadowBlinkEmpowerIDs.remove(attacker.id) != nil
            let preview = CombatResolver.previewBasicAttack(
                attacker: attacker,
                target: target,
                allUnits: self.units,
                activeRelics: self.activeRelics,
                isBlinkEmpowered: hadBlinkEmpower
            )
            
            let finalDamage = preview.damage
            let flanked = preview.isFlanking
            
            if flanked {
                if attacker.unitClass == .shadowblade && attacker.hasUnlockedMastery && !self.flankingRefundUsedIDs.contains(attacker.id) {
                    self.flankingRefundUsedIDs.insert(attacker.id)
                    attacker.currentAP = min(attacker.maxAP, attacker.currentAP + 1)
                    attackerNode.updateStatsDisplay()
                }
                if self.activeSynergy == .bloodFlank {
                    for hero in self.units where hero.team == .player && hero.isAlive {
                        hero.currentHP = min(hero.maxHP, hero.currentHP + 8)
                        if let hNode = self.unitNodes[hero.id] {
                            hNode.updateStatsDisplay()
                            hNode.playHealPulse()
                            self.showFloatingText("+8 HP", color: .green, at: hNode.position)
                        }
                    }
                }
            }
            
            target.currentHP = max(0, target.currentHP - finalDamage)
            self.recordHeroDamage(attacker, amount: finalDamage)
            targetNode.updateStatsDisplay()
            targetNode.playHitFlash()
            self.spawnImpactParticles(at: targetPos, color: flanked ? .yellow : (isRanged ? .purple : .orange))
            
            if flanked {
                SoundEngine.shared.triggerHaptic(.heavy)
                self.triggerMicroHitstop(duration: 0.045)
                self.spawnShockwaveRing(at: targetPos, color: .yellow)
            }
            
            let dmgLabel = flanked ? "FLANK -\(finalDamage)!" : "-\(finalDamage)"
            self.showFloatingText(dmgLabel, color: SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0), at: targetPos, isCrit: flanked)
            self.shakeScreen(intensity: flanked ? 8 : 5)
            
            if !target.isAlive {
                self.handleUnitDefeated(target, killer: attacker)
            } else {
                self.checkBossEnrageTrigger()
                if attacker.team == .player {
                    if attacker.unitClass == .arcanist {
                        self.applyElementalEffect(to: target, element: .shock, sourceHero: attacker)
                    } else if attacker.unitClass == .shadowblade && hadBlinkEmpower {
                        self.applyElementalEffect(to: target, element: .poison, sourceHero: attacker)
                    }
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
                SKAction.move(to: midPos, duration: 0.08),
                SKAction.run { SoundEngine.shared.play(.meleeHit) },
                SKAction.move(to: originalPos, duration: 0.11)
            ])) {
                resolveDamage()
            }
        }
    }
    
    private func fireMagicProjectile(from start: CGPoint, to end: CGPoint, color: SKColor, completion: @escaping () -> Void) {
        let orb = SKShapeNode(rectOf: CGSize(width: 10, height: 10))
        orb.fillColor = .white
        orb.strokeColor = color
        orb.lineWidth = 2.5
        orb.position = start
        orb.zPosition = 28
        addChild(orb)
        
        let flight = SKAction.move(to: end, duration: 0.20)
        orb.run(SKAction.sequence([flight, SKAction.removeFromParent()])) {
            completion()
        }
    }
    
    private func spawnLightningArc(from start: CGPoint, to end: CGPoint, color: SKColor) {
        let path = CGMutablePath()
        path.move(to: start)
        let segments = 4
        for i in 1..<segments {
            let t = CGFloat(i) / CGFloat(segments)
            let baseX = start.x + (end.x - start.x) * t + CGFloat.random(in: -12...12)
            let baseY = start.y + (end.y - start.y) * t + CGFloat.random(in: -12...12)
            path.addLine(to: CGPoint(x: baseX, y: baseY))
        }
        path.addLine(to: end)
        
        let bolt = SKShapeNode(path: path)
        bolt.strokeColor = color
        bolt.lineWidth = 3.0
        bolt.zPosition = 32
        addChild(bolt)
        
        bolt.run(SKAction.sequence([SKAction.wait(forDuration: 0.14), SKAction.fadeOut(withDuration: 0.12), SKAction.removeFromParent()]))
    }
    
    private func spawnShockwaveRing(at position: CGPoint, color: SKColor) {
        let ring = SKShapeNode(rectOf: CGSize(width: tileSize * 0.5, height: tileSize * 0.5))
        ring.fillColor = .clear
        ring.strokeColor = color
        ring.lineWidth = 2.5
        ring.position = position
        ring.zPosition = 24
        addChild(ring)
        
        let expand = SKAction.scale(to: 2.1, duration: 0.24)
        ring.run(SKAction.sequence([SKAction.group([expand, SKAction.fadeOut(withDuration: 0.24)]), SKAction.removeFromParent()]))
    }
    
    // MARK: - Tactical Displacement & Special Skills
    private func performShieldBash(attacker: UnitModel, target: UnitModel) {
        guard attacker.currentAP >= 2,
              let attackerNode = unitNodes[attacker.id],
              let targetNode = unitNodes[target.id] else { return }
        
        isAnimating = true
        isSkillMode = false
        clearHighlights()
        clearAllDamagePreviews()
        
        attacker.currentAP -= 2
        attackerNode.updateStatsDisplay()
        updateHUD()
        
        let dx = target.coord.x - attacker.coord.x
        let dy = target.coord.y - attacker.coord.y
        let maxPushSteps = attacker.hasUnlockedMastery ? 2 : 1
        
        let originalPos = attackerNode.position
        let targetPos = targetNode.position
        
        attackerNode.run(SKAction.sequence([
            SKAction.move(to: targetPos, duration: 0.10),
            SKAction.run { SoundEngine.shared.play(.meleeHit) },
            SKAction.move(to: originalPos, duration: 0.11)
        ])) { [weak self] in
            guard let self = self else { return }
            
            var currentPos = target.coord
            var actualStepsMoved = 0
            var hitWall = false
            var collidedUnit: UnitModel?
            
            for _ in 0..<maxPushSteps {
                let nextCoord = GridCoord(x: currentPos.x + dx, y: currentPos.y + dy)
                if !self.gridMap.isWalkable(nextCoord) {
                    hitWall = true
                    break
                }
                if let other = self.units.first(where: { $0.isAlive && $0.id != target.id && $0.coord == nextCoord }) {
                    collidedUnit = other
                    break
                }
                currentPos = nextCoord
                actualStepsMoved += 1
            }
            
            if actualStepsMoved > 0 {
                target.coord = currentPos
                if var intent = self.enemyIntents[target.id], !intent.isAoE {
                    intent.targetCoords = intent.targetCoords.map {
                        GridCoord(x: $0.x + dx * actualStepsMoved, y: $0.y + dy * actualStepsMoved)
                    }
                    self.enemyIntents[target.id] = intent
                }
            }
            
            let finalizeMovementAndImpact = {
                if hitWall {
                    SoundEngine.shared.triggerHaptic(.heavy)
                    self.triggerMicroHitstop(duration: 0.045)
                    target.currentHP = max(0, target.currentHP - 45)
                    self.recordHeroDamage(attacker, amount: 45)
                    targetNode.updateStatsDisplay()
                    targetNode.playHitFlash()
                    self.spawnImpactParticles(at: targetNode.position, color: .cyan)
                    self.showFloatingText("-45 WALL SLAM!", color: .cyan, at: targetNode.position, isCrit: true)
                    self.shakeScreen(intensity: 8)
                    
                    if !target.isAlive {
                        self.handleUnitDefeated(target, killer: attacker)
                    } else {
                        self.checkBossEnrageTrigger()
                        self.applyElementalEffect(to: target, element: .shock, sourceHero: attacker)
                    }
                    self.finishPlayerSkill(attacker: attacker)
                } else if let other = collidedUnit {
                    SoundEngine.shared.triggerHaptic(.heavy)
                    self.triggerMicroHitstop(duration: 0.045)
                    target.currentHP = max(0, target.currentHP - 35)
                    other.currentHP = max(0, other.currentHP - 35)
                    self.recordHeroDamage(attacker, amount: 70)
                    targetNode.updateStatsDisplay()
                    targetNode.playHitFlash()
                    self.unitNodes[other.id]?.updateStatsDisplay()
                    self.unitNodes[other.id]?.playHitFlash()
                    
                    self.spawnImpactParticles(at: targetNode.position, color: .yellow)
                    self.showFloatingText("-35 COLLIDE!", color: .yellow, at: targetNode.position, isCrit: true)
                    if let oPos = self.unitNodes[other.id]?.position {
                        self.showFloatingText("-35 COLLIDE!", color: .yellow, at: oPos, isCrit: true)
                    }
                    self.shakeScreen(intensity: 8)
                    
                    if !target.isAlive {
                        self.handleUnitDefeated(target, killer: attacker)
                    } else if self.activeSynergy == .stormBastion {
                        self.applyElementalEffect(to: target, element: .shock, sourceHero: attacker)
                    }
                    if !other.isAlive { self.handleUnitDefeated(other, killer: attacker) }
                    self.checkBossEnrageTrigger()
                    self.finishPlayerSkill(attacker: attacker)
                } else {
                    target.currentHP = max(0, target.currentHP - 25)
                    self.recordHeroDamage(attacker, amount: 25)
                    targetNode.updateStatsDisplay()
                    targetNode.playHitFlash()
                    self.spawnImpactParticles(at: targetNode.position, color: .cyan)
                    self.showFloatingText("-25 PUSH!", color: .cyan, at: targetNode.position, isCrit: true)
                    self.shakeScreen(intensity: 6)
                    
                    if !target.isAlive {
                        self.handleUnitDefeated(target, killer: attacker)
                    } else {
                        self.checkBossEnrageTrigger()
                        if self.activeSynergy == .stormBastion {
                            self.applyElementalEffect(to: target, element: .shock, sourceHero: attacker)
                        }
                        self.triggerTileEffect(at: currentPos, for: target)
                    }
                    self.finishPlayerSkill(attacker: attacker)
                }
            }
            
            if actualStepsMoved > 0 {
                targetNode.run(SKAction.move(to: self.screenPosition(for: currentPos), duration: 0.16)) {
                    finalizeMovementAndImpact()
                }
            } else {
                finalizeMovementAndImpact()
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
        clearAllDamagePreviews()
        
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
            recordHeroDamage(attacker, amount: attacker.attackDamage)
            if let eNode = unitNodes[enemy.id] {
                eNode.updateStatsDisplay()
                eNode.playHitFlash()
                showFloatingText("-\(attacker.attackDamage)", color: .yellow, at: eNode.position)
            }
            if !enemy.isAlive {
                handleUnitDefeated(enemy, killer: attacker)
            }
        }
        checkBossEnrageTrigger()
        
        run(SKAction.wait(forDuration: 0.25)) { [weak self] in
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
        clearAllDamagePreviews()
        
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
        
        run(SKAction.wait(forDuration: 0.22)) { [weak self] in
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
        clearAllDamagePreviews()
        
        caster.currentAP -= 2
        casterNode.updateStatsDisplay()
        updateHUD()
        
        spawnLightningArc(from: casterNode.position, to: primaryNode.position, color: SKColor(red: 0.82, green: 0.50, blue: 1.0, alpha: 1.0))
        
        let mainDmg = caster.attackDamage + 10
        primaryTarget.currentHP = max(0, primaryTarget.currentHP - mainDmg)
        recordHeroDamage(caster, amount: mainDmg)
        primaryNode.updateStatsDisplay()
        primaryNode.playHitFlash()
        spawnImpactParticles(at: primaryNode.position, color: .purple)
        showFloatingText("-\(mainDmg) BOLT!", color: SKColor(red: 0.80, green: 0.50, blue: 1.0, alpha: 1.0), at: primaryNode.position, isCrit: true)
        shakeScreen(intensity: 7)
        
        if !primaryTarget.isAlive {
            handleUnitDefeated(primaryTarget, killer: caster)
        } else {
            checkBossEnrageTrigger()
            applyElementalEffect(to: primaryTarget, element: .shock, sourceHero: caster)
            let oldCoord = primaryTarget.coord
            let stepX = (caster.coord.x - oldCoord.x).signum()
            let stepY = (caster.coord.y - oldCoord.y).signum()
            let pullCoord = abs(caster.coord.x - oldCoord.x) >= abs(caster.coord.y - oldCoord.y)
                ? GridCoord(x: oldCoord.x + stepX, y: oldCoord.y)
                : GridCoord(x: oldCoord.x, y: oldCoord.y + stepY)
            
            if gridMap.isWalkable(pullCoord) && !units.contains(where: { $0.isAlive && $0.coord == pullCoord }) {
                let dx = pullCoord.x - oldCoord.x
                let dy = pullCoord.y - oldCoord.y
                primaryTarget.coord = pullCoord
                if var intent = enemyIntents[primaryTarget.id], !intent.isAoE {
                    intent.targetCoords = intent.targetCoords.map { GridCoord(x: $0.x + dx, y: $0.y + dy) }
                    enemyIntents[primaryTarget.id] = intent
                }
                primaryNode.run(SKAction.move(to: screenPosition(for: pullCoord), duration: 0.14)) { [weak self] in
                    self?.triggerTileEffect(at: pullCoord, for: primaryTarget)
                }
            }
        }
        
        let extraTargetsCount = caster.hasUnlockedMastery ? 2 : 1
        let secondaries = units.filter {
            $0.isAlive && $0.team == .enemy && $0.id != primaryTarget.id && $0.coord.manhattanDistance(to: primaryTarget.coord) <= 3
        }.prefix(extraTargetsCount)
        
        for secondary in secondaries {
            guard let secNode = unitNodes[secondary.id] else { continue }
            spawnLightningArc(from: primaryNode.position, to: secNode.position, color: .cyan)
            let arcDmg = 25
            secondary.currentHP = max(0, secondary.currentHP - arcDmg)
            recordHeroDamage(caster, amount: arcDmg)
            secNode.updateStatsDisplay()
            secNode.playHitFlash()
            spawnImpactParticles(at: secNode.position, color: .cyan)
            showFloatingText("-\(arcDmg) ARC!", color: .cyan, at: secNode.position)
            if !secondary.isAlive {
                handleUnitDefeated(secondary, killer: caster)
            } else {
                checkBossEnrageTrigger()
                applyElementalEffect(to: secondary, element: .shock, sourceHero: caster)
            }
        }
        
        run(SKAction.wait(forDuration: 0.28)) { [weak self] in
            self?.finishPlayerSkill(attacker: caster)
        }
    }
    
    private func performShadowBlink(rogue: UnitModel, to destination: GridCoord) {
        guard rogue.currentAP >= 2, let rogueNode = unitNodes[rogue.id] else { return }
        
        SoundEngine.shared.play(.magicBolt)
        SoundEngine.shared.triggerHaptic(.medium)
        isAnimating = true
        isSkillMode = false
        clearHighlights()
        clearAllDamagePreviews()
        
        rogue.currentAP -= 2
        if activeSynergy == .shadowWarp && !shadowWarpRefundUsed {
            shadowWarpRefundUsed = true
            rogue.currentAP = min(rogue.maxAP, rogue.currentAP + 1)
        }
        shadowBlinkEmpowerIDs.insert(rogue.id)
        rogueNode.updateStatsDisplay()
        updateHUD()
        
        let startCoord = rogue.coord
        let startPos = rogueNode.position
        let destPos = screenPosition(for: destination)
        let emerald = SKColor(red: 0.10, green: 0.92, blue: 0.60, alpha: 1.0)
        
        spawnImpactParticles(at: startPos, color: emerald)
        
        if let swapTarget = units.first(where: { $0.isAlive && $0.coord == destination }),
           let swapNode = unitNodes[swapTarget.id] {
            let dx = startCoord.x - destination.x
            let dy = startCoord.y - destination.y
            rogue.coord = destination
            swapTarget.coord = startCoord
            
            if var intent = enemyIntents[swapTarget.id], !intent.isAoE {
                intent.targetCoords = intent.targetCoords.map { GridCoord(x: $0.x + dx, y: $0.y + dy) }
                enemyIntents[swapTarget.id] = intent
            }
            
            rogueNode.run(SKAction.move(to: destPos, duration: 0.14))
            swapNode.run(SKAction.move(to: startPos, duration: 0.14)) { [weak self] in
                guard let self = self else { return }
                self.spawnImpactParticles(at: destPos, color: emerald)
                self.showFloatingText("SWAP! +12 & PSN", color: emerald, at: destPos, isCrit: true)
                self.triggerTileEffect(at: destination, for: rogue)
                self.triggerTileEffect(at: startCoord, for: swapTarget)
                self.finishPlayerSkill(attacker: rogue)
            }
            return
        }
        
        rogue.coord = destination
        rogueNode.run(SKAction.sequence([
            SKAction.fadeAlpha(to: 0.15, duration: 0.07),
            SKAction.move(to: destPos, duration: 0.04),
            SKAction.fadeAlpha(to: 1.0, duration: 0.07)
        ])) { [weak self] in
            guard let self = self else { return }
            self.spawnImpactParticles(at: destPos, color: emerald)
            self.showFloatingText("BLINK! +12 & PSN", color: emerald, at: destPos, isCrit: true)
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
        clearAllDamagePreviews()
        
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
            recordHeroDamage(rogue, amount: fanDmg)
            if let eNode = unitNodes[enemy.id] {
                eNode.updateStatsDisplay()
                eNode.playHitFlash()
                spawnImpactParticles(at: eNode.position, color: emerald)
                showFloatingText("-\(fanDmg)", color: emerald, at: eNode.position)
            }
            if !enemy.isAlive {
                handleUnitDefeated(enemy, killer: rogue)
            } else {
                checkBossEnrageTrigger()
                applyElementalEffect(to: enemy, element: .poison, sourceHero: rogue)
            }
        }
        
        run(SKAction.wait(forDuration: 0.25)) { [weak self] in
            self?.finishPlayerSkill(attacker: rogue)
        }
    }
    
    // MARK: - Chronomancer Skills (Stasis & Time Warp)
    private func performChronoStasis(caster: UnitModel, target: UnitModel) {
        guard caster.currentAP >= 2,
              let casterNode = unitNodes[caster.id],
              let targetNode = unitNodes[target.id] else { return }
        
        SoundEngine.shared.play(.magicBolt)
        SoundEngine.shared.triggerHaptic(.medium)
        isAnimating = true
        isSkillMode = false
        clearHighlights()
        clearAllDamagePreviews()
        
        caster.currentAP -= 2
        casterNode.updateStatsDisplay()
        updateHUD()
        
        let gold = SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
        fireMagicProjectile(from: casterNode.position, to: targetNode.position, color: gold) { [weak self] in
            guard let self = self else { return }
            let dmg = 24
            target.currentHP = max(0, target.currentHP - dmg)
            self.recordHeroDamage(caster, amount: dmg)
            target.stasisTurns = 1
            targetNode.updateStatsDisplay()
            targetNode.playHitFlash()
            self.spawnShockwaveRing(at: targetNode.position, color: .cyan)
            self.spawnImpactParticles(at: targetNode.position, color: gold)
            self.showFloatingText("❄STASIS -\(dmg)!", color: .cyan, at: targetNode.position, isCrit: true)
            
            if self.activeSynergy == .chronoFortress,
               let lowestAlly = self.units.filter({ $0.team == .player && $0.isAlive }).min(by: { $0.currentHP < $1.currentHP }) {
                lowestAlly.currentHP = min(lowestAlly.maxHP, lowestAlly.currentHP + 15)
                if let aNode = self.unitNodes[lowestAlly.id] {
                    aNode.updateStatsDisplay()
                    aNode.playHealPulse()
                    self.showFloatingText("+15 HP", color: .green, at: aNode.position)
                }
            }
            
            if !target.isAlive {
                self.handleUnitDefeated(target, killer: caster)
            } else {
                self.checkBossEnrageTrigger()
                if caster.hasUnlockedMastery {
                    self.applyElementalEffect(to: target, element: .shock, sourceHero: caster)
                }
            }
            self.finishPlayerSkill(attacker: caster)
        }
    }
    
    private func performTimeWarp(caster: UnitModel, target: UnitModel) {
        guard caster.currentAP >= 2,
              let casterNode = unitNodes[caster.id],
              let targetNode = unitNodes[target.id] else { return }
        
        SoundEngine.shared.play(.magicBolt)
        SoundEngine.shared.triggerHaptic(.medium)
        isAnimating = true
        isSkillMode = false
        clearHighlights()
        clearAllDamagePreviews()
        
        caster.currentAP -= 2
        if activeSynergy == .shadowWarp && !shadowWarpRefundUsed {
            shadowWarpRefundUsed = true
            caster.currentAP = min(caster.maxAP, caster.currentAP + 1)
        }
        casterNode.updateStatsDisplay()
        updateHUD()
        
        let dmg = 25
        target.currentHP = max(0, target.currentHP - dmg)
        recordHeroDamage(caster, amount: dmg)
        targetNode.updateStatsDisplay()
        targetNode.playHitFlash()
        spawnImpactParticles(at: targetNode.position, color: .cyan)
        showFloatingText("-\(dmg) WARP!", color: .cyan, at: targetNode.position, isCrit: true)
        
        if !target.isAlive {
            handleUnitDefeated(target, killer: caster)
            finishPlayerSkill(attacker: caster)
            return
        }
        
        checkBossEnrageTrigger()
        
        let stepX = (caster.coord.x - target.coord.x).signum()
        let stepY = (caster.coord.y - target.coord.y).signum()
        let axisDelta = abs(caster.coord.x - target.coord.x) >= abs(caster.coord.y - target.coord.y)
            ? GridCoord(x: stepX, y: 0)
            : GridCoord(x: 0, y: stepY)
        
        var cursor = target.coord
        var steps = 0
        for _ in 0..<2 {
            let next = GridCoord(x: cursor.x + axisDelta.x, y: cursor.y + axisDelta.y)
            if next == caster.coord || !gridMap.isWalkable(next) || units.contains(where: { $0.isAlive && $0.id != target.id && $0.coord == next }) {
                break
            }
            cursor = next
            steps += 1
        }
        
        if steps > 0 {
            let dx = axisDelta.x * steps
            let dy = axisDelta.y * steps
            target.coord = cursor
            if var intent = enemyIntents[target.id], !intent.isAoE {
                intent.targetCoords = intent.targetCoords.map { GridCoord(x: $0.x + dx, y: $0.y + dy) }
                enemyIntents[target.id] = intent
            }
            targetNode.run(SKAction.move(to: screenPosition(for: cursor), duration: 0.16)) { [weak self] in
                guard let self = self else { return }
                self.triggerTileEffect(at: cursor, for: target)
                self.finishPlayerSkill(attacker: caster)
            }
        } else {
            finishPlayerSkill(attacker: caster)
        }
    }
    
    private func finishPlayerSkill(attacker: UnitModel) {
        isAnimating = false
        refreshIntentAndThreatVisuals()
        if checkWinOrLoseCondition() { return }
        if attacker.isAlive {
            selectUnit(attacker)
        } else {
            clearSelection()
        }
    }
    
    // MARK: - Enemy Turn
    private func executeEnemyTurn() {
        lastMoveSnapshot = nil
        clearSelection()
        currentPhase = .enemyTurn
        
        resolveSpawnPortals()
        if checkWinOrLoseCondition() { return }
        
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
        checkBossEnrageTrigger()
        if checkWinOrLoseCondition() { return }
        
        let aliveEnemies = units.filter { $0.team == .enemy && $0.isAlive }
        var resolvedAnyIntent = false
        var preservedStasisIntents: [UUID: ActiveEnemyIntent] = [:]
        
        for enemy in aliveEnemies {
            guard let intent = enemyIntents[enemy.id], !intent.targetCoords.isEmpty else { continue }
            
            if enemy.stasisTurns > 0 {
                preservedStasisIntents[enemy.id] = intent
                if let eNode = unitNodes[enemy.id] {
                    showFloatingText("❄ STASIS HELD!", color: .cyan, at: eNode.position)
                }
                continue
            }
            
            resolvedAnyIntent = true
            for c in intent.targetCoords where gridMap.isValid(c) {
                let pos = screenPosition(for: c)
                spawnImpactParticles(at: pos, color: .red)
                spawnShockwaveRing(at: pos, color: .orange)
                
                if let victim = units.first(where: { $0.isAlive && $0.coord == c }),
                   let vNode = unitNodes[victim.id] {
                    victim.currentHP = max(0, victim.currentHP - intent.damage)
                    vNode.updateStatsDisplay()
                    vNode.playHitFlash()
                    if victim.team == .enemy {
                        friendlyFireCount += 1
                    }
                    let tag = victim.team == .enemy ? "FRIENDLY FIRE -\(intent.damage)!" : "-\(intent.damage)!"
                    showFloatingText(tag, color: victim.team == .enemy ? .yellow : .red, at: vNode.position, isCrit: true)
                    if !victim.isAlive {
                        handleUnitDefeated(victim)
                    }
                }
            }
        }
        
        if resolvedAnyIntent {
            SoundEngine.shared.play(.meleeHit)
            SoundEngine.shared.triggerHaptic(.heavy)
            shakeScreen(intensity: 8)
            checkBossEnrageTrigger()
        }
        
        enemyIntents = preservedStasisIntents
        clearHighlights()
        if checkWinOrLoseCondition() { return }
        
        let remainingEnemies = units.filter { $0.team == .enemy && $0.isAlive }
        for enemy in remainingEnemies {
            let baseAP = enemy.unitClass == .shadowAssassin ? 4 : 3
            if enemy.shockTurns > 0 {
                enemy.shockTurns -= 1
                enemy.currentAP = max(1, baseAP - 1)
                unitNodes[enemy.id]?.updateStatsDisplay()
            } else {
                enemy.currentAP = baseAP
            }
        }
        
        let maxExistingIndex = preservedStasisIntents.values.map { $0.indexNumber }.max() ?? 0
        let delayBeforeMove = resolvedAnyIntent ? 0.45 : 0.15
        run(SKAction.wait(forDuration: delayBeforeMove)) { [weak self] in
            self?.processNextEnemyMoveAndLock(index: 0, enemies: remainingEnemies, nextIntentIndex: maxExistingIndex + 1)
        }
    }
    
    private func processNextEnemyMoveAndLock(index: Int, enemies: [UnitModel], nextIntentIndex: Int) {
        if checkWinOrLoseCondition() { return }
        
        guard index < enemies.count else {
            refreshIntentAndThreatVisuals()
            run(SKAction.wait(forDuration: 0.30)) { [weak self] in
                self?.startPlayerTurn()
            }
            return
        }
        
        let enemy = enemies[index]
        guard enemy.isAlive else {
            processNextEnemyMoveAndLock(index: index + 1, enemies: enemies, nextIntentIndex: nextIntentIndex)
            return
        }
        
        if enemy.stasisTurns > 0 {
            enemy.stasisTurns -= 1
            if let frozenIntent = enemyIntents[enemy.id] {
                unitNodes[enemy.id]?.setIntentText("[\(frozenIntent.indexNumber)]⚔\(frozenIntent.damage)")
            }
            processNextEnemyMoveAndLock(index: index + 1, enemies: enemies, nextIntentIndex: nextIntentIndex)
            return
        }
        
        run(SKAction.wait(forDuration: 0.24)) { [weak self] in
            guard let self = self else { return }
            let plan = EnemyAI.planMoveAndIntent(for: enemy, allUnits: self.units, grid: self.gridMap)
            
            let lockAndAdvance = {
                var updatedIntentIdx = nextIntentIndex
                if enemy.isAlive && !plan.lockedTargets.isEmpty {
                    let finalDmg = (enemy.unitClass == .golemBoss && self.hasBossEnraged) ? plan.damage + 10 : plan.damage
                    self.enemyIntents[enemy.id] = ActiveEnemyIntent(
                        enemyID: enemy.id,
                        indexNumber: updatedIntentIdx,
                        targetCoords: plan.lockedTargets,
                        damage: finalDmg,
                        isAoE: plan.isAoE
                    )
                    self.unitNodes[enemy.id]?.setIntentText("[\(updatedIntentIdx)]⚔\(finalDmg)")
                    updatedIntentIdx += 1
                }
                self.processNextEnemyMoveAndLock(index: index + 1, enemies: enemies, nextIntentIndex: updatedIntentIdx)
            }
            
            if let dest = plan.moveDestination {
                let cost = enemy.coord.manhattanDistance(to: dest)
                self.moveUnit(enemy, to: dest, apCost: max(1, cost)) {
                    lockAndAdvance()
                }
            } else {
                lockAndAdvance()
            }
        }
    }
    
    private func startPlayerTurn() {
        totalTurns += 1
        lastMoveSnapshot = nil
        flankingRefundUsedIDs.removeAll()
        shadowWarpRefundUsed = false
        refreshIntentAndThreatVisuals()
        
        for player in units where player.isAlive && player.team == .player {
            let previousAP = player.currentAP
            player.regenerateTurnAP()
            if player.unitClass == .chronomancer && player.hasUnlockedPassive && totalTurns == 4 {
                player.currentAP = min(player.maxAP, player.currentAP + 1)
            }
            
            if let node = unitNodes[player.id] {
                node.updateStatsDisplay()
                let gained = player.currentAP - previousAP
                let msg = previousAP > 0 ? "+\(gained) AP (BANK)" : "+\(gained) AP"
                showFloatingText(msg, color: previousAP > 0 ? .yellow : .cyan, at: node.position)
            }
        }
        
        if currentFloor >= 3 && (totalTurns == 2 || (currentFloor == 5 && totalTurns == 4)) {
            let portalCount = currentFloor == 3 ? 1 : 2
            spawnTelegraphPortals(count: portalCount)
        }
        
        currentPhase = .playerTurn
    }
    
    private func spawnImpactParticles(at position: CGPoint, color: SKColor) {
        for _ in 0..<8 {
            let spark = SKShapeNode(rectOf: CGSize(width: 6, height: 6))
            spark.fillColor = color
            spark.strokeColor = .clear
            spark.position = position
            spark.zPosition = 25
            addChild(spark)
            
            let angle = CGFloat.random(in: 0...(2 * .pi))
            let dist = CGFloat.random(in: 18...38)
            let move = SKAction.moveBy(x: cos(angle) * dist, y: sin(angle) * dist, duration: 0.24)
            spark.run(SKAction.sequence([SKAction.group([move, SKAction.fadeOut(withDuration: 0.24)]), SKAction.removeFromParent()]))
        }
    }
    
    private func showFloatingText(_ text: String, color: SKColor, at position: CGPoint, isCrit: Bool = false) {
        let label = SKLabelNode(fontNamed: "Menlo-Bold")
        label.text = text
        label.fontSize = isCrit ? 14 : 12
        label.fontColor = color
        label.position = CGPoint(x: position.x, y: position.y + 20)
        label.zPosition = 30
        addChild(label)
        
        let floatUp = SKAction.moveBy(x: 0, y: 26, duration: 0.58)
        label.run(SKAction.sequence([
            SKAction.group([floatUp, SKAction.fadeOut(withDuration: 0.58)]),
            SKAction.removeFromParent()
        ]))
    }
    
    private func shakeScreen(intensity: CGFloat = 5) {
        let left = SKAction.moveBy(x: -intensity, y: 0, duration: 0.03)
        let right = SKAction.moveBy(x: intensity * 2, y: 0, duration: 0.03)
        let center = SKAction.moveBy(x: -intensity, y: 0, duration: 0.03)
        self.run(SKAction.sequence([left, right, center]))
    }
    
    private func checkWinOrLoseCondition() -> Bool {
        if !units.contains(where: { $0.team == .enemy && $0.isAlive }) {
            SoundEngine.shared.play(.victory)
            enemyIntents.removeAll()
            spawnPortals.values.forEach { $0.removeFromParent() }
            spawnPortals.removeAll()
            clearHighlights()
            clearAllDamagePreviews()
            
            if currentFloor == maxFloors {
                finalRunRank = computeFinalRunRank()
                RunStatsManager.shared.recordDungeonClear(isOverdrive: isOverdriveMode, rank: finalRunRank)
                RunSaveManager.shared.clearSavedRun()
                showRunSummaryOverlay()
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
            spawnPortals.values.forEach { $0.removeFromParent() }
            spawnPortals.removeAll()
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
        clearAllDamagePreviews()
        clearHighlights()
    }
    
    private func clearHighlights() {
        for (coord, node) in tileNodes {
            applyBaseTileVisual(node, at: coord)
        }
    }
    
    private func readyHeroesCount() -> Int {
        units.filter { $0.team == .player && $0.isAlive && $0.currentAP > 0 }.count
    }

    private func validatedSelectedUnit() -> UnitModel? {
        guard let unit = selectedUnit, unit.isAlive else {
            selectedUnit = nil
            return nil
        }
        return unit
    }
}
