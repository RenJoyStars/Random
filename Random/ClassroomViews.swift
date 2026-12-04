import SwiftUI

// MARK: - 班级点名页（Random 4.0 实体磁带机重构版）
//
// 整页以一台实体磁带机（Cassette Deck · MK IV）为核心：
// - 上半部：阳极氧化机身 + 班级专属磁带仓 + 双齿轮物理卷轴 + 12 段 VU 电平仪 + 切班物理换带动画
// - 中部：经典录音机物理机械琴键排（▶ 点名 / ◀◀ 撤销 / ↻ 请假重抽 / ■ 清零）+ 物理拨片开关控制台
// - 下半部：本轮已播名单（点一下放回）与本学期被点最少名单

struct ClassroomView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.colorScheme) private var scheme

    private var drawnList: [Int] { model.drawn }
    private var hasPickedNames: Bool { !model.pickedNames.isEmpty }

    var body: some View {
        ScrollView {
            VStack(spacing: LayoutMetrics.pageSpacing) {
                // ── 1. 实体磁带机主舞台（含双卷轴、VU 电平、切班换带） ──
                CassetteTapeStage(scale: model.effectiveStageScale, isExternalStage: false)
                    .overlay {
                        SpotlightSweep(active: model.pickRolling)
                            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    }
                    .celebrationOverlay(model.celebration, radius: 20,
                                        theme: model.celebrationTheme, level: model.effectLevel)
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(hasPickedNames ? model.pickedNames.joined(separator: "、") : model.pickMessage)

                // ── 2. 主操作排（唯一实心蓝主按钮 + 轻量化辅助动作） ───────
                transportKeyRow

                // ── 3. 点名选项面板（全站统一 OptionGrid，等宽网格零挤压） ──
                OptionGrid(minColumnWidth: 206) {
                    OptionCell("每次抽取") {
                        HStack(spacing: 8) {
                            Button {
                                model.pickCount = max(1, model.pickCount - 1)
                            } label: {
                                Image(systemName: "minus")
                                    .font(.system(size: 11, weight: .semibold))
                                    .frame(width: 22, height: 22)
                                    .background(Tactile.recess(scheme), in: Circle())
                            }
                            .buttonStyle(.plain)
                            .disabled(model.pickCount <= 1)
                            .opacity(model.pickCount <= 1 ? 0.35 : 1)

                            Text("\(model.pickCount) 人")
                                .font(.system(size: Type.body, weight: .semibold))
                                .monospacedDigit()
                                .frame(minWidth: 34)
                                .contentTransition(.numericText())

                            Button {
                                model.pickCount = min(10, model.pickCount + 1)
                            } label: {
                                Image(systemName: "plus")
                                    .font(.system(size: 11, weight: .semibold))
                                    .frame(width: 22, height: 22)
                                    .background(Tactile.recess(scheme), in: Circle())
                            }
                            .buttonStyle(.plain)
                            .disabled(model.pickCount >= 10)
                            .opacity(model.pickCount >= 10 ? 0.35 : 1)
                        }
                    }

                    OptionCell("主显内容") {
                        InlineChoicePills(
                            options: PickDisplayPrimary.allCases.map { ($0.shortTitle, $0) },
                            selection: model.binding(\.pickDisplayPrimary)
                        )
                    }
                    .help("姓名与学号始终同时展示，可切换放大突出学号或姓名")

                    OptionCell("公平点名") {
                        Toggle("", isOn: model.binding(\.fairPick))
                            .toggleStyle(.switch)
                            .labelsHidden()
                            .controlSize(.small)
                    }
                    .help("被点次数较少的同学优先被抽到")

                    OptionCell("本轮不重复") {
                        Toggle("", isOn: model.binding(\.noRepeat))
                            .toggleStyle(.switch)
                            .labelsHidden()
                            .controlSize(.small)
                    }
                    .help("点过的本轮不再点")

                    OptionCell("学号补零") {
                        Toggle("", isOn: model.binding(\.padZero))
                            .toggleStyle(.switch)
                            .labelsHidden()
                            .controlSize(.small)
                    }
                    .help("7 号显示为 07")
                }

                // ── 3. 本轮已播记录（点一下放回磁带池） ──────────────────
                Bar {
                    VStack(alignment: .leading, spacing: 9) {
                        HStack(spacing: 6) {
                            TactileLED(state: drawnList.isEmpty ? .off : .active, size: 6)
                            Text("本轮已播（\(drawnList.count) / \(model.classCount)）")
                                .font(.system(size: Type.footnote, weight: .semibold))
                                .foregroundStyle(.secondary)
                            Spacer()
                            if !drawnList.isEmpty {
                                Text("点击姓名放回本轮")
                                    .font(.system(size: Type.caption))
                                    .foregroundStyle(.tertiary)
                            }
                        }

                        if drawnList.isEmpty {
                            EmptyRecords(text: "磁带尚未播放，按下 ▶ 点名开始本轮")
                        } else {
                            FlowGrid(items: drawnList, spacing: 6, minimum: 112) { n in
                                RecordChip(
                                    text: model.fmtNo(n),
                                    sub: model.name(no: n)
                                ) {
                                    withAnimation(.snappy(duration: 0.2)) { model.release(n) }
                                }
                            }
                        }
                    }
                }

                // ── 4. 本学期被点最少（下一轮优先关照） ──────────────────
                Bar {
                    VStack(alignment: .leading, spacing: 9) {
                        HStack(spacing: 6) {
                            TactileLED(state: model.fairPick ? .done : .off, size: 6)
                            Text("被点得最少（下一轮优先关照）")
                                .font(.system(size: Type.footnote, weight: .semibold))
                                .foregroundStyle(.secondary)
                        }

                        if model.history.isEmpty {
                            Text("根据本学期点名历史自动统计，点名后此处将动态列出被点最少的同学，清空历史可重置。")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        } else if model.classCount == 0 {
                            Text("还没有名单").font(.caption).foregroundStyle(.tertiary)
                        } else {
                            FlowGrid(items: model.leastPicked(of: model.classID, limit: 6),
                                     spacing: 8, minimum: 136) { stat in
                                PickStatChip(no: model.fmtNo(stat.no),
                                             name: stat.name,
                                             count: stat.count)
                            }
                        }
                    }
                }

                Spacer(minLength: 4)
            }
            .macPagePadding()
        }
        .background(Color.clear)
    }

    // MARK: 实体机械琴键排（▶ 点名 / ◀◀ 撤销 / ↻ 请假重抽 / ■ 清零）

    private var transportKeyRow: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 10) {
                playKey
                Divider().frame(height: 24)
                undoKey
                skipKey
                resetKey
            }
            .frame(maxWidth: .infinity)

            VStack(spacing: 10) {
                playKey
                HStack(spacing: 10) {
                    undoKey
                    skipKey
                    resetKey
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var playKey: some View {
        CassetteTransportKey(
            title: model.pickRolling ? "放带中…" : "点名",
            symbol: model.pickRolling ? "waveform" : "play.fill",
            prominent: true,
            disabled: model.pickRolling || model.classCount == 0,
            shortcut: .defaultAction
        ) {
            model.drawPick()
        }
    }

    private var undoKey: some View {
        CassetteTransportKey(
            title: "撤销",
            symbol: "backward.fill",
            disabled: model.pickRolling || !model.canUndo
        ) {
            model.undoPick()
        }
        .help("倒带：撤销上一次点名（⌘Z）")
    }

    private var skipKey: some View {
        CassetteTransportKey(
            title: "请假重抽",
            symbol: "arrow.triangle.2.circlepath",
            disabled: model.pickRolling || !model.canUndo || model.pickResults.isEmpty
        ) {
            model.skipAndRedraw()
        }
        .help("撤销刚才抽中的同学并立刻补抽（不计入已抽与点名统计）")
    }

    private var resetKey: some View {
        CassetteTransportKey(
            title: "清零",
            symbol: "stop.fill",
            disabled: model.pickRolling || drawnList.isEmpty
        ) {
            model.resetPick()
        }
        .help("将本班磁带倒回起点，清空本轮已抽记录")
    }
}

/// 「被点次数」小胶囊：0 次用国际橙标出来 —— 那才是老师真正要留意的人。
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
