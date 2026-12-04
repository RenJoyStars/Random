import SwiftUI
import UniformTypeIdentifiers

// MARK: - 设置（⌘,）
//
// 遵循 macOS 27 Golden Gate 视觉语言：
// 采用原生卡片群（CardGroup）、舒适的行高与呼吸间距、同心连续圆角，
// 淘汰传统平铺 Form，呈现如系统设置般专业优雅的控制面板。

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.colorScheme) private var scheme
    @AppStorage("appearance") private var appearance: String = "system"
    @State private var editingClass: ClassRoster.SchoolClass?
    @State private var creatingClass: Bool = false
    @State private var draftTitle: String = ""
    @State private var draftGroup: String = ""
    @State private var draft: String = ""

    var body: some View {
        ScrollView {
            VStack(spacing: LayoutMetrics.pageSpacing) {
                // MARK: 外观
                SectionLabel("外观")
                CardGroup {
                    OptionBar("主题", hint: "界面深浅色模式") {
                        Picker("主题", selection: $appearance) {
                            Text("跟随系统").tag("system")
                            Text("浅色").tag("light")
                            Text("深色").tag("dark")
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                        .frame(width: 220)
                    }

                    OptionBar("舞台主题色", hint: "仅作用于舞台光晕、徽标与 3D 细节") {
                        Picker("舞台主题色", selection: model.binding(\.stageAccent)) {
                            ForEach(StageAccent.allCases) { accent in
                                Text(accent.title).tag(accent)
                            }
                        }
                        .pickerStyle(.menu)
                        .labelsHidden()
                        .frame(maxWidth: 140)
                    }

                    OptionBar("3D 立体动效", hint: "滚筒、硬币、骰子与抽卡的 3D 透视翻转，老设备可关闭") {
                        Toggle("", isOn: model.binding(\.motion3D))
                            .toggleStyle(.switch)
                            .labelsHidden()
                    }

                    OptionBar("舞台字号", hint: "投影大屏时只放大结果本身，不挤压操作区") {
                        HStack(spacing: 10) {
                            Slider(value: model.binding(\.stageScale), in: 0.8...1.6) { editing in
                                model.deferPersist = editing
                                if !editing { model.persist() }
                            }
                            .frame(width: 140)
                            Text("\(Int((model.effectiveStageScale * 100).rounded()))%")
                                .font(.system(size: Type.caption).monospacedDigit())
                                .foregroundStyle(.secondary)
                                .frame(width: 42, alignment: .trailing)
                            Button("默认") { model.stageScale = 1.0 }
                                .controlSize(.small)
                                .disabled(abs(model.stageScale - 1.0) < 0.001)
                        }
                    }
                }

                // MARK: 拓展屏投送
                SectionLabel("拓展屏投送")
                CardGroup {
                    OptionBar("投送模式", hint: "浮层快显不挡 PPT，抽完自动淡出；常驻大屏适合分组/连续抽签") {
                        Picker("投送模式", selection: model.binding(\.externalStageMode)) {
                            ForEach(ExternalStageMode.allCases) { mode in
                                Text(mode.title).tag(mode)
                            }
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                        .frame(width: 180)
                    }

                    if model.externalStageMode == .overlay {
                        OptionBar("浮层停留时长", hint: "落定后自动淡出回到 PPT；选手动则需点击收起") {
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

                    OptionBar("大屏字号倍率", hint: "单独控制拓展屏的结果字号，教室后排更醒目") {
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

                // MARK: 班级点名
                SectionLabel("班级点名")
                CardGroup {
                    OptionBar("不重复（点过的本轮不再点）", hint: "抽满全班前不出现重复名单") {
                        Toggle("", isOn: model.binding(\.noRepeat))
                            .toggleStyle(.switch)
                            .labelsHidden()
                    }

                    OptionBar("公平点名", hint: "被点次数较少的同学优先被抽到") {
                        Toggle("", isOn: model.binding(\.fairPick))
                            .toggleStyle(.switch)
                            .labelsHidden()
                    }

                    OptionBar("主显内容", hint: "点名舞台始终同时展示姓名与学号，可挑选放大突出哪一项") {
                        Picker("主显内容", selection: model.binding(\.pickDisplayPrimary)) {
                            ForEach(PickDisplayPrimary.allCases) { item in
                                Text(item.title).tag(item)
                            }
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                        .frame(width: 170)
                    }

                    OptionBar("补零显示（7 号显示为 07）", hint: "两位数等宽对齐") {
                        Toggle("", isOn: model.binding(\.padZero))
                            .toggleStyle(.switch)
                            .labelsHidden()
                    }

                    OptionBar("每次点几名", hint: "支持单人抽答或 2~10 人群抽") {
                        NumberField(value: model.binding(\.pickCount), suffix: "人", range: 1...10)
                    }

                    OptionBar("抽取节奏", hint: "各随机工具的转盘滚动时长倍率（点名标准 2.0 秒）") {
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
                }

                // MARK: 音效
                SectionLabel("音效")
                CardGroup {
                    OptionBar("抽取音效", hint: "每个工具自带真实拟物过程音（骰子/硬币/洗牌等）") {
                        Toggle("", isOn: model.binding(\.soundOn))
                            .toggleStyle(.switch)
                            .labelsHidden()
                    }

                    OptionBar("音量") {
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

                    OptionBar("落定音风格", hint: "钟声 / 琶音 / 木琴 / 电子") {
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
                        .frame(maxWidth: 160)
                        .disabled(!model.soundOn)
                        .onChange(of: model.soundStyle) { _, _ in
                            if model.soundOn { Sound.shared.victory() }
                        }
                    }

                    OptionBar("实物工具优先拟物声", hint: "关掉后骰子/硬币/抽卡等也统一播放 25 种庆典落定音") {
                        Toggle("", isOn: model.binding(\.preferToolSettleSound))
                            .toggleStyle(.switch)
                            .labelsHidden()
                            .disabled(!model.soundOn)
                    }

                    OptionBar("试听", hint: currentSoundName) {
                        Button("鼓点 + 落定音") { Sound.shared.preview() }
                            .controlSize(.small)
                            .disabled(!model.soundOn)
                    }
                }

                // MARK: 落定特效
                SectionLabel("落定特效")
                CardGroup {
                    OptionBar("落定特效", hint: "抽取揭晓时的庆祝粒子氛围") {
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
                        .frame(maxWidth: 160)
                    }

                    OptionBar("当前主题", hint: "当前轮次展示效果") {
                        HStack(spacing: 6) {
                            Image(systemName: model.celebrationTheme.symbol)
                                .foregroundStyle(Color.accentColor)
                            Text(model.celebrationTheme.title)
                                .font(.system(size: Type.body))
                                .foregroundStyle(.secondary)
                        }
                    }

                    OptionBar("强度", hint: "老款 Mac 或大屏投影建议选精简") {
                        Picker("强度", selection: model.binding(\.effectLevel)) {
                            ForEach(EffectLevel.allCases) { level in
                                Text(level.title).tag(level)
                            }
                        }
                        .pickerStyle(.menu)
                        .labelsHidden()
                        .frame(maxWidth: 160)
                    }

                    OptionBar("全工具落定特效", hint: "骰子、硬币、抽卡、颜色与猜拳获胜时同样触发粒子特效") {
                        Toggle("", isOn: model.binding(\.celebrationAllTools))
                            .toggleStyle(.switch)
                            .labelsHidden()
                    }
                }

                // MARK: 语音朗读
                SectionLabel("朗读")
                CardGroup {
                    OptionBar("点名后读出姓名", hint: "抽中后调用系统 TTS 语音直接播报") {
                        Toggle("", isOn: Binding(
                            get: { Speech.shared.enabled },
                            set: { Speech.shared.enabled = $0 }
                        ))
                        .toggleStyle(.switch)
                        .labelsHidden()
                    }

                    OptionBar("跟随系统朗读设置", hint: "与 VoiceOver 同款语音和语速") {
                        Toggle("", isOn: Binding(
                            get: { Speech.shared.followsSystemVoice },
                            set: { Speech.shared.followsSystemVoice = $0 }
                        ))
                        .toggleStyle(.switch)
                        .labelsHidden()
                    }

                    OptionBar("语音角色", hint: "系统已下载的中文语音包") {
                        Picker("语音", selection: Binding(
                            get: { Speech.shared.voiceIdentifier ?? "" },
                            set: { Speech.shared.voiceIdentifier = $0.isEmpty ? nil : $0 }
                        )) {
                            Text("自动（挑质量最高的）").tag("")
                            ForEach(Speech.shared.voices, id: \.identifier) { v in
                                Text("\(Speech.displayName(v)) · \(v.language) · \(Speech.qualityLabel(v))").tag(v.identifier)
                            }
                        }
                        .pickerStyle(.menu)
                        .labelsHidden()
                        .frame(maxWidth: 200)
                        .disabled(Speech.shared.followsSystemVoice)
                    }

                    OptionBar("当前使用") {
                        HStack(spacing: 10) {
                            Text(Speech.shared.currentVoiceDescription)
                                .font(.system(size: Type.caption))
                                .foregroundStyle(.secondary)
                            Button("重新扫描") { Speech.shared.rescanVoices() }
                                .controlSize(.small)
                                .help("刚在系统设置里下载完语音的话，点这里立刻生效")
                        }
                    }

                    if !Speech.hasHighQualityVoice {
                        Bar {
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundStyle(.orange)
                                    .font(.system(size: 13))
                                Text("当前为「紧凑」档语音（机械感明显）。想要更自然，可在「系统设置 → 辅助功能 → 朗读内容」中下载增强语音，点「重新扫描」即可启用。注：Siri 的声音被系统锁给 Apple 自家应用。")
                                    .font(.system(size: Type.caption))
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }

                    OptionBar("朗读语速", hint: "当前 \(String(format: "%.2f", Speech.shared.rate))") {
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
                }

                // MARK: 名单管理
                SectionLabel("名单来源")
                CardGroup {
                    if model.hasClasses {
                        OptionBar("当前名单", hint: "\(model.activeClasses.count) 个班级 · 共 \(model.activeClasses.reduce(0) { $0 + $1.count }) 人") {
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
                            OptionBar(cls.title, hint: "\(cls.resolvedGroupTitle) · 共 \(model.names(of: cls.id).count) 人 · 已抽 \(model.drawnCount(of: cls.id)) 人") {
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
                        OptionBar("暂未导入名单", hint: "支持 .randomroster / .json 导入，也可直接新建班级") {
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

                // MARK: 数据重置
                SectionLabel("数据管理")
                CardGroup {
                    OptionBar("重置点名进度", hint: "清空所有班级当前的已抽记录") {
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

                    OptionBar("历史总账", hint: "已记录 \(model.history.count) 条历史数据") {
                        Button("清空历史记录（含点名统计）", role: .destructive) {
                            confirmClearHistory()
                        }
                        .controlSize(.small)
                        .disabled(model.history.isEmpty)
                    }

                    if !model.rosterOverrides.isEmpty {
                        OptionBar("还原名单", hint: "放弃本机手动微调的姓名") {
                            Button("清除名单的手动微调", role: .destructive) {
                                model.rosterOverrides = [:]
                                model.rosterNumberOverrides = [:]
                                model.persist()
                            }
                            .controlSize(.small)
                        }
                    }
                }

                // MARK: 关于
                SectionLabel("关于")
                CardGroup {
                    OptionBar("Random 课堂点名器") {
                        Text(appVersion)
                            .font(.system(size: Type.caption))
                            .foregroundStyle(.secondary)
                    }
                    OptionBar("版权所有") {
                        Text(copyright)
                            .font(.system(size: Type.caption))
                            .foregroundStyle(.secondary)
                    }
                    OptionBar("数据存储") {
                        Text("全本地离线存储 · 隐私安全")
                            .font(.system(size: Type.caption))
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer(minLength: 12)
            }
            .macPagePadding()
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

    private var currentSoundName: String {
        SoundTheme.resolve(model.soundStyle)?.title ?? "每次随机"
    }

    private var appVersion: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "3.1"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "34"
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
                Text("一行一人，支持「学号 姓名」或纯姓名。当前 \(count) 人。")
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
