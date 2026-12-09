import SwiftUI

// MARK: - 班级点名页（Random 4.5 · Apple Liquid Glass 剧场大舞台版）
//
// 彻底去框化的 macOS 26 Tahoe Liquid Glass 舞台架构：
// - 顶部浮空玻璃状态条：班级进度条 +「已播名单」弹层 +「点名选项」弹层
// - 中央 75% 无框同心液态玻璃光环大舞台：超大号抽中结果 + 极简最近抽中回溯
// - 底部浮空液态玻璃控台：1/2/3/5人分段 + 立体系统蓝「开始点名 ⌘↩」+ 撤销 / 请假重抽 / 重置

struct ClassroomView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.colorScheme) private var scheme

    @State private var showDrawnPopover = false
    @State private var showOptionsPopover = false
    @State private var hoverDraw = false
    @State private var hoverUndo = false
    @State private var hoverSkip = false
    @State private var hoverReset = false

    private var drawnList: [Int] { model.drawn }
    private var totalCount: Int { model.classCount }
    private var progress: Double {
        guard totalCount > 0 else { return 0 }
        return min(1, Double(Set(drawnList).count) / Double(totalCount))
    }
    private var hasPickedNames: Bool { !model.pickedNames.isEmpty }
    private var recentBrief: String {
        let recent = Array(drawnList.suffix(4).reversed())
        guard !recent.isEmpty else { return "" }
        return recent.map { n in
            let num = model.fmtNo(n)
            if let name = model.name(no: n) { return "\(num) \(name)" }
            return "\(num)号"
        }.joined(separator: " · ")
    }

    var body: some View {
        ZStack {
            // ── 底层：通透日光/暗夜环境微光画布 + 同心液态玻璃光环 ──
            stageBackdrop

            VStack(spacing: 0) {
                // ── 1. 顶部浮空状态条（班级进度 + 已播弹层 + 点名选项弹层）──
                topFloatingStrip
                    .padding(.horizontal, 22)
                    .padding(.top, 16)

                Spacer(minLength: 16)

                // ── 2. 中央无框剧场主角舞台 ─────────────────────────────
                centerpieceReveal
                    .padding(.horizontal, 28)

                Spacer(minLength: 16)

                // ── 3. 底部浮空液态玻璃控台（Floating Glass Dock）───────
                bottomGlassDock
                    .padding(.horizontal, 20)
                    .padding(.bottom, 22)
            }
        }
        .celebrationOverlay(model.celebration, radius: 0,
                            theme: model.celebrationTheme, level: model.effectLevel)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(hasPickedNames ? model.pickedNames.joined(separator: "、") : model.pickMessage)
    }

    // MARK: - 极简环境微光（去圆环，保持纯粹留白）

    private var stageBackdrop: some View {
        RadialGradient(
            colors: [
                Tactile.signalOrange.opacity(scheme == .dark ? (model.pickRolling ? 0.14 : 0.05) : (model.pickRolling ? 0.09 : 0.03)),
                Color.clear
            ],
            center: .center,
            startRadius: 10,
            endRadius: 340
        )
        .animation(.easeInOut(duration: 0.35), value: model.pickRolling)
        .allowsHitTesting(false)
    }

    // MARK: - 1. 顶部浮空玻璃状态条

    private var topFloatingStrip: some View {
        HStack(spacing: 10) {
            // 左侧：班级名 + 剩余人数 + 细长蓝进度条
            HStack(spacing: 10) {
                Circle()
                    .fill(model.pickRolling ? Tactile.signalOrange : (totalCount > 0 && drawnList.count >= totalCount ? Color.green : Tactile.signalOrange.opacity(0.85)))
                    .frame(width: 7, height: 7)

                Text(model.title(of: model.classID))
                    .font(.system(size: Type.label, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                Text("·")
                    .foregroundStyle(.tertiary)

                Text("剩余 \(model.pickRemaining) / \(totalCount) 人")
                    .font(.system(size: Type.footnote, weight: .medium, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()

                // 精致迷你进度条
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.primary.opacity(0.08))
                        Capsule()
                            .fill(Tactile.signalOrange)
                            .frame(width: max(0, geo.size.width * progress))
                            .animation(.easeOut(duration: 0.28), value: progress)
                    }
                }
                .frame(width: 58, height: 4.5)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay {
                Capsule().strokeBorder(glassRim, lineWidth: 0.85)
            }
            .shadow(color: Color.black.opacity(scheme == .dark ? 0.28 : 0.06), radius: 8, x: 0, y: 2)

            Spacer(minLength: 8)

            // 右侧 1：已播名单 & 被点最少弹层
            Button {
                showDrawnPopover.toggle()
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "list.bullet.clipboard")
                        .font(.system(size: 11.5, weight: .semibold))
                    Text("已播 \(drawnList.count)/\(totalCount)")
                        .font(.system(size: Type.footnote, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                }
                .foregroundStyle(.primary)
                .padding(.horizontal, 12)
                .padding(.vertical, 7.5)
                .background(.ultraThinMaterial, in: Capsule())
                .overlay {
                    Capsule().strokeBorder(glassRim, lineWidth: 0.85)
                }
                .shadow(color: Color.black.opacity(scheme == .dark ? 0.25 : 0.05), radius: 6, x: 0, y: 2)
            }
            .buttonStyle(.plain)
            .popover(isPresented: $showDrawnPopover, arrowEdge: .bottom) {
                drawnAndStatsPopover
            }
            .help("查看本轮已播名单（点击可放回）及本学期被点最少名单")

            // 右侧 2：点名选项弹层
            Button {
                showOptionsPopover.toggle()
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 11.5, weight: .semibold))
                    Text("选项")
                        .font(.system(size: Type.footnote, weight: .semibold))
                }
                .foregroundStyle(.primary)
                .padding(.horizontal, 12)
                .padding(.vertical, 7.5)
                .background(.ultraThinMaterial, in: Capsule())
                .overlay {
                    Capsule().strokeBorder(glassRim, lineWidth: 0.85)
                }
                .shadow(color: Color.black.opacity(scheme == .dark ? 0.25 : 0.05), radius: 6, x: 0, y: 2)
            }
            .buttonStyle(.plain)
            .popover(isPresented: $showOptionsPopover, arrowEdge: .bottom) {
                pickOptionsPopover
            }
            .help("调整主显内容、公平点名、不重复与学号补零")
        }
    }

    // MARK: - 2. 中央无框剧场主角舞台

    private var centerpieceReveal: some View {
        let s = model.effectiveStageScale
        return VStack(spacing: 22) {
            // 顶部小状态胶囊
            HStack(spacing: 6) {
                if model.pickRolling {
                    Image(systemName: "waveform")
                        .font(.system(size: 11, weight: .bold))
                }
                Text(statusBadgeText)
                    .font(.system(size: Type.footnote, weight: .semibold))
            }
            .foregroundStyle(model.pickResults.isEmpty && !model.pickRolling ? Color.secondary : Tactile.signalOrange)
            .padding(.horizontal, 13)
            .padding(.vertical, 5)
            .background(
                Capsule().fill(
                    model.pickResults.isEmpty && !model.pickRolling
                        ? Color.primary.opacity(0.05)
                        : Tactile.signalOrange.opacity(0.12)
                )
            )
            .overlay {
                Capsule().strokeBorder(
                    model.pickResults.isEmpty && !model.pickRolling
                        ? Color.primary.opacity(0.07)
                        : Tactile.signalOrange.opacity(0.25),
                    lineWidth: 0.7
                )
            }

            // 主角展示区
            if model.classCount == 0 {
                VStack(spacing: 8) {
                    Text("尚未导入名单")
                        .font(.system(size: 32, weight: .bold))
                        .foregroundStyle(.secondary)
                    Text("从左侧或拖入 .randomroster 文件即可开始")
                        .font(.system(size: Type.body))
                        .foregroundStyle(.tertiary)
                }
            } else if model.pickResults.isEmpty {
                Text("准备就绪")
                    .font(.system(size: 58 * s, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary.opacity(0.86))
            } else if model.pickResults.count == 1, let no = model.pickResults.first {
                let numText = "\(model.fmtNo(no)) 号"
                let nameText = model.name(no: no)
                VStack(spacing: 10) {
                    if model.pickDisplayPrimary == .number {
                        Text(numText)
                            .font(.system(size: 76 * s, weight: .heavy, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(Tactile.signalOrange)
                            .contentTransition(.numericText())
                        if let nameText {
                            Text(nameText)
                                .font(.system(size: 50 * s, weight: .bold))
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                        }
                    } else {
                        if let nameText {
                            Text(nameText)
                                .font(.system(size: 82 * s, weight: .bold))
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                        }
                        Text(numText)
                            .font(.system(size: 26 * s, weight: .bold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(Tactile.signalOrange)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 5)
                            .background(Tactile.signalOrange.opacity(0.10), in: Capsule())
                            .contentTransition(.numericText())
                    }
                }
                .resultPop(model.celebration)
            } else {
                // 多人抽取：通透液态玻璃结果卡片网格
                let cols = [GridItem(.adaptive(minimum: 158, maximum: 220), spacing: 12)]
                LazyVGrid(columns: cols, spacing: 12) {
                    ForEach(model.pickResults, id: \.self) { no in
                        let numText = "\(model.fmtNo(no)) 号"
                        let nameText = model.name(no: no) ?? numText
                        VStack(spacing: 4) {
                            if model.pickDisplayPrimary == .number {
                                Text(numText)
                                    .font(.system(size: 26 * min(s, 1.15), weight: .heavy, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(Tactile.signalOrange)
                                Text(nameText)
                                    .font(.system(size: 20 * min(s, 1.15), weight: .bold))
                                    .foregroundStyle(.primary)
                                    .lineLimit(1)
                            } else {
                                Text(nameText)
                                    .font(.system(size: 24 * min(s, 1.15), weight: .bold))
                                    .foregroundStyle(.primary)
                                    .lineLimit(1)
                                Text(numText)
                                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                                    .foregroundStyle(Tactile.signalOrange)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .padding(.horizontal, 14)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(glassRim, lineWidth: 0.9)
                        }
                        .shadow(color: Color.black.opacity(scheme == .dark ? 0.28 : 0.06), radius: 10, x: 0, y: 4)
                    }
                }
                .frame(maxWidth: 740)
                .resultPop(model.celebration)
            }

            // 底部极简最近抽中回溯（可点击打开已播弹层）
            if !recentBrief.isEmpty {
                Button {
                    showDrawnPopover = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "clock.arrow.circlepath")
                            .font(.system(size: 11))
                        Text("最近抽中：\(recentBrief)")
                            .font(.system(size: Type.footnote))
                            .lineLimit(1)
                    }
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var statusBadgeText: String {
        if model.pickRolling { return "正在随机抽取…" }
        if model.pickResults.isEmpty { return "当前班级 · 共 \(totalCount) 人" }
        if model.pickResults.count == 1 {
            return "本轮抽中 · 第 \(max(1, drawnList.count)) 位"
        }
        return "本轮抽中 · 共 \(model.pickResults.count) 位"
    }

    // MARK: - 3. 底部浮空液态玻璃控台（Floating Liquid Glass Dock）

    private var bottomGlassDock: some View {
        HStack(spacing: 12) {
            // 左侧：1 / 2 / 3 / 5 人分段胶囊
            HStack(spacing: 2) {
                ForEach([1, 2, 3, 5], id: \.self) { count in
                    let active = model.pickCount == count
                    Button {
                        withAnimation(.snappy(duration: 0.18)) { model.pickCount = count }
                    } label: {
                        Text("\(count)人")
                            .font(.system(size: Type.footnote, weight: active ? .bold : .medium))
                            .foregroundStyle(active ? Color.primary : Color.secondary)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 7)
                            .background {
                                if active {
                                    Capsule()
                                        .fill(scheme == .dark ? Color.white.opacity(0.16) : Color.white)
                                        .shadow(color: Color.black.opacity(0.08), radius: 4, x: 0, y: 1)
                                }
                            }
                    }
                    .buttonStyle(.plain)
                }
                if ![1, 2, 3, 5].contains(model.pickCount) {
                    Text("\(model.pickCount)人")
                        .font(.system(size: Type.footnote, weight: .bold))
                        .foregroundStyle(Tactile.signalOrange)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(Tactile.signalOrange.opacity(0.14), in: Capsule())
                }
            }
            .padding(3)
            .background(Color.primary.opacity(scheme == .dark ? 0.10 : 0.055), in: Capsule())

            // 中央：立体 Liquid Glass Apple 系统蓝「开始点名 ⌘↩」主按钮
            Button {
                model.drawPick()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: model.pickRolling ? "waveform" : "play.fill")
                        .font(.system(size: 13, weight: .bold))
                    Text(model.pickRolling ? "抽取中…" : "开始点名")
                        .font(.system(size: 14.5, weight: .bold))
                    if !model.pickRolling {
                        Text("⌘↩")
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.75))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(Color.white.opacity(0.18), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                    }
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 24)
                .padding(.vertical, 11)
                .background {
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [Tactile.signalOrangeTop, Tactile.signalOrangeDeep],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .shadow(color: Tactile.signalOrange.opacity(0.36), radius: 10, x: 0, y: 4)
                }
                .overlay {
                    Capsule().strokeBorder(Color.white.opacity(0.36), lineWidth: 0.9)
                }
                .scaleEffect(hoverDraw ? 1.03 : 1.0)
                .animation(.easeOut(duration: 0.14), value: hoverDraw)
            }
            .buttonStyle(.plain)
            .keyboardShortcut(.defaultAction)
            .disabled(model.pickRolling || model.classCount == 0)
            .opacity(model.classCount == 0 ? 0.45 : 1)
            .onHover { hoverDraw = $0 }

            // 右侧：圆形玻璃快捷操作键（撤销 · 请假重抽 · 重置）
            HStack(spacing: 6) {
                dockIconButton(
                    symbol: "arrow.uturn.backward",
                    hover: $hoverUndo,
                    disabled: model.pickRolling || !model.canUndo,
                    help: "撤销上一次点名（⌘Z）"
                ) {
                    model.undoPick()
                }

                dockIconButton(
                    symbol: "arrow.triangle.2.circlepath",
                    hover: $hoverSkip,
                    disabled: model.pickRolling || !model.canUndo || model.pickResults.isEmpty,
                    help: "请假重抽（撤销刚抽中并补抽）"
                ) {
                    model.skipAndRedraw()
                }

                dockIconButton(
                    symbol: "arrow.counterclockwise",
                    hover: $hoverReset,
                    disabled: model.pickRolling || drawnList.isEmpty,
                    help: "清零本轮已抽记录"
                ) {
                    model.resetPick()
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay {
            Capsule().strokeBorder(glassRim, lineWidth: 1)
        }
        .shadow(color: Color.black.opacity(scheme == .dark ? 0.45 : 0.12), radius: 20, x: 0, y: 8)
        .shadow(color: Color.black.opacity(scheme == .dark ? 0.20 : 0.04), radius: 3, x: 0, y: 1)
    }

    private func dockIconButton(
        symbol: String,
        hover: Binding<Bool>,
        disabled: Bool,
        help: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(hover.wrappedValue && !disabled ? Color.primary : Color.secondary)
                .frame(width: 34, height: 34)
                .background(
                    Circle().fill(
                        hover.wrappedValue && !disabled
                            ? Color.primary.opacity(scheme == .dark ? 0.14 : 0.08)
                            : Color.primary.opacity(scheme == .dark ? 0.06 : 0.04)
                    )
                )
        }
        .buttonStyle(.plain)
        .disabled(disabled)
        .opacity(disabled ? 0.36 : 1)
        .onHover { hover.wrappedValue = $0 }
        .help(help)
    }

    // MARK: - 顶部弹层：已播名单 + 本学期被点最少

    private var drawnAndStatsPopover: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("本轮已播（\(drawnList.count) / \(totalCount)）")
                        .font(.system(size: Type.label, weight: .bold))
                    Spacer()
                    if !drawnList.isEmpty {
                        Text("点选可放回")
                            .font(.system(size: Type.caption))
                            .foregroundStyle(.secondary)
                    }
                }

                if drawnList.isEmpty {
                    Text("本轮尚未点名")
                        .font(.system(size: Type.footnote))
                        .foregroundStyle(.secondary)
                        .padding(.vertical, 8)
                } else {
                    FlowGrid(items: drawnList, spacing: 6, minimum: 108) { n in
                        RecordChip(text: model.fmtNo(n), sub: model.name(no: n)) {
                            withAnimation(.snappy(duration: 0.2)) { model.release(n) }
                        }
                    }
                }

                Divider()

                Text("本学期被点最少（优先关照）")
                    .font(.system(size: Type.label, weight: .bold))

                if model.history.isEmpty {
                    Text("暂无统计")
                        .font(.system(size: Type.footnote))
                        .foregroundStyle(.secondary)
                } else {
                    FlowGrid(items: model.leastPicked(of: model.classID, limit: 6), spacing: 6, minimum: 128) { stat in
                        PickStatChip(no: model.fmtNo(stat.no), name: stat.name, count: stat.count)
                    }
                }
            }
            .padding(16)
        }
        .frame(width: 390, height: 320)
    }

    // MARK: - 顶部弹层：点名选项

    private var pickOptionsPopover: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text("点名选项")
                    .font(.system(size: 14, weight: .bold))
                Spacer()
                Text("每次抽 \(model.pickCount) 人")
                    .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }

            // 第一组：抽取参数
            VStack(spacing: 12) {
                HStack {
                    Text("自定义抽取人数")
                        .font(.system(size: Type.body, weight: .medium))
                    Spacer()
                    HStack(spacing: 0) {
                        Button {
                            if model.pickCount > 1 { model.pickCount -= 1 }
                        } label: {
                            Image(systemName: "minus")
                                .font(.system(size: 11, weight: .bold))
                                .frame(width: 28, height: 26)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .disabled(model.pickCount <= 1)
                        .opacity(model.pickCount <= 1 ? 0.32 : 0.85)

                        Text("\(model.pickCount) 人")
                            .font(.system(size: 12.5, weight: .semibold, design: .monospaced))
                            .monospacedDigit()
                            .frame(minWidth: 42)
                            .multilineTextAlignment(.center)

                        Button {
                            if model.pickCount < 10 { model.pickCount += 1 }
                        } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 11, weight: .bold))
                                .frame(width: 28, height: 26)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .disabled(model.pickCount >= 10)
                        .opacity(model.pickCount >= 10 ? 0.32 : 0.85)
                    }
                    .background(
                        Capsule().fill(Color.primary.opacity(scheme == .dark ? 0.10 : 0.06))
                    )
                    .overlay {
                        Capsule().strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.7)
                    }
                }

                HStack {
                    Text("主显内容")
                        .font(.system(size: Type.body, weight: .medium))
                    Spacer()
                    InlineChoicePills(
                        options: PickDisplayPrimary.allCases.map { ($0.shortTitle, $0) },
                        selection: model.binding(\.pickDisplayPrimary)
                    )
                }
            }

            Divider().opacity(0.45)

            // 第二组：点名规则（简洁单行，全部严格右对齐）
            VStack(spacing: 10) {
                optionToggleRow(title: "公平点名", isOn: model.binding(\.fairPick))
                optionToggleRow(title: "本轮不重复", isOn: model.binding(\.noRepeat))
                optionToggleRow(title: "学号补零", isOn: model.binding(\.padZero))
            }
        }
        .padding(16)
        .frame(width: 276)
    }

    private func optionToggleRow(title: String, isOn: Binding<Bool>) -> some View {
        HStack(spacing: 12) {
            Text(title)
                .font(.system(size: Type.body, weight: .medium))
                .foregroundStyle(.primary)
            Spacer(minLength: 8)
            Toggle("", isOn: isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
        }
    }

    private var glassRim: LinearGradient {
        LinearGradient(
            colors: [
                Color.white.opacity(scheme == .dark ? 0.22 : 0.92),
                Color.primary.opacity(scheme == .dark ? 0.08 : 0.09)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }
}

/// 「被点次数」小胶囊
private struct PickStatChip: View {
    @Environment(\.colorScheme) private var scheme
    let no: String
    let name: String
    let count: Int

    var body: some View {
        HStack(spacing: 6) {
            if !no.isEmpty {
                Text(no)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            Text(name)
                .foregroundStyle(.primary)
                .lineLimit(1)
                .truncationMode(.tail)

            Spacer(minLength: 4)

            if count == 0 {
                Text("没点过")
                    .font(.system(size: Type.caption, weight: .semibold))
                    .foregroundStyle(Tactile.signalOrange)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 1)
                    .background(Tactile.signalOrange.opacity(0.14), in: Capsule())
                    .fixedSize(horizontal: true, vertical: false)
                    .layoutPriority(1)
            } else {
                Text("\(count) 次")
                    .font(.system(size: Type.caption))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: true, vertical: false)
                    .layoutPriority(1)
            }
        }
        .font(.system(size: Type.body))
        .padding(.horizontal, 9)
        .padding(.vertical, 6)
        .background(Tactile.recess(scheme).opacity(0.55),
                    in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}
