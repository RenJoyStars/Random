import SwiftUI
import AppKit
import Observation

// MARK: - Mini 悬浮球控制器（紧凑胶囊模式）
//
// 让老师在单屏讲 PPT / 希沃白板 / Keynote 时，把 Random 主窗口收起为一个
// 置顶且不抢焦点的紧凑胶囊悬浮球：随时点名、请假重抽、原地切班，
// 同时完整联动拓展屏大屏投送，点击展开按钮或 ⇧⌘F 秒回主窗口。

@Observable
final class MiniFloatingController {
    static let shared = MiniFloatingController()

    /// 当前是否处于 Mini 悬浮球模式
    var isActive: Bool = false

    @ObservationIgnored private var panel: NSPanel?
    @ObservationIgnored private weak var hostWindow: NSWindow?
    @ObservationIgnored private var moveObserver: NSObjectProtocol?
    @ObservationIgnored private let originKey = "cn.renqiaoyi.random.miniOrigin.v1"

    static let panelWidth: CGFloat = 336
    static let panelHeight: CGFloat = 58

    private init() {}

    deinit {
        if let moveObserver { NotificationCenter.default.removeObserver(moveObserver) }
    }

    func attachHostWindow(_ window: NSWindow?) {
        if let window { hostWindow = window }
    }

    /// 切换 Mini 悬浮球模式（主窗 ↔ 紧凑胶囊）
    func toggle(from window: NSWindow? = nil) {
        if let window { hostWindow = window }
        if isActive {
            exitMini(restoreMainWindow: true)
        } else {
            enterMini()
        }
    }

    /// 进入 Mini 悬浮球模式：收起主窗口，在当前屏右上/记忆位置弹出紧凑胶囊
    func enterMini() {
        let model = AppModel.shared
        // 若停留在选班大厅且已有班级，自动落位到当前班（或首班）以便直接点名
        if model.hasClasses {
            if case .classroom = model.selection {
                // 已在班级页，保持不动
            } else {
                let targetID = model.activeClasses.contains(where: { $0.id == model.classID })
                    ? model.classID
                    : (model.activeClasses.first?.id ?? "")
                if !targetID.isEmpty {
                    model.selection = .classroom(targetID)
                }
            }
        }

        if hostWindow == nil {
            hostWindow = NSApp.windows.first { win in
                !(win is NSPanel) && win.isVisible && win.canBecomeMain
            } ?? NSApp.windows.first { !($0 is NSPanel) && $0.canBecomeMain }
        }

        tearDownPanel()

        let screen = hostWindow?.screen ?? NSScreen.main ?? NSScreen.screens.first!
        let p = makePanel(on: screen)
        panel = p
        isActive = true

        hostWindow?.orderOut(nil)
        p.orderFrontRegardless()
    }

    /// 退出 Mini 悬浮球模式并恢复主窗口
    func exitMini(restoreMainWindow: Bool = true) {
        savePanelOrigin()
        tearDownPanel()
        isActive = false

        guard restoreMainWindow else { return }
        if let win = hostWindow ?? NSApp.windows.first(where: { !($0 is NSPanel) && $0.canBecomeMain }) {
            win.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    /// 将悬浮球前置（如点击 Dock 图标时）
    func bringToFront() {
        panel?.orderFrontRegardless()
    }

    // MARK: - NSPanel 构造与位置记忆

    private func makePanel(on screen: NSScreen) -> NSPanel {
        let size = NSSize(width: Self.panelWidth, height: Self.panelHeight)
        let origin = resolvedInitialOrigin(for: size, on: screen)
        let frame = NSRect(origin: origin, size: size)

        let p = NSPanel(
            contentRect: frame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        p.isFloatingPanel = true
        p.becomesKeyOnlyIfNeeded = true
        p.hidesOnDeactivate = false
        p.isReleasedWhenClosed = false
        p.isMovableByWindowBackground = true
        p.level = .floating
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        p.backgroundColor = .clear
        p.isOpaque = false
        p.hasShadow = false

        let root = MiniFloatingCapsuleView(controller: self)
            .environment(AppModel.shared)
        let hosting = NSHostingView(rootView: root)
        hosting.frame = NSRect(origin: .zero, size: size)
        hosting.autoresizingMask = [.width, .height]
        p.contentView = hosting

        if let moveObserver { NotificationCenter.default.removeObserver(moveObserver) }
        moveObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didMoveNotification,
            object: p,
            queue: .main
        ) { [weak self] _ in
            self?.savePanelOrigin()
        }

        return p
    }

    private func resolvedInitialOrigin(for size: NSSize, on screen: NSScreen) -> NSPoint {
        let vf = screen.visibleFrame
        if let saved = UserDefaults.standard.array(forKey: originKey) as? [Double],
           saved.count == 2 {
            let pt = NSPoint(x: saved[0], y: saved[1])
            // 校验记忆坐标是否落在任意有效屏幕内，避免换屏后飘出视野
            let validScreen = NSScreen.screens.first { s in
                s.visibleFrame.insetBy(dx: -40, dy: -40).contains(pt)
            }
            if let s = validScreen {
                let svf = s.visibleFrame
                let cx = min(max(pt.x, svf.minX + 8), svf.maxX - size.width - 8)
                let cy = min(max(pt.y, svf.minY + 8), svf.maxY - size.height - 8)
                return NSPoint(x: cx, y: cy)
            }
        }
        // 默认停靠在当前屏右上角安全区（不遮挡菜单栏和 PPT 中央内容）
        return NSPoint(
            x: vf.maxX - size.width - 24,
            y: vf.maxY - size.height - 20
        )
    }

    private func savePanelOrigin() {
        guard let origin = panel?.frame.origin else { return }
        UserDefaults.standard.set([Double(origin.x), Double(origin.y)], forKey: originKey)
    }

    private func tearDownPanel() {
        if let moveObserver {
            NotificationCenter.default.removeObserver(moveObserver)
            self.moveObserver = nil
        }
        if let p = panel {
            p.orderOut(nil)
            p.contentView = nil
            panel = nil
        }
    }
}

// MARK: - 紧凑胶囊悬浮球视图（4.1 Apple 系统蓝触感工艺）

struct MiniFloatingCapsuleView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.colorScheme) private var scheme
    let controller: MiniFloatingController

    @State private var hoverDraw = false
    @State private var hoverExpand = false
    @State private var hoverRedraw = false

    private var drawnCount: Int { Set(model.drawn).count }
    private var totalCount: Int { model.classCount }
    private var ledState: TactileLED.State {
        if model.pickRolling { return .active }
        if totalCount > 0 && drawnCount >= totalCount { return .done }
        return drawnCount > 0 ? .active : .off
    }

    var body: some View {
        HStack(spacing: 8) {
            // 1. 左侧：班级切换菜单胶囊
            classPickerMenu

            // 2. 中央：高对比度实时结果区（学号 + 姓名始终同显，严格遵循主显设置）
            resultDisplay
                .frame(maxWidth: .infinity, alignment: .leading)

            // 3. 右侧：操作区（请假重抽 + 一键点名 + 展开主窗）
            HStack(spacing: 5) {
                if model.canUndo && !model.pickRolling {
                    Button {
                        model.skipAndRedraw()
                    } label: {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.system(size: Type.footnote, weight: .semibold))
                            .foregroundStyle(hoverRedraw ? Tactile.signalOrange : Color.secondary)
                            .frame(width: 28, height: 28)
                            .background(
                                Circle().fill(hoverRedraw ? Tactile.signalOrange.opacity(0.14) : Tactile.recess(scheme))
                            )
                    }
                    .buttonStyle(.plain)
                    .onHover { hoverRedraw = $0 }
                    .help("请假重抽（撤销刚抽中并补抽）")
                }

                // 主操作：3D Apple 系统蓝圆形点名键
                Button {
                    triggerPick()
                } label: {
                    Image(systemName: model.pickRolling ? "waveform" : "play.fill")
                        .font(.system(size: Type.label, weight: .bold))
                        .offset(x: model.pickRolling ? 0 : 1)
                        .foregroundStyle(.white)
                        .frame(width: 34, height: 34)
                        .background {
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: [Tactile.signalOrangeTop, Tactile.signalOrangeDeep],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                .shadow(color: Tactile.signalOrange.opacity(0.36), radius: 6, x: 0, y: 2)
                        }
                        .overlay {
                            Circle().strokeBorder(Color.white.opacity(0.35), lineWidth: 0.8)
                        }
                        .scaleEffect(hoverDraw ? 1.05 : 1.0)
                        .animation(.easeOut(duration: 0.14), value: hoverDraw)
                }
                .buttonStyle(.plain)
                .disabled(model.pickRolling || !model.hasClasses)
                .onHover { hoverDraw = $0 }
                .help(model.hasClasses ? "点击点名（⌘↩）" : "请先展开主窗口导入名单")

                // 展开回到主窗口
                Button {
                    controller.exitMini(restoreMainWindow: true)
                } label: {
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                        .font(.system(size: Type.caption, weight: .semibold))
                        .foregroundStyle(hoverExpand ? Color.primary : Color.secondary)
                        .frame(width: 26, height: 26)
                        .background(
                            Circle().fill(hoverExpand ? Color.primary.opacity(0.08) : Color.clear)
                        )
                }
                .buttonStyle(.plain)
                .onHover { hoverExpand = $0 }
                .help("展开主窗口（⇧⌘F）")
            }
        }
        .padding(.leading, 10)
        .padding(.trailing, 8)
        .frame(width: MiniFloatingController.panelWidth - 12, height: MiniFloatingController.panelHeight - 10)
        .background {
            Capsule()
                .fill(Tactile.surface(scheme).opacity(scheme == .dark ? 0.96 : 0.98))
                .shadow(color: Color.black.opacity(scheme == .dark ? 0.48 : 0.18), radius: 10, x: 0, y: 4)
                .shadow(color: Color.black.opacity(scheme == .dark ? 0.28 : 0.06), radius: 2, x: 0, y: 1)
        }
        .overlay {
            Capsule()
                .strokeBorder(
                    model.pickRolling
                        ? AnyShapeStyle(Tactile.signalOrange.opacity(0.75))
                        : AnyShapeStyle(Tactile.bevelStroke(scheme)),
                    lineWidth: model.pickRolling ? 1.3 : 1
                )
        }
        .frame(width: MiniFloatingController.panelWidth, height: MiniFloatingController.panelHeight)
        // 主窗口隐藏期间，由悬浮球继续保持拓展屏大屏同步
        .onChange(of: model.externalStagePulse) { _, _ in ExternalStageController.shared.syncWithModel(model) }
        .onChange(of: model.isRolling) { _, _ in ExternalStageController.shared.syncWithModel(model) }
        .onChange(of: model.countdownRunning) { _, _ in ExternalStageController.shared.syncWithModel(model) }
        .onChange(of: model.externalStageMode) { _, _ in ExternalStageController.shared.syncWithModel(model) }
    }

    // MARK: 左侧班级切换菜单

    @ViewBuilder
    private var classPickerMenu: some View {
        if model.hasClasses {
            Menu {
                ForEach(model.gradeGroups) { group in
                    Section(group.title) {
                        ForEach(group.classes) { cls in
                            let drawn = model.drawnCount(of: cls.id)
                            let total = model.names(of: cls.id).count
                            Button {
                                model.switchClass(cls.id)
                                model.selection = .classroom(cls.id)
                            } label: {
                                HStack {
                                    Text("\(cls.shortTitle)  (\(drawn)/\(total))")
                                    if cls.id == model.classID {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                        }
                    }
                }
                Divider()
                Button("展开主窗口") {
                    controller.exitMini(restoreMainWindow: true)
                }
            } label: {
                HStack(spacing: 5) {
                    TactileLED(state: ledState, size: 6)
                    Text(model.currentClass.shortTitle)
                        .font(.system(size: Type.footnote, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color.primary)
                        .lineLimit(1)
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 6)
                .background(Tactile.recess(scheme), in: Capsule())
                .overlay {
                    Capsule().strokeBorder(Tactile.recessStroke(scheme), lineWidth: 0.5)
                }
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .help("点击原地切换班级 · 当前 \(model.title(of: model.classID))（\(drawnCount)/\(totalCount)）")
        } else {
            Button {
                controller.exitMini(restoreMainWindow: true)
            } label: {
                HStack(spacing: 5) {
                    TactileLED(state: .off, size: 6)
                    Text("无名单")
                        .font(.system(size: Type.caption, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 6)
                .background(Tactile.recess(scheme), in: Capsule())
            }
            .buttonStyle(.plain)
            .help("展开主窗口导入名单")
        }
    }

    // MARK: 中央结果区

    @ViewBuilder
    private var resultDisplay: some View {
        if !model.hasClasses {
            Text("展开导入名单")
                .font(.system(size: Type.body, weight: .medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        } else if model.pickResults.isEmpty {
            VStack(alignment: .leading, spacing: 1) {
                Text("点击右侧点名")
                    .font(.system(size: Type.body, weight: .semibold))
                    .foregroundStyle(Color.primary)
                    .lineLimit(1)
                Text("余 \(model.pickRemaining) / \(totalCount) 人")
                    .font(.system(size: Type.tiny, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        } else if model.pickResults.count == 1, let no = model.pickResults.first {
            let numText = "\(model.fmtNo(no)) 号"
            let nameText = model.name(no: no) ?? numText
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                if model.pickDisplayPrimary == .number {
                    Text(numText)
                        .font(.system(size: Type.title, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(Tactile.signalOrange)
                        .contentTransition(.numericText())
                    Text(nameText)
                        .font(.system(size: Type.panelTitle, weight: .bold))
                        .foregroundStyle(Color.primary)
                        .lineLimit(1)
                } else {
                    Text(nameText)
                        .font(.system(size: Type.title, weight: .bold))
                        .foregroundStyle(Color.primary)
                        .lineLimit(1)
                    Text(numText)
                        .font(.system(size: Type.footnote, weight: .bold, design: .monospaced))
                        .foregroundStyle(Tactile.signalOrange)
                        .contentTransition(.numericText())
                }
            }
            .resultPop(model.celebration)
            .help(model.pickMessage)
        } else {
            // 多人点名紧凑摘要（展示前 2 人 + 其余计数，完整名单悬停可见）
            let pairs = model.pickResults.map { no -> String in
                let num = model.fmtNo(no)
                if let name = model.name(no: no) {
                    return model.pickDisplayPrimary == .number ? "\(num) \(name)" : "\(name) \(num)"
                }
                return "\(num)号"
            }
            let shown = pairs.prefix(2).joined(separator: " · ")
            let suffix = pairs.count > 2 ? " +\(pairs.count - 2)" : ""
            Text(shown + suffix)
                .font(.system(size: Type.label, weight: .bold))
                .foregroundStyle(Color.primary)
                .lineLimit(1)
                .truncationMode(.tail)
                .resultPop(model.celebration)
                .help(pairs.joined(separator: "、"))
        }
    }

    private func triggerPick() {
        if case .classroom = model.selection {
            model.drawPick()
        } else if model.hasClasses {
            let targetID = model.activeClasses.contains(where: { $0.id == model.classID })
                ? model.classID
                : (model.activeClasses.first?.id ?? "")
            if !targetID.isEmpty {
                model.selection = .classroom(targetID)
                model.drawPick()
            }
        }
    }
}
