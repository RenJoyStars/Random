import SwiftUI
import AppKit
import Observation

// MARK: - Mini 悬浮窗控制器（自由拖动 · 分辨率自适应 · 胶囊/迷你圆球折叠）
//
// 让老师在讲 PPT / 希沃白板 / Keynote 或日常办公时，把 Random 收起为一个
// 置顶且不抢焦点的毛玻璃悬浮胶囊（或一键缩成 44pt 迷你圆球）：
// - 任意空白处与左侧抓手均可原生拖动，靠近屏幕边缘自动轻吸附；
// - 保存屏幕相对比例坐标，切换分辨率或接投影时自动归位不挡视野；
// - 支持右键菜单一键贴靠四角、切抽取人数、切主显方式与重置进度。

@Observable
final class MiniFloatingController {
    static let shared = MiniFloatingController()

    /// 当前是否处于 Mini 悬浮窗模式
    var isActive: Bool = false

    /// 当前是否折叠为 44pt 迷你圆球
    var isCollapsed: Bool = false

    enum ScreenCorner: String, CaseIterable {
        case topLeft, topRight, bottomLeft, bottomRight
    }

    @ObservationIgnored private var panel: NSPanel?
    @ObservationIgnored private weak var hostWindow: NSWindow?
    @ObservationIgnored private var moveObserver: NSObjectProtocol?
    @ObservationIgnored private var screenObserver: NSObjectProtocol?
    @ObservationIgnored private var isProgrammaticMove: Bool = false

    @ObservationIgnored private let relOriginKey = "cn.renqiaoyi.random.miniRelOrigin.v2"
    @ObservationIgnored private let collapsedKey = "cn.renqiaoyi.random.miniCollapsed.v2"

    static let expandedSize = NSSize(width: 368, height: 50)
    static let collapsedSize = NSSize(width: 46, height: 46)
    static let edgeMargin: CGFloat = 14
    static let snapThreshold: CGFloat = 28
    static let homeSnapRadius: CGFloat = 44

    private init() {
        isCollapsed = UserDefaults.standard.bool(forKey: collapsedKey)
    }

    deinit {
        removeObservers()
    }

    func attachHostWindow(_ window: NSWindow?) {
        if let window { hostWindow = window }
    }

    /// 切换 Mini 悬浮窗模式（主窗 ↔ 悬浮窗）
    func toggle(from window: NSWindow? = nil) {
        if let window { hostWindow = window }
        if isActive {
            exitMini(restoreMainWindow: true)
        } else {
            enterMini()
        }
    }

    /// 胶囊 ↔ 迷你圆球折叠切换（贴近右侧则锚定右边缘，贴近左侧则锚定左边缘）
    func toggleCollapsed() {
        setCollapsed(!isCollapsed)
    }

    func setCollapsed(_ collapsed: Bool) {
        guard isCollapsed != collapsed else { return }
        isCollapsed = collapsed
        UserDefaults.standard.set(collapsed, forKey: collapsedKey)
        guard let p = panel else { return }

        let oldFrame = p.frame
        let newSize = collapsed ? Self.collapsedSize : Self.expandedSize
        let screen = screenContaining(frame: oldFrame) ?? NSScreen.main ?? NSScreen.screens.first!
        let vf = screen.visibleFrame

        // 若偏向屏幕右半边，折叠/展开时锚定右边缘；偏向左半边则锚定左边缘
        let anchorRight = oldFrame.midX >= vf.midX
        var newX = anchorRight ? (oldFrame.maxX - newSize.width) : oldFrame.minX
        var newY = oldFrame.midY - newSize.height / 2

        newX = min(max(newX, vf.minX + Self.edgeMargin), vf.maxX - newSize.width - Self.edgeMargin)
        newY = min(max(newY, vf.minY + Self.edgeMargin), vf.maxY - newSize.height - Self.edgeMargin)

        let targetFrame = NSRect(origin: NSPoint(x: newX, y: newY), size: newSize)
        isProgrammaticMove = true
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.22
            ctx.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            p.animator().setFrame(targetFrame, display: true)
        } completionHandler: { [weak self] in
            self?.isProgrammaticMove = false
            self?.panel?.invalidateShadow()
            self?.saveRelativeOrigin()
        }
    }

    /// 一键贴靠屏幕四角
    func snapToCorner(_ corner: ScreenCorner) {
        guard let p = panel else { return }
        let screen = screenContaining(frame: p.frame) ?? NSScreen.main ?? NSScreen.screens.first!
        let vf = screen.visibleFrame
        let size = p.frame.size
        let m = Self.edgeMargin

        let targetOrigin: NSPoint
        switch corner {
        case .topLeft:
            targetOrigin = NSPoint(x: vf.minX + m, y: vf.maxY - size.height - m)
        case .topRight:
            targetOrigin = NSPoint(x: vf.maxX - size.width - m, y: vf.maxY - size.height - m)
        case .bottomLeft:
            targetOrigin = NSPoint(x: vf.minX + m, y: vf.minY + m)
        case .bottomRight:
            targetOrigin = NSPoint(x: vf.maxX - size.width - m, y: vf.minY + m)
        }

        let targetFrame = NSRect(origin: targetOrigin, size: size)
        isProgrammaticMove = true
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.24
            ctx.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            p.animator().setFrame(targetFrame, display: true)
        } completionHandler: { [weak self] in
            self?.isProgrammaticMove = false
            self?.panel?.invalidateShadow()
            self?.saveRelativeOrigin()
        }
    }

    /// 拖动结束时自动边缘轻吸附并持久化相对比例
    func finishUserDrag() {
        guard let p = panel else { return }
        let frame = p.frame
        let screen = screenContaining(frame: frame) ?? NSScreen.main ?? NSScreen.screens.first!
        let vf = screen.visibleFrame
        let m = Self.edgeMargin
        let t = Self.snapThreshold

        var x = min(max(frame.origin.x, vf.minX + m), vf.maxX - frame.width - m)
        var y = min(max(frame.origin.y, vf.minY + m), vf.maxY - frame.height - m)

        // 靠近右上角默认原位 44pt 内，磁吸精准归位
        let homeX = vf.maxX - frame.width - m
        let homeY = vf.maxY - frame.height - m
        if hypot(x - homeX, y - homeY) <= Self.homeSnapRadius {
            x = homeX
            y = homeY
        } else {
            if abs(x - (vf.minX + m)) <= t { x = vf.minX + m }
            else if abs(homeX - x) <= t { x = homeX }

            if abs(y - (vf.minY + m)) <= t { y = vf.minY + m }
            else if abs(homeY - y) <= t { y = homeY }
        }

        if abs(x - frame.origin.x) > 0.5 || abs(y - frame.origin.y) > 0.5 {
            isProgrammaticMove = true
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.16
                ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
                p.animator().setFrameOrigin(NSPoint(x: x, y: y))
            } completionHandler: { [weak self] in
                self?.isProgrammaticMove = false
                self?.saveRelativeOrigin()
            }
        } else {
            saveRelativeOrigin()
        }
    }

    /// 进入 Mini 悬浮窗模式：收起主窗口，在相对记忆位置弹出悬浮窗
    func enterMini() {
        let model = AppModel.shared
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

    /// 退出 Mini 悬浮窗模式并恢复主窗口
    func exitMini(restoreMainWindow: Bool = true) {
        saveRelativeOrigin()
        tearDownPanel()
        isActive = false

        guard restoreMainWindow else { return }
        if let win = hostWindow ?? NSApp.windows.first(where: { !($0 is NSPanel) && $0.canBecomeMain }) {
            win.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    /// 将悬浮窗前置（如点击 Dock 图标时）
    func bringToFront() {
        panel?.orderFrontRegardless()
    }

    // MARK: - NSPanel 构造、相对坐标记忆与分辨率变化响应

    private func makePanel(on screen: NSScreen) -> NSPanel {
        let size = isCollapsed ? Self.collapsedSize : Self.expandedSize
        let origin = resolvedOrigin(for: size, on: screen)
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
        p.isMovable = true
        p.isMovableByWindowBackground = true
        p.level = .floating
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        p.backgroundColor = .clear
        p.isOpaque = false
        p.hasShadow = true

        let root = MiniFloatingContainerView(controller: self)
            .environment(AppModel.shared)
        let hosting = NSHostingView(rootView: root)
        hosting.frame = NSRect(origin: .zero, size: size)
        hosting.autoresizingMask = [.width, .height]
        p.contentView = hosting

        removeObservers()
        moveObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didMoveNotification,
            object: p,
            queue: .main
        ) { [weak self] _ in
            guard let self, !self.isProgrammaticMove else { return }
            self.saveRelativeOrigin()
        }
        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.repositionForScreenChange()
        }

        return p
    }

    private func repositionForScreenChange() {
        guard let p = panel else { return }
        let targetScreen = screenContaining(frame: p.frame) ?? NSScreen.main ?? NSScreen.screens.first!
        let origin = resolvedOrigin(for: p.frame.size, on: targetScreen)
        isProgrammaticMove = true
        p.setFrameOrigin(origin)
        isProgrammaticMove = false
    }

    private func resolvedOrigin(for size: NSSize, on screen: NSScreen) -> NSPoint {
        let vf = screen.visibleFrame
        let m = Self.edgeMargin
        let availW = max(1, vf.width - size.width - m * 2)
        let availH = max(1, vf.height - size.height - m * 2)

        if let saved = UserDefaults.standard.array(forKey: relOriginKey) as? [Double],
           saved.count == 2 {
            let rx = min(max(CGFloat(saved[0]), 0), 1)
            let ry = min(max(CGFloat(saved[1]), 0), 1)
            return NSPoint(
                x: vf.minX + m + rx * availW,
                y: vf.minY + m + ry * availH
            )
        }
        // 默认停靠右上角安全区
        return NSPoint(
            x: vf.maxX - size.width - m,
            y: vf.maxY - size.height - m
        )
    }

    private func saveRelativeOrigin() {
        guard let p = panel else { return }
        let frame = p.frame
        guard let screen = screenContaining(frame: frame) ?? NSScreen.main ?? NSScreen.screens.first else { return }
        let vf = screen.visibleFrame
        let m = Self.edgeMargin
        let availW = max(1, vf.width - frame.width - m * 2)
        let availH = max(1, vf.height - frame.height - m * 2)

        let rx = min(max((frame.origin.x - (vf.minX + m)) / availW, 0), 1)
        let ry = min(max((frame.origin.y - (vf.minY + m)) / availH, 0), 1)
        UserDefaults.standard.set([Double(rx), Double(ry)], forKey: relOriginKey)
    }

    private func screenContaining(frame: NSRect) -> NSScreen? {
        let center = NSPoint(x: frame.midX, y: frame.midY)
        return NSScreen.screens.first { $0.frame.contains(center) } ?? panel?.screen
    }

    private func removeObservers() {
        if let moveObserver {
            NotificationCenter.default.removeObserver(moveObserver)
            self.moveObserver = nil
        }
        if let screenObserver {
            NotificationCenter.default.removeObserver(screenObserver)
            self.screenObserver = nil
        }
    }

    private func tearDownPanel() {
        removeObservers()
        if let p = panel {
            p.orderOut(nil)
            p.contentView = nil
            panel = nil
        }
    }
}

// MARK: - 原生毛玻璃背景 & 原生窗口拖动层

private struct FrostedMaterialView: NSViewRepresentable {
    let material: NSVisualEffectView.Material
    let blendingMode: NSVisualEffectView.BlendingMode
    let cornerRadius: CGFloat

    final class MaskedVisualEffectView: NSVisualEffectView {
        var maskRadius: CGFloat = 25
        private var lastMaskSize: NSSize = .zero

        override func layout() {
            super.layout()
            updateMaskIfNeeded()
        }

        func updateMaskIfNeeded() {
            let sz = bounds.size
            guard sz.width > 1, sz.height > 1 else { return }
            if sz != lastMaskSize || maskImage == nil {
                lastMaskSize = sz
                let img = NSImage(size: sz)
                img.lockFocus()
                NSColor.black.setFill()
                NSBezierPath(roundedRect: NSRect(origin: .zero, size: sz), xRadius: maskRadius, yRadius: maskRadius).fill()
                img.unlockFocus()
                img.isTemplate = false
                maskImage = img
                window?.invalidateShadow()
            }
        }
    }

    func makeNSView(context: Context) -> MaskedVisualEffectView {
        let v = MaskedVisualEffectView()
        v.material = material
        v.blendingMode = blendingMode
        v.state = .active
        v.maskRadius = cornerRadius
        v.wantsLayer = true
        v.layer?.cornerRadius = cornerRadius
        v.layer?.masksToBounds = true
        return v
    }

    func updateNSView(_ nsView: MaskedVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
        nsView.state = .active
        if nsView.maskRadius != cornerRadius {
            nsView.maskRadius = cornerRadius
            nsView.maskImage = nil
        }
        nsView.layer?.cornerRadius = cornerRadius
        nsView.updateMaskIfNeeded()
    }
}

/// 解决 NSHostingView 拦截 isMovableByWindowBackground 的核心拖动视图：
/// 按住拖动直接调用 NSWindow.performDrag(with:)，松手后触发自动边缘吸附；
/// 若未拖动（仅单击/双击），可触发 onTap / onDoubleTap。
private struct WindowDragSurface: NSViewRepresentable {
    var showHandCursor: Bool = false
    var onTap: (() -> Void)? = nil
    var onDoubleTap: (() -> Void)? = nil
    var onDragEnd: (() -> Void)? = nil

    func makeNSView(context: Context) -> DragNSView {
        let v = DragNSView()
        v.showHandCursor = showHandCursor
        v.onTap = onTap
        v.onDoubleTap = onDoubleTap
        v.onDragEnd = onDragEnd
        return v
    }

    func updateNSView(_ nsView: DragNSView, context: Context) {
        nsView.showHandCursor = showHandCursor
        nsView.onTap = onTap
        nsView.onDoubleTap = onDoubleTap
        nsView.onDragEnd = onDragEnd
    }

    final class DragNSView: NSView {
        var showHandCursor: Bool = false
        var onTap: (() -> Void)?
        var onDoubleTap: (() -> Void)?
        var onDragEnd: (() -> Void)?

        override var mouseDownCanMoveWindow: Bool { true }
        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

        override func resetCursorRects() {
            super.resetCursorRects()
            if showHandCursor {
                addCursorRect(bounds, cursor: .openHand)
            }
        }

        override func mouseDown(with event: NSEvent) {
            if event.clickCount == 2, let onDoubleTap {
                onDoubleTap()
                return
            }
            guard let win = window else { return }

            // 若有单击回调（如迷你圆球），先区分是点击还是拖动（阈值 4pt）
            if onTap != nil {
                let startLoc = NSEvent.mouseLocation
                var dragged = false
                while let next = win.nextEvent(matching: [.leftMouseDragged, .leftMouseUp]) {
                    if next.type == .leftMouseUp {
                        break
                    }
                    let cur = NSEvent.mouseLocation
                    if hypot(cur.x - startLoc.x, cur.y - startLoc.y) >= 4 {
                        dragged = true
                        win.performDrag(with: event)
                        onDragEnd?()
                        break
                    }
                }
                if !dragged {
                    onTap?()
                }
            } else {
                win.performDrag(with: event)
                onDragEnd?()
            }
        }
    }
}

// MARK: - 容器视图（胶囊 ↔ 迷你圆球切换 + 右键菜单 + 拓展屏同步）

struct MiniFloatingContainerView: View {
    @Environment(AppModel.self) private var model
    let controller: MiniFloatingController

    var body: some View {
        Group {
            if controller.isCollapsed {
                MiniCollapsedOrbView(controller: controller)
            } else {
                MiniFloatingCapsuleView(controller: controller)
            }
        }
        .contextMenu { floatingContextMenu }
        // 主窗口隐藏期间，由悬浮窗继续保持拓展屏大屏同步
        .onChange(of: model.externalStagePulse) { _, _ in ExternalStageController.shared.syncWithModel(model) }
        .onChange(of: model.isRolling) { _, _ in ExternalStageController.shared.syncWithModel(model) }
        .onChange(of: model.countdownRunning) { _, _ in ExternalStageController.shared.syncWithModel(model) }
        .onChange(of: model.externalStageMode) { _, _ in ExternalStageController.shared.syncWithModel(model) }
    }

    @ViewBuilder
    private var floatingContextMenu: some View {
        Button("归位到右上角") {
            controller.snapToCorner(.topRight)
        }
        Button(controller.isCollapsed ? "展开为胶囊" : "收起为迷你圆球") {
            controller.toggleCollapsed()
        }
        Button("展开主窗口") {
            controller.exitMini(restoreMainWindow: true)
        }
        Divider()
        Menu("贴靠屏幕角落") {
            Button("右上角") { controller.snapToCorner(.topRight) }
            Button("左上角") { controller.snapToCorner(.topLeft) }
            Button("右下角") { controller.snapToCorner(.bottomRight) }
            Button("左下角") { controller.snapToCorner(.bottomLeft) }
        }
        if model.hasClasses {
            Menu("每次抽取人数（当前 \(model.pickCount) 人）") {
                ForEach([1, 2, 3, 5], id: \.self) { count in
                    Button {
                        model.pickCount = count
                    } label: {
                        HStack {
                            Text("每次抽 \(count) 人")
                            if model.pickCount == count {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            }
            Menu("显示优先") {
                Button {
                    model.pickDisplayPrimary = .number
                } label: {
                    HStack {
                        Text("学号优先")
                        if model.pickDisplayPrimary == .number { Image(systemName: "checkmark") }
                    }
                }
                Button {
                    model.pickDisplayPrimary = .name
                } label: {
                    HStack {
                        Text("姓名优先")
                        if model.pickDisplayPrimary == .name { Image(systemName: "checkmark") }
                    }
                }
            }
            Divider()
            Button("重置本班已抽进度") {
                model.resetPick()
            }
        }
    }
}

// MARK: - 折叠态：44pt 精致迷你圆球（单击展开 · 按住任意拖动 · 右键菜单）

private struct MiniCollapsedOrbView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.colorScheme) private var scheme
    let controller: MiniFloatingController

    @State private var hovering = false

    private var drawnCount: Int { Set(model.drawn).count }
    private var totalCount: Int { max(1, model.classCount) }
    private var progress: Double { min(1, Double(drawnCount) / Double(totalCount)) }

    var body: some View {
        ZStack {
            // 毛玻璃圆球底座（原生 WindowServer 阴影，零矩形裁切）
            FrostedMaterialView(material: .hudWindow, blendingMode: .behindWindow, cornerRadius: 23)
                .clipShape(Circle())
                .overlay {
                    Circle().fill(Tactile.surface(scheme).opacity(scheme == .dark ? 0.42 : 0.68))
                }
                .overlay {
                    Circle().strokeBorder(Tactile.bevelStroke(scheme), lineWidth: 0.9)
                }

            // 进度圆环
            Circle()
                .stroke(Color.primary.opacity(0.08), lineWidth: 2.2)
                .padding(2.5)
            Circle()
                .trim(from: 0, to: model.hasClasses ? progress : 0)
                .stroke(
                    Tactile.signalOrange,
                    style: StrokeStyle(lineWidth: 2.2, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .padding(2.5)
                .animation(.easeOut(duration: 0.25), value: progress)

            // 中央品牌图标 / 抽取态波形
            Image(systemName: model.pickRolling ? "waveform" : "dice.fill")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(Tactile.signalOrange)

            // 透明拖动 + 单击展开交互层
            WindowDragSurface(
                showHandCursor: true,
                onTap: { controller.setCollapsed(false) },
                onDragEnd: { controller.finishUserDrag() }
            )
            .clipShape(Circle())
        }
        .frame(width: MiniFloatingController.collapsedSize.width, height: MiniFloatingController.collapsedSize.height)
        .onHover { hovering = $0 }
        .help("单击展开悬浮胶囊 · 按住拖动位置 · 右键更多选项")
    }
}

// MARK: - 展开态：毛玻璃触感胶囊悬浮窗

struct MiniFloatingCapsuleView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.colorScheme) private var scheme
    let controller: MiniFloatingController

    @State private var hoverDraw = false
    @State private var hoverExpand = false
    @State private var hoverRedraw = false
    @State private var hoverCollapse = false
    @State private var hoverCapsule = false

    private var drawnCount: Int { Set(model.drawn).count }
    private var totalCount: Int { model.classCount }
    private var progress: Double {
        guard totalCount > 0 else { return 0 }
        return min(1, Double(drawnCount) / Double(totalCount))
    }
    private var ledState: TactileLED.State {
        if model.pickRolling { return .active }
        if totalCount > 0 && drawnCount >= totalCount { return .done }
        return drawnCount > 0 ? .active : .off
    }

    var body: some View {
        ZStack {
            // 底层：原生毛玻璃胶囊（WindowServer 原生无裁切阴影）
            FrostedMaterialView(material: .hudWindow, blendingMode: .behindWindow, cornerRadius: 25)
                .clipShape(Capsule())
                .overlay {
                    Capsule().fill(Tactile.surface(scheme).opacity(scheme == .dark ? 0.54 : 0.74))
                }
                .overlay(alignment: .bottom) {
                    // 极细底部班级已抽进度微光条
                    if model.hasClasses && totalCount > 0 {
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(Color.primary.opacity(0.06))
                                Capsule()
                                    .fill(Tactile.signalOrange.opacity(0.85))
                                    .frame(width: max(0, geo.size.width * progress))
                                    .animation(.easeOut(duration: 0.28), value: progress)
                            }
                        }
                        .frame(height: 2.2)
                        .padding(.horizontal, 22)
                        .padding(.bottom, 1.5)
                    }
                }
                .overlay {
                    Capsule()
                        .strokeBorder(
                            model.pickRolling
                                ? AnyShapeStyle(Tactile.signalOrange.opacity(0.78))
                                : AnyShapeStyle(Tactile.bevelStroke(scheme)),
                            lineWidth: model.pickRolling ? 1.3 : 1
                        )
                }

            // 背景全覆盖拖动层（按钮在其上方，不拦截按钮点击）
            WindowDragSurface(
                showHandCursor: false,
                onDoubleTap: { controller.setCollapsed(true) },
                onDragEnd: { controller.finishUserDrag() }
            )
            .clipShape(Capsule())

            // 前景内容区
            HStack(spacing: 7) {
                // 0. 最左侧：6 点触感拖动抓手（悬停手型光标，双击折叠为圆球）
                dragGrip

                // 1. 左侧：班级切换菜单胶囊
                classPickerMenu

                // 2. 中央：高对比度实时结果区（拖动此区域同样可移动窗口）
                resultDisplay
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .allowsHitTesting(false)

                // 3. 右侧：操作区（请假重抽 + 一键点名 + 折叠圆球 + 展开主窗）
                HStack(spacing: 4) {
                    if model.canUndo && !model.pickRolling {
                        Button {
                            model.skipAndRedraw()
                        } label: {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.system(size: Type.footnote, weight: .semibold))
                                .foregroundStyle(hoverRedraw ? Tactile.signalOrange : Color.secondary)
                                .frame(width: 26, height: 26)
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
                            .scaleEffect(hoverDraw ? 1.06 : 1.0)
                            .animation(.easeOut(duration: 0.14), value: hoverDraw)
                    }
                    .buttonStyle(.plain)
                    .disabled(model.pickRolling || !model.hasClasses)
                    .onHover { hoverDraw = $0 }
                    .help(model.hasClasses ? "点击点名（⌘↩）" : "请先展开主窗口导入名单")

                    // 折叠成 44pt 迷你圆球
                    Button {
                        controller.setCollapsed(true)
                    } label: {
                        Image(systemName: "minus")
                            .font(.system(size: Type.caption, weight: .bold))
                            .foregroundStyle(hoverCollapse ? Color.primary : Color.secondary)
                            .frame(width: 24, height: 24)
                            .background(
                                Circle().fill(hoverCollapse ? Color.primary.opacity(0.08) : Color.clear)
                            )
                    }
                    .buttonStyle(.plain)
                    .onHover { hoverCollapse = $0 }
                    .help("收起为迷你圆球（不挡桌面）")

                    // 展开回到主窗口
                    Button {
                        controller.exitMini(restoreMainWindow: true)
                    } label: {
                        Image(systemName: "arrow.up.left.and.arrow.down.right")
                            .font(.system(size: Type.caption, weight: .semibold))
                            .foregroundStyle(hoverExpand ? Color.primary : Color.secondary)
                            .frame(width: 24, height: 24)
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
        }
        .frame(width: MiniFloatingController.expandedSize.width, height: MiniFloatingController.expandedSize.height)
        .onHover { hoverCapsule = $0 }
    }

    // MARK: 左侧 6 点拖动抓手

    private var dragGrip: some View {
        ZStack {
            VStack(spacing: 3) {
                ForEach(0..<3, id: \.self) { _ in
                    HStack(spacing: 2.5) {
                        Circle().fill(Color.secondary.opacity(hoverCapsule ? 0.65 : 0.35)).frame(width: 2.5, height: 2.5)
                        Circle().fill(Color.secondary.opacity(hoverCapsule ? 0.65 : 0.35)).frame(width: 2.5, height: 2.5)
                    }
                }
            }
            WindowDragSurface(
                showHandCursor: true,
                onDoubleTap: { controller.setCollapsed(true) },
                onDragEnd: { controller.finishUserDrag() }
            )
        }
        .frame(width: 14, height: 28)
        .help("按住拖动悬浮窗 · 双击收起为圆球 · 右键更多选项")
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
                Button("重置当前班已抽进度") {
                    model.resetPick()
                }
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
                .padding(.horizontal, 8)
                .padding(.vertical, 5.5)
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
                .padding(.horizontal, 8)
                .padding(.vertical, 5.5)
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
                Text("余 \(model.pickRemaining) / \(totalCount) 人 · 抽\(model.pickCount)人")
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
