import SpriteKit

final class TacticalGuideNode: SKNode {
    init(sceneSize: CGSize) {
        super.init()
        self.zPosition = 85
        setupUI(sceneSize: sceneSize)
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func makeRetroPanel(
        size: CGSize,
        fillColor: SKColor,
        borderColor: SKColor,
        innerBorder: Bool = true
    ) -> SKShapeNode {
        let panel = SKShapeNode(rectOf: size, cornerRadius: 4)
        panel.fillColor = fillColor
        panel.strokeColor = borderColor
        panel.lineWidth = 2.0

        if innerBorder {
            let insetW = max(4, size.width - 8)
            let insetH = max(4, size.height - 8)
            let inner = SKShapeNode(rectOf: CGSize(width: insetW, height: insetH), cornerRadius: 2)
            inner.fillColor = .clear
            inner.strokeColor = borderColor.withAlphaComponent(0.35)
            inner.lineWidth = 1.0
            inner.zPosition = 1
            panel.addChild(inner)
        }

        return panel
    }

    private func setupUI(sceneSize: CGSize) {
        let dim = SKShapeNode(rectOf: sceneSize)
        dim.fillColor = SKColor(white: 0.0, alpha: 0.88)
        dim.strokeColor = .clear
        dim.position = CGPoint(x: sceneSize.width / 2, y: sceneSize.height / 2)
        addChild(dim)

        let panelW = sceneSize.width - 36
        let panelH: CGFloat = 430
        let modal = makeRetroPanel(
            size: CGSize(width: panelW, height: panelH),
            fillColor: SKColor(red: 0.07, green: 0.09, blue: 0.15, alpha: 1.0),
            borderColor: SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 1.0)
        )
        modal.position = CGPoint(x: sceneSize.width / 2, y: sceneSize.height / 2)
        addChild(modal)

        let title = SKLabelNode(fontNamed: "Menlo-Bold")
        title.text = "== TACTICAL FIELD GUIDE =="
        title.fontSize = 14
        title.fontColor = SKColor(red: 1.0, green: 0.84, blue: 0.22, alpha: 1.0)
        title.position = CGPoint(x: 0, y: panelH / 2 - 32)
        title.zPosition = 2
        modal.addChild(title)

        let entries: [(PixelSpriteKey, String, String, SKColor)] = [
            (
                .skeletonIdle1,
                "1. ENEMY INTENT (⚠[1]-24)",
                "Foes lock targets 1 turn ahead. Push or Swap them to dodge or cause Friendly Fire!",
                SKColor(red: 0.95, green: 0.30, blue: 0.35, alpha: 1.0)
            ),
            (
                .vanguardIdle1,
                "2. FLANKING CRIT (+35% DMG)",
                "Place both heroes on opposite sides of a foe to trigger automatic Critical Hits.",
                SKColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 1.0)
            ),
            (
                .tileWater,
                "3. RESONANCE & WATER (+28 AoE)",
                "Combine SHOCK + POISON for an AoE blast. SHOCK spreads across connected Water!",
                SKColor(red: 0.80, green: 0.55, blue: 1.0, alpha: 1.0)
            ),
            (
                .tileShrine,
                "4. AP BANKING (MAX 5 AP)",
                "Unused AP carries over. Basic attacks cost 1 -> 2 -> 3 AP per turn; Skills cost 2 AP.",
                SKColor(red: 0.18, green: 0.92, blue: 0.58, alpha: 1.0)
            )
        ]

        let rowW = panelW - 28
        for (idx, item) in entries.enumerated() {
            let yPos = (panelH / 2 - 86) - CGFloat(idx) * 76
            let rowBox = makeRetroPanel(
                size: CGSize(width: rowW, height: 66),
                fillColor: SKColor(red: 0.10, green: 0.13, blue: 0.21, alpha: 1.0),
                borderColor: item.3.withAlphaComponent(0.75),
                innerBorder: false
            )
            rowBox.position = CGPoint(x: 0, y: yPos)
            rowBox.zPosition = 2
            modal.addChild(rowBox)

            let tex = PixelSpriteRenderer.shared.texture(for: item.0)
            let icon = SKSpriteNode(texture: tex, size: CGSize(width: 34, height: 34))
            icon.position = CGPoint(x: -rowW / 2 + 24, y: 0)
            rowBox.addChild(icon)

            let headLbl = SKLabelNode(fontNamed: "Menlo-Bold")
            headLbl.text = item.1
            headLbl.fontSize = 10.5
            headLbl.fontColor = item.3
            headLbl.horizontalAlignmentMode = .left
            headLbl.position = CGPoint(x: -rowW / 2 + 48, y: 12)
            rowBox.addChild(headLbl)

            let bodyLbl = SKLabelNode(fontNamed: "Menlo-Bold")
            bodyLbl.text = item.2
            bodyLbl.fontSize = 8.8
            bodyLbl.fontColor = SKColor(white: 0.90, alpha: 1.0)
            bodyLbl.numberOfLines = 2
            bodyLbl.preferredMaxLayoutWidth = rowW - 58
            bodyLbl.horizontalAlignmentMode = .left
            bodyLbl.verticalAlignmentMode = .top
            bodyLbl.position = CGPoint(x: -rowW / 2 + 48, y: 5)
            rowBox.addChild(bodyLbl)
        }

        let closeBtn = makeRetroPanel(
            size: CGSize(width: 180, height: 38),
            fillColor: SKColor(red: 0.0, green: 0.62, blue: 0.88, alpha: 1.0),
            borderColor: .white,
            innerBorder: false
        )
        closeBtn.position = CGPoint(x: 0, y: -panelH / 2 + 34)
        closeBtn.zPosition = 2
        closeBtn.name = "closeGuideBtn"

        let closeLbl = SKLabelNode(fontNamed: "Menlo-Bold")
        closeLbl.text = "GOT IT!"
        closeLbl.fontSize = 12
        closeLbl.fontColor = .white
        closeLbl.verticalAlignmentMode = .center
        closeLbl.name = "closeGuideBtn"
        closeBtn.addChild(closeLbl)
        modal.addChild(closeBtn)
    }
}
