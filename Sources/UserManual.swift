import AppKit

enum UserManual {
    static let menuTitle = "说明书"

    struct Page: Equatable {
        let title: String
        let body: String
    }

    static let pages: [Page] = [
        Page(title: "入门", body: """
        Tocode 平时只在菜单栏放一颗图标，不在程序坞，也不出现在应用切换里。图标是一个三段圆环：底部是电量，左上是显示器亮度，右上是音量。启动后只转外层圆环一圈，1.43 秒后停回原位，中间符号不转。系统打开「减弱动态效果」时不转。转动过程中电量、亮度和音量仍会更新，这一圈不会重开。中间符号固定为文件夹，不随点击变化。左键打开内容窗口，上面是「文件」「窗口」「书签」。右键打开同一个窗口的设置页，不再切换图标，也不再弹出小菜单。图标不能隐藏，也不能在设置里改左右键或换符号。启动、登录项、从访达、聚焦或启动台打开，以及已经在跑时再打开一次，都不会自动打开窗口，只留菜单栏图标。关掉窗口不会退出，菜单栏图标继续运行。要退出，右键打开设置，在「通用」的「说明」里点「退出 Tocode」。

        左键打开内容窗口，里面是：
        • 文件：打开当前根目录的目录树（可悬停展开；根菜单有「历史」「配置」「终端」与「新增」）。
        • 窗口：按桌面切换窗口。只有一个显示器时直接列出桌面；多个显示器时先按显示器分组。普通桌面是夹，带向右箭头。点击桌面夹这一行就切到该桌面。展开桌面行后列出其中看得到的窗口，点窗口会先进入该桌面，再把该窗口带到前台。没有切到该桌面时，不会把窗口显示到当前桌面。完全透明的窗口不列出。已撤出显示的窗口不列出。全屏空间不是夹，没有向右箭头，也不展开窗口，标题用调度中心里的应用名，点击这一行就进入该全屏空间。不改固定根。不再需要按住 totti。
        • 书签：按书签账本展开网址。点一下用系统默认方式打开，不改账本。没有书签时显示「没有书签」。

        临时黑屏、锁定屏幕、微信文件位置和在访达打开根目录不再有单独的菜单栏入口，用键盘或触控板里已经配好的功能触发。正在运行的定时器只在设置窗口「工具」里看。

        根目录保存在本机。从未设置过时默认为当前用户的「文稿」目录；已保存路径不存在时，会把固定根改写成该文稿目录。文稿目录本身也不存在时，改写为用户主目录，不再保留失效路径。左键实际展示根默认是该固定目录；仅当前台是访达且「访达跟随」开、前台是 Codex 且「codex跟随」开、前台是 Hermes 且「hermes跟随」开，或「终端跟随」开且前台是本次运行中由「终端」打开且仍在最前的系统终端窗口时，才临时改用对应目录。

        多数开关默认关闭。键盘映射、触控板和部分快捷键需要在「系统设置 → 隐私与安全性 → 辅助功能」中允许 Tocode。访达相关操作可能还需要允许控制访达。
        """),
        Page(title: "目录树", body: """
        打开目录树时，始终从当前解析根的第一层开始，不会整页跳到别处。点文件夹进入下一层，点路径条回到上层。左键内容窗口的「文件」标签打开它。

        根这一层右上角，和名称同一行，是「历史」「配置」「终端」「新增」。子文件夹里这一行只有「新增」，没有「历史」「配置」和「终端」。

        未按修饰键时，点击文件会把绝对路径以「路径」形式（全角括号包裹）复制到剪贴板，窗口保持打开。点击文件夹进入下一层。

        「历史」记住你上次点击过的文件或文件夹（普通复制、Shift 多选、删除、访问、进入文件夹，以及新增成功都会更新；只点路径条不会更新）。点「历史」会列出该条目所在目录的同级文件与文件夹，路径条写明这是历史位置。还没有点击过、记忆不在当前根下、或父目录已不存在时，「历史」不可用。

        「终端」用系统「终端」新开一个窗口，工作目录就是这次左键展示的根（跟随访达或 Codex 时用那个临时目录），并记住这个窗口和当时的目录。是否用这条记录改左键目录，由设置窗口「路径」的「跟随」里的「终端跟随」决定。开关关闭时，即使这个窗口正在最前，仍用固定根。开关打开后，只有这个窗口正在最前时，展示根才临时改用当时记住的目录；该窗口不在最前，或前台不是系统「终端」时，这次跟随不起作用。窗口里再进入其它目录，菜单仍用打开时的目录。按住 Option 或 Command 时它仍是「终端」。点击它不会写入「历史」，也不会改掉已保存的固定根。

        「配置」在「历史」和「终端」之间，只出现在根菜单。里面有复制访达当前选中路径、读取剪贴板、更改目录、重置初始目录，以及访达跟随、终端跟随、codex跟随、hermes跟随。这些项和设置窗口「路径」是同一套动作。按住 Option 或 Command 时它仍叫「配置」。

        设置窗口 → 路径 → 固定根
        • 复制路径：复制访达当前选中的那一个文件或文件夹本身的路径。
        • 读取剪贴板 / 更改目录 / 重置初始目录：维护固定根；跟随开关开启时也不置灰。

        设置窗口 → 路径 → 跟随
        • 访达跟随（默认关）：仅当前台是访达且恰好选中一项时，左键树临时跟该文件夹（文件则跟其父文件夹）；否则仍用固定根。不写回固定根偏好。
        • 终端跟随（默认关）：仅当前台是系统「终端」，且最前面的窗口是本次运行中由「终端」打开、原标签仍在、当时的目录仍存在时，左键树临时用打开时的目录。关闭时打开终端仍会记下窗口，但左键不跟随。不写回固定根偏好。
        • codex跟随（默认关）：仅当前台是 Codex 且能解析到项目根时，左键树临时跟该项目；否则仍用固定根。不写回固定根偏好。
        • hermes跟随（默认关）：仅当前台是 Hermes 桌面应用时，左键树临时跟当前打开的项目。点进某个项目（含自动发现的目录）后，按窗口上已经显示的项目名立即跟随，不等本地记录写盘；还在项目列表里时，跟当前会话所属项目的主目录，会话进入子文件夹也不改到更深层。没有这些信息时，才用该配置档案里记住的当前项目。侧边栏当前会话带关闭标记时，跟这一条会话所在的项目，不停在档案里记住的第一个项目。这条会话若只属于另一个档案，跟随那个档案，不被上一个档案的旧路由留下。点进另一个项目后，若留下的会话不在这个项目里，跟随新项目。没有旧的档案路由时，用当前打开的会话找到它所属的配置档案，再读那个档案；对不上才读默认档案。安装器在前台、没有可跟随目录时仍用固定根。不写回固定根偏好。

        按住 Shift 可连续点击多个条目：按点击顺序把多条「路径」一行一条写入剪贴板，且目录树保持打开。松开 Shift 后再普通点一次，仍只复制那一条并关闭菜单。Shift 多选只在普通复制模式下有效；按住 Option 或 Command 时仍是删除或访问。

        每个文件夹菜单底部都有「新增」：可新建文件夹，或按常见格式新建空文件（txt / md / csv / json / docx / xlsx / pptx / pdf）。重名不会覆盖。创建成功后会自动把新建项的「路径」复制到剪贴板；取消或失败则不改剪贴板。

        按住 Option：进入删除模式。「新增」变成「清空」；点击条目改为删除。删除和清空都会先确认，然后移入废纸篓，可以恢复。根菜单的「历史」「配置」与「终端」仍在。

        按住 Command：进入访问模式。「新增」变成「访问」。点「访问」或文件夹会用访达打开该文件夹；点文件则用默认应用打开。根菜单的「历史」「配置」与「终端」仍在。不再提供单独的「访问路径」菜单项。复制访达选中路径在根菜单的「配置」里。

        同时按住 Option 和 Command 时，以删除模式为准。松开修饰键后恢复复制路径。
        """),
        Page(title: "访达与目录", body: """
        设置窗口 → 路径 → 访达
        • 显示/隐藏隐藏文件：与访达共用同一偏好。在访达里按 ⌘⇧. 后，下次打开 Tocode 菜单会跟着变。
        • x/v移动文件、⌘Q强关访达：见「设置」页说明。

        设根与跟随改在左键 → 根目录，见「目录树」页。
        """),
        Page(title: "输入与工具", body: """
        设置窗口 → 输入 → 触控板
        可为三指 / 四指 / 五指轻点各绑一个目标：映射一个快捷键，或映射一个 Tocode 功能。只有短促、几乎不移动、指数量准确的轻点才会触发。滑动和长按不会触发。

        设置窗口 → 输入 → 键盘
        用「新增」添加规则：名称、源快捷键、目标（再映射一个快捷键，或映射一个功能）。命中源时吞掉原按键。映射成快捷键时，按住源键等于按住目标键；映射成功能或打开网址仍然只触发一次。没有规则时不安装键盘钩子。源快捷键可以是 totti 加另一个键。

        设置窗口 → 输入 → 改键 → 空格修饰键（默认关）。totti 只作为快捷键修饰，不再切换菜单栏图标打开的菜单。
        开启后，250 毫秒内单独点按空格仍输出空格；按住空格则作为内部修饰键 totti，可与其他键组成快捷键。长按不会先打出一个空格。已经按着 ⌘、⌃、⌥ 或 ⇧ 时，空格保持原样。totti 不占用 fn。键盘和触控板弹窗的按键监听都能识别 totti+键。可以把 totti+V 映射成 ⌃7，但不能把 totti 当作要发出去的目标快捷键。该开关不进入可分享配置，也不进入遥控。

        可映射的功能包括：向左/向右切换桌面、调度中心、应用程序窗口、显示桌面、Launchpad、访问路径、复制路径、访达跟随、隐藏文件、x/v 移动、⌘Q 强关访达、读剪贴板、重置根目录、codex跟随、微信文件位置、临时黑屏、取消黑屏、限制程序坞弹出、锁定屏幕、滚轮对调、双击 ⌘Q、开机自启、退出，以及「打开网址」。选中「打开网址」后在同一页填写地址；地址去掉空白后必须带协议，例如 https://、file:// 或 mailto:。触发后交给系统默认方式打开，打不开时会提示，规则仍保留。其余需要录入的项仍然不能映射（更改目录、绑微信、密钥、触控板/键盘配置、模型切换）。

        桌面切换依赖系统「调度中心」里向左/向右移动空间的快捷键处于开启；调度中心、应用程序窗口、显示桌面与 Launchpad 同样依赖系统对应快捷键。Tocode 不会改这些系统偏好。

        设置窗口 → 输入 → 改键里还可打开双击 ⌘Q，以及对调垂直/横向滚轮（只影响物理鼠标滚轮，不影响触控板）。遥控按钮在「输入」的「遥控」。

        设置窗口 → 工具 → 定时器
        用「新增」添加任务：名称、时间（一次性或 cron）、事项（与键盘相同的快捷键或功能，含「打开网址」）。一次性用小时和分钟步进输入，默认 10 分钟；cron 填 5 段表达式，合法时显示下次执行时间。启动后在设置窗口里显示距下次的剩余时间，菜单栏不再列出正在运行的定时器。一次性到点后变为未启动；cron 到点后保持勾选并排下次。「打开网址」到点后用系统默认方式打开，打不开时会提示，任务仍保留。应用未运行时过点的一次性任务下次启动不会补执行；cron 会重算下次但仍不补跑已错过的那次。定时器不进入可分享配置，也不能映射到键盘/触控板；其中保存的网址同样不进入可分享配置。

        设置窗口 → 工具 → 书签
        书签同步在这一页，不和定时器堆在一起。「同步日志」「远程同步」和备份、还原都在这里。浏览器扩展在旁边的「扩展」（Chrome、Edge、Firefox）。「同步日志」打开可实时刷新的窗口，记录本机本次运行中的扩展上下线、初次并集/对账、增删改、远程拉取推送与 CLI 变更；日志只在内存、不落盘，不展示远程密钥明文。只同步书签。未在线时：菜单会登记本机通信主机。Chrome/Edge 把扩展副本放到 Application Support 并在访达选中该目录，同时打开扩展页，需开启开发者模式并「加载已解压」。Firefox 把应用包内已签名的扩展写入当前配置的 extensions 目录，不打开临时载入页；若 Firefox 正在运行需完全退出再打开。已检测到扩展在线时，再点对应项只打开扩展页（Firefox 为 about:addons），不再开访达。Chrome/Edge 不能静默安装，加载后可保留。Firefox 使用包内 Mozilla 签名扩展，重启后仍保留；未连上时会提示且不假装在同步。本机各浏览器并入同一本按规范化网址去重的账本；初次与后加入按并集，不因某一边缺失而删除。加入完成后的删除会留下墓碑。「远程同步」可生成或粘贴同一把超长密钥；明文只进钥匙串，查看须 Touch ID 或设备密码。两台 Mac 输入同一密钥即绑定；中转只保存加密账本。书签账本与远程密钥不进入可分享配置或键盘映射。命令行可用 tocode bookmark 对账本做增删改查，并用已保存密钥 pull 最新远程账本；不会打印密钥明文。

        临时黑屏
        不在菜单栏单独放入口。用键盘或触控板映射触发。每个屏幕盖一层纯黑窗口，按任意键或鼠标键解除。不需要辅助功能权限，也不保存开关。

        设置窗口 → 工具 → 程序坞 → 限制程序坞弹出（默认关）
        勾选后，在系统已开启「自动隐藏和显示程序坞」时，鼠标悬停屏幕边缘也不会弹出程序坞；取消勾选后恢复。退出 Tocode 时会暂时恢复系统延迟，下次启动若仍勾选会再限制。该开关不进入可分享配置；可通过键盘/触控板映射翻转。
        """),
        Page(title: "微信", body: """
        设置窗口 → 连接 → 微信 → 绑定微信：用有 iLink Bot 资格的个人微信扫码。绑定后会自动接收发给该 Bot 的新消息。

        收到的文字、图片和附件都只归档、不回复、不调用模型，也不识别命令或快捷输入。归档目录是本机「文稿/wechat」，按日期写成 wechat日期.md；点「文件位置」可在访达打开。

        终端里可以用 tocode wechat send 发文字、图片或附件到最近一条入站会话；--to 只能指定曾经来过的用户。出站内容不写入归档。
        """),
        Page(title: "命令行", body: """
        应用启动后会把 tocode 安装到 ~/.local/bin/tocode。常驻进程必须在运行，命令才会执行（help / commands 除外）。

        常用：
        tocode help
        tocode status
        tocode root get|set|choose|reset|finder-follow|clipboard|open
        tocode finder copy
        tocode codex status|sync|model
        tocode wechat status|bind|location|send
        tocode bookmark status|list|get|add|update|delete|pull
        tocode blackout
        tocode login on|off|toggle
        tocode wheel vertical|horizontal on|off|toggle
        tocode hidden on|off|toggle
        tocode shortcut finder-move|double-cmdq|finder-cmdq on|off|toggle
        tocode quit

        root clipboard：剪贴板是不带「」的现有文件夹路径时设为固定根。
        root open：在访达打开固定根（不是访达/Codex 跟随后的展示根）。
        finder copy：复制访达当前恰好选中的那一项绝对路径。

        开关类命令的 on / off / toggle 可以互换。每条命令都会返回结果，不会静默执行。不会执行任意 shell。
        """),
        Page(title: "设置", body: """
        右键打开的设置窗口顶部是路径、输入、工具、连接、通用。点开一页后，这一页的分组同时往下排开，不再用第二排标签把其它分组藏起来。

        设置窗口 → 通用 → 启动
        • 开机自启：随系统登录启动 Tocode，只留菜单栏图标，不打开设置窗口。窗口显示的是系统登录项里的真实状态。

        设置窗口 → 连接 → 应用
        • 绑定密钥：先设置本机绑定密钥（至少 8 个字符）。明文只进钥匙串，查看或管理时须通过 Touch ID 或设备密码。未设置时不能「绑定应用」。手机扫码后还要输入此密钥才能绑定成功；二维码本身不含密钥。更换密钥不影响已有关联。
        • 绑定应用：生成只含中转地址和配对码的二维码，供安卓扫码绑定。须先设好绑定密钥。
        • 网关链接（默认关）：打开后启动本机 Hermes 网关，手机才能连上 Hermes。图标打勾表示网关正在运行；转圈表示正在启动；感叹号表示连续失败后已停住。退出 Tocode 或再点一次会关掉网关，包括别处已经启动的网关。没装 Hermes 时这一项是灰的。第一次打开若缺少 API Server 配置，只补缺失项，不改已有配置。这个开关不进入 .tocode。
        • 手机上的档案和项目：在手机顶栏切换，只列出已经存在的 Hermes 档案，手机不能新建档案。切档案不重启网关，只补该档案缺失的 API Server 配置。新建项目时在手机上从这台 Mac 的主目录往下选文件夹，Mac 会再检查一遍。目录页显示当前项目的文件夹。这些选择不进入 .tocode。

        设置窗口「通用」→ 配置
        • 配置 → 导出配置 / 导入配置：生成或读入 .tocode 文件。只含键盘映射、触控板、快捷键开关和滚轮。导入前会确认，确认后整段覆盖这些项。根目录、开机自启、访达跟随、终端跟随、codex跟随、hermes跟随、空格修饰键、菜单栏当前菜单类型、微信凭据和所有密钥不会进出该文件。含 totti 的键盘映射仍会随键盘映射进出。旧文件里目标为自动化的条目只丢掉该条，不拒绝整个文件。
        • Codex 模型切换已迁至独立应用 Ancode；本应用不再提供模型切换入口，也不提供密钥入口。

        设置窗口「通用」→ 说明
        • 说明书：就是本窗口，从设置窗口「通用」的「说明」打开。
        • 退出 Tocode：在「说明」里。关闭窗口不会退出。

        访达子菜单里的 x/v 移动文件、⌘Q 强关访达，以及输入里的双击 ⌘Q，也都是默认关闭的开关。
        • x/v：只在访达前台把 ⌘X/⌘V 变成「剪切后粘贴即移动」，目标是访达当前窗口，不是 Tocode 根目录。
        • 双击 ⌘Q：第一次按下只提示，2 秒内再按一次才退出当前应用。
        • ⌘Q 强关访达：关闭访达窗口并隐藏访达，不退出访达进程。

        配置写在固定偏好域，重建应用不应再丢开关和映射。
        """)
    ]

    @MainActor
    static func present() {
        UserManualWindowController.present()
    }
}

@MainActor
private final class UserManualWindowController: NSWindowController, NSWindowDelegate {
    convenience init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 720, height: 520),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = UserManual.menuTitle
        window.isReleasedWhenClosed = false
        self.init(window: window)
        window.delegate = self
        window.contentView = makeContent()
    }

    static func present() {
        let controller = UserManualWindowController()
        guard let window = controller.window else { return }
        NSApp.activate(ignoringOtherApps: true)
        window.center()
        _ = withExtendedLifetime(controller) {
            NSApp.runModal(for: window)
        }
    }

    func windowWillClose(_ notification: Notification) {
        NSApp.stopModal()
    }

    @objc private func closeManual() {
        window?.close()
    }

    private func makeContent() -> NSView {
        let tabView = NSTabView()
        tabView.tabViewType = .topTabsBezelBorder
        tabView.translatesAutoresizingMaskIntoConstraints = false
        for page in UserManual.pages {
            let item = NSTabViewItem()
            item.label = page.title
            item.view = makePageView(body: page.body)
            tabView.addTabViewItem(item)
        }

        let close = NSButton(title: "关闭", target: self, action: #selector(closeManual))
        close.keyEquivalent = "\u{1b}"
        close.translatesAutoresizingMaskIntoConstraints = false

        let root = NSView(frame: NSRect(x: 0, y: 0, width: 720, height: 520))
        root.autoresizingMask = [.width, .height]
        root.addSubview(tabView)
        root.addSubview(close)
        NSLayoutConstraint.activate([
            tabView.topAnchor.constraint(equalTo: root.topAnchor, constant: 16),
            tabView.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: 16),
            tabView.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -16),
            close.topAnchor.constraint(equalTo: tabView.bottomAnchor, constant: 12),
            close.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -16),
            close.bottomAnchor.constraint(equalTo: root.bottomAnchor, constant: -16)
        ])
        return root
    }

    private func makePageView(body: String) -> NSView {
        let scroll = NSScrollView()
        scroll.hasVerticalScroller = true
        scroll.hasHorizontalScroller = false
        scroll.borderType = .noBorder
        scroll.translatesAutoresizingMaskIntoConstraints = false

        let text = NSTextView()
        text.isEditable = false
        text.isSelectable = true
        text.drawsBackground = false
        text.font = .systemFont(ofSize: 13)
        text.string = body
        text.textContainerInset = NSSize(width: 8, height: 8)
        text.minSize = NSSize(width: 0, height: 0)
        text.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        text.isVerticallyResizable = true
        text.isHorizontallyResizable = false
        text.textContainer?.widthTracksTextView = true
        text.textContainer?.containerSize = NSSize(width: 640, height: CGFloat.greatestFiniteMagnitude)
        scroll.documentView = text

        let box = NSView()
        box.addSubview(scroll)
        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: box.topAnchor, constant: 8),
            scroll.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: 8),
            scroll.trailingAnchor.constraint(equalTo: box.trailingAnchor, constant: -8),
            scroll.bottomAnchor.constraint(equalTo: box.bottomAnchor, constant: -8)
        ])
        return box
    }
}
