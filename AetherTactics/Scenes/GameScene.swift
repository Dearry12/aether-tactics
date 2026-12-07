import SpriteKit

final class GameScene: SKScene {
    private let gridMap = GridMap(columns: 6, rows: 6)
    private var tileNodes: [GridCoord: TileNode] = [:]
    
    private var units: [UnitModel] = []
    private var unitNodes: [UUID: UnitNode] = [:]
    
    private var tileSize: CGFloat = 50.0
    private var gridOrigin: CGPoint = .zero
    
    // State & FSM
    private var currentPhase: TurnPhase = .playerTurn {
        didSet { updateHUD() }
    }
    private var selectedUnit: UnitModel? {
        didSet { updateHUD() }
    }
    private var reachableTiles: [GridCoord: Int] = [:]
    private var attackableCoords: Set<GridCoord> = []
    private var isAnimating: Bool = false
    
    // HUD Nodes
    private let phaseLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
    private let unitInfoLabel = SKLabelNode(fontNamed: "AvenirNext-Medium")
    private let endTurnButton = SKShapeNode(rectOf: CGSize(width: 160, height: 44), cornerRadius: 10)
    private let endTurnLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
    
    override func didMove(to view: SKView) {
        backgroundColor = SKColor(red: 0.05, green: 0.06, blue: 0.09, alpha: 1.0)
        calculateGridMetrics()
        renderGrid()
        setupHUD()
        spawnInitialUnits()
        updateHUD()
    }
    
    private func calculateGridMetrics() {
        let padding: CGFloat = 32.0
        let availableWidth = size.width - (padding * 2)
        tileSize = floor(availableWidth / CGFloat(gridMap.columns))
        
        let totalGridWidth = tileSize * CGFloat(gridMap.columns)
        let totalGridHeight = tileSize * CGFloat(gridMap.rows)
        
        gridOrigin = CGPoint(
            x: (size.width - totalGridWidth) / 2.0,
            y: (size.height - totalGridHeight) / 2.0
        )
    }
    
    private func renderGrid() {
        for x in 0..<gridMap.columns {
            for y in 0..<gridMap.rows {
                let coord = GridCoord(x: x, y: y)
                let tileNode = TileNode(coord: coord, size: tileSize - 4)
                tileNode.position = screenPosition(for: coord)
                tileNode.zPosition = 1
                addChild(tileNode)
                tileNodes[coord] = tileNode
            }
        }
    }
    
    private func setupHUD() {
        let topY = gridOrigin.y + (tileSize * CGFloat(gridMap.rows)) + 55
        
        phaseLabel.fontSize = 22
        phaseLabel.fontColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 1.0)
        phaseLabel.position = CGPoint(x: size.width / 2, y: topY)
        phaseLabel.zPosition = 20
        addChild(phaseLabel)
        
        unitInfoLabel.fontSize = 14
        unitInfoLabel.fontColor = SKColor(white: 0.85, alpha: 1.0)
        unitInfoLabel.position = CGPoint(x: size.width / 2, y: topY - 26)
        unitInfoLabel.zPosition = 20
        addChild(unitInfoLabel)
        
        // Tombol End Turn di bawah papan
        let bottomY = gridOrigin.y - 55
        endTurnButton.fillColor = SKColor(red: 0.16, green: 0.20, blue: 0.28, alpha: 1.0)
        endTurnButton.strokeColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 0.8)
        endTurnButton.lineWidth = 2.0
        endTurnButton.position = CGPoint(x: size.width / 2, y: bottomY)
        endTurnButton.zPosition = 20
        endTurnButton.name = "endTurnButton"
        
        endTurnLabel.text = "END TURN"
        endTurnLabel.fontSize = 15
        endTurnLabel.fontColor = .white
        endTurnLabel.verticalAlignmentMode = .center
        endTurnLabel.name = "endTurnButton"
        endTurnButton.addChild(endTurnLabel)
        addChild(endTurnButton)
    }
    
    private func updateHUD() {
        switch currentPhase {
        case .playerTurn:
            phaseLabel.text = "PLAYER TURN"
            phaseLabel.fontColor = SKColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 1.0)
            endTurnButton.alpha = 1.0
        case .enemyTurn:
            phaseLabel.text = "ENEMY TURN..."
            phaseLabel.fontColor = SKColor(red: 0.95, green: 0.30, blue: 0.30, alpha: 1.0)
            endTurnButton.alpha = 0.4
        case .victory:
            phaseLabel.text = "VICTORY!"
            phaseLabel.fontColor = SKColor(red: 0.18, green: 0.85, blue: 0.45, alpha: 1.0)
            endTurnButton.alpha = 0.4
        case .defeat:
            phaseLabel.text = "DEFEAT"
            phaseLabel.fontColor = SKColor(red: 0.95, green: 0.25, blue: 0.30, alpha: 1.0)
            endTurnButton.alpha = 0.4
        }
        
        if let unit = selectedUnit {
            unitInfoLabel.text = "\(unit.name) • AP: \(unit.currentAP)/\(unit.maxAP) • ATK: \(unit.attackDamage) (Range \(unit.attackRange))"
        } else {
            unitInfoLabel.text = "Tap a blue/purple unit to act"
        }
    }
    
    private func spawnInitialUnits() {
        let vanguard = UnitModel(name: "Vanguard", team: .player, unitClass: .vanguard, coord: GridCoord(x: 1, y: 1), maxHP: 120, maxAP: 3, attackRange: 1, attackDamage: 35)
        let arcanist = UnitModel(name: "Arcanist", team: .player, unitClass: .arcanist, coord: GridCoord(x: 4, y: 1), maxHP: 80, maxAP: 3, attackRange: 3, attackDamage: 40)
        let boss = UnitModel(name: "Golem", team: .enemy, unitClass: .golemBoss, coord: GridCoord(x: 3, y: 4), maxHP: 180, maxAP: 3, attackRange: 1, attackDamage: 35)
        
        [vanguard, arcanist, boss].forEach { unit in
            units.append(unit)
            let node = UnitNode(model: unit, tileSize: tileSize)
            node.position = screenPosition(for: unit.coord)
            node.zPosition = 10
            addChild(node)
            unitNodes[unit.id] = node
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
        guard currentPhase == .playerTurn, !isAnimating, let touch = touches.first else { return }
        let location = touch.location(in: self)
        
        // 1. Cek tombol End Turn
        let tappedNodes = nodes(at: location)
        if tappedNodes.contains(where: { $0.name == "endTurnButton" }) {
            endPlayerTurn()
            return
        }
        
        // 2. Cek interaksi di atas Grid
        if let tappedCoord = gridCoord(at: location) {
            handleTileTap(at: tappedCoord)
        }
    }
    
    private func handleTileTap(at coord: GridCoord) {
        // A. Jika menyentuh musuh di dalam jangkauan serang
        if let unit = selectedUnit,
           attackableCoords.contains(coord),
           let targetEnemy = units.first(where: { $0.coord == coord && $0.isAlive && $0.team == .enemy }) {
            performAttack(attacker: unit, target: targetEnemy)
            return
        }
        
        // B. Jika menyentuh unit milik sendiri
        if let tappedUnit = units.first(where: { $0.coord == coord && $0.isAlive && $0.team == .player }) {
            selectUnit(tappedUnit)
            return
        }
        
        // C. Jika menyentuh petak gerak valid
        if let unit = selectedUnit, let apCost = reachableTiles[coord] {
            moveUnit(unit, to: coord, apCost: apCost)
            return
        }
        
        clearSelection()
    }
    
    private func selectUnit(_ unit: UnitModel) {
        clearSelection()
        selectedUnit = unit
        tileNodes[unit.coord]?.setHighlight(.selected)
        
        guard unit.currentAP > 0 else { return }
        
        // Hitung petak gerak (Hijau)
        let occupied = Set(units.filter { $0.isAlive && $0.id != unit.id }.map { $0.coord })
        reachableTiles = Pathfinder.reachableTiles(from: unit.coord, maxSteps: unit.currentAP, grid: gridMap, occupiedCoords: occupied)
        for (coord, _) in reachableTiles {
            tileNodes[coord]?.setHighlight(.movementRange)
        }
        
        // Hitung musuh dalam jangkauan serang (Merah) - butuh minimal 1 AP
        attackableCoords.removeAll()
        for enemy in units where enemy.isAlive && enemy.team == .enemy {
            if unit.coord.manhattanDistance(to: enemy.coord) <= unit.attackRange {
                attackableCoords.insert(enemy.coord)
                tileNodes[enemy.coord]?.setHighlight(.attackRange)
            }
        }
    }
    
    private func moveUnit(_ unit: UnitModel, to destination: GridCoord, apCost: Int) {
        guard let node = unitNodes[unit.id] else { return }
        isAnimating = true
        clearHighlights()
        
        unit.coord = destination
        unit.currentAP -= apCost
        updateHUD()
        
        let moveAction = SKAction.move(to: screenPosition(for: destination), duration: 0.22)
        moveAction.timingMode = .easeOut
        
        node.run(moveAction) { [weak self] in
            self?.isAnimating = false
            self?.selectUnit(unit)
        }
    }
    
    private func performAttack(attacker: UnitModel, target: UnitModel) {
        guard attacker.currentAP >= 1,
              let attackerNode = unitNodes[attacker.id],
              let targetNode = unitNodes[target.id] else { return }
        
        isAnimating = true
        clearHighlights()
        
        attacker.currentAP -= 1
        updateHUD()
        
        // Animasi menerjang singkat (lunge)
        let originalPos = attackerNode.position
        let targetPos = targetNode.position
        let midPos = CGPoint(
            x: originalPos.x + (targetPos.x - originalPos.x) * 0.35,
            y: originalPos.y + (targetPos.y - originalPos.y) * 0.35
        )
        
        let lunge = SKAction.move(to: midPos, duration: 0.1)
        let retreat = SKAction.move(to: originalPos, duration: 0.12)
        
        attackerNode.run(SKAction.sequence([lunge, retreat])) { [weak self] in
            guard let self = self else { return }
            
            // Terapkan damage
            target.currentHP = max(0, target.currentHP - attacker.attackDamage)
            targetNode.updateHPDisplay()
            self.showFloatingDamage(amount: attacker.attackDamage, at: targetPos)
            self.shakeScreen()
            
            if !target.isAlive {
                targetNode.run(SKAction.sequence([
                    SKAction.fadeOut(withDuration: 0.25),
                    SKAction.removeFromParent()
                ]))
            }
            
            self.isAnimating = false
            
            if self.checkWinOrLoseCondition() { return }
            self.selectUnit(attacker)
        }
    }
    
    private func showFloatingDamage(amount: Int, at position: CGPoint) {
        let dmgLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        dmgLabel.text = "-\(amount)"
        dmgLabel.fontSize = 20
        dmgLabel.fontColor = SKColor(red: 1.0, green: 0.85, blue: 0.2, alpha: 1.0)
        dmgLabel.position = CGPoint(x: position.x, y: position.y + 18)
        dmgLabel.zPosition = 30
        addChild(dmgLabel)
        
        let floatUp = SKAction.moveBy(x: 0, y: 28, duration: 0.55)
        let fade = SKAction.fadeOut(withDuration: 0.55)
        dmgLabel.run(SKAction.sequence([SKAction.group([floatUp, fade]), SKAction.removeFromParent()]))
    }
    
    private func shakeScreen() {
        let left = SKAction.moveBy(x: -5, y: 0, duration: 0.04)
        let right = SKAction.moveBy(x: 10, y: 0, duration: 0.04)
        let center = SKAction.moveBy(x: -5, y: 0, duration: 0.04)
        self.run(SKAction.sequence([left, right, center]))
    }
    
    private func endPlayerTurn() {
        clearSelection()
        currentPhase = .enemyTurn
        
        // Placeholder giliran musuh (akan diganti AI di Hari 4)
        run(SKAction.sequence([
            SKAction.wait(forDuration: 0.8),
            SKAction.run { [weak self] in
                self?.startPlayerTurn()
            }
        ]))
    }
    
    private func startPlayerTurn() {
        units.filter { $0.isAlive && $0.team == .player }.forEach { $0.resetAP() }
        currentPhase = .playerTurn
    }
    
    private func checkWinOrLoseCondition() -> Bool {
        let enemiesAlive = units.contains { $0.team == .enemy && $0.isAlive }
        if !enemiesAlive {
            currentPhase = .victory
            clearSelection()
            return true
        }
        
        let playersAlive = units.contains { $0.team == .player && $0.isAlive }
        if !playersAlive {
            currentPhase = .defeat
            clearSelection()
            return true
        }
        return false
    }
    
    private func clearSelection() {
        selectedUnit = nil
        reachableTiles.removeAll()
        attackableCoords.removeAll()
        clearHighlights()
    }
    
    private func clearHighlights() {
        tileNodes.values.forEach { $0.setHighlight(.normal) }
    }
}
