import AppKit

/// magpie 菜单栏面板的配色：浅底、白卡片、石墨色选中，不用系统蓝胶囊。
struct PanelPalette {
    var dark: Bool
    var bg: NSColor
    var card: NSColor
    var card2: NSColor
    var fg: NSColor
    var fg2: NSColor
    var ctl: NSColor
    var muted: NSColor
    var faint: NSColor
    var line: NSColor
    var line2: NSColor
    var pill: NSColor
    var pillHover: NSColor
    var red: NSColor
    var redSoft: NSColor
    var amber: NSColor
    var thumb: NSColor
    var thumbLine: NSColor

    static func resolve(_ appearance: NSAppearance) -> PanelPalette {
        let dark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        if dark {
            return PanelPalette(
                dark: true,
                bg: rgb(0x1b, 0x1c, 0x20),
                card: rgb(0x25, 0x26, 0x2c),
                card2: rgb(0x21, 0x22, 0x27),
                fg: rgb(0xed, 0xed, 0xf1),
                fg2: rgb(0xb9, 0xb9, 0xc1),
                ctl: rgb(0xa1, 0xa1, 0xaa),
                muted: rgb(0x9c, 0x9c, 0xa6),
                faint: rgb(0x7c, 0x7c, 0x87),
                line: NSColor.white.withAlphaComponent(0.07),
                line2: NSColor.white.withAlphaComponent(0.06),
                pill: rgb(0x2e, 0x2f, 0x36),
                pillHover: rgb(0x38, 0x39, 0x42),
                red: rgb(0xf2, 0x8b, 0x82),
                redSoft: rgb(0x45, 0x27, 0x2a),
                amber: rgb(0xf2, 0xb5, 0x44),
                thumb: NSColor.white.withAlphaComponent(0.15),
                thumbLine: NSColor.white.withAlphaComponent(0.10)
            )
        }
        return PanelPalette(
            dark: false,
            bg: rgb(0xf2, 0xf2, 0xf5),
            card: .white,
            card2: rgb(0xf8, 0xf8, 0xfa),
            fg: rgb(0x1c, 0x1c, 0x21),
            fg2: rgb(0x4b, 0x4b, 0x53),
            ctl: rgb(0x63, 0x63, 0x6b),
            muted: rgb(0x85, 0x85, 0x8d),
            faint: rgb(0x9a, 0x9a, 0xa3),
            line: NSColor.black.withAlphaComponent(0.07),
            line2: NSColor.black.withAlphaComponent(0.06),
            pill: .white,
            pillHover: rgb(0xf4, 0xf4, 0xf7),
            red: rgb(0xd6, 0x45, 0x45),
            redSoft: rgb(0xfb, 0xe9, 0xe9),
            amber: rgb(0xb4, 0x53, 0x09),
            thumb: .white,
            thumbLine: NSColor.black.withAlphaComponent(0.08)
        )
    }

    private static func rgb(_ r: Int, _ g: Int, _ b: Int) -> NSColor {
        NSColor(srgbRed: CGFloat(r) / 255, green: CGFloat(g) / 255, blue: CGFloat(b) / 255, alpha: 1)
    }
}

enum PanelColor {
    static let fg = NSColor(name: nil, dynamicProvider: { PanelPalette.resolve($0).fg })
    static let fg2 = NSColor(name: nil, dynamicProvider: { PanelPalette.resolve($0).fg2 })
    static let muted = NSColor(name: nil, dynamicProvider: { PanelPalette.resolve($0).muted })
    static let faint = NSColor(name: nil, dynamicProvider: { PanelPalette.resolve($0).faint })
    static let amber = NSColor(name: nil, dynamicProvider: { PanelPalette.resolve($0).amber })
}

/// 整行可点。文件、窗口、书签列表用它，悬停铺一层浅底。
final class PanelRowButton: PanelPressView {
    init(title: String, symbol: String?, hint: String?, indent: CGFloat = 0) {
        super.init(frame: .zero)
        setAccessibilityLabel(title)
        let titleLabel = NSTextField(labelWithString: title)
        titleLabel.font = .systemFont(ofSize: 13, weight: .medium)
        titleLabel.textColor = PanelColor.fg
        titleLabel.lineBreakMode = .byTruncatingTail
        titleLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        titleLabel.setContentHuggingPriority(.defaultLow, for: .horizontal)
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        addSubview(titleLabel)

        var leading = leadingAnchor
        var leadingGap: CGFloat = 12 + indent
        if let symbol, let image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil) {
            let icon = NSImageView()
            let config = NSImage.SymbolConfiguration(pointSize: 13, weight: .regular)
            icon.image = image.withSymbolConfiguration(config)
            icon.contentTintColor = PanelColor.muted
            icon.translatesAutoresizingMaskIntoConstraints = false
            addSubview(icon)
            NSLayoutConstraint.activate([
                icon.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12 + indent),
                icon.centerYAnchor.constraint(equalTo: centerYAnchor),
                icon.widthAnchor.constraint(equalToConstant: 18),
                icon.heightAnchor.constraint(equalToConstant: 18),
            ])
            leading = icon.trailingAnchor
            leadingGap = 8
        }
        titleLabel.leadingAnchor.constraint(equalTo: leading, constant: leadingGap).isActive = true
        titleLabel.centerYAnchor.constraint(equalTo: centerYAnchor).isActive = true

        if let hint, !hint.isEmpty {
            let aside = NSTextField(labelWithString: hint)
            aside.font = .systemFont(ofSize: 11.5)
            aside.textColor = PanelColor.muted
            aside.lineBreakMode = .byTruncatingTail
            aside.setContentHuggingPriority(.required, for: .horizontal)
            aside.setContentCompressionResistancePriority(.required, for: .horizontal)
            aside.translatesAutoresizingMaskIntoConstraints = false
            addSubview(aside)
            NSLayoutConstraint.activate([
                aside.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12),
                aside.centerYAnchor.constraint(equalTo: centerYAnchor),
                titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: aside.leadingAnchor, constant: -8),
            ])
        } else {
            titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -12).isActive = true
        }
        heightAnchor.constraint(greaterThanOrEqualToConstant: 36).isActive = true
        appearanceChanged()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func appearanceChanged() {
        let palette = PanelPalette.resolve(effectiveAppearance)
        layer?.backgroundColor = (hovered ? palette.pillHover : NSColor.clear).cgColor
    }
}

/// 文字按钮、带细边的操作按钮、危险按钮，以及页签上的文字。
final class PanelTextButton: PanelPressView {
    enum Kind {
        case text
        case action
        case danger
        case tab
    }

    var kind: Kind
    var hoverOnCard = false
    var isSelected = false {
        didSet {
            setAccessibilitySelected(isSelected)
            restyle()
        }
    }

    private let label = NSTextField(labelWithString: "")

    init(title: String, kind: Kind) {
        self.kind = kind
        super.init(frame: .zero)
        setAccessibilityLabel(title)
        label.stringValue = title
        label.lineBreakMode = .byTruncatingTail
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        label.translatesAutoresizingMaskIntoConstraints = false
        addSubview(label)
        label.centerYAnchor.constraint(equalTo: centerYAnchor).isActive = true
        let pad: CGFloat = kind == .action ? 10 : 7
        if kind == .tab {
            label.centerXAnchor.constraint(equalTo: centerXAnchor).isActive = true
        } else {
            label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: pad).isActive = true
            let width = widthAnchor.constraint(equalTo: label.widthAnchor, constant: pad * 2)
            width.priority = .defaultHigh
            width.isActive = true
            heightAnchor.constraint(equalToConstant: kind == .action ? 26 : 22).isActive = true
        }
        restyle()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func appearanceChanged() {
        restyle()
    }

    private func restyle() {
        let palette = PanelPalette.resolve(effectiveAppearance)
        let hot = hovered && isEnabled
        let font: NSFont
        let color: NSColor
        var background = NSColor.clear
        var border = NSColor.clear
        var bordered = false
        var radius: CGFloat = 6
        switch kind {
        case .text:
            font = .systemFont(ofSize: 12)
            color = hot ? palette.fg : palette.ctl
            if hot { background = hoverOnCard ? palette.pillHover : palette.pill }
        case .action:
            font = .systemFont(ofSize: 12, weight: .medium)
            color = hot ? palette.fg : palette.fg2
            background = hot ? palette.card2 : palette.card
            border = hot ? palette.muted : palette.line
            bordered = true
            radius = 7
        case .danger:
            font = .systemFont(ofSize: 12, weight: .medium)
            color = palette.red
            if hot { background = palette.redSoft }
        case .tab:
            font = .systemFont(ofSize: 12, weight: isSelected ? .medium : .regular)
            if isSelected {
                color = palette.fg
            } else if hot {
                color = palette.fg2
            } else {
                color = palette.muted
            }
            radius = 7
        }
        label.font = font
        label.textColor = color
        layer?.cornerRadius = radius
        layer?.backgroundColor = background.cgColor
        layer?.borderWidth = bordered ? 1 : 0
        layer?.borderColor = border.cgColor
        alphaValue = isEnabled ? 1 : 0.4
    }
}

/// 页签条：等分文字，选中项下面有一块滑动的圆角底。
final class PanelTabBar: NSView {
    var onSelect: ((Int) -> Void)?
    private var labels: [String] = []
    private var selected = 0
    private var buttons: [PanelTextButton] = []
    private let thumb = PanelTabThumb()
    private var thumbTarget: NSRect = .zero

    override var intrinsicContentSize: NSSize {
        NSSize(width: NSView.noIntrinsicMetric, height: 26)
    }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        addSubview(thumb)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func setTabs(_ labels: [String], selected index: Int) {
        let rebuilt = labels != self.labels
        self.labels = labels
        selected = index
        if rebuilt {
            thumbTarget = .zero
            for button in buttons { button.removeFromSuperview() }
            buttons = labels.enumerated().map { item, title in
                let button = PanelTextButton(title: title, kind: .tab)
                button.isSelected = item == index
                button.onClick = { [weak self] in
                    self?.onSelect?(item)
                }
                addSubview(button)
                return button
            }
        } else {
            for (item, button) in buttons.enumerated() {
                button.isSelected = item == index
            }
        }
        needsLayout = true
    }

    override func layout() {
        super.layout()
        guard !buttons.isEmpty, bounds.width > 1 else { return }
        let gap: CGFloat = 2
        let width = (bounds.width - gap * CGFloat(buttons.count - 1)) / CGFloat(buttons.count)
        for (index, button) in buttons.enumerated() {
            button.frame = NSRect(x: CGFloat(index) * (width + gap), y: 0, width: width, height: bounds.height)
        }
        placeThumb()
    }

    private func placeThumb() {
        guard buttons.indices.contains(selected) else {
            thumb.isHidden = true
            return
        }
        thumb.isHidden = false
        let target = buttons[selected].frame
        guard target.width > 1 else { return }
        if target.equalTo(thumbTarget) { return }
        let animate = thumbTarget.width > 1 && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        thumbTarget = target
        if animate {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.22
                context.timingFunction = CAMediaTimingFunction(controlPoints: 0.25, 0.3, 0.1, 1)
                thumb.animator().frame = target
            }
        } else {
            thumb.frame = target
        }
    }
}

/// 分组标题，11 点、半粗、灰色。
final class PanelSectionLabel: NSView {
    init(text: String) {
        super.init(frame: .zero)
        let label = NSTextField(labelWithString: text)
        label.font = .systemFont(ofSize: 11, weight: .semibold)
        label.textColor = PanelColor.muted
        label.translatesAutoresizingMaskIntoConstraints = false
        addSubview(label)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: leadingAnchor),
            label.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor),
            label.topAnchor.constraint(equalTo: topAnchor),
            label.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

/// 说明文字。卡片里的长句用它换行。
final class PanelNote: NSTextField {
    init(_ text: String, color: NSColor = PanelColor.muted, mono: Bool = false) {
        super.init(frame: .zero)
        isBezeled = false
        isEditable = false
        isSelectable = false
        drawsBackground = false
        maximumNumberOfLines = mono ? 3 : 0
        cell?.wraps = true
        cell?.isScrollable = false
        lineBreakMode = .byWordWrapping
        font = mono ? .monospacedSystemFont(ofSize: 12, weight: .regular) : .systemFont(ofSize: 12)
        textColor = color
        stringValue = text
        setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        preferredMaxLayoutWidth = 680
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layout() {
        let width = bounds.width
        if width > 1, abs(preferredMaxLayoutWidth - width) > 0.5 {
            preferredMaxLayoutWidth = width
        }
        super.layout()
    }
}

/// 让一行里的标题和开关撑满卡片宽度。
final class PanelFillRow: NSView {
    init(content: NSView) {
        super.init(frame: .zero)
        content.translatesAutoresizingMaskIntoConstraints = false
        addSubview(content)
        NSLayoutConstraint.activate([
            content.leadingAnchor.constraint(equalTo: leadingAnchor),
            content.trailingAnchor.constraint(equalTo: trailingAnchor),
            content.topAnchor.constraint(equalTo: topAnchor),
            content.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

/// 白卡片。行与行之间一条细线，圆角 10。
final class PanelListCard: NSView {
    private let clip = NSView()

    override var wantsUpdateLayer: Bool { true }

    init(rows: [NSView]) {
        super.init(frame: .zero)
        wantsLayer = true
        layerContentsRedrawPolicy = .onSetNeedsDisplay
        clip.wantsLayer = true
        clip.layer?.cornerRadius = 10
        clip.layer?.masksToBounds = true
        clip.translatesAutoresizingMaskIntoConstraints = false
        addSubview(clip)
        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 0
        stack.translatesAutoresizingMaskIntoConstraints = false
        clip.addSubview(stack)
        for (index, row) in rows.enumerated() {
            if index > 0 {
                let line = PanelHairline()
                stack.addArrangedSubview(line)
                line.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
            }
            let host = PanelRowHost(content: row)
            stack.addArrangedSubview(host)
            host.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
        }
        NSLayoutConstraint.activate([
            clip.leadingAnchor.constraint(equalTo: leadingAnchor),
            clip.trailingAnchor.constraint(equalTo: trailingAnchor),
            clip.topAnchor.constraint(equalTo: topAnchor),
            clip.bottomAnchor.constraint(equalTo: bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: clip.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: clip.trailingAnchor),
            stack.topAnchor.constraint(equalTo: clip.topAnchor),
            stack.bottomAnchor.constraint(equalTo: clip.bottomAnchor),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsDisplay = true
    }

    override func updateLayer() {
        let palette = PanelPalette.resolve(effectiveAppearance)
        layer?.backgroundColor = NSColor.clear.cgColor
        layer?.cornerRadius = 10
        layer?.borderWidth = 0.5
        layer?.borderColor = palette.line.cgColor
        layer?.masksToBounds = false
        layer?.shadowColor = NSColor.black.withAlphaComponent(palette.dark ? 0.35 : 0.08).cgColor
        layer?.shadowOpacity = 1
        layer?.shadowRadius = palette.dark ? 0 : 2
        layer?.shadowOffset = CGSize(width: 0, height: palette.dark ? 0 : -1)
        clip.layer?.backgroundColor = palette.card.cgColor
        clip.layer?.cornerRadius = 10
        clip.layer?.masksToBounds = true
    }

    override func layout() {
        super.layout()
        guard bounds.width > 1 else { return }
        layer?.shadowPath = CGPath(roundedRect: bounds, cornerWidth: 10, cornerHeight: 10, transform: nil)
    }
}

/// 标题加下面的卡片。没有标题时只留卡片。
final class PanelSection: NSView {
    init(title: String?, rows: [NSView]) {
        super.init(frame: .zero)
        let card = PanelListCard(rows: rows)
        var views: [NSView] = []
        if let title, !title.isEmpty {
            views.append(PanelSectionLabel(text: title))
        }
        views.append(card)
        let stack = NSStackView(views: views)
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 6
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor),
            card.widthAnchor.constraint(equalTo: stack.widthAnchor),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

private final class PanelTabThumb: NSView {
    override var wantsUpdateLayer: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layerContentsRedrawPolicy = .onSetNeedsDisplay
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func updateLayer() {
        let palette = PanelPalette.resolve(effectiveAppearance)
        layer?.backgroundColor = palette.thumb.cgColor
        layer?.cornerRadius = 7
        layer?.borderWidth = 0.5
        layer?.borderColor = palette.thumbLine.cgColor
        layer?.masksToBounds = false
        layer?.shadowColor = NSColor.black.withAlphaComponent(0.12).cgColor
        layer?.shadowOpacity = 1
        layer?.shadowRadius = 1.5
        layer?.shadowOffset = CGSize(width: 0, height: -1)
    }

    override func layout() {
        super.layout()
        guard bounds.width > 1 else { return }
        layer?.shadowPath = CGPath(roundedRect: bounds, cornerWidth: 7, cornerHeight: 7, transform: nil)
    }
}

private final class PanelHairline: NSView {
    override var wantsUpdateLayer: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layerContentsRedrawPolicy = .onSetNeedsDisplay
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func updateLayer() {
        layer?.backgroundColor = PanelPalette.resolve(effectiveAppearance).line2.cgColor
    }

    override var intrinsicContentSize: NSSize {
        let scale = window?.backingScaleFactor ?? NSScreen.main?.backingScaleFactor ?? 2
        return NSSize(width: NSView.noIntrinsicMetric, height: 1 / scale)
    }
}

private final class PanelRowHost: NSView {
    init(content: NSView) {
        super.init(frame: .zero)
        content.translatesAutoresizingMaskIntoConstraints = false
        addSubview(content)
        let edge = content is PanelRowButton
        let fill = edge || content is PanelFillRow
        let x: CGFloat = edge ? 0 : 12
        let y: CGFloat = edge ? 0 : 7
        var pins = [
            content.leadingAnchor.constraint(equalTo: leadingAnchor, constant: x),
            content.topAnchor.constraint(equalTo: topAnchor, constant: y),
            content.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -y),
        ]
        if fill {
            pins.append(content.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -x))
        } else {
            pins.append(content.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -x))
        }
        NSLayoutConstraint.activate(pins)
        if edge {
            heightAnchor.constraint(greaterThanOrEqualToConstant: 36).isActive = true
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

class PanelPressView: NSView {
    var onClick: (() -> Void)?
    var isEnabled = true {
        didSet {
            setAccessibilityEnabled(isEnabled)
            appearanceChanged()
        }
    }

    fileprivate var hovered = false
    private var tracking: NSTrackingArea?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layerContentsRedrawPolicy = .onSetNeedsDisplay
        setAccessibilityElement(true)
        setAccessibilityRole(.button)
        let fade = CABasicAnimation(keyPath: "backgroundColor")
        fade.duration = 0.12
        layer?.actions = ["backgroundColor": fade, "borderColor": fade]
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func appearanceChanged() {}

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        appearanceChanged()
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let tracking { removeTrackingArea(tracking) }
        let area = NSTrackingArea(
            rect: bounds,
            options: [.mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        tracking = area
    }

    override func mouseEntered(with event: NSEvent) {
        guard isEnabled else { return }
        hovered = true
        appearanceChanged()
    }

    override func mouseExited(with event: NSEvent) {
        hovered = false
        appearanceChanged()
    }

    override func mouseDown(with event: NSEvent) {
        guard isEnabled else { return }
        hovered = true
        appearanceChanged()
        var inside = true
        while let next = window?.nextEvent(matching: [.leftMouseUp, .leftMouseDragged]) {
            inside = bounds.contains(convert(next.locationInWindow, from: nil))
            if hovered != inside {
                hovered = inside
                appearanceChanged()
            }
            if next.type == .leftMouseUp { break }
        }
        hovered = inside
        appearanceChanged()
        if inside {
            let fire = onClick
            fire?()
        }
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        guard isEnabled, !isHiddenOrHasHiddenAncestor else { return nil }
        return bounds.contains(convert(point, from: superview)) ? self : nil
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func accessibilityPerformPress() -> Bool {
        guard isEnabled else { return false }
        onClick?()
        return true
    }
}
