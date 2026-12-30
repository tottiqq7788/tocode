import AppKit

struct SettingsLabeledID: Equatable {
    var id: UUID
    var title: String
    var detail: String
}

@MainActor
protocol SettingsHosting: AnyObject {
    var settingsRootPath: String { get }
    var settingsFinderFollow: Bool { get }
    var settingsTerminalFollow: Bool { get }
    var settingsCodexFollow: Bool { get }
    var settingsHermesFollow: Bool { get }
    var settingsShowHidden: Bool { get }
    var settingsFinderMove: Bool { get }
    var settingsFinderCommandQ: Bool { get }
    var settingsDoubleCommandQ: Bool { get }
    var settingsVerticalWheel: Bool { get }
    var settingsHorizontalWheel: Bool { get }
    var settingsSpaceModifier: Bool { get }
    var settingsDockRestrict: Bool { get }
    var settingsLaunchAtLogin: Bool { get }
    var settingsHermesInstalled: Bool { get }
    var settingsHermesGatewayOn: Bool { get }
    var settingsHermesGatewayDetail: String { get }
    var settingsBindingKeySet: Bool { get }
    var settingsAppAssociated: Bool { get }
    var settingsWeChatBound: Bool { get }
    var settingsKeyboardMappings: [SettingsLabeledID] { get }
    var settingsTrackpadRows: [(gesture: TrackpadTapGesture, detail: String)] { get }
    var settingsRemoteButtons: [SettingsLabeledID] { get }
    var settingsTimers: [SettingsLabeledID] { get }
    var settingsBookmarkBackups: [String] { get }
    var settingsBookmarkBrowsers: [(browser: BookmarkBrowser, online: Bool)] { get }

    func settingsSetFinderFollow(_ on: Bool)
    func settingsSetTerminalFollow(_ on: Bool)
    func settingsSetCodexFollow(_ on: Bool)
    func settingsSetHermesFollow(_ on: Bool)
    func settingsSetShowHidden(_ on: Bool)
    func settingsSetFinderMove(_ on: Bool)
    func settingsSetFinderCommandQ(_ on: Bool)
    func settingsSetDoubleCommandQ(_ on: Bool)
    func settingsSetVerticalWheel(_ on: Bool)
    func settingsSetHorizontalWheel(_ on: Bool)
    func settingsSetSpaceModifier(_ on: Bool)
    func settingsSetDockRestrict(_ on: Bool)
    func settingsSetLaunchAtLogin(_ on: Bool)
    func settingsSetHermesGateway(_ on: Bool)

    func settingsChooseRoot()
    func settingsReadClipboard()
    func settingsResetRoot()
    func settingsCreateKeyboard()
    func settingsEditKeyboard(id: UUID)
    func settingsEditTrackpad(_ gesture: TrackpadTapGesture)
    func settingsCreateRemoteButton()
    func settingsEditRemoteButton(id: UUID)
    func settingsCreateTimer()
    func settingsEditTimer(id: UUID)
    func settingsOpenBookmarkLog()
    func settingsConfigureBookmarkRemote()
    func settingsBackupBookmarksNow()
    func settingsRestoreBookmark(day: String)
    func settingsInstallBookmark(_ browser: BookmarkBrowser)
    func settingsManageBindingKey()
    func settingsOpenRemoteAssociation()
    var settingsMenuTracking: Bool { get }
    func settingsSetMenuTracking(_ on: Bool)
    func settingsOpenDiagnostics()
    func settingsBindWeChat()
    func settingsOpenWeChatLocation()
    func settingsExport()
    func settingsImport()
    func settingsShowManual()
    func settingsQuit()
}

@MainActor
final class SettingsWindowController: NSObject {
    static let panelWidth: CGFloat = 760
    static let panelSize = NSSize(width: 760, height: 360)
    /// 图标下沿到面板上沿的空隙，和 magpie 的菜单栏面板一样。
    static let anchorGap: CGFloat = 6

    private weak var host: SettingsHosting?
    private let panel: MenuBarPanel
    private let chrome = PanelChromeView(frame: NSRect(origin: .zero, size: SettingsWindowController.panelSize))
    private let tabBar = PanelTabBar()
    private let headerActions = NSStackView()
    private weak var anchorView: NSView?
    private let scroll = PanelScrollView()
    private let form = SettingsFormView()
    private let browser = ContentPanel()
    private var mode: PanelMode = .settings
    private var page: SettingsPage = .path
    private var actions: [ObjectIdentifier: () -> Void] = [:]
    private var restoreScrollOrigin: NSPoint?
    private var shownModifiers: NSEvent.ModifierFlags = []
    var ignoresScreenPoint: ((NSPoint) -> Bool)?
    var onShown: ((Bool) -> Void)?
    private var outsideGlobal: Any?
    private var keyMonitor: Any?
    private var flagMonitor: Any?

    init(host: SettingsHosting) {
        self.host = host
        panel = MenuBarPanel(
            contentRect: NSRect(origin: .zero, size: Self.panelSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        super.init()
        panel.isFloatingPanel = true
        panel.level = .popUpMenu
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.isMovable = false
        panel.becomesKeyOnlyIfNeeded = false
        panel.worksWhenModal = true
        let content = makeContent()
        content.translatesAutoresizingMaskIntoConstraints = false
        chrome.addSubview(content)
        NSLayoutConstraint.activate([
            content.leadingAnchor.constraint(equalTo: chrome.leadingAnchor),
            content.trailingAnchor.constraint(equalTo: chrome.trailingAnchor),
            content.topAnchor.constraint(equalTo: chrome.topAnchor),
            content.bottomAnchor.constraint(equalTo: chrome.bottomAnchor),
        ])
        panel.contentView = chrome
        browser.onChange = { [weak self] in self?.reloadForm() }
        browser.windowProvider = { [weak self] in self?.panel }
        browser.host = host as? ContentPanelHosting
    }

    func revealContent(anchoredTo anchor: NSView) {
        mode = .content
        browser.host = host as? ContentPanelHosting
        browser.tab = .files
        browser.showRoot()
        present(anchoredTo: anchor, resetScroll: true)
    }

    func reveal(anchoredTo anchor: NSView, page: SettingsPage, timerID: UUID? = nil) {
        mode = .settings
        self.page = page
        present(anchoredTo: anchor, resetScroll: true)
        if let timerID {
            host?.settingsEditTimer(id: timerID)
            reloadForm()
        }
    }

    /// 贴在状态栏图标下面。无边框圆角，不激活应用，点外面或 Esc 收起。
    private func present(anchoredTo anchor: NSView, resetScroll: Bool) {
        anchorView = anchor
        installMonitors()
        reloadForm(resetScroll: resetScroll)
        place(under: anchor)
        guard !panel.isVisible else { return }
        panel.alphaValue = 1
        panel.orderFrontRegardless()
        panel.makeKey()
        panel.invalidateShadow()
        onShown?(true)
    }

    private func place(under anchor: NSView) {
        guard let anchorWindow = anchor.window else { return }
        let button = anchorWindow.convertToScreen(anchor.convert(anchor.bounds, to: nil))
        let screen = anchorWindow.screen ?? NSScreen.main
        let visible = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let width = Self.panelWidth
        let limit = max(160, button.minY - Self.anchorGap - visible.minY - 8)
        let height = preferredHeight(limit: limit)
        var x = button.midX - width / 2
        x = min(max(x, visible.minX + 8), visible.maxX - width - 8)
        let y = button.minY - Self.anchorGap - height
        panel.setFrame(NSRect(x: x, y: y, width: width, height: height), display: panel.isVisible)
    }

    private func dismissPanel() {
        guard panel.isVisible else { return }
        panel.orderOut(nil)
        removeMonitors()
        onShown?(false)
    }

    private func installMonitors() {
        removeMonitors()
        outsideGlobal = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            self?.closeIfScreenClickOutside()
        }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, event.keyCode == 53, event.window === self.panel, self.panel.attachedSheet == nil else {
                return event
            }
            self.dismissPanel()
            return nil
        }
        flagMonitor = NSEvent.addLocalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            guard let self, self.mode == .content else { return event }
            let held = event.modifierFlags.intersection([.option, .command, .shift])
            if held != self.shownModifiers {
                self.shownModifiers = held
                self.reloadForm()
            }
            return event
        }
    }

    private func removeMonitors() {
        if let outsideGlobal { NSEvent.removeMonitor(outsideGlobal) }
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        if let flagMonitor { NSEvent.removeMonitor(flagMonitor) }
        outsideGlobal = nil
        keyMonitor = nil
        flagMonitor = nil
    }

    private func closeIfScreenClickOutside() {
        guard panel.isVisible, panel.attachedSheet == nil else { return }
        let point = NSEvent.mouseLocation
        if panel.frame.contains(point) { return }
        if ignoresScreenPoint?(point) == true { return }
        dismissPanel()
    }

    private func makeContent() -> NSView {
        scroll.drawsBackground = false
        scroll.automaticallyAdjustsContentInsets = false
        scroll.borderType = .noBorder
        scroll.documentView = form
        scroll.translatesAutoresizingMaskIntoConstraints = false
        let logo = NSImageView()
        logo.imageScaling = .scaleProportionallyUpOrDown
        logo.image = NSApp.applicationIconImage
        logo.translatesAutoresizingMaskIntoConstraints = false
        logo.setAccessibilityElement(false)
        let title = NSTextField(labelWithString: "Tocode")
        title.font = .systemFont(ofSize: 13, weight: .medium)
        title.textColor = PanelColor.fg
        title.translatesAutoresizingMaskIntoConstraints = false
        title.setContentHuggingPriority(.required, for: .horizontal)
        headerActions.orientation = .horizontal
        headerActions.alignment = .centerY
        headerActions.spacing = 2
        headerActions.translatesAutoresizingMaskIntoConstraints = false
        let header = NSView()
        header.translatesAutoresizingMaskIntoConstraints = false
        header.addSubview(logo)
        header.addSubview(title)
        header.addSubview(headerActions)
        tabBar.translatesAutoresizingMaskIntoConstraints = false
        tabBar.onSelect = { [weak self] index in
            self?.selectTab(index)
        }
        let container = NSView(frame: NSRect(origin: .zero, size: Self.panelSize))
        container.addSubview(header)
        container.addSubview(tabBar)
        container.addSubview(scroll)
        NSLayoutConstraint.activate([
            logo.leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: 16),
            logo.centerYAnchor.constraint(equalTo: header.centerYAnchor),
            logo.widthAnchor.constraint(equalToConstant: 20),
            logo.heightAnchor.constraint(equalToConstant: 20),
            title.leadingAnchor.constraint(equalTo: logo.trailingAnchor, constant: 8),
            title.centerYAnchor.constraint(equalTo: header.centerYAnchor),
            headerActions.leadingAnchor.constraint(greaterThanOrEqualTo: title.trailingAnchor, constant: 12),
            headerActions.trailingAnchor.constraint(equalTo: header.trailingAnchor, constant: -10),
            headerActions.centerYAnchor.constraint(equalTo: header.centerYAnchor),
            header.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            header.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            header.topAnchor.constraint(equalTo: container.topAnchor, constant: 6),
            header.heightAnchor.constraint(equalToConstant: 36),
            tabBar.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 12),
            tabBar.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -12),
            tabBar.topAnchor.constraint(equalTo: header.bottomAnchor, constant: 2),
            tabBar.heightAnchor.constraint(equalToConstant: 26),
            scroll.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            scroll.topAnchor.constraint(equalTo: tabBar.bottomAnchor, constant: 8),
            scroll.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -8),
        ])
        return container
    }

    /// 顶栏和页签占掉的高度之外，正文有多高，窗口就做多高。超过屏幕才滚动。
    private func preferredHeight(limit: CGFloat) -> CGFloat {
        form.needsLayout = true
        panel.layoutIfNeeded()
        form.layoutSubtreeIfNeeded()
        let panelHeight = panel.contentView?.bounds.height ?? panel.frame.height
        let scrollHeight = scroll.contentView.bounds.height
        var chrome = panelHeight - scrollHeight
        if chrome < 60 || chrome > 180 { chrome = 92 }
        let content = max(form.bounds.height, 24)
        return min(max(ceil(chrome + content), chrome + 24), limit)
    }

    private func selectTab(_ index: Int) {
        if mode == .content {
            browser.tab = ContentTab(rawValue: index) ?? .files
        } else if let next = SettingsPage(rawValue: index) {
            page = next
        }
        reloadForm(resetScroll: true)
    }

    private func reloadForm(resetScroll: Bool = false) {
        actions.removeAll()
        syncTabControl()
        if mode == .content {
            browser.host = host as? ContentPanelHosting
            form.setRows(browser.makeRows())
            syncHeaderActions(browser.headerButtons())
        } else {
            form.setRows(rows(for: page))
            syncHeaderActions([])
        }
        if resetScroll {
            scroll.contentView.scroll(to: .zero)
            scroll.reflectScrolledClipView(scroll.contentView)
        }
        if panel.isVisible, let anchorView {
            place(under: anchorView)
        }
    }

    private func syncHeaderActions(_ buttons: [NSView]) {
        for view in headerActions.arrangedSubviews {
            headerActions.removeArrangedSubview(view)
            view.removeFromSuperview()
        }
        for button in buttons {
            headerActions.addArrangedSubview(button)
        }
    }

    private func syncTabControl() {
        let labels = mode == .content
            ? ["文件", "窗口", "书签"]
            : SettingsPage.allCases.map(\.title)
        let selected = mode == .content ? browser.tab.rawValue : page.rawValue
        tabBar.setTabs(labels, selected: selected)
    }

    private func rows(for page: SettingsPage) -> [NSView] {
        guard let host else { return [] }
        var rows: [NSView] = page.sections.map { section in
            PanelSection(title: section.title, rows: sectionRows(page, section.id, host))
        }
        if page == .general {
            rows.append(quitFooter(host))
        }
        return rows
    }

    private func sectionRows(_ page: SettingsPage, _ section: String, _ host: SettingsHosting) -> [NSView] {
        switch (page, section) {
        case (.path, "root"):
            return pathRootRows(host)
        case (.path, "follow"):
            return pathFollowRows(host)
        case (.path, "finder"):
            return pathFinderRows(host)
        case (.input, "keyboard"):
            return keyboardRows(host)
        case (.input, "trackpad"):
            return trackpadRows(host)
        case (.input, "remote"):
            return remoteRows(host)
        case (.input, "remap"):
            return remapRows(host)
        case (.tools, "timers"):
            return timerRows(host)
        case (.tools, "bookmarks"):
            return bookmarkRows(host)
        case (.tools, "extensions"):
            return extensionRows(host)
        case (.tools, "dock"):
            return dockRows(host)
        case (.connection, "app"):
            return connectionAppRows(host)
        case (.connection, "wechat"):
            return wechatRows(host)
        case (.general, "startup"):
            return startupRows(host)
        case (.general, "config"):
            return configRows(host)
        case (.general, "about"):
            return aboutRows(host)
        default:
            return []
        }
    }

    private func pathRootRows(_ host: SettingsHosting) -> [NSView] {
        [
            footnote("当前固定根"),
            pathLabel(host.settingsRootPath),
            buttonRow([
                button("更改目录") { host.settingsChooseRoot() },
                button("读取剪贴板") { host.settingsReadClipboard() },
                button("重置初始目录") { host.settingsResetRoot() },
            ]),
        ]
    }

    private func pathFollowRows(_ host: SettingsHosting) -> [NSView] {
        [
            toggle("访达跟随", on: host.settingsFinderFollow, key: "finderFollow"),
            toggle("终端跟随", on: host.settingsTerminalFollow, key: "terminalFollow"),
            toggle("codex跟随", on: host.settingsCodexFollow, key: "codexFollow"),
            toggle("hermes跟随", on: host.settingsHermesFollow, key: "hermesFollow"),
            footnote("只在对应应用处于前台时临时改文件列表，不写回固定根。"),
        ]
    }

    private func pathFinderRows(_ host: SettingsHosting) -> [NSView] {
        [
            toggle(
                host.settingsShowHidden ? "隐藏隐藏文件" : "显示隐藏文件",
                on: host.settingsShowHidden,
                key: "hidden"
            ),
            toggle("x/v移动文件", on: host.settingsFinderMove, key: "finderMove"),
            toggle("⌘Q强关访达", on: host.settingsFinderCommandQ, key: "finderCmdQ"),
        ]
    }

    private func keyboardRows(_ host: SettingsHosting) -> [NSView] {
        var rows: [NSView] = [
            button("新增映射") { host.settingsCreateKeyboard() },
        ]
        if host.settingsKeyboardMappings.isEmpty {
            rows.append(footnote("还没有键盘映射。"))
        } else {
            for item in host.settingsKeyboardMappings {
                rows.append(listRow(item.title, detail: item.detail) {
                    host.settingsEditKeyboard(id: item.id)
                })
            }
        }
        return rows
    }

    private func trackpadRows(_ host: SettingsHosting) -> [NSView] {
        host.settingsTrackpadRows.map { row in
            listRow(row.gesture.title, detail: row.detail.isEmpty ? "未设置" : row.detail) {
                host.settingsEditTrackpad(row.gesture)
            }
        }
    }

    private func remoteRows(_ host: SettingsHosting) -> [NSView] {
        var rows: [NSView] = [
            button("新增按钮") { host.settingsCreateRemoteButton() },
        ]
        if host.settingsRemoteButtons.isEmpty {
            rows.append(footnote("还没有遥控按钮。手机映射页只会列出这里保存的按钮。"))
        } else {
            for item in host.settingsRemoteButtons {
                rows.append(listRow(item.title, detail: item.detail) {
                    host.settingsEditRemoteButton(id: item.id)
                })
            }
        }
        return rows
    }

    private func remapRows(_ host: SettingsHosting) -> [NSView] {
        [
            toggle("空格修饰键", on: host.settingsSpaceModifier, key: "space"),
            footnote("开启后按住空格成为 totti，只用于快捷键。不再用来切换菜单栏图标。"),
            toggle("对调垂直滚轮", on: host.settingsVerticalWheel, key: "wheelV"),
            toggle("对调横向滚轮", on: host.settingsHorizontalWheel, key: "wheelH"),
            toggle("双击⌘Q", on: host.settingsDoubleCommandQ, key: "doubleQ"),
        ]
    }

    private func timerRows(_ host: SettingsHosting) -> [NSView] {
        var rows: [NSView] = [
            button("新增定时器") { host.settingsCreateTimer() },
        ]
        if host.settingsTimers.isEmpty {
            rows.append(footnote("还没有定时器。"))
        } else {
            for item in host.settingsTimers {
                rows.append(listRow(item.title, detail: item.detail) {
                    host.settingsEditTimer(id: item.id)
                })
            }
        }
        return rows
    }

    private func bookmarkRows(_ host: SettingsHosting) -> [NSView] {
        var rows: [NSView] = [
            footnote("文件夹图标的右键只打开书签。同步和密钥在这里，浏览器扩展在「扩展」。"),
            buttonRow([
                button("同步日志") { host.settingsOpenBookmarkLog() },
                button("远程同步") { host.settingsConfigureBookmarkRemote() },
                button("立即备份") { host.settingsBackupBookmarksNow() },
            ]),
        ]
        if host.settingsBookmarkBackups.isEmpty {
            rows.append(footnote("还没有可还原的备份。"))
        } else {
            for day in host.settingsBookmarkBackups {
                rows.append(listRow(day, detail: "整本覆盖正式账本", actionTitle: "还原") {
                    host.settingsRestoreBookmark(day: day)
                })
            }
        }
        return rows
    }

    private func extensionRows(_ host: SettingsHosting) -> [NSView] {
        host.settingsBookmarkBrowsers.map { browser in
            let detail = browser.online ? "已在线" : "未在线"
            return listRow(browser.browser.title, detail: detail, actionTitle: "安装") {
                host.settingsInstallBookmark(browser.browser)
            }
        }
    }

    private func dockRows(_ host: SettingsHosting) -> [NSView] {
        [
            toggle("限制程序坞弹出", on: host.settingsDockRestrict, key: "dock"),
            footnote("只在系统已开启「自动隐藏和显示程序坞」时生效。"),
        ]
    }

    private func connectionAppRows(_ host: SettingsHosting) -> [NSView] {
        [
            button(host.settingsBindingKeySet ? "管理绑定密钥" : "设置绑定密钥") {
                host.settingsManageBindingKey()
            },
            button(host.settingsAppAssociated ? "绑定应用（已关联）" : "绑定应用") {
                host.settingsOpenRemoteAssociation()
            },
            toggle(
                "网关链接",
                on: host.settingsHermesGatewayOn,
                key: "gateway",
                enabled: host.settingsHermesInstalled
            ),
            footnote(host.settingsHermesGatewayDetail),
            toggle("记录菜单跟踪", on: host.settingsMenuTracking, key: "menuTracking"),
            footnote("默认关闭。打开后只记录菜单展开和关闭的时机，不记录名称、网址或路径。"),
            button("打开诊断日志") { host.settingsOpenDiagnostics() },
        ]
    }

    private func wechatRows(_ host: SettingsHosting) -> [NSView] {
        [
            button(host.settingsWeChatBound ? "重新绑定微信" : "绑定微信") {
                host.settingsBindWeChat()
            },
            button("打开文件位置") { host.settingsOpenWeChatLocation() },
            footnote("菜单栏不再提供这一项。从这里打开归档目录。"),
        ]
    }

    private func startupRows(_ host: SettingsHosting) -> [NSView] {
        [
            toggle("开机自启", on: host.settingsLaunchAtLogin, key: "login"),
            footnote("显示系统登录项里的真实状态。登录后只留菜单栏图标。"),
        ]
    }

    private func configRows(_ host: SettingsHosting) -> [NSView] {
        [
            buttonRow([
                button("导出配置") { host.settingsExport() },
                button("导入配置") { host.settingsImport() },
            ]),
            footnote("只含键盘映射、触控板、快捷键开关和滚轮。导入前会确认。"),
        ]
    }

    private func aboutRows(_ host: SettingsHosting) -> [NSView] {
        [
            button("说明书") { host.settingsShowManual() },
        ]
    }

    private func quitFooter(_ host: SettingsHosting) -> NSView {
        let note = PanelNote("关闭窗口不会退出 Tocode")
        note.setContentHuggingPriority(.defaultLow, for: .horizontal)
        note.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        let quit = PanelTextButton(title: "退出", kind: .danger)
        quit.setContentHuggingPriority(.required, for: .horizontal)
        quit.onClick = { host.settingsQuit() }
        let row = NSStackView(views: [note, quit])
        row.orientation = .horizontal
        row.alignment = .centerY
        row.distribution = .fill
        note.setContentHuggingPriority(.defaultLow, for: .horizontal)
        return row
    }

    private func footnote(_ text: String) -> NSView {
        PanelFillRow(content: PanelNote(text))
    }

    private func pathLabel(_ text: String) -> NSView {
        PanelFillRow(content: PanelNote(text, color: PanelColor.fg2, mono: true))
    }

    private func toggle(_ title: String, on: Bool, key: String, enabled: Bool = true) -> NSView {
        let label = NSTextField(labelWithString: title)
        label.font = .systemFont(ofSize: 13, weight: .medium)
        label.textColor = enabled ? PanelColor.fg : PanelColor.faint
        label.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let toggle = NSSwitch()
        toggle.state = on ? .on : .off
        toggle.isEnabled = enabled
        toggle.controlSize = .small
        toggle.target = self
        toggle.action = #selector(runControl(_:))
        actions[ObjectIdentifier(toggle)] = { [weak self] in
            self?.applySwitch(key: key, on: toggle.state == .on)
        }
        let row = NSStackView(views: [label, toggle])
        row.orientation = .horizontal
        row.alignment = .centerY
        row.distribution = .fill
        row.spacing = 12
        return PanelFillRow(content: row)
    }

    private func button(_ title: String, kind: PanelTextButton.Kind = .action, work: @escaping () -> Void) -> NSView {
        let button = PanelTextButton(title: title, kind: kind)
        button.hoverOnCard = true
        button.onClick = { [weak self] in
            work()
            self?.reloadForm()
        }
        return button
    }

    private func buttonRow(_ buttons: [NSView]) -> NSView {
        let row = NSStackView(views: buttons)
        row.orientation = .horizontal
        row.alignment = .centerY
        row.spacing = 6
        return row
    }

    private func listRow(
        _ title: String,
        detail: String,
        actionTitle: String = "编辑",
        work: @escaping () -> Void
    ) -> NSView {
        let titleLabel = NSTextField(labelWithString: title)
        titleLabel.font = .systemFont(ofSize: 13, weight: .medium)
        titleLabel.textColor = PanelColor.fg
        titleLabel.lineBreakMode = .byTruncatingTail
        titleLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        let detailLabel = NSTextField(labelWithString: detail)
        detailLabel.font = .systemFont(ofSize: 11.5)
        detailLabel.textColor = PanelColor.muted
        detailLabel.lineBreakMode = .byTruncatingTail
        detailLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        let text = NSStackView(views: [titleLabel, detailLabel])
        text.orientation = .vertical
        text.alignment = .leading
        text.spacing = 1
        text.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let edit = button(actionTitle, kind: .text, work: work)
        let row = NSStackView(views: [text, edit])
        row.orientation = .horizontal
        row.alignment = .centerY
        row.spacing = 12
        return PanelFillRow(content: row)
    }

    @objc private func runControl(_ sender: NSControl) {
        let work = actions[ObjectIdentifier(sender)]
        if sender is NSSwitch || sender is NSPopUpButton {
            restoreScrollOrigin = scroll.contentView.bounds.origin
        }
        work?()
        reloadForm()
        if let origin = restoreScrollOrigin {
            form.layoutSubtreeIfNeeded()
            scroll.contentView.scroll(to: origin)
            scroll.reflectScrolledClipView(scroll.contentView)
            restoreScrollOrigin = nil
        }
    }

    private func applySwitch(key: String, on: Bool) {
        guard let host else { return }
        switch key {
        case "finderFollow": host.settingsSetFinderFollow(on)
        case "terminalFollow": host.settingsSetTerminalFollow(on)
        case "codexFollow": host.settingsSetCodexFollow(on)
        case "hermesFollow": host.settingsSetHermesFollow(on)
        case "hidden": host.settingsSetShowHidden(on)
        case "finderMove": host.settingsSetFinderMove(on)
        case "finderCmdQ": host.settingsSetFinderCommandQ(on)
        case "doubleQ": host.settingsSetDoubleCommandQ(on)
        case "space": host.settingsSetSpaceModifier(on)
        case "wheelV": host.settingsSetVerticalWheel(on)
        case "wheelH": host.settingsSetHorizontalWheel(on)
        case "dock": host.settingsSetDockRestrict(on)
        case "login": host.settingsSetLaunchAtLogin(on)
        case "gateway": host.settingsSetHermesGateway(on)
        case "menuTracking": host.settingsSetMenuTracking(on)
        default: break
        }
    }
}

/// 滚动条宽度为 0，也不绘制。滚轮和触控板仍能滚动。
private final class PanelScrollView: NSScrollView {
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        hasVerticalScroller = true
        hasHorizontalScroller = false
        scrollerStyle = .overlay
        autohidesScrollers = false
        verticalScroller = InvisibleScroller()
    }

    override func tile() {
        super.tile()
        if !(verticalScroller is InvisibleScroller) {
            verticalScroller = InvisibleScroller()
        }
        verticalScroller?.isHidden = true
        horizontalScroller?.isHidden = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

private final class InvisibleScroller: NSScroller {
    override class var isCompatibleWithOverlayScrollers: Bool { true }

    override class func scrollerWidth(for controlSize: NSControl.ControlSize, scrollerStyle: NSScroller.Style) -> CGFloat {
        0
    }

    override func draw(_ dirtyRect: NSRect) {}
}

private final class MenuBarPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

private final class PanelChromeView: NSView {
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
        let color = palette.bg.withAlphaComponent(palette.dark ? 0.97 : 0.98)
        layer?.backgroundColor = color.cgColor
        layer?.cornerRadius = 12
        layer?.masksToBounds = true
    }
}

private final class SettingsFormView: NSView {
    private let stack = NSStackView()
    private var layingOut = false

    override var isFlipped: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: NSRect(x: 0, y: 0, width: SettingsWindowController.panelWidth, height: 200))
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 4),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -14),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: bottomAnchor, constant: -16),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func setRows(_ rows: [NSView]) {
        for view in stack.arrangedSubviews {
            stack.removeArrangedSubview(view)
            view.removeFromSuperview()
        }
        for row in rows {
            row.translatesAutoresizingMaskIntoConstraints = false
            stack.addArrangedSubview(row)
            row.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
            row.setContentHuggingPriority(.required, for: .vertical)
            row.setContentCompressionResistancePriority(.required, for: .vertical)
        }
        needsLayout = true
    }

    override func layout() {
        guard !layingOut else {
            super.layout()
            return
        }
        layingOut = true
        defer { layingOut = false }
        let rawWidth = enclosingScrollView?.contentView.bounds.width ?? bounds.width
        let width = rawWidth > 100 ? rawWidth : SettingsWindowController.panelWidth
        if abs(bounds.width - width) > 0.5 {
            setFrameSize(NSSize(width: width, height: max(bounds.height, 1)))
        }
        stack.layoutSubtreeIfNeeded()
        let height = ceil(stack.fittingSize.height + 20)
        if abs(bounds.height - height) > 0.5 || abs(bounds.width - width) > 0.5 {
            setFrameSize(NSSize(width: width, height: height))
        }
        super.layout()
    }
}
