import SpriteKit

final class GameScene: SKScene {
    private let gridMap = GridMap(columns: 6, rows: 6)
    private var tileNodes: [GridCoord: TileNode] = [:]
    
    private var units: [UnitModel] = []
    private var unitNodes: [UUID: UnitNode] = [:]
    
    private var tileSize: CGFloat = 50.0
    private var gridOrigin: CGPoint = .zero
    
    private var selectedUnit: UnitModel?
    private var reachableTiles: [GridCoord: Int] = [:]
    private var isAnimating: Bool = false
    
    override func didMove(to view: SKView) {
        backgroundColor = SKColor(red: 0.05, green: 0.06, blue: 0.09, alpha: 1.0)
        calculateGridMetrics()
        renderGrid()
        spawnInitialUnits()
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
    
    private func spawnInitialUnits() {
        let vanguard = UnitModel(name: "Vanguard", team: .player, unitClass: .vanguard, coord: GridCoord(x: 1, y: 1), maxHP: 120, maxAP: 3, attackRange: 1, attackDamage: 30)
        let arcanist = UnitModel(name: "Arcanist", team: .player, unitClass: .arcanist, coord: GridCoord(x: 4, y: 1), maxHP: 80, maxAP: 3, attackRange: 3, attackDamage: 35)
        let boss = UnitModel(name: "Golem", team: .enemy, unitClass: .golemBoss, coord: GridCoord(x: 3, y: 4), maxHP: 200, maxAP: 3, attackRange: 1, attackDamage: 40)
        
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
        guard !isAnimating, let touch = touches.first else { return }
        let location = touch.location(in: self)
        
        if let tappedCoord = gridCoord(at: location) {
            handleTileTap(at: tappedCoord)
        }
    }
    
    private func handleTileTap(at coord: GridCoord) {
        // 1. Cek apakah pemain menyentuh unit milik sendiri
        if let tappedUnit = units.first(where: { $0.coord == coord && $0.isAlive && $0.team == .player }) {
            selectUnit(tappedUnit)
            return
        }
        
        // 2. Jika sudah ada unit terpilih dan petak tujuan valid untuk bergerak
        if let unit = selectedUnit, let apCost = reachableTiles[coord] {
            moveUnit(unit, to: coord, apCost: apCost)
            return
        }
        
        // 3. Jika menyentuh area kosong di luar jangkauan, batalkan seleksi
        clearSelection()
    }
    
    private func selectUnit(_ unit: UnitModel) {
        clearSelection()
        selectedUnit = unit
        tileNodes[unit.coord]?.setHighlight(.selected)
        
        let occupied = Set(units.filter { $0.isAlive && $0.id != unit.id }.map { $0.coord })
        reachableTiles = Pathfinder.reachableTiles(from: unit.coord, maxSteps: unit.currentAP, grid: gridMap, occupiedCoords: occupied)
        
        for (coord, _) in reachableTiles {
            tileNodes[coord]?.setHighlight(.movementRange)
        }
    }
    
    private func moveUnit(_ unit: UnitModel, to destination: GridCoord, apCost: Int) {
        guard let node = unitNodes[unit.id] else { return }
        isAnimating = true
        clearHighlights()
        
        unit.coord = destination
        unit.currentAP -= apCost
        
        let moveAction = SKAction.move(to: screenPosition(for: destination), duration: 0.22)
        moveAction.timingMode = .easeOut
        
        node.run(moveAction) { [weak self] in
            self?.isAnimating = false
            if unit.currentAP > 0 {
                self?.selectUnit(unit) // Hitung ulang sisa jangkauan AP
            } else {
                self?.clearSelection()
            }
        }
    }
    
    private func clearSelection() {
        selectedUnit = nil
        reachableTiles.removeAll()
        clearHighlights()
    }
    
    private func clearHighlights() {
        tileNodes.values.forEach { $0.setHighlight(.normal) }
    }
}
