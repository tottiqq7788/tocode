import AppKit

enum ContentTab: Int {
    case files = 0
    case windows = 1
    case bookmarks = 2
}

enum ContentDirectoryListing {
    case unreadable
    case entries([FileSystemService.Entry])
}

protocol ContentPanelHosting: AnyObject {
    func contentDirectoryRoot() -> String
    func contentListing(_ directory: String) -> ContentDirectoryListing
    func contentIsDirectory(_ path: String) -> Bool
    func contentLastClickedPath() -> String?
    func contentRememberClicked(_ path: String)
    func contentCopy(_ paths: [String])
    func contentOpen(_ path: String, kind: FileSystemService.Kind) throws
    func contentTrash(_ path: String) throws
    func contentClear(_ directory: String) throws
    func contentCreateFile(in directory: String, name: String, format: FileFormat) throws -> String
    func contentCreateDirectory(in directory: String, name: String) throws -> String
    func contentOpenTerminal(_ directory: String) throws
    func contentCopyFinderSelection()
    func contentReadClipboard()
    func contentChooseRoot()
    func contentResetRoot()
    func contentFollow() -> (finder: Bool, terminal: Bool, codex: Bool, hermes: Bool)
    func contentSetFinderFollow(_ on: Bool)
    func contentSetTerminalFollow(_ on: Bool)
    func contentSetCodexFollow(_ on: Bool)
    func contentSetHermesFollow(_ on: Bool)
    func contentWindows() -> [DesktopMenuEntry]?
    func contentActivateWindow(_ command: DesktopWindowCommand)
    func contentBookmarks() -> [BookmarkMenuNode]
    func contentOpenBookmark(_ url: String)
}

/// 左键内容：文件路径条和列表、窗口列表、书签列表。
@MainActor
final class ContentPanel: NSObject {
    weak var host: ContentPanelHosting?
    var windowProvider: () -> NSWindow? = { nil }
    var onChange: (() -> Void)?
    var tab: ContentTab = .files
    private(set) var displayRoot = ""
    private var directory = ""
    private var showingHistory = false
    private var configOpen = false
    private var selection: [String] = []
    private var expandedSpaces: Set<UInt64> = []
    private var expandedBookmarks: Set<String> = []
    private var actions: [ObjectIdentifier: () -> Void] = [:]

    func showRoot() {
        let root = host?.contentDirectoryRoot() ?? ""
        displayRoot = DirectoryMenuResume.standardize(root)
        directory = displayRoot
        showingHistory = false
        configOpen = false
        selection = []
    }

    private func refreshDisplayRoot() {
        let wasAtRoot = DirectoryMenuResume.standardize(directory) == displayRoot
        displayRoot = DirectoryMenuResume.standardize(host?.contentDirectoryRoot() ?? displayRoot)
        if wasAtRoot && !showingHistory {
            directory = displayRoot
        }
        changed()
    }

    func makeRows() -> [NSView] {
        actions.removeAll()
        switch tab {
        case .files:
            return fileRows()
        case .windows:
            return windowRows()
        case .bookmarks:
            return bookmarkRows()
        }
    }

    @objc private func fire(_ sender: NSControl) {
        actions[ObjectIdentifier(sender)]?()
    }

    private func changed() {
        DispatchQueue.main.async { [weak self] in
            self?.onChange?()
        }
    }

    private func flags() -> (option: Bool, command: Bool, shift: Bool) {
        let held = NSEvent.modifierFlags
        return (held.contains(.option), held.contains(.command), held.contains(.shift))
    }

    private func fileRows() -> [NSView] {
        let held = flags()
        let mode = DirectoryMenuMode.resolve(option: held.option, command: held.command)
        var rows: [NSView] = []
        if let banner = modeBanner(mode) {
            let label = NSTextField(labelWithString: banner)
            label.font = .systemFont(ofSize: 12, weight: .medium)
            label.textColor = PanelColor.amber
            rows.append(label)
        }
        rows.append(pathBar())
        let atRoot = !showingHistory && DirectoryMenuResume.standardize(directory) == displayRoot
        if !atRoot && !showingHistory {
            configOpen = false
        }
        switch host?.contentListing(directory) ?? .unreadable {
        case .unreadable:
            rows.append(card([secondary("无法读取这个目录")]))
        case .entries(let entries):
            if !entries.isEmpty {
                let last = host?.contentLastClickedPath().map(DirectoryMenuResume.standardize)
                rows.append(card(entries.map { entryRow($0, mode: mode, shift: held.shift, last: last) }))
            }
        }
        if configOpen {
            rows.append(contentsOf: configCard())
        }
        return [column(rows)]
    }

    private func pathBar() -> NSView {
        let bar = NSStackView()
        bar.orientation = .horizontal
        bar.alignment = .centerY
        bar.spacing = 2
        bar.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        let root = displayRoot
        let current = DirectoryMenuResume.standardize(directory)
        var paths = [root]
        if current != root, current.hasPrefix(root + "/") {
            var acc = root
            for part in current.dropFirst(root.count + 1).split(separator: "/") {
                acc = (acc as NSString).appendingPathComponent(String(part))
                paths.append(acc)
            }
        } else if current != root, !current.isEmpty {
            paths = [current]
        }
        for (index, path) in paths.enumerated() {
            if index > 0 {
                bar.addArrangedSubview(secondary("/"))
            }
            let title = crumbTitle(path)
            let target = path
            bar.addArrangedSubview(link(title) { [weak self] in
                self?.directory = target
                self?.showingHistory = false
                self?.selection = []
                self?.changed()
            })
        }
        if showingHistory {
            bar.addArrangedSubview(secondary("/"))
            bar.addArrangedSubview(secondary("历史"))
        }
        return bar
    }

    private func entryRow(
        _ entry: FileSystemService.Entry,
        mode: DirectoryMenuMode,
        shift: Bool,
        last: String?
    ) -> NSView {
        let action = mode.action(for: entry.kind)
        var hint = ""
        switch action {
        case .delete:
            hint = "移到废纸篓"
        case .openDirectory:
            hint = "用访达打开"
        case .openFile:
            hint = "用默认应用"
        case .copy:
            if showingHistory, last == DirectoryMenuResume.standardize(entry.path) {
                hint = "上次点过"
            } else if shift, selection.contains(entry.path) {
                hint = "已选"
            }
        }
        let symbol = entry.kind == .directory ? "folder" : "doc.text"
        return labeledRow(entry.name, symbol: symbol, hint: hint) { [weak self] in
            self?.activate(entry)
        }
    }

    private func activate(_ entry: FileSystemService.Entry) {
        let held = flags()
        switch ContentFileClickPolicy.decide(
            kind: entry.kind,
            option: held.option,
            command: held.command,
            shift: held.shift
        ) {
        case .enterDirectory:
            selection = []
            showingHistory = false
            directory = entry.path
            host?.contentRememberClicked(entry.path)
            changed()
        case .copy:
            if held.shift {
                if selection.last != entry.path {
                    selection.append(entry.path)
                }
            } else {
                selection = [entry.path]
            }
            host?.contentRememberClicked(entry.path)
            host?.contentCopy(held.shift ? selection : [entry.path])
            changed()
        case .delete:
            confirm(
                title: "移到废纸篓？",
                body: (entry.path as NSString).lastPathComponent,
                confirm: "移走"
            ) { [weak self] in
                guard let self, let host = self.host else { return }
                do {
                    try host.contentTrash(entry.path)
                    host.contentRememberClicked(entry.path)
                } catch {
                    self.showError("无法移到废纸篓", error)
                }
            }
        case .open:
            host?.contentRememberClicked(entry.path)
            do {
                try host?.contentOpen(entry.path, kind: entry.kind)
            } catch {
                showError("无法打开", error)
            }
            changed()
        }
    }

    /// 文件页右上角的动作。根目录有历史、配置、终端；子目录只留新增，修饰键下变成清空或访问。
    func headerButtons() -> [NSView] {
        guard tab == .files else { return [] }
        let held = flags()
        let mode = DirectoryMenuMode.resolve(option: held.option, command: held.command)
        let atRoot = !showingHistory && DirectoryMenuResume.standardize(directory) == displayRoot
        var buttons: [NSView] = []
        if atRoot || showingHistory {
            let history = siblingDirectory()
            buttons.append(link("历史", enabled: history != nil) { [weak self] in
                guard let self, let history = self.siblingDirectory() else { return }
                self.directory = history
                self.showingHistory = true
                self.selection = []
                self.changed()
            })
            buttons.append(link(configOpen ? "收起配置" : "配置") { [weak self] in
                guard let self else { return }
                self.configOpen.toggle()
                self.changed()
            })
            buttons.append(link("终端") { [weak self] in
                self?.openTerminal()
            })
        }
        let bottom = mode.bottomAction()
        let title: String
        switch bottom {
        case .create: title = "新增"
        case .clear: title = "清空"
        case .access: title = "访问"
        }
        buttons.append(link(title) { [weak self] in
            self?.runBottom(bottom)
        })
        return buttons
    }

    private func siblingDirectory() -> String? {
        DirectoryMenuResume.siblingDirectory(
            lastClicked: host?.contentLastClickedPath(),
            root: displayRoot,
            isDirectory: { [weak self] path in
                self?.host?.contentIsDirectory(path) ?? false
            }
        )
    }

    private func runBottom(_ action: DirectoryMenuBottomAction) {
        switch action {
        case .create:
            createItem()
        case .clear:
            confirm(title: "清空这个目录？", body: crumbTitle(directory), confirm: "移走") { [weak self] in
                guard let self, let host = self.host else { return }
                do {
                    try host.contentClear(self.directory)
                } catch {
                    self.showError("无法清空", error)
                }
            }
        case .access:
            do {
                try host?.contentOpen(directory, kind: .directory)
            } catch {
                showError("无法打开", error)
            }
        }
    }

    private func createItem() {
        guard let input = NewItemPrompt.prompt(in: directory), let host else { return }
        do {
            let created: String
            switch input.kind {
            case .file:
                created = try host.contentCreateFile(in: directory, name: input.name, format: input.format)
            case .folder:
                created = try host.contentCreateDirectory(in: directory, name: input.name)
            }
            host.contentRememberClicked(created)
            host.contentCopy([created])
        } catch {
            showError("新增失败", error)
        }
        changed()
    }

    private func openTerminal() {
        do {
            try host?.contentOpenTerminal(displayRoot)
        } catch {
            showError("打开终端失败", error)
        }
    }

    private func configCard() -> [NSView] {
        let follow = host?.contentFollow() ?? (false, false, false, false)
        return [
            card([
                link("复制访达所选路径", onCard: true) { [weak self] in self?.host?.contentCopyFinderSelection() },
                link("读取剪贴板", onCard: true) { [weak self] in
                    self?.host?.contentReadClipboard()
                    self?.showRoot()
                    self?.changed()
                },
                link("更改目录", onCard: true) { [weak self] in
                    self?.host?.contentChooseRoot()
                    self?.showRoot()
                    self?.changed()
                },
                link("重置初始目录", onCard: true) { [weak self] in
                    self?.host?.contentResetRoot()
                    self?.showRoot()
                    self?.changed()
                },
                toggle("访达跟随", on: follow.0) { [weak self] on in
                    self?.host?.contentSetFinderFollow(on)
                    self?.refreshDisplayRoot()
                },
                toggle("终端跟随", on: follow.1) { [weak self] on in
                    self?.host?.contentSetTerminalFollow(on)
                    self?.refreshDisplayRoot()
                },
                toggle("codex跟随", on: follow.2) { [weak self] on in
                    self?.host?.contentSetCodexFollow(on)
                    self?.refreshDisplayRoot()
                },
                toggle("hermes跟随", on: follow.3) { [weak self] on in
                    self?.host?.contentSetHermesFollow(on)
                    self?.refreshDisplayRoot()
                },
            ])
        ]
    }

    private func windowRows() -> [NSView] {
        guard let entries = host?.contentWindows(), !entries.isEmpty else {
            return [card([secondary("没有可切换的窗口")])]
        }
        var rows: [NSView] = []
        var pending: [NSView] = []
        func flushPending() {
            if !pending.isEmpty {
                rows.append(card(pending))
                pending = []
            }
        }
        for entry in entries {
            switch entry {
            case .display(let title, let spaces):
                flushPending()
                rows.append(PanelSection(title: title, rows: spaces.flatMap { spaceRows($0) }))
            case .space(let space):
                pending.append(contentsOf: spaceRows(space))
            }
        }
        flushPending()
        return rows
    }

    private func spaceRows(_ space: DesktopMenuSpace) -> [NSView] {
        let fullscreen = space.target.kind == .fullscreen
        let expanded = expandedSpaces.contains(space.target.spaceID)
        var title = space.title
        if space.isCurrent {
            title = "当前 · " + title
        }
        var rows: [NSView] = [
            labeledRow(title, symbol: fullscreen ? "macwindow" : "rectangle.split.3x1", hint: nil) { [weak self] in
                self?.host?.contentActivateWindow(.space(space.target))
            }
        ]
        if !fullscreen {
            rows.append(link(expanded ? "收起窗口" : "展开窗口", onCard: true) { [weak self] in
                self?.toggleSpace(space.target.spaceID)
            })
        }
        if expanded, !fullscreen {
            if space.windows.isEmpty {
                rows.append(secondary("这个桌面没有可切换的窗口"))
            } else {
                for window in space.windows {
                    rows.append(labeledRow(window.title, symbol: "macwindow", hint: nil, indent: 16) { [weak self] in
                        self?.host?.contentActivateWindow(
                            .window(space.target, windowID: window.windowID, pid: window.pid)
                        )
                    })
                }
            }
        }
        return rows
    }

    private func toggleSpace(_ spaceID: UInt64) {
        if expandedSpaces.contains(spaceID) {
            expandedSpaces.remove(spaceID)
        } else {
            expandedSpaces.insert(spaceID)
        }
        changed()
    }

    private func bookmarkRows() -> [NSView] {
        let roots = host?.contentBookmarks() ?? []
        guard !roots.isEmpty else {
            return [card([secondary("没有书签")])]
        }
        var rows: [NSView] = []
        for node in roots {
            rows.append(contentsOf: bookmarkNode(node, depth: 0, path: node.title))
        }
        return [card(rows)]
    }

    private func bookmarkNode(_ node: BookmarkMenuNode, depth: Int, path: String) -> [NSView] {
        let indent = CGFloat(depth) * 16
        if let url = node.url {
            return [labeledRow(node.title, symbol: "link", hint: nil, indent: indent) { [weak self] in
                self?.host?.contentOpenBookmark(url)
            }]
        }
        let expanded = expandedBookmarks.contains(path)
        var rows: [NSView] = [
            labeledRow(node.title, symbol: "folder", hint: expanded ? "收起" : "展开", indent: indent) { [weak self] in
                self?.toggleBookmark(path)
            }
        ]
        if expanded {
            if node.children.isEmpty {
                rows.append(secondary("（空）"))
            } else {
                for child in node.children {
                    rows.append(contentsOf: bookmarkNode(child, depth: depth + 1, path: path + "/" + child.title))
                }
            }
        }
        return rows
    }

    private func toggleBookmark(_ path: String) {
        if expandedBookmarks.contains(path) {
            expandedBookmarks.remove(path)
        } else {
            expandedBookmarks.insert(path)
        }
        changed()
    }

    private func confirm(title: String, body: String, confirm: String, work: @escaping () -> Void) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = body
        alert.addButton(withTitle: confirm)
        alert.addButton(withTitle: "取消")
        let finish: (NSApplication.ModalResponse) -> Void = { [weak self] response in
            if response == .alertFirstButtonReturn {
                work()
            }
            self?.changed()
        }
        if let window = windowProvider() {
            alert.beginSheetModal(for: window, completionHandler: finish)
        } else {
            finish(alert.runModal())
        }
    }

    private func showError(_ title: String, _ error: Error) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = error.localizedDescription
        alert.addButton(withTitle: "好")
        if let window = windowProvider() {
            alert.beginSheetModal(for: window)
        } else {
            alert.runModal()
        }
    }

    private func modeBanner(_ mode: DirectoryMenuMode) -> String? {
        switch mode {
        case .normal: return nil
        case .delete: return "按住 Option · 删除"
        case .access: return "按住 Command · 打开"
        }
    }

    private func crumbTitle(_ path: String) -> String {
        if path == "/" { return "/" }
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        if DirectoryMenuResume.standardize(path) == DirectoryMenuResume.standardize(home) { return "~" }
        let name = (path as NSString).lastPathComponent
        return name.isEmpty ? path : name
    }

    private func link(
        _ title: String,
        enabled: Bool = true,
        onCard: Bool = false,
        _ work: @escaping () -> Void
    ) -> NSView {
        let button = PanelTextButton(title: title, kind: .text)
        button.hoverOnCard = onCard
        button.isEnabled = enabled
        button.onClick = work
        return button
    }

    private func toggle(_ title: String, on: Bool, _ work: @escaping (Bool) -> Void) -> NSView {
        let name = NSTextField(labelWithString: title)
        name.font = .systemFont(ofSize: 13, weight: .medium)
        name.textColor = PanelColor.fg
        name.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let toggle = NSSwitch()
        toggle.state = on ? .on : .off
        toggle.target = self
        toggle.action = #selector(fire(_:))
        actions[ObjectIdentifier(toggle)] = { [weak toggle] in
            work(toggle?.state == .on)
        }
        let row = NSStackView(views: [name, toggle])
        row.orientation = .horizontal
        row.alignment = .centerY
        row.distribution = .fill
        return PanelFillRow(content: row)
    }

    private func labeledRow(
        _ title: String,
        symbol: String,
        hint: String?,
        indent: CGFloat = 0,
        _ work: @escaping () -> Void
    ) -> NSView {
        let row = PanelRowButton(title: title, symbol: symbol, hint: hint, indent: indent)
        row.onClick = work
        return row
    }

    private func secondary(_ text: String) -> NSTextField {
        let label = NSTextField(labelWithString: text)
        label.font = .systemFont(ofSize: 12)
        label.textColor = PanelColor.muted
        label.lineBreakMode = .byTruncatingMiddle
        return label
    }

    private func card(_ rows: [NSView]) -> NSView {
        PanelListCard(rows: rows)
    }

    private func column(_ rows: [NSView], spacing: CGFloat = 8) -> NSView {
        let stack = NSStackView(views: rows)
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = spacing
        stack.translatesAutoresizingMaskIntoConstraints = false
        let wrap = NSView()
        wrap.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: wrap.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: wrap.trailingAnchor),
            stack.topAnchor.constraint(equalTo: wrap.topAnchor),
            stack.bottomAnchor.constraint(equalTo: wrap.bottomAnchor),
        ])
        for row in rows where row is PanelListCard || row is PanelSection || row is PanelFillRow {
            row.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
        }
        return wrap
    }
}
