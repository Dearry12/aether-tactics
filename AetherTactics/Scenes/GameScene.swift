import SpriteKit

final class GameScene: SKScene {
    private var gridMap = GridMap(columns: 6, rows: 6)
    private var tileNodes: [GridCoord: TileNode] = [:]
    
    private var units: [UnitModel] = []
    private var unitNodes: [UUID: UnitNode] = [:]
    
    private var tileSize: CGFloat = 50.0
    private var gridOrigin: CGPoint = .zero
    
    // Dungeon State
    private var currentFloor: Int = 1
    private let maxFloors: Int = 3
    
    // Turn & FSM State
    private var currentPhase: TurnPhase = .playerTurn {
        didSet { updateHUD() }
    }
    private var selectedUnit: UnitModel? {
        didSet {
            isSkillMode = false
            previewMoveCoord = nil
            updateHUD()
        }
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
    
    // Path Preview Line Node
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
    
    private let skillButton = SKShapeNode(rectOf: CGSize(width: 156, height: 42), cornerRadius: 10)
    private let skillButtonLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
    
    private let actionButton = SKShapeNode(rectOf: CGSize(width: 156, height: 42), cornerRadius: 10)
    private let actionButtonLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
    
    // Pause / Menu Overlay
    private let pauseOverlay = SKNode()
    
    override func didMove(to view: SKView) {
        backgroundColor = SKColor(red: 0.05, green: 0.06, blue: 0.09, alpha: 1.0)
        calculateGridMetrics()
        setupPathPreviewNode()
        setupHUD()
        setupPauseOverlay()
        startNewRun()
    }
    
    private func calculateGridMetrics() {
        let padding: CGFloat = 34.0
        let availableWidth = size.width - (padding * 2)
        tileSize = floor(availableWidth / CGFloat(gridMap.columns))
        
        let totalGridWidth = tileSize * CGFloat(gridMap.columns)
        let totalGridHeight = tileSize * CGFloat(gridMap.rows)
        
        gridOrigin = CGPoint(
            x: (size.width - totalGridWidth) / 2.0,
            y: (size.height - totalGridHeight) / 2.0 + 38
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
        
        floorLabel.fontSize = 11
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
        
        // Bottom Tactical Inspector Card
        let cardWidth = headerWidth
        let cardHeight: CGFloat = 108
        let cardY = gridOrigin.y - 64
        
        let cardPath = CGPath(roundedRect: CGRect(x: -cardWidth / 2, y: -cardHeight / 2, width: cardWidth, height: cardHeight), cornerWidth: 12, cornerHeight: 12, transform: nil)
        inspectorCard.path = cardPath
        inspectorCard.fillColor = SKColor(red: 0.09, green: 0.11, blue: 0.17, alpha: 1.0)
        inspectorCard.strokeColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.35)
        inspectorCard.lineWidth = 1.5
        inspectorCard.position = CGPoint(x: size.width / 2, y: cardY)
        inspectorCard.zPosition = 20
        addChild(inspectorCard)
        
        unitTitleLabel.fontSize = 14
        unitTitleLabel.fontColor = .white
        unitTitleLabel.horizontalAlignmentMode = .left
        unitTitleLabel.position = CGPoint(x: -cardWidth / 2 + 14, y: cardHeight / 2 - 22)
        inspectorCard.addChild(unitTitleLabel)
        
        unitStatsLabel.fontSize = 12
        unitStatsLabel.fontColor = SKColor(red: 0.0, green: 0.85, blue: 1.0, alpha: 1.0)
        unitStatsLabel.horizontalAlignmentMode = .left
        unitStatsLabel.position = CGPoint(x: -cardWidth / 2 + 14, y: cardHeight / 2 - 40)
        inspectorCard.addChild(unitStatsLabel)
        
        for i in 0..<5 {
            let pip = SKShapeNode(rectOf: CGSize(width: 14, height: 10), cornerRadius: 2.5)
            pip.position = CGPoint(x: cardWidth / 2 - 90 + CGFloat(i) * 18, y: cardHeight / 2 - 18)
            pip.lineWidth = 1.2
            pip.strokeColor = SKColor(white: 1.0, alpha: 0.4)
            inspectorCard.addChild(pip)
            hudApPips.append(pip)
        }
        
        skillDescLabel.fontSize = 11.5
        skillDescLabel.fontColor = SKColor(white: 0.86, alpha: 1.0)
        skillDescLabel.numberOfLines = 2
        skillDescLabel.preferredMaxLayoutWidth = cardWidth - 28
        skillDescLabel.horizontalAlignmentMode = .left
        skillDescLabel.verticalAlignmentMode = .top
        skillDescLabel.position = CGPoint(x: -cardWidth / 2 + 14, y: cardHeight / 2 - 52)
        inspectorCard.addChild(skillDescLabel)
        
        let buttonsY = cardY - cardHeight / 2 - 32
        
        skillButton.lineWidth = 2.0
        skillButton.position = CGPoint(x: size.width / 2 - 84, y: buttonsY)
        skillButton.zPosition = 20
        skillButton.name = "skillButton"
        
        skillButtonLabel.fontSize = 12.5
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
        
        actionButtonLabel.fontSize = 13
        actionButtonLabel.fontColor = .white
        actionButtonLabel.verticalAlignmentMode = .center
        actionButtonLabel.name = "actionButton"
        actionButton.addChild(actionButtonLabel)
        addChild(actionButton)
    }
    
    private func setupPauseOverlay() {
        pauseOverlay.zPosition = 60
        pauseOverlay.isHidden = true
        
        let dim = SKShapeNode(rectOf: size)
        dim.fillColor = SKColor(white: 0.0, alpha: 0.80)
        dim.strokeColor = .clear
        dim.position = CGPoint(x: size.width / 2, y: size.height / 2)
        pauseOverlay.addChild(dim)
        
        let modal = SKShapeNode(rectOf: CGSize(width: 260, height: 270), cornerRadius: 16)
        modal.fillColor = SKColor(red: 0.10, green: 0.12, blue: 0.18, alpha: 1.0)
        modal.strokeColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.85)
        modal.lineWidth = 2.0
        modal.position = CGPoint(x: size.width / 2, y: size.height / 2)
        pauseOverlay.addChild(modal)
        
        let title = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        title.text = "GAME MENU"
        title.fontSize = 20
        title.fontColor = .white
        title.position = CGPoint(x: 0, y: 92)
        modal.addChild(title)
        
        let items: [(String, String, CGFloat, SKColor)] = [
            ("RESUME BATTLE", "resumeBtn", 34, SKColor(red: 0.0, green: 0.72, blue: 0.96, alpha: 1.0)),
            ("RESTART DUNGEON", "restartRunBtn", -24, SKColor(red: 0.18, green: 0.22, blue: 0.30, alpha: 1.0)),
            ("BACK TO HOME", "homeBtn", -82, SKColor(red: 0.35, green: 0.16, blue: 0.20, alpha: 1.0))
        ]
        
        for (label, name, yPos, color) in items {
            let btn = SKShapeNode(rectOf: CGSize(width: 205, height: 42), cornerRadius: 10)
            btn.fillColor = color
            btn.strokeColor = SKColor(white: 1.0, alpha: 0.4)
            btn.lineWidth = 1.5
            btn.position = CGPoint(x: 0, y: yPos)
            btn.name = name
            
            let txt = SKLabelNode(fontNamed: "AvenirNext-Bold")
            txt.text = label
            txt.fontSize = 13
            txt.fontColor = .white
            txt.verticalAlignmentMode = .center
            txt.name = name
            btn.addChild(txt)
            modal.addChild(btn)
        }
        
        addChild(pauseOverlay)
    }
    
    private func startNewRun() {
        currentFloor = 1
        units.removeAll()
        
        let vanguard = UnitModel(name: "Vanguard", team: .player, unitClass: .vanguard, coord: GridCoord(x: 1, y: 0), maxHP: 120, initialAP: 3, attackRange: 1, attackDamage: 30)
        let arcanist = UnitModel(name: "Arcanist", team: .player, unitClass: .arcanist, coord: GridCoord(x: 4, y: 0), maxHP: 80, initialAP: 3, attackRange: 3, attackDamage: 35)
        units = [vanguard, arcanist]
        
        setupFloor(currentFloor)
    }
    
    private func setupFloor(_ floorNum: Int) {
        tileNodes.values.forEach { $0.removeFromParent() }
        unitNodes.values.forEach { $0.removeFromParent() }
        tileNodes.removeAll()
        unitNodes.removeAll()
        pathPreviewLine.path = nil
        
        units.removeAll { $0.team == .enemy }
        let startCoords = [GridCoord(x: 1, y: 0), GridCoord(x: 4, y: 0)]
        for (idx, player) in units.enumerated() where player.isAlive {
            player.coord = startCoords[idx % startCoords.count]
            player.resetFloorAP()
        }
        
        if floorNum == 1 {
            units.append(UnitModel(name: "Skel-A", team: .enemy, unitClass: .skeletonMinion, coord: GridCoord(x: 1, y: 4), maxHP: 75, initialAP: 3, attackRange: 1, attackDamage: 20))
            units.append(UnitModel(name: "Skel-B", team: .enemy, unitClass: .skeletonMinion, coord: GridCoord(x: 4, y: 4), maxHP: 75, initialAP: 3, attackRange: 1, attackDamage: 20))
        } else if floorNum == 2 {
            units.append(UnitModel(name: "Skel-A", team: .enemy, unitClass: .skeletonMinion, coord: GridCoord(x: 0, y: 4), maxHP: 85, initialAP: 3, attackRange: 1, attackDamage: 25))
            units.append(UnitModel(name: "Skel-B", team: .enemy, unitClass: .skeletonMinion, coord: GridCoord(x: 5, y: 4), maxHP: 85, initialAP: 3, attackRange: 1, attackDamage: 25))
            units.append(UnitModel(name: "Wraith", team: .enemy, unitClass: .skeletonMinion, coord: GridCoord(x: 3, y: 5), maxHP: 95, initialAP: 3, attackRange: 2, attackDamage: 25))
        } else {
            units.append(UnitModel(name: "Golem", team: .enemy, unitClass: .golemBoss, coord: GridCoord(x: 2, y: 5), maxHP: 220, initialAP: 3, attackRange: 1, attackDamage: 38))
            units.append(UnitModel(name: "Guard", team: .enemy, unitClass: .skeletonMinion, coord: GridCoord(x: 4, y: 4), maxHP: 80, initialAP: 3, attackRange: 1, attackDamage: 22))
        }
        
        generateDungeonLayout()
        renderGrid()
        renderUnits()
        
        isAnimating = false
        selectedUnit = nil
        currentPhase = .playerTurn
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
        
        for (i, coord) in candidates.prefix(6).enumerated() {
            if i < 3 {
                gridMap.setTileType(.obstacle, at: coord)
            } else if i == 3 {
                gridMap.setTileType(.chest, at: coord)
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
        switch gridMap.tileType(at: coord) {
        case .floor: node.setHighlight(.normal)
        case .obstacle: node.setHighlight(.obstacle)
        case .chest: node.setHighlight(.chest)
        case .trap: node.setHighlight(.trap)
        }
    }
    
    private func renderUnits() {
        for unit in units where unit.isAlive {
            let node = UnitNode(model: unit, tileSize: tileSize)
            node.position = screenPosition(for: unit.coord)
            node.zPosition = 10
            addChild(node)
            unitNodes[unit.id] = node
        }
    }
    
    private func updateHUD() {
        floorLabel.text = currentFloor == maxFloors ? "FLOOR \(currentFloor)/\(maxFloors) • BOSS CHAMBER" : "DUNGEON FLOOR \(currentFloor)/\(maxFloors)"
        
        hudApPips.forEach { $0.isHidden = true }
        skillButton.isHidden = false
        inspectorCard.strokeColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.35)
        
        switch currentPhase {
        case .playerTurn:
            phaseLabel.text = "PLAYER TURN"
            phaseLabel.fontColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 1.0)
            
            if let unit = selectedUnit {
                unitTitleLabel.text = "\(unit.name.uppercased()) • \(unit.roleTag)"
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
                
                // Jika sedang preview pergerakan petak, tampilkan konfirmasi & rekomendasi
                if let previewCoord = previewMoveCoord, let cost = reachableTiles[previewCoord] {
                    let remainingAP = unit.currentAP - cost
                    let tacticalAdvice: String
                    if gridMap.tileType(at: previewCoord) == .trap {
                        tacticalAdvice = "WARNING: Spike Trap tile (-15 HP)! Tap tile again to confirm."
                    } else if remainingAP == 0 {
                        tacticalAdvice = "Uses ALL AP (0 left for Attack/Skill). Tap tile again or CONFIRM."
                    } else if remainingAP == 1 {
                        tacticalAdvice = "Leaves 1 AP (Enough for Basic Attack, not 2 AP Skill). Tap to confirm."
                    } else {
                        tacticalAdvice = "Leaves \(remainingAP) AP (Enough for Skill or Attack!). Tap to confirm."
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
                    skillDescLabel.text = unit.skillDescription
                    
                    skillButtonLabel.text = isSkillMode ? "CANCEL SKILL" : unit.skillTitle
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
                unitTitleLabel.text = "SELECT A HERO UNIT"
                unitStatsLabel.text = "AP Banking Active (+3 AP/Turn, Max 5 AP)"
                skillDescLabel.text = "Green tiles show AP movement cost (-1, -2, -3). Tap once to preview path, tap again to move."
                skillButton.isHidden = true
                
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
            skillDescLabel.text = "Watch enemy attack ranges and trap positions."
            
        case .victory:
            skillButton.isHidden = true
            actionButton.alpha = 1.0
            actionButton.fillColor = SKColor(red: 0.14, green: 0.55, blue: 0.32, alpha: 1.0)
            if currentFloor < maxFloors {
                phaseLabel.text = "FLOOR \(currentFloor) CLEARED!"
                phaseLabel.fontColor = SKColor(red: 0.18, green: 0.85, blue: 0.45, alpha: 1.0)
                actionButtonLabel.text = "NEXT FLOOR (\(currentFloor + 1))"
                unitTitleLabel.text = "STAIRWAY UNLOCKED"
                unitStatsLabel.text = "Party HP carries over to Floor \(currentFloor + 1)"
                skillDescLabel.text = "Tap NEXT FLOOR to descend deeper into the dungeon."
            } else {
                phaseLabel.text = "DUNGEON CONQUERED!"
                phaseLabel.fontColor = SKColor(red: 1.0, green: 0.82, blue: 0.20, alpha: 1.0)
                actionButtonLabel.text = "PLAY AGAIN"
                unitTitleLabel.text = "VICTORY!"
                unitStatsLabel.text = "All 3 Dungeon Floors Cleared"
                skillDescLabel.text = "You defeated the Golem Boss! Tap PLAY AGAIN for a new procedural run."
            }
            
        case .defeat:
            skillButton.isHidden = true
            phaseLabel.text = "PARTY FALLEN"
            phaseLabel.fontColor = SKColor(red: 0.95, green: 0.25, blue: 0.30, alpha: 1.0)
            actionButtonLabel.text = "RETRY RUN"
            actionButton.fillColor = SKColor(red: 0.55, green: 0.18, blue: 0.22, alpha: 1.0)
            actionButton.alpha = 1.0
            unitTitleLabel.text = "DEFEATED ON FLOOR \(currentFloor)"
            unitStatsLabel.text = "Your party was wiped out"
            skillDescLabel.text = "Tip: Bank unused AP for double-action turns or push enemies onto orange spike traps."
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
        
        if !pauseOverlay.isHidden {
            if tappedNodes.contains(where: { $0.name == "resumeBtn" }) {
                pauseOverlay.isHidden = true
            } else if tappedNodes.contains(where: { $0.name == "restartRunBtn" }) {
                pauseOverlay.isHidden = true
                startNewRun()
            } else if tappedNodes.contains(where: { $0.name == "homeBtn" }) {
                let menuScene = MainMenuScene(size: self.size)
                menuScene.scaleMode = .aspectFill
                view?.presentScene(menuScene, transition: SKTransition.fade(withDuration: 0.35))
            }
            return
        }
        
        guard !isAnimating else { return }
        
        if tappedNodes.contains(where: { $0.name == "menuButton" }) {
            pauseOverlay.isHidden = false
            return
        }
        
        // Tombol Kanan Bawah (Confirm Move / End Turn / Next Floor / Retry)
        if tappedNodes.contains(where: { $0.name == "actionButton" }) {
            if currentPhase == .victory {
                if currentFloor < maxFloors {
                    currentFloor += 1
                    setupFloor(currentFloor)
                } else {
                    startNewRun()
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
        
        // Tombol Kiri Bawah (Cancel Move / Toggle Skill)
        if tappedNodes.contains(where: { $0.name == "skillButton" }), let unit = selectedUnit {
            if previewMoveCoord != nil {
                previewMoveCoord = nil
                refreshHighlightsForSelectedUnit()
            } else if unit.currentAP >= 2 {
                isSkillMode.toggle()
                refreshHighlightsForSelectedUnit()
            }
            return
        }
        
        if let tappedCoord = gridCoord(at: location) {
            handleTileTap(at: tappedCoord)
        }
    }
    
    private func handleTileTap(at coord: GridCoord) {
        // 1. Eksekusi Skill Mode
        if let unit = selectedUnit, isSkillMode, actionTargetCoords.contains(coord) {
            if unit.unitClass == .vanguard,
               let enemy = units.first(where: { $0.coord == coord && $0.isAlive && $0.team == .enemy }) {
                performShieldBash(attacker: unit, target: enemy)
            } else if unit.unitClass == .arcanist,
                      let ally = units.first(where: { $0.coord == coord && $0.isAlive && $0.team == .player }) {
                performAetherMend(caster: unit, target: ally)
            }
            return
        }
        
        // 2. Eksekusi Serangan Biasa
        if let unit = selectedUnit, !isSkillMode,
           actionTargetCoords.contains(coord),
           let targetEnemy = units.first(where: { $0.coord == coord && $0.isAlive && $0.team == .enemy }) {
            previewMoveCoord = nil
            performAttack(attacker: unit, target: targetEnemy) { [weak self] in
                self?.selectUnit(unit)
            }
            return
        }
        
        // 3. Seleksi Unit Pemain
        if let tappedUnit = units.first(where: { $0.coord == coord && $0.isAlive && $0.team == .player }) {
            selectUnit(tappedUnit)
            return
        }
        
        // 4. Two-Step Movement (Ketukan 1 = Preview Jalur & Sisa AP, Ketukan 2 = Konfirmasi Gerak)
        if let unit = selectedUnit, !isSkillMode, let apCost = reachableTiles[coord] {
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
    
    private func selectUnit(_ unit: UnitModel) {
        guard currentPhase == .playerTurn, unit.isAlive else { return }
        clearSelection()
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
            if unit.unitClass == .vanguard {
                for enemy in units where enemy.isAlive && enemy.team == .enemy {
                    if unit.coord.manhattanDistance(to: enemy.coord) <= unit.skillRange {
                        actionTargetCoords.insert(enemy.coord)
                        tileNodes[enemy.coord]?.setHighlight(.skillRange)
                    }
                }
            } else if unit.unitClass == .arcanist {
                for ally in units where ally.isAlive && ally.team == .player {
                    if unit.coord.manhattanDistance(to: ally.coord) <= unit.skillRange {
                        actionTargetCoords.insert(ally.coord)
                        tileNodes[ally.coord]?.setHighlight(.skillRange)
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
        
        // Gambar garis lintasan jika pemain sedang melakukan preview langkah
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
    
    private func moveUnit(_ unit: UnitModel, to destination: GridCoord, apCost: Int, completion: @escaping () -> Void) {
        guard let node = unitNodes[unit.id] else { return }
        isAnimating = true
        previewMoveCoord = nil
        pathPreviewLine.path = nil
        clearHighlights()
        
        unit.coord = destination
        unit.currentAP -= apCost
        node.updateStatsDisplay()
        if currentPhase == .playerTurn { updateHUD() }
        
        let moveAction = SKAction.move(to: screenPosition(for: destination), duration: 0.24)
        moveAction.timingMode = .easeOut
        
        node.run(moveAction) { [weak self] in
            guard let self = self else { return }
            self.triggerTileEffect(at: destination, for: unit)
            self.isAnimating = false
            if self.checkWinOrLoseCondition() { return }
            completion()
        }
    }
    
    private func triggerTileEffect(at coord: GridCoord, for unit: UnitModel) {
        guard let unitNode = unitNodes[unit.id] else { return }
        let type = gridMap.tileType(at: coord)
        
        if type == .chest && unit.team == .player {
            gridMap.setTileType(.floor, at: coord)
            tileNodes[coord]?.setHighlight(.normal)
            spawnImpactParticles(at: unitNode.position, color: .yellow)
            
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
            
        } else if type == .trap {
            let trapDamage = 15
            unit.currentHP = max(0, unit.currentHP - trapDamage)
            unitNode.updateStatsDisplay()
            unitNode.playHitFlash()
            spawnImpactParticles(at: unitNode.position, color: .orange)
            showFloatingText("TRAP -\(trapDamage)!", color: .orange, at: unitNode.position)
            shakeScreen()
            
            if !unit.isAlive {
                unitNode.run(SKAction.sequence([SKAction.fadeOut(withDuration: 0.25), SKAction.removeFromParent()]))
            }
        }
    }
    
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
        let midPos = CGPoint(
            x: originalPos.x + (targetPos.x - originalPos.x) * 0.35,
            y: originalPos.y + (targetPos.y - originalPos.y) * 0.35
        )
        
        attackerNode.run(SKAction.sequence([
            SKAction.move(to: midPos, duration: 0.1),
            SKAction.move(to: originalPos, duration: 0.12)
        ])) { [weak self] in
            guard let self = self else { return }
            
            target.currentHP = max(0, target.currentHP - attacker.attackDamage)
            targetNode.updateStatsDisplay()
            targetNode.playHitFlash()
            self.spawnImpactParticles(at: targetPos, color: .orange)
            self.showFloatingText("-\(attacker.attackDamage)", color: SKColor(red: 1.0, green: 0.85, blue: 0.2, alpha: 1.0), at: targetPos)
            self.shakeScreen()
            
            if !target.isAlive {
                targetNode.run(SKAction.sequence([SKAction.fadeOut(withDuration: 0.25), SKAction.removeFromParent()]))
            }
            
            self.isAnimating = false
            if self.checkWinOrLoseCondition() { return }
            completion()
        }
    }
    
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
            SKAction.move(to: targetPos, duration: 0.12),
            SKAction.move(to: originalPos, duration: 0.12)
        ])) { [weak self] in
            guard let self = self else { return }
            
            target.currentHP = max(0, target.currentHP - totalDamage)
            targetNode.updateStatsDisplay()
            targetNode.playHitFlash()
            self.spawnImpactParticles(at: targetNode.position, color: .cyan)
            
            let labelText = canPush ? "-\(totalDamage) BASH!" : "-\(totalDamage) SLAM!"
            self.showFloatingText(labelText, color: .cyan, at: targetNode.position)
            self.shakeScreen()
            
            if canPush && target.isAlive {
                target.coord = pushCoord
                targetNode.run(SKAction.move(to: self.screenPosition(for: pushCoord), duration: 0.18)) {
                    self.triggerTileEffect(at: pushCoord, for: target)
                    self.finishPlayerSkill(attacker: attacker)
                }
            } else {
                if !target.isAlive {
                    targetNode.run(SKAction.sequence([SKAction.fadeOut(withDuration: 0.25), SKAction.removeFromParent()]))
                }
                self.finishPlayerSkill(attacker: attacker)
            }
        }
    }
    
    private func finishPlayerSkill(attacker: UnitModel) {
        isAnimating = false
        if checkWinOrLoseCondition() { return }
        selectUnit(attacker)
    }
    
    private func performAetherMend(caster: UnitModel, target: UnitModel) {
        guard caster.currentAP >= 2,
              let casterNode = unitNodes[caster.id],
              let targetNode = unitNodes[target.id] else { return }
        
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
        showFloatingText("+\(healAmount) HP", color: SKColor(red: 0.2, green: 0.95, blue: 0.5, alpha: 1.0), at: targetNode.position)
        
        run(SKAction.wait(forDuration: 0.25)) { [weak self] in
            self?.isAnimating = false
            self?.selectUnit(caster)
        }
    }
    
    private func executeEnemyTurn() {
        clearSelection()
        currentPhase = .enemyTurn
        
        let aliveEnemies = units.filter { $0.team == .enemy && $0.isAlive }
        aliveEnemies.forEach { $0.resetFloorAP() }
        
        processNextEnemy(index: 0, enemies: aliveEnemies)
    }
    
    private func processNextEnemy(index: Int, enemies: [UnitModel]) {
        if checkWinOrLoseCondition() { return }
        
        guard index < enemies.count else {
            run(SKAction.wait(forDuration: 0.3)) { [weak self] in
                self?.startPlayerTurn()
            }
            return
        }
        
        let enemy = enemies[index]
        guard enemy.isAlive else {
            processNextEnemy(index: index + 1, enemies: enemies)
            return
        }
        
        run(SKAction.wait(forDuration: 0.35)) { [weak self] in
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
        for player in units where player.isAlive && player.team == .player {
            let previousAP = player.currentAP
            player.regenerateTurnAP()
            
            if let node = unitNodes[player.id] {
                node.updateStatsDisplay()
                let msg = previousAP > 0 ? "+\(player.currentAP - previousAP) AP (BANKED!)" : "+3 AP"
                showFloatingText(msg, color: previousAP > 0 ? .yellow : .cyan, at: node.position)
            }
        }
        currentPhase = .playerTurn
    }
    
    private func spawnImpactParticles(at position: CGPoint, color: SKColor) {
        for _ in 0..<8 {
            let spark = SKShapeNode(circleOfRadius: 3.5)
            spark.fillColor = color
            spark.strokeColor = .clear
            spark.position = position
            spark.zPosition = 25
            addChild(spark)
            
            let angle = CGFloat.random(in: 0...(2 * .pi))
            let dist = CGFloat.random(in: 18...38)
            let dx = cos(angle) * dist
            let dy = sin(angle) * dist
            
            let move = SKAction.moveBy(x: dx, y: dy, duration: 0.28)
            move.timingMode = .easeOut
            let fade = SKAction.fadeOut(withDuration: 0.28)
            spark.run(SKAction.sequence([SKAction.group([move, fade]), SKAction.removeFromParent()]))
        }
    }
    
    private func showFloatingText(_ text: String, color: SKColor, at position: CGPoint) {
        let label = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        label.text = text
        label.fontSize = 15
        label.fontColor = color
        label.position = CGPoint(x: position.x, y: position.y + 20)
        label.zPosition = 30
        addChild(label)
        
        let floatUp = SKAction.moveBy(x: 0, y: 26, duration: 0.6)
        let fade = SKAction.fadeOut(withDuration: 0.6)
        label.run(SKAction.sequence([SKAction.group([floatUp, fade]), SKAction.removeFromParent()]))
    }
    
    private func shakeScreen() {
        let left = SKAction.moveBy(x: -5, y: 0, duration: 0.04)
        let right = SKAction.moveBy(x: 10, y: 0, duration: 0.04)
        let center = SKAction.moveBy(x: -5, y: 0, duration: 0.04)
        self.run(SKAction.sequence([left, right, center]))
    }
    
    private func checkWinOrLoseCondition() -> Bool {
        if !units.contains(where: { $0.team == .enemy && $0.isAlive }) {
            currentPhase = .victory
            clearSelection()
            return true
        }
        if !units.contains(where: { $0.team == .player && $0.isAlive }) {
            currentPhase = .defeat
            clearSelection()
            return true
        }
        return false
    }
    
    private func clearSelection() {
        selectedUnit = nil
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
