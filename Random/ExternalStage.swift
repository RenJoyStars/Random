import SwiftUI
import AppKit
import Observation

// MARK: - 拓展屏投送控制器
//
// 让老师在笔记本主屏操作 Random（不跨屏拖窗口），拓展屏（HDMI / AirPlay / 传屏助手虚拟屏）
// 自动弹出不抢焦点、浮于全屏 PPT 之上的纯净大字舞台。

struct ExternalDisplayInfo: Identifiable, Hashable {
    let id: CGDirectDisplayID
    let name: String
    let sizeText: String
    let screen: NSScreen

    static func == (lhs: ExternalDisplayInfo, rhs: ExternalDisplayInfo) -> Bool {
        lhs.id == rhs.id && lhs.name == rhs.name && lhs.sizeText == rhs.sizeText
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
        hasher.combine(name)
        hasher.combine(sizeText)
    }
}

extension NSScreen {
    var displayID: CGDirectDisplayID {
        (deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)
            .map { CGDirectDisplayID($0.uint32Value) } ?? 0
    }
}

@Observable
final class ExternalStageController {
    static let shared = ExternalStageController()

    /// 当前检测到的可用拓展屏（已排除主窗口所在屏）
    var externalDisplays: [ExternalDisplayInfo] = []
    /// 当前选中的目标拓展屏 ID
    var selectedDisplayID: CGDirectDisplayID?
    /// 当前是否正在投送
    var isActive: Bool = false
    /// 是否处于单屏本机预览模式（办公室调试用）
    var isPreviewMode: Bool = false
    /// 浮层当前是否可见（用于优雅淡入淡出）
    var overlayVisible: Bool = false

    @ObservationIgnored private var panel: NSPanel?
    @ObservationIgnored private weak var hostWindow: NSWindow?
    @ObservationIgnored private var screenObserver: NSObjectProtocol?
    @ObservationIgnored private var hideTask: Task<Void, Never>?
    @ObservationIgnored private var orderOutTask: Task<Void, Never>?
    @ObservationIgnored private var lastObservedPulse: Int = -1

    private init() {
        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.handleScreenChange()
        }
        refreshDisplays()
    }

    deinit {
        if let screenObserver { NotificationCenter.default.removeObserver(screenObserver) }
        hideTask?.cancel()
        orderOutTask?.cancel()
    }

    var currentDisplayName: String {
        if isPreviewMode { return "本机预览窗" }
        if let id = selectedDisplayID,
           let info = externalDisplays.first(where: { $0.id == id }) {
            return info.name
        }
        return externalDisplays.first?.name ?? "拓展屏"
    }

    var hasExternalDisplay: Bool { !externalDisplays.isEmpty }

    /// 绑定主窗口并刷新可用拓展屏列表
    func attachHostWindow(_ window: NSWindow?) {
        hostWindow = window
        refreshDisplays()
    }

    /// 扫描所有与主窗口不在同一块的屏幕（支持物理外接屏、AirPlay 与传屏助手虚拟拓展屏）
    func refreshDisplays() {
        let hostID = hostWindow?.screen?.displayID ?? NSScreen.main?.displayID ?? 0
        let list = NSScreen.screens
            .filter { $0.displayID != 0 && $0.displayID != hostID }
            .map { s in
                let w = Int(s.frame.width.rounded())
                let h = Int(s.frame.height.rounded())
                return ExternalDisplayInfo(
                    id: s.displayID,
                    name: s.localizedName.isEmpty ? "拓展屏" : s.localizedName,
                    sizeText: "\(w)×\(h)",
                    screen: s
                )
            }
        externalDisplays = list
        if let sel = selectedDisplayID, !list.contains(where: { $0.id == sel }) {
            selectedDisplayID = list.first?.id
        } else if selectedDisplayID == nil {
            selectedDisplayID = list.first?.id
        }
    }

    private func handleScreenChange() {
        refreshDisplays()
        guard isActive, !isPreviewMode else { return }
        if let target = resolvedTargetScreen() {
            panel?.setFrame(target.frame, display: true)
        } else {
            // 拓展屏已拔出，安全收起避免窗口悬在无效坐标
            stop()
        }
    }

    private func resolvedTargetScreen() -> NSScreen? {
        if let id = selectedDisplayID,
           let match = externalDisplays.first(where: { $0.id == id }) {
            return match.screen
        }
        return externalDisplays.first?.screen
    }

    // MARK: - 启停控制

    func toggleExternalStage(from window: NSWindow? = nil) {
        if let window { hostWindow = window }
        refreshDisplays()
        if isActive {
            stop()
        } else if hasExternalDisplay {
            start(preview: false)
        } else {
            start(preview: true)
        }
    }

    func start(preview: Bool = false, displayID: CGDirectDisplayID? = nil) {
        refreshDisplays()
        if let displayID { selectedDisplayID = displayID }

        let targetScreen: NSScreen
        if preview {
            targetScreen = hostWindow?.screen ?? NSScreen.main ?? NSScreen.screens.first!
        } else {
            guard let ext = resolvedTargetScreen() else { return }
            targetScreen = ext
        }

        // 若模式或预览形态改变，重建面板保证样式干净
        tearDownPanel()

        isPreviewMode = preview
        isActive = true
        AppModel.shared.externalStageActive = true
        lastObservedPulse = AppModel.shared.externalStagePulse

        let p = makePanel(on: targetScreen, preview: preview)
        panel = p

        let model = AppModel.shared
        if preview || model.externalStageMode == .persistent {
            overlayVisible = true
            model.externalStageVisible = true
            p.orderFrontRegardless()
        } else {
            // 浮层快显模式：刚开启时保持隐身不挡 PPT；若已有倒计时在跑则立即显示角落计时条
            if model.countdownRunning {
                showOverlayNow()
            } else {
                overlayVisible = false
                model.externalStageVisible = false
            }
        }
    }

    func selectDisplay(_ id: CGDirectDisplayID) {
        selectedDisplayID = id
        if isActive {
            start(preview: false, displayID: id)
        }
    }

    func stop() {
        hideTask?.cancel()
        orderOutTask?.cancel()
        tearDownPanel()
        isActive = false
        isPreviewMode = false
        overlayVisible = false
        AppModel.shared.externalStageActive = false
        AppModel.shared.externalStageVisible = false
    }

    /// 手动立刻收起拓展屏浮层（常驻模式下不会关闭窗口，仅浮层模式收起）
    func dismissOverlay() {
        guard isActive, !isPreviewMode, AppModel.shared.externalStageMode == .overlay else { return }
        hideTask?.cancel()
        orderOutTask?.cancel()
        withAnimation(.easeOut(duration: 0.22)) {
            overlayVisible = false
        }
        AppModel.shared.externalStageVisible = false
        orderOutTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(250))
            guard !Task.isCancelled, let self, !self.overlayVisible else { return }
            self.panel?.orderOut(nil)
        }
    }

    /// 供主视图在 pulse / rolling / mode 变化时通知控制器更新浮层显隐与自动退场计时
    func syncWithModel(_ model: AppModel) {
        guard isActive else { return }

        if isPreviewMode || model.externalStageMode == .persistent {
            hideTask?.cancel()
            orderOutTask?.cancel()
            if !overlayVisible {
                withAnimation(.easeOut(duration: 0.20)) { overlayVisible = true }
            }
            model.externalStageVisible = true
            panel?.orderFrontRegardless()
            return
        }

        // 浮层快显模式
        let pulseChanged = model.externalStagePulse != lastObservedPulse
        if pulseChanged { lastObservedPulse = model.externalStagePulse }

        if model.isRolling || model.countdownRunning {
            showOverlayNow()
            return
        }

        if pulseChanged {
            showOverlayNow()
            scheduleAutoHideIfNeeded(model: model)
        } else if overlayVisible && !model.isRolling && !model.countdownRunning {
            // 刚刚从滚动落定，启动自动退场计时
            scheduleAutoHideIfNeeded(model: model)
        }
    }

    private func showOverlayNow() {
        hideTask?.cancel()
        orderOutTask?.cancel()
        panel?.orderFrontRegardless()
        withAnimation(.snappy(duration: 0.22)) {
            overlayVisible = true
        }
        AppModel.shared.externalStageVisible = true
    }

    private func scheduleAutoHideIfNeeded(model: AppModel) {
        hideTask?.cancel()
        let hold = model.externalStageHoldSeconds
        guard hold > 0 else { return }
        hideTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(hold))
            guard !Task.isCancelled, let self else { return }
            let m = AppModel.shared
            guard self.isActive, !self.isPreviewMode, m.externalStageMode == .overlay else { return }
            guard !m.isRolling, !m.countdownRunning else { return }
            self.dismissOverlay()
        }
    }

    // MARK: - NSPanel 构造

    private func makePanel(on screen: NSScreen, preview: Bool) -> NSPanel {
        let frame: NSRect
        let style: NSWindow.StyleMask
        if preview {
            let w: CGFloat = 760, h: CGFloat = 460
            let vf = screen.visibleFrame
            frame = NSRect(x: vf.midX - w / 2, y: vf.midY - h / 2, width: w, height: h)
            style = [.titled, .closable, .resizable, .nonactivatingPanel]
        } else {
            frame = screen.frame
            style = [.borderless, .nonactivatingPanel]
        }

        let p = NSPanel(contentRect: frame, styleMask: style, backing: .buffered, defer: false)
        p.isFloatingPanel = true
        p.becomesKeyOnlyIfNeeded = true
        p.hidesOnDeactivate = false
        p.isReleasedWhenClosed = false
        p.level = preview ? .floating : .statusBar
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle, .stationary]

        if preview {
            p.title = "拓展屏投送预览（单屏调试）"
            p.backgroundColor = NSColor.windowBackgroundColor
            p.isOpaque = true
            p.ignoresMouseEvents = false
        } else {
            p.backgroundColor = .clear
            p.isOpaque = false
            p.hasShadow = false
            p.ignoresMouseEvents = true
        }

        let root = ExternalStageRootView(controller: self)
            .environment(AppModel.shared)
        let hosting = NSHostingView(rootView: root)
        hosting.frame = NSRect(origin: .zero, size: frame.size)
        hosting.autoresizingMask = [.width, .height]
        p.contentView = hosting

        if preview {
            NotificationCenter.default.addObserver(
                forName: NSWindow.willCloseNotification,
                object: p,
                queue: .main
            ) { [weak self] _ in
                guard let self, self.panel === p else { return }
                self.stop()
            }
        }
        return p
    }

    private func tearDownPanel() {
        if let p = panel {
            p.orderOut(nil)
            p.contentView = nil
            panel = nil
        }
    }
}

// MARK: - 拓展屏纯净舞台视图

struct ExternalStageRootView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.colorScheme) private var scheme
    let controller: ExternalStageController

    private var scale: Double { model.effectiveExternalStageScale }
    private var isPersistent: Bool {
        controller.isPreviewMode || model.externalStageMode == .persistent
    }
    private var showCornerCountdown: Bool {
        !isPersistent
            && model.selection == .tool(.countdown)
            && model.countdownRunning
            && model.countdownRemaining > 0
    }

    var body: some View {
        ZStack {
            if isPersistent {
                Tactile.chassis(scheme)
                    .ignoresSafeArea()
                persistentStage
                    .padding(40)
            } else if controller.overlayVisible {
                if showCornerCountdown {
                    VStack {
                        HStack {
                            Spacer()
                            cornerCountdownPill
                                .padding(.top, 28)
                                .padding(.trailing, 32)
                        }
                        Spacer()
                    }
                    .transition(.move(edge: .top).combined(with: .opacity))
                } else {
                    Color.black.opacity(scheme == .dark ? 0.32 : 0.16)
                        .ignoresSafeArea()
                        .transition(.opacity)

                    overlayStageCard
                        .padding(48)
                        .transition(.scale(scale: 0.94).combined(with: .opacity))
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(.snappy(duration: 0.24), value: controller.overlayVisible)
        .animation(.snappy(duration: 0.24), value: showCornerCountdown)
    }

    // MARK: 常驻全屏舞台

    private var persistentStage: some View {
        stageContent
            .frame(maxWidth: 1120, maxHeight: .infinity)
            .padding(.horizontal, 44)
            .padding(.vertical, 36)
            .background {
                let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
                ZStack {
                    shape.fill(Tactile.surface(scheme))
                    shape.fill(RadialGradient(
                        colors: [Tactile.signalOrange.opacity(scheme == .dark ? 0.12 : 0.055), .clear],
                        center: .top, startRadius: 20, endRadius: 520
                    ))
                }
                .shadow(color: .black.opacity(scheme == .dark ? 0.42 : 0.12), radius: 28, y: 10)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(Tactile.bevelStroke(scheme), lineWidth: 1.2)
            }
            .overlay {
                if case .classroom = model.selection {
                    SpotlightSweep(active: model.pickRolling)
                        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                }
            }
            .celebrationOverlay(model.celebration, radius: 24,
                                theme: model.celebrationTheme, level: model.effectLevel)
    }

    // MARK: PPT 上方居中大字浮层卡片

    @ViewBuilder
    private var overlayStageCard: some View {
        if case .classroom = model.selection {
            classroomStage
                .overlay {
                    SpotlightSweep(active: model.pickRolling)
                        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                }
                .celebrationOverlay(model.celebration, radius: 26,
                                    theme: model.celebrationTheme, level: model.effectLevel)
        } else {
            stageContent
                .frame(maxWidth: 900, minHeight: 340)
                .padding(.horizontal, 48)
                .padding(.vertical, 36)
                .background {
                    let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
                    ZStack {
                        shape.fill(Tactile.surface(scheme))
                        shape.fill(RadialGradient(
                            colors: [Tactile.signalOrange.opacity(scheme == .dark ? 0.14 : 0.06), .clear],
                            center: .top, startRadius: 16, endRadius: 420
                        ))
                    }
                    .shadow(color: .black.opacity(scheme == .dark ? 0.50 : 0.24), radius: 36, y: 14)
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .strokeBorder(Tactile.bevelStroke(scheme), lineWidth: 1.2)
                }
                .celebrationOverlay(model.celebration, radius: 24,
                                    theme: model.celebrationTheme, level: model.effectLevel)
        }
    }

    // MARK: 倒计时角落迷你胶囊（不遮挡 PPT 中间乐谱/题目）

    private var cornerCountdownPill: some View {
        let rem = model.countdownRemaining
        let m = rem / 60
        let s = rem % 60
        let tint: Color = rem <= 10 ? .red : (rem <= 30 ? .orange : model.resolvedStageAccent)
        let progress = model.countdownTotal > 0 ? Double(rem) / Double(model.countdownTotal) : 0

        return VStack(spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: "timer")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(tint)
                Text(String(format: "%02d:%02d", m, s))
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText(countsDown: true))
                    .foregroundStyle(rem <= 10 ? Color.red : Color.primary)
            }
            ThinProgressBar(progress: progress, tint: tint, height: 5)
                .frame(width: 164)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .background {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Tactile.surface(scheme))
                .shadow(color: .black.opacity(scheme == .dark ? 0.42 : 0.22), radius: 18, y: 6)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Tactile.bevelStroke(scheme), lineWidth: 1)
        }
    }

    // MARK: 按当前页自动渲染对应大屏内容

    private var stageAmbientTint: Color {
        switch model.selection {
        case .tool(.color): return model.colorSwatch
        case .tool(.yesNo): return model.yesNoResult.map { $0 ? .green : .red } ?? model.resolvedStageAccent
        case .tool(.countdown):
            if model.countdownRemaining <= 10 { return .red }
            if model.countdownRemaining <= 30 { return .orange }
            return model.resolvedStageAccent
        default: return model.resolvedStageAccent
        }
    }

    @ViewBuilder
    private var stageContent: some View {
        switch model.selection {
        case .classroom:
            classroomStage
        case .tool(.grouping):
            groupingStage
        case .tool(.sequence):
            sequenceStage
        case .tool(.groupPick):
            groupPickStage
        case .tool(.countdown):
            countdownStage
        case .tool(.randomNumber):
            numberStage
        case .tool(.dice):
            diceStage
        case .tool(.coin):
            CoinStage().scaleEffect(1.25)
        case .tool(.card):
            cardStage
        case .tool(.color):
            ColorStage(color: model.colorSwatch,
                       hex: model.colorHex,
                       rgbText: model.colorRGBText,
                       hsbText: model.colorHSBText,
                       rolling: model.colorRolling,
                       pulse: model.celebration)
                .scaleEffect(1.15)
        case .tool(.letter):
            letterStage
        case .tool(.rockPaperScissors):
            RPSStage(myMove: model.myMove,
                     aiMove: model.aiMove,
                     rolling: model.rpsRolling,
                     resultText: model.rpsResultText)
                .scaleEffect(1.15)
        case .tool(.yesNo):
            yesNoStage
        default:
            VStack(spacing: 14) {
                Image(systemName: "sparkles")
                    .font(.system(size: 40))
                    .foregroundStyle(model.resolvedStageAccent)
                Text("Random 拓展屏已就绪")
                    .font(.system(size: 28, weight: .bold))
                Text("在主屏选择班级或工具并点击抽取，结果将实时呈现在此处")
                    .font(.system(size: Type.panelTitle))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var classroomStage: some View {
        CassetteTapeStage(scale: scale, isExternalStage: true)
            .frame(maxWidth: 940)
    }

    private var groupingStage: some View {
        let tints: [Color] = [.accentColor, .purple, .teal, .orange, .pink, .indigo]
        return VStack(spacing: 16) {
            Text("\(model.title(of: model.classID)) · 随机分组")
                .font(.system(size: Type.title, weight: .semibold))
                .foregroundStyle(model.resolvedStageAccent)
            if model.groupingRolling {
                GroupShuffleStage()
            } else if model.groups.isEmpty {
                Text("等待分组…")
                    .font(.system(size: 36, weight: .bold))
                    .foregroundStyle(.secondary)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 12)],
                          alignment: .leading, spacing: 12) {
                    ForEach(Array(model.groups.enumerated()), id: \.offset) { index, members in
                        let tint = tints[index % tints.count]
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("第 \(index + 1) 组")
                                    .font(.system(size: Type.cardTitle, weight: .bold))
                                    .foregroundStyle(tint)
                                Spacer()
                                Text("\(members.count) 人")
                                    .font(.system(size: Type.body))
                                    .foregroundStyle(.secondary)
                            }
                            Text(members.map { no in
                                let name = model.name(no: no) ?? "?"
                                return model.groupShowNumbers ? "\(model.fmtNo(no))\u{00A0}\(name)" : name
                            }.joined(separator: "　"))
                                .font(.system(size: Type.cardTitle))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(tint.opacity(0.07), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                }
            }
        }
    }

    private var sequenceStage: some View {
        VStack(spacing: 16) {
            SequenceStage()
            if !model.sequenceRolling && !model.sequenceResult.isEmpty {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: 8)], spacing: 8) {
                    ForEach(Array(model.sequenceResult.prefix(24).enumerated()), id: \.offset) { i, no in
                        HStack(spacing: 6) {
                            Text("\(i + 1)")
                                .font(.system(size: Type.footnote, weight: .bold).monospacedDigit())
                                .foregroundStyle(i < 3 ? model.resolvedStageAccent : .secondary)
                                .frame(width: 22, alignment: .trailing)
                            Text(model.name(no: no) ?? "\(model.fmtNo(no)) 号")
                                .font(.system(size: Type.label, weight: i < 3 ? .semibold : .regular))
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(i < 3 ? model.resolvedStageAccent.opacity(0.12) : Color.primary.opacity(0.05),
                                    in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                }
            }
        }
    }

    private var groupPickStage: some View {
        VStack(spacing: 16) {
            Text("抽小组 / 声部")
                .font(.system(size: Type.title, weight: .semibold))
                .foregroundStyle(model.resolvedStageAccent)
            if model.groupPickResults.isEmpty {
                Text("等待抽取…")
                    .font(.system(size: 40, weight: .bold))
                    .foregroundStyle(.secondary)
            } else {
                RollingNumber(text: model.groupPickResults.joined(separator: "  ·  "),
                              size: (model.groupPickResults.count > 1 ? 56 : 84) * scale)
                    .resultPop(model.celebration)
            }
        }
    }

    private var countdownStage: some View {
        let rem = model.countdownRemaining
        let tint: Color = rem <= 10 ? .red : (rem <= 30 ? .orange : model.resolvedStageAccent)
        let progress = model.countdownTotal > 0 ? Double(rem) / Double(model.countdownTotal) : 0
        return VStack(spacing: 18) {
            Text(rem == 0 ? "时间到！" : (model.countdownRunning ? "倒计时中" : "课堂倒计时"))
                .font(.system(size: Type.button, weight: .semibold))
                .foregroundStyle(tint)
            Text(String(format: "%02d:%02d", rem / 60, rem % 60))
                .font(.system(size: 124 * scale, weight: .bold, design: .rounded))
                .monospacedDigit()
                .contentTransition(.numericText(countsDown: true))
                .foregroundStyle(rem <= 10 ? Color.red : Color.primary)
                .resultPop(model.celebration)
            ThinProgressBar(progress: progress, tint: tint, height: 8)
                .frame(maxWidth: 460)
        }
    }

    private var numberStage: some View {
        let display = model.numResults.map(String.init).joined(separator: "  ")
        return VStack(spacing: 16) {
            Text("随机数字")
                .font(.system(size: Type.title, weight: .semibold))
                .foregroundStyle(model.resolvedStageAccent)
            if model.numResults.isEmpty {
                Text("等待抽取…")
                    .font(.system(size: 42, weight: .bold))
                    .foregroundStyle(.secondary)
            } else {
                RollingNumber(text: display,
                              size: (model.numResults.count > 1 ? 78 : 132) * scale)
                    .resultPop(model.celebration)
            }
        }
    }

    private var diceStage: some View {
        VStack(spacing: 18) {
            DiceStage(values: model.diceValues, faces: model.diceFaces, rolling: model.diceRolling)
                .scaleEffect(1.3)
                .padding(.vertical, 16)
            Text(model.diceValues.count > 1
                 ? "合计 \(model.diceSum)　·　\(model.diceValues.map(String.init).joined(separator: " + "))"
                 : "点数 \(model.diceValues.first ?? 1)")
                .font(.system(size: Type.button, weight: .semibold))
                .foregroundStyle(.secondary)
        }
    }

    private var cardStage: some View {
        let summary = model.cards.map(\.displayName).joined(separator: "、")
        return VStack(spacing: 18) {
            CardStage(cards: model.cards,
                      count: model.cardDrawCount,
                      rolling: model.cardRolling,
                      round: model.celebration,
                      width: model.cards.count > 4 ? 76 : 112)
            if !summary.isEmpty {
                Text(summary)
                    .font(.system(size: Type.button, weight: .semibold))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var letterStage: some View {
        VStack(spacing: 16) {
            Text("随机字母")
                .font(.system(size: Type.title, weight: .semibold))
                .foregroundStyle(model.resolvedStageAccent)
            if model.letterResult.isEmpty {
                Text("等待抽取…")
                    .font(.system(size: 42, weight: .bold))
                    .foregroundStyle(.secondary)
            } else {
                RollingNumber(text: model.letterDisplay(model.letterResult), size: 132 * scale)
                    .resultPop(model.celebration)
            }
        }
    }

    private var yesNoStage: some View {
        VStack(spacing: 16) {
            if let result = model.yesNoResult {
                YesNoStage(text: result ? model.yesLabel : model.noLabel,
                           positive: result,
                           rolling: model.yesNoRolling,
                           size: 140 * scale)
            } else {
                Text("是或否")
                    .font(.system(size: 42, weight: .bold))
                    .foregroundStyle(.secondary)
            }
        }
    }
}
