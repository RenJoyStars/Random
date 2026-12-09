import SwiftUI
import UniformTypeIdentifiers

// MARK: - 设置（⌘,）
//
// 采用 macOS 原生系统设置架构：
// 顶部 4 大分类胶囊（点名与外观 / 声音与动效 / 大屏投送 / 名单与数据）+
// 单卡多行分组容器（SettingsGroupCard）+ 极细行分隔线，视觉克制清爽。

private enum SettingsTab: String, CaseIterable, Identifiable {
    case general = "点名与外观"
    case media   = "声音与动效"
    case stage   = "大屏投送"
    case roster  = "名单与数据"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .general: return "slider.horizontal.3"
        case .media:   return "speaker.wave.2"
        case .stage:   return "display.2"
        case .roster:  return "person.2"
        }
    }
}

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.colorScheme) private var scheme
    @AppStorage("appearance") private var appearance: String = "system"
    @State private var selectedTab: SettingsTab = .general
    @State private var editingClass: ClassRoster.SchoolClass?
    @State private var creatingClass: Bool = false
    @State private var draftTitle: String = ""
    @State private var draftGroup: String = ""
    @State private var draft: String = ""

    var body: some View {
        VStack(spacing: 0) {
            // ── 顶部分类胶囊栏 ─────────────────────────────────────
            settingsTabBar
                .padding(.horizontal, 20)
                .padding(.top, 14)
                .padding(.bottom, 12)

            Divider().opacity(0.45)

            // ── 当前分类内容区 ─────────────────────────────────────
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    switch selectedTab {
                    case .general: generalTab
                    case .media:   mediaTab
                    case .stage:   stageTab
                    case .roster:  rosterTab
                    }
                    Spacer(minLength: 16)
                }
                .padding(.horizontal, 28)
                .padding(.vertical, 22)
                .frame(maxWidth: 700, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
        }
        .background(Tactile.chassis(scheme))
        .frame(minWidth: 540, minHeight: 560)
        .sheet(item: $editingClass) { cls in
            RosterSheet(
                modeTitle: "\(cls.title) · 编辑班级与分类",
                isCreating: false,
                existingGroups: model.existingGroupTitles,
                titleText: $draftTitle,
                groupText: $draftGroup,
                draft: $draft
            ) {
                model.updateClass(id: cls.id, title: draftTitle, group: draftGroup, draft: draft)
                editingClass = nil
            } onDelete: {
                editingClass = nil
                confirmDeleteClass(cls)
            } onCancel: {
                editingClass = nil
            }
        }
        .sheet(isPresented: $creatingClass) {
            RosterSheet(
                modeTitle: "新建班级",
                isCreating: true,
                existingGroups: model.existingGroupTitles,
                titleText: $draftTitle,
                groupText: $draftGroup,
                draft: $draft,
                onSave: {
                    let res = model.addClass(title: draftTitle, group: draftGroup, draft: draft)
                    if res.ok {
                        creatingClass = false
                    } else {
                        let alert = NSAlert()
                        alert.alertStyle = .warning
                        alert.messageText = "无法新建班级"
                        alert.informativeText = res.message
                        alert.runModal()
                    }
                },
                onDelete: nil,
                onCancel: {
                    creatingClass = false
                }
            )
        }
    }

    // MARK: - 顶部分类胶囊栏

    private var settingsTabBar: some View {
        HStack(spacing: 4) {
            ForEach(SettingsTab.allCases) { tab in
                let active = selectedTab == tab
                Button {
                    withAnimation(.snappy(duration: 0.18)) { selectedTab = tab }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: tab.symbol)
                            .font(.system(size: 12, weight: .semibold))
                        Text(tab.rawValue)
                            .font(.system(size: 12.5, weight: active ? .semibold : .medium))
                            .lineLimit(1)
                    }
                    .foregroundStyle(active ? Tactile.signalOrange : Color.primary.opacity(0.74))
                    .padding(.horizontal, 13)
                    .padding(.vertical, 7)
                    .background {
                        if active {
                            Capsule()
                                .fill(Tactile.signalOrange.opacity(scheme == .dark ? 0.22 : 0.13))
                                .overlay {
                                    Capsule().strokeBorder(Tactile.signalOrange.opacity(0.26), lineWidth: 0.7)
                                }
                        }
                    }
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(
            Capsule().fill(Color.primary.opacity(scheme == .dark ? 0.08 : 0.045))
        )
        .overlay {
            Capsule().strokeBorder(Color.primary.opacity(scheme == .dark ? 0.10 : 0.07), lineWidth: 0.7)
        }
    }

    // MARK: - Tab 1: 点名与外观

    @ViewBuilder
    private var generalTab: some View {
        SettingsGroupCard(title: "外观与舞台") {
            SettingsRow("主题") {
                Picker("主题", selection: $appearance) {
                    Text("跟随系统").tag("system")
                    Text("浅色").tag("light")
                    Text("深色").tag("dark")
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 210)
            }

            SettingsDivider()

            SettingsRow("舞台主题色") {
                Picker("舞台主题色", selection: model.binding(\.stageAccent)) {
                    ForEach(StageAccent.allCases) { accent in
                        Text(accent.title).tag(accent)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .frame(maxWidth: 140)
            }

            SettingsDivider()

            SettingsRow("舞台字号") {
                HStack(spacing: 10) {
                    Slider(value: model.binding(\.stageScale), in: 0.8...1.6) { editing in
                        model.deferPersist = editing
                        if !editing { model.persist() }
                    }
                    .frame(width: 140)
                    Text("\(Int((model.effectiveStageScale * 100).rounded()))%")
                        .font(.system(size: Type.caption).monospacedDigit())
                        .foregroundStyle(.secondary)
                        .frame(width: 40, alignment: .trailing)
                    Button("默认") { model.stageScale = 1.0 }
                        .controlSize(.small)
                        .disabled(abs(model.stageScale - 1.0) < 0.001)
                }
            }

            SettingsDivider()

            SettingsRow("3D 立体动效") {
                Toggle("", isOn: model.binding(\.motion3D))
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .labelsHidden()
            }
        }

        SettingsGroupCard(title: "点名规则") {
            SettingsRow("主显内容") {
                Picker("主显内容", selection: model.binding(\.pickDisplayPrimary)) {
                    ForEach(PickDisplayPrimary.allCases) { item in
                        Text(item.title).tag(item)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 170)
            }

            SettingsDivider()

            SettingsRow("每次抽取人数") {
                NumberField(value: model.binding(\.pickCount), suffix: "人", range: 1...10)
            }

            SettingsDivider()

            SettingsRow("抽取节奏") {
                HStack(spacing: 10) {
                    Slider(value: model.binding(\.pickSpeed), in: 0.5...1.8) { editing in
                        model.deferPersist = editing
                        if !editing { model.persist() }
                    }
                    .frame(width: 140)
                    Text(String(format: "%.1f× · %.1f 秒", model.effectivePickSpeed, 2.0 * model.effectivePickSpeed))
                        .font(.system(size: Type.caption).monospacedDigit())
                        .foregroundStyle(.secondary)
                        .frame(width: 82, alignment: .trailing)
                    Button("标准") { model.pickSpeed = 1.0 }
                        .controlSize(.small)
                        .disabled(abs(model.pickSpeed - 1.0) < 0.01)
                }
            }

            SettingsDivider()

            SettingsRow("本轮不重复") {
                Toggle("", isOn: model.binding(\.noRepeat))
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .labelsHidden()
            }

            SettingsDivider()

            SettingsRow("公平点名") {
                Toggle("", isOn: model.binding(\.fairPick))
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .labelsHidden()
            }

            SettingsDivider()

            SettingsRow("学号补零") {
                Toggle("", isOn: model.binding(\.padZero))
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .labelsHidden()
            }
        }
    }

    // MARK: - Tab 2: 声音与动效

    @ViewBuilder
    private var mediaTab: some View {
        SettingsGroupCard(title: "音效") {
            SettingsRow("全局声音开关") {
                Toggle("", isOn: model.binding(\.soundOn))
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .labelsHidden()
            }

            SettingsDivider()

            SettingsRow("音量") {
                HStack(spacing: 8) {
                    Image(systemName: "speaker.fill")
                        .font(.system(size: Type.caption))
                        .foregroundStyle(.secondary)
                    Slider(value: model.binding(\.soundVolume), in: 0...1) { editing in
                        model.deferPersist = editing
                        if !editing { model.persist() }
                    }
                    .frame(width: 140)
                    Text("\(Int((model.soundVolume * 100).rounded()))%")
                        .font(.system(size: Type.caption).monospacedDigit())
                        .foregroundStyle(.secondary)
                        .frame(width: 38, alignment: .trailing)
                }
                .disabled(!model.soundOn)
            }

            SettingsDivider()

            SettingsRow("落定音风格") {
                Picker("落定音风格", selection: model.binding(\.soundStyle)) {
                    Text("每次随机（\(SoundTheme.allCases.count) 种）").tag(SoundTheme.randomKey)
                    ForEach(SoundTheme.Family.allCases) { family in
                        Section(family.title) {
                            ForEach(family.themes) { theme in
                                Text(theme.title).tag(theme.rawValue)
                            }
                        }
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .frame(maxWidth: 170)
                .disabled(!model.soundOn)
                .onChange(of: model.soundStyle) { _, _ in
                    if model.soundOn { Sound.shared.victory() }
                }
            }

            SettingsDivider()

            SettingsRow("实物工具拟物声") {
                Toggle("", isOn: model.binding(\.preferToolSettleSound))
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .labelsHidden()
                    .disabled(!model.soundOn)
            }

            SettingsDivider()

            SettingsRow("试听", subtitle: currentSoundName) {
                Button("鼓点 + 落定音") { Sound.shared.preview() }
                    .controlSize(.small)
                    .disabled(!model.soundOn)
            }
        }

        SettingsGroupCard(title: "语音朗读") {
            SettingsRow("点名后读出姓名") {
                Toggle("", isOn: Binding(
                    get: { Speech.shared.enabled },
                    set: { Speech.shared.enabled = $0 }
                ))
                .toggleStyle(.switch)
                .controlSize(.small)
                .labelsHidden()
            }

            SettingsDivider()

            SettingsRow("跟随系统朗读设置") {
                Toggle("", isOn: Binding(
                    get: { Speech.shared.followsSystemVoice },
                    set: { Speech.shared.followsSystemVoice = $0 }
                ))
                .toggleStyle(.switch)
                .controlSize(.small)
                .labelsHidden()
            }

            SettingsDivider()

            SettingsRow("语音角色") {
                Picker("语音", selection: Binding(
                    get: { Speech.shared.voiceIdentifier ?? "" },
                    set: { Speech.shared.voiceIdentifier = $0.isEmpty ? nil : $0 }
                )) {
                    Text("自动（最高质量）").tag("")
                    ForEach(Speech.shared.voices, id: \.identifier) { v in
                        Text("\(Speech.displayName(v)) · \(v.language) · \(Speech.qualityLabel(v))").tag(v.identifier)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .frame(maxWidth: 200)
                .disabled(Speech.shared.followsSystemVoice)
            }

            SettingsDivider()

            SettingsRow("当前使用") {
                HStack(spacing: 10) {
                    Text(Speech.shared.currentVoiceDescription)
                        .font(.system(size: Type.caption))
                        .foregroundStyle(.secondary)
                    Button("重新扫描") { Speech.shared.rescanVoices() }
                        .controlSize(.small)
                }
            }

            SettingsDivider()

            SettingsRow("朗读语速", subtitle: String(format: "%.2f", Speech.shared.rate)) {
                HStack(spacing: 8) {
                    Slider(value: Binding(
                        get: { Speech.shared.rate },
                        set: { Speech.shared.rate = $0 }
                    ), in: 0.3...0.6)
                    .frame(width: 140)
                    .disabled(Speech.shared.followsSystemVoice)

                    Button("试听") { Speech.shared.speak("张三") }
                        .controlSize(.small)
                        .disabled(!Speech.shared.enabled)
                }
            }

            if !Speech.hasHighQualityVoice {
                SettingsDivider()
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "info.circle")
                        .foregroundStyle(.orange)
                        .font(.system(size: 12.5))
                    Text("当前为紧凑档语音；可在「系统设置 → 辅助功能 → 朗读内容」下载增强中文语音后点「重新扫描」。")
                        .font(.system(size: Type.caption))
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
            }
        }

        SettingsGroupCard(title: "落定特效") {
            SettingsRow("特效风格") {
                Picker("风格", selection: model.binding(\.celebrationStyle)) {
                    Text("每次随机（\(CelebrationTheme.allCases.count) 种）").tag(CelebrationTheme.randomKey)
                    ForEach(CelebrationTheme.Family.allCases) { family in
                        Section(family.title) {
                            ForEach(family.themes) { theme in
                                Text(theme.title).tag(theme.rawValue)
                            }
                        }
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .frame(maxWidth: 170)
            }

            SettingsDivider()

            SettingsRow("当前主题") {
                HStack(spacing: 6) {
                    Image(systemName: model.celebrationTheme.symbol)
                        .foregroundStyle(Color.accentColor)
                    Text(model.celebrationTheme.title)
                        .font(.system(size: Type.body))
                        .foregroundStyle(.secondary)
                }
            }

            SettingsDivider()

            SettingsRow("强度") {
                Picker("强度", selection: model.binding(\.effectLevel)) {
                    ForEach(EffectLevel.allCases) { level in
                        Text(level.title).tag(level)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .frame(maxWidth: 150)
            }

            SettingsDivider()

            SettingsRow("全工具落定特效") {
                Toggle("", isOn: model.binding(\.celebrationAllTools))
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .labelsHidden()
            }
        }
    }

    // MARK: - Tab 3: 大屏投送

    @ViewBuilder
    private var stageTab: some View {
        SettingsGroupCard(title: "拓展屏投送") {
            SettingsRow("投送模式") {
                Picker("投送模式", selection: model.binding(\.externalStageMode)) {
                    ForEach(ExternalStageMode.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 190)
            }

            if model.externalStageMode == .overlay {
                SettingsDivider()

                SettingsRow("浮层停留时长") {
                    Picker("停留时长", selection: model.binding(\.externalStageHoldSeconds)) {
                        Text("3 秒").tag(3)
                        Text("6 秒（默认）").tag(6)
                        Text("10 秒").tag(10)
                        Text("15 秒").tag(15)
                        Text("手动收起").tag(0)
                    }
                    .pickerStyle(.menu)
                    .labelsHidden()
                    .frame(maxWidth: 140)
                }
            }

            SettingsDivider()

            SettingsRow("大屏字号倍率") {
                HStack(spacing: 10) {
                    Slider(value: model.binding(\.externalStageScale), in: 0.9...1.8) { editing in
                        model.deferPersist = editing
                        if !editing { model.persist() }
                    }
                    .frame(width: 140)
                    Text("\(Int((model.effectiveExternalStageScale * 100).rounded()))%")
                        .font(.system(size: Type.caption).monospacedDigit())
                        .foregroundStyle(.secondary)
                        .frame(width: 42, alignment: .trailing)
                    Button("默认") { model.externalStageScale = 1.2 }
                        .controlSize(.small)
                        .disabled(abs(model.externalStageScale - 1.2) < 0.001)
                }
            }
        }
    }

    // MARK: - Tab 4: 名单与数据

    @ViewBuilder
    private var rosterTab: some View {
        SettingsGroupCard(title: "班级名单") {
            if model.hasClasses {
                SettingsRow("当前名单", subtitle: "\(model.activeClasses.count) 个班级 · 共 \(model.activeClasses.reduce(0) { $0 + $1.count }) 人") {
                    HStack(spacing: 8) {
                        Button("新建班级") {
                            draftTitle = ""
                            draftGroup = model.existingGroupTitles.first ?? ""
                            draft = ""
                            creatingClass = true
                        }
                        .controlSize(.small)
                        Button("导入…") { importRosterViaPanel() }
                            .controlSize(.small)
                        Button("导出") { exportRosterViaPanel() }
                            .controlSize(.small)
                        Button("清空全部", role: .destructive) {
                            confirmClearRoster()
                        }
                        .controlSize(.small)
                    }
                }

                ForEach(model.activeClasses) { cls in
                    SettingsDivider()
                    SettingsRow(
                        cls.title,
                        subtitle: "\(cls.resolvedGroupTitle) · \(model.names(of: cls.id).count) 人 · 已抽 \(model.drawnCount(of: cls.id))"
                    ) {
                        HStack(spacing: 8) {
                            Menu(cls.resolvedGroupTitle) {
                                ForEach(model.existingGroupTitles, id: \.self) { g in
                                    Button(g) {
                                        withAnimation(.snappy(duration: 0.2)) {
                                            model.setClassGroup(id: cls.id, group: g)
                                        }
                                    }
                                }
                                if !model.existingGroupTitles.isEmpty { Divider() }
                                Button("自动 / 其他班级") {
                                    withAnimation(.snappy(duration: 0.2)) {
                                        model.setClassGroup(id: cls.id, group: nil)
                                    }
                                }
                            }
                            .menuStyle(.borderlessButton)
                            .fixedSize()
                            .controlSize(.small)

                            Button("编辑") {
                                draftTitle = cls.title
                                draftGroup = cls.group ?? ""
                                draft = model.rosterDraft(for: cls.id)
                                editingClass = cls
                            }
                            .controlSize(.small)

                            Button("删除", role: .destructive) {
                                confirmDeleteClass(cls)
                            }
                            .controlSize(.small)
                        }
                    }
                }
            } else {
                SettingsRow("暂未导入名单") {
                    HStack(spacing: 8) {
                        Button("新建班级") {
                            draftTitle = ""
                            draftGroup = ""
                            draft = ""
                            creatingClass = true
                        }
                        .controlSize(.small)
                        Button("导入名单文件…") { importRosterViaPanel() }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                    }
                }
            }
        }

        SettingsGroupCard(title: "数据管理") {
            SettingsRow("重置点名进度") {
                Button("清空全部班级点名") {
                    withAnimation(.snappy(duration: 0.2)) {
                        model.drawnByClass = [:]
                        model.pickResults = []
                        model.lastDrawn = []
                        model.persist()
                    }
                }
                .controlSize(.small)
                .disabled(model.drawnByClass.isEmpty)
            }

            SettingsDivider()

            SettingsRow("历史总账", subtitle: "已记录 \(model.history.count) 条") {
                Button("清空历史记录", role: .destructive) {
                    confirmClearHistory()
                }
                .controlSize(.small)
                .disabled(model.history.isEmpty)
            }

            if !model.rosterOverrides.isEmpty {
                SettingsDivider()
                SettingsRow("还原名单") {
                    Button("清除手动微调", role: .destructive) {
                        model.rosterOverrides = [:]
                        model.rosterNumberOverrides = [:]
                        model.persist()
                    }
                    .controlSize(.small)
                }
            }
        }

        HStack {
            Text("Random \(appVersion) · 本地离线存储")
            Spacer()
            Text(copyright)
        }
        .font(.system(size: 11.5))
        .foregroundStyle(.tertiary)
        .padding(.horizontal, 4)
        .padding(.top, 2)
    }

    private var currentSoundName: String {
        SoundTheme.resolve(model.soundStyle)?.title ?? "每次随机"
    }

    private var appVersion: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "4.6"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "46"
        return "v\(v) (\(b))"
    }

    private var copyright: String {
        let s = Bundle.main.infoDictionary?["NSHumanReadableCopyright"] as? String ?? ""
        return s.isEmpty ? "Copyright © 2026 Joy Ren. All rights reserved." : s
    }

    private func confirmClearHistory() {
        guard !model.history.isEmpty else { return }
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "清空全部历史记录？"
        alert.informativeText = "将删除 \(model.history.count) 条记录，点名统计随之清零。此操作不能撤销。"
        alert.addButton(withTitle: "清空")
        alert.addButton(withTitle: "取消")
        if alert.runModal() == .alertFirstButtonReturn { model.clearHistory() }
    }

    private func confirmClearRoster() {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "清空全部班级名单？"
        alert.informativeText = "将移除当前全部 \(model.activeClasses.count) 个班级（建议先点击「导出」备份 .randomroster）。"
        alert.addButton(withTitle: "清空全部")
        alert.addButton(withTitle: "取消")
        if alert.runModal() == .alertFirstButtonReturn {
            withAnimation(.snappy(duration: 0.2)) { model.clearRoster() }
        }
    }

    private func confirmDeleteClass(_ cls: ClassRoster.SchoolClass) {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "删除「\(cls.title)」？"
        alert.informativeText = "将永久移除该班级名单（共 \(model.names(of: cls.id).count) 人），此操作不能撤销。"
        alert.addButton(withTitle: "删除")
        alert.addButton(withTitle: "取消")
        if alert.runModal() == .alertFirstButtonReturn {
            withAnimation(.snappy(duration: 0.2)) { model.deleteClass(id: cls.id) }
        }
    }

    private func exportRosterViaPanel() {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "\(model.importedRosterName ?? "Random名单").randomroster"
        panel.allowedContentTypes = [UTType(filenameExtension: "randomroster"), .json].compactMap { $0 }
        panel.message = "导出标准 .randomroster 名单文件（保留自定义分类与学号）"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let data = try model.exportRosterData()
            try data.write(to: url, options: .atomic)
            let alert = NSAlert()
            alert.alertStyle = .informational
            alert.messageText = "名单已导出"
            alert.informativeText = "已保存至 \(url.lastPathComponent)，可直接发给其他老师或导入 Windows / 网页版。"
            alert.runModal()
        } catch {
            let alert = NSAlert()
            alert.alertStyle = .warning
            alert.messageText = "导出失败"
            alert.informativeText = error.localizedDescription
            alert.runModal()
        }
    }

    private func importRosterViaPanel() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.allowedContentTypes = [UTType(filenameExtension: "randomroster"), .json].compactMap { $0 }
        panel.message = "选择名单文件（.randomroster 或 .json）"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let result = model.loadRoster(url: url)
        let alert = NSAlert()
        alert.alertStyle = result.ok ? .informational : .warning
        alert.messageText = result.ok ? "名单已导入" : "导入失败"
        alert.informativeText = result.message
        alert.runModal()
    }
}

// MARK: - 原生系统设置分组卡片组件

private struct SettingsGroupCard<Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 6)

            VStack(spacing: 0) {
                content
            }
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Tactile.surface(scheme))
            )
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(
                        Color.primary.opacity(scheme == .dark ? 0.10 : 0.07),
                        lineWidth: 0.7
                    )
            }
            .shadow(color: Color.black.opacity(scheme == .dark ? 0.22 : 0.035), radius: 6, x: 0, y: 2)
        }
    }
}

private struct SettingsRow<Control: View>: View {
    let title: String
    var subtitle: String? = nil
    @ViewBuilder let control: Control

    init(_ title: String, subtitle: String? = nil, @ViewBuilder control: () -> Control) {
        self.title = title
        self.subtitle = subtitle
        self.control = control()
    }

    var body: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.primary)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 12)
            control
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
    }
}

private struct SettingsDivider: View {
    var body: some View {
        Divider()
            .opacity(0.42)
            .padding(.leading, 16)
    }
}

// MARK: - 名单编辑 / 新建面板（含分类调整）

struct RosterSheet: View {
    let modeTitle: String
    let isCreating: Bool
    let existingGroups: [String]
    @Binding var titleText: String
    @Binding var groupText: String
    @Binding var draft: String
    let onSave: () -> Void
    let onDelete: (() -> Void)?
    let onCancel: () -> Void

    private var count: Int {
        draft.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                Text(modeTitle)
                    .font(.system(size: Type.cardTitle, weight: .bold))
                Text("一行一人，支持「学号 姓名」或纯姓名 · 当前 \(count) 人")
                    .font(.system(size: Type.caption))
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("班级名称")
                        .font(.system(size: Type.caption, weight: .medium))
                        .foregroundStyle(.secondary)
                    TextField("如：初一 3 班 / 合唱社团", text: $titleText)
                        .textFieldStyle(.roundedBorder)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("所属分类（留空自动归类）")
                        .font(.system(size: Type.caption, weight: .medium))
                        .foregroundStyle(.secondary)
                    TextField("如：初一年级 / 高一 / 社团", text: $groupText)
                        .textFieldStyle(.roundedBorder)
                }
            }

            if !existingGroups.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        Text("快选分类:")
                            .font(.system(size: Type.caption))
                            .foregroundStyle(.secondary)
                        ForEach(existingGroups, id: \.self) { g in
                            Button(g) { groupText = g }
                                .controlSize(.small)
                                .buttonStyle(.bordered)
                        }
                        Button("自动/其他") { groupText = "" }
                            .controlSize(.small)
                            .buttonStyle(.borderless)
                    }
                }
            }

            TextEditor(text: $draft)
                .font(.system(size: 13, design: .monospaced))
                .scrollContentBackground(.hidden)
                .padding(8)
                .background(Color.semantic(.textBackground),
                            in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(Color.semantic(.separator), lineWidth: 0.5)
                }

            HStack {
                if let onDelete, !isCreating {
                    Button("删除此班级", role: .destructive) { onDelete() }
                }
                Spacer()
                Button("取消") { onCancel() }
                    .keyboardShortcut(.cancelAction)
                Button(isCreating ? "创建班级" : "保存生效") { onSave() }
                    .keyboardShortcut(.defaultAction)
                    .buttonStyle(.borderedProminent)
            }
        }
        .padding(20)
        .frame(width: 480, height: 560)
    }
}
