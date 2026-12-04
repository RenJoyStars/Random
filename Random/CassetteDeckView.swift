import SwiftUI

// MARK: - Random 4.0 实体磁带机点名引擎（Cassette Deck · MK IV）
//
// 浅色：经典暖银阳极氧化铝机身 + 深灰透视磁带盒 + 国际橙卷轴与主键
// 深色：全黑专业录音座（Pro Studio Deck）+ 琥珀橙/信号绿发光仪表

/// 精密十字沉头金属螺丝
struct CassetteScrew: View {
    @Environment(\.colorScheme) private var scheme
    var size: CGFloat = 10

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: scheme == .dark
                            ? [Color.white.opacity(0.18), Color.black.opacity(0.65)]
                            : [Color.white.opacity(0.85), Color.black.opacity(0.24)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            Circle()
                .strokeBorder(Color.black.opacity(scheme == .dark ? 0.55 : 0.22), lineWidth: 0.6)
            // 十字槽
            Rectangle()
                .fill(Color.black.opacity(scheme == .dark ? 0.65 : 0.35))
                .frame(width: size * 0.54, height: max(1, size * 0.14))
                .rotationEffect(.degrees(35))
            Rectangle()
                .fill(Color.black.opacity(scheme == .dark ? 0.65 : 0.35))
                .frame(width: size * 0.54, height: max(1, size * 0.14))
                .rotationEffect(.degrees(125))
        }
        .frame(width: size, height: size)
    }
}

/// 12 段 LED 实时 VU 电平光条（滚动时高频律动，待机微光）
struct CassetteVUMeter: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let active: Bool
    let pulse: Int

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !active || reduceMotion)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            let level: Int = {
                if !active { return 0 }
                if reduceMotion { return 7 }
                let wave = 0.52 + 0.34 * sin(t * 17.3) + 0.18 * cos(t * 29.1)
                return max(2, min(12, Int((wave * 12).rounded())))
            }()

            HStack(spacing: 3) {
                ForEach(0..<12, id: \.self) { i in
                    let lit = i < level
                    let segColor: Color = i >= 10
                        ? Tactile.signalOrange
                        : (i >= 7 ? Color(red: 0.28, green: 0.68, blue: 1.0) : Tactile.ledGreen)

                    RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                        .fill(lit ? segColor : (scheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.08)))
                        .frame(width: 5, height: 11)
                }
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 4)
            .background(Color.black.opacity(scheme == .dark ? 0.55 : 0.12),
                        in: RoundedRectangle(cornerRadius: 5, style: .continuous))
        }
    }
}

/// 6 齿精密磁带卷轴：磁带缠绕厚度随进度真实增减，滚动时高速飞转、落定惯性刹车
struct CassetteReel: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// 磁带在该轴上的缠绕比例（0.0 = 几乎空轴，1.0 = 满轴）
    let fillRatio: Double
    /// 是否正在高速放带滚动
    let spinning: Bool
    /// 旋转方向（1 或 -1）
    var direction: Double = 1.0
    /// 外壳直径
    var diameter: CGFloat = 76
    /// 核心高亮色（Apple 系统蓝）
    var hubTint: Color = Tactile.signalOrange

    @State private var angle: Double = 0
    @State private var speed: Double = 0
    @State private var lastTick: Date = .now

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: reduceMotion || (!spinning && speed < 4))) { ctx in
            let clamped = min(1.0, max(0.0, fillRatio))
            let tapeMin = diameter * 0.56
            let tapeMax = diameter * 0.96
            let tapeDiameter = tapeMin + (tapeMax - tapeMin) * clamped
            let hubDiameter = diameter * 0.48

            ZStack {
                // 磁带缠绕盘（深棕黑磁带纹理 + 同心细圈）
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color(red: 0.16, green: 0.13, blue: 0.12),
                                Color(red: 0.08, green: 0.07, blue: 0.07)
                            ],
                            center: .center,
                            startRadius: hubDiameter * 0.45,
                            endRadius: tapeDiameter * 0.5
                        )
                    )
                    .frame(width: tapeDiameter, height: tapeDiameter)
                    .overlay {
                        Circle()
                            .strokeBorder(Color.white.opacity(0.07), lineWidth: 0.8)
                    }
                    .overlay {
                        Circle()
                            .strokeBorder(Color.black.opacity(0.45), lineWidth: 1.5)
                            .padding(tapeDiameter * 0.12)
                    }
                    .animation(.spring(response: 0.45, dampingFraction: 0.82), value: clamped)

                // 6 齿旋转齿轮轴心
                ZStack {
                    // 轴心外圈
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Color(white: 0.94), Color(white: 0.78)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: hubDiameter, height: hubDiameter)
                        .overlay {
                            Circle().strokeBorder(Color.black.opacity(0.28), lineWidth: 1)
                        }

                    // 6 个驱动齿牙
                    ForEach(0..<6, id: \.self) { i in
                        RoundedRectangle(cornerRadius: 1.2)
                            .fill(i % 2 == 0 ? hubTint : Color(white: 0.22))
                            .frame(width: hubDiameter * 0.13, height: hubDiameter * 0.22)
                            .offset(y: -hubDiameter * 0.29)
                            .rotationEffect(.degrees(Double(i) * 60))
                    }

                    // 中心孔洞
                    Circle()
                        .fill(Color(red: 0.07, green: 0.08, blue: 0.10))
                        .frame(width: hubDiameter * 0.36, height: hubDiameter * 0.36)
                        .overlay {
                            Circle().strokeBorder(Color.white.opacity(0.18), lineWidth: 0.8)
                        }
                }
                .rotationEffect(.degrees(angle))
            }
            .frame(width: diameter, height: diameter)
            .onChange(of: ctx.date) { _, now in
                let dt = min(0.05, max(0.0, now.timeIntervalSince(lastTick)))
                lastTick = now
                let target = spinning ? 520.0 : 0.0
                // 启动快速加速，停止带真实机械惯性刹车
                let rate = spinning ? 10.0 : 4.2
                speed += (target - speed) * min(1.0, dt * rate)
                if !spinning && speed < 3.5 { speed = 0 }
                if speed > 0 {
                    angle = (angle + speed * dt * direction).truncatingRemainder(dividingBy: 360)
                }
            }
        }
        .onChange(of: spinning) { _, isOn in
            if isOn {
                lastTick = .now
                speed = max(speed, 160)
            }
        }
    }
}

/// 嵌入式机械四位里程表（如 `03 / 53`）
struct MechanicalOdometer: View {
    let drawn: Int
    let total: Int

    var body: some View {
        HStack(spacing: 4) {
            Text(String(format: "%02d", drawn))
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundStyle(Tactile.signalOrange)
                .contentTransition(.numericText())
            Text("/")
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundStyle(Color.white.opacity(0.42))
            Text(String(format: "%02d", total))
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundStyle(Color.white.opacity(0.88))
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background {
            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .fill(Color(red: 0.08, green: 0.09, blue: 0.11))
                .overlay {
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.14), lineWidth: 0.7)
                }
        }
        .fixedSize(horizontal: true, vertical: false)
    }
}

/// 实体物理机械琴键（Transport Key）：用于 ▶ 点名 / ◀◀ 撤销 / ↻ 重抽 / ■ 清零
struct CassetteTransportKey: View {
    @Environment(\.colorScheme) private var scheme
    let title: String
    let symbol: String
    var prominent: Bool = false
    var disabled: Bool = false
    var shortcut: KeyboardShortcut? = nil
    let action: () -> Void

    @State private var hovering = false

    var body: some View {
        let btn = Button(action: action) {
            HStack(spacing: 7) {
                Image(systemName: symbol)
                    .font(.system(size: prominent ? 15 : 13, weight: .bold))
                    // 光学对齐：播放三角形视觉重心偏左，向右微调 1pt（better-ui）
                    .offset(x: symbol == "play.fill" ? 1 : 0)
                    .contentTransition(.symbolEffect(.replace))
                Text(title)
                    .font(.system(size: prominent ? 15 : 12, weight: .bold))
                    .lineLimit(1)
            }
            .padding(.leading, prominent ? 22 : 12)
            .padding(.trailing, prominent ? 24 : 14)
            .padding(.vertical, prominent ? 11 : 9)
            .frame(minWidth: prominent ? 148 : 74)
            .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        }
        .buttonStyle(TransportKeyStyle(prominent: prominent, disabled: disabled, hovering: hovering))
        .onHover { hovering = $0 }
        .disabled(disabled)

        if let shortcut {
            btn.keyboardShortcut(shortcut)
        } else {
            btn
        }
    }

    private struct TransportKeyStyle: ButtonStyle {
        @Environment(\.colorScheme) private var scheme
        let prominent: Bool
        let disabled: Bool
        let hovering: Bool

        func makeBody(configuration: Configuration) -> some View {
            let pressed = configuration.isPressed && !disabled
            let shape = RoundedRectangle(cornerRadius: 9, style: .continuous)

            let fgColor: Color = {
                if disabled { return Color.secondary.opacity(0.55) }
                if prominent { return .white }
                return Color.primary
            }()

            let lipColor: Color = {
                if prominent { return Tactile.signalOrangeLip }
                return scheme == .dark ? Color.black.opacity(0.85) : Color(red: 0.68, green: 0.66, blue: 0.61)
            }()

            let faceGradient: LinearGradient = {
                if disabled {
                    return LinearGradient(
                        colors: [Tactile.recess(scheme), Tactile.recess(scheme)],
                        startPoint: .top, endPoint: .bottom
                    )
                }
                if prominent {
                    return LinearGradient(
                        colors: [Tactile.signalOrangeTop, Tactile.signalOrangeDeep],
                        startPoint: .top, endPoint: .bottom
                    )
                }
                return scheme == .dark
                    ? LinearGradient(colors: [Color(red: 0.22, green: 0.23, blue: 0.26), Color(red: 0.16, green: 0.17, blue: 0.20)], startPoint: .top, endPoint: .bottom)
                    : LinearGradient(colors: [Color(red: 0.98, green: 0.97, blue: 0.95), Color(red: 0.89, green: 0.87, blue: 0.83)], startPoint: .top, endPoint: .bottom)
            }()

            configuration.label
                .foregroundStyle(fgColor)
                .background {
                    ZStack {
                        if !disabled {
                            shape
                                .fill(lipColor)
                                .offset(y: pressed ? 1 : 3.5)
                        }
                        shape
                            .fill(faceGradient)
                            .overlay {
                                shape.strokeBorder(
                                    LinearGradient(
                                        colors: [
                                            Color.white.opacity(disabled ? 0.12 : (prominent ? 0.52 : (scheme == .dark ? 0.16 : 0.92))),
                                            Color.black.opacity(disabled ? 0.08 : 0.22)
                                        ],
                                        startPoint: .top, endPoint: .bottom
                                    ),
                                    lineWidth: 1
                                )
                            }
                    }
                    .shadow(color: prominent && !disabled
                            ? Tactile.signalOrange.opacity(pressed ? 0.15 : 0.32)
                            : Color.black.opacity(disabled ? 0 : (pressed ? 0.08 : 0.16)),
                            radius: pressed ? 3 : 8, x: 0, y: pressed ? 1 : 5)
                }
                .offset(y: pressed ? 2.0 : 0)
                .scaleEffect(pressed ? 0.96 : (hovering && !disabled ? 1.012 : 1.0))
                .animation(.easeOut(duration: 0.15), value: pressed)
                .animation(.easeOut(duration: 0.14), value: hovering)
        }
    }
}

// MARK: - 实体磁带盒舞台核心（主窗口与拓展屏大屏共用）

struct CassetteTapeStage: View {
    @Environment(AppModel.self) private var model
    @Environment(\.colorScheme) private var scheme

    /// 放大倍率（主窗口用 `model.effectiveStageScale`，拓展屏大屏用 `model.externalStageScale`）
    var scale: Double = 1.0
    /// 是否大屏模式（拓展屏大屏放大卷轴与字号）
    var isExternalStage: Bool = false

    private var drawnCount: Int { Set(model.drawn).count }
    private var totalCount: Int { max(1, model.classCount) }
    private var progress: Double { Double(drawnCount) / Double(totalCount) }
    private var multi: Bool { model.pickResults.count > 1 }
    private var displayNumbers: String {
        model.pickResults.map { model.fmtNo($0) }.joined(separator: " · ")
    }

    var body: some View {
        let deckShape = RoundedRectangle(cornerRadius: isExternalStage ? 26 : 22, style: .continuous)
        let reelDiameter: CGFloat = isExternalStage ? 104 * scale : 74

        VStack(spacing: isExternalStage ? 18 : 14) {
            // ── 顶部机身铭牌与 VU 电平仪 ──────────────────────────────
            HStack(spacing: 10) {
                CassetteScrew(size: isExternalStage ? 12 : 9)
                HStack(spacing: 6) {
                    TactileLED(state: model.pickRolling ? .active : (model.pickResults.isEmpty ? .off : .done),
                               size: isExternalStage ? 8 : 6)
                    Text("RANDOM DECK · 4.1")
                        .font(.system(size: isExternalStage ? 13 : 10, weight: .semibold, design: .monospaced))
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 8)

                CassetteVUMeter(active: model.pickRolling, pulse: model.celebration)

                MechanicalOdometer(drawn: drawnCount, total: model.classCount)

                CassetteScrew(size: isExternalStage ? 12 : 9)
            }

            // ── 磁带仓凹槽 + 内部班级磁带盒（严格同心圆角：外 22 → 仓 14 → 盒 8） ──
            ZStack {
                RoundedRectangle(cornerRadius: isExternalStage ? 18 : 14, style: .continuous)
                    .fill(Tactile.recess(scheme))
                    .overlay {
                        RoundedRectangle(cornerRadius: isExternalStage ? 18 : 14, style: .continuous)
                            .strokeBorder(Tactile.recessStroke(scheme), lineWidth: 1)
                    }

                cassetteBody(reelDiameter: reelDiameter)
                    .id(model.classID)
                    .transition(.asymmetric(
                        insertion: .move(edge: .top).combined(with: .opacity),
                        removal: .move(edge: .top).combined(with: .opacity)
                    ))
                    .padding(isExternalStage ? 10 : 6)
            }
            .clipped()
            .animation(.spring(duration: 0.30, bounce: 0.0), value: model.classID)

            // ── 底部磁带进度微槽 + 播报字幕 ────────────────────────────
            VStack(spacing: 8) {
                ThinProgressBar(
                    progress: progress,
                    tint: progress >= 1.0 ? Tactile.ledGreen : Tactile.signalOrange,
                    height: isExternalStage ? 7 : 5
                )

                HStack {
                    CassetteScrew(size: isExternalStage ? 11 : 8)
                    Spacer()
                    Text(model.pickMessage)
                        .font(.system(size: isExternalStage ? Type.title : Type.body, weight: .medium))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                    Spacer()
                    CassetteScrew(size: isExternalStage ? 11 : 8)
                }
            }
        }
        .padding(.horizontal, isExternalStage ? 28 : 18)
        .padding(.vertical, isExternalStage ? 22 : 16)
        .background {
            ZStack {
                // 阳极氧化铝机身主壳（浅色暖银铝 / 深色专业黑铝）
                deckShape
                    .fill(
                        LinearGradient(
                            colors: scheme == .dark
                                ? [Color(red: 0.15, green: 0.16, blue: 0.19), Color(red: 0.095, green: 0.10, blue: 0.125)]
                                : [Color(red: 0.945, green: 0.937, blue: 0.914), Color(red: 0.875, green: 0.863, blue: 0.832)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .shadow(color: Color.black.opacity(scheme == .dark ? 0.55 : 0.14),
                            radius: isExternalStage ? 30 : 18, x: 0, y: isExternalStage ? 14 : 8)
                    .shadow(color: Color.black.opacity(scheme == .dark ? 0.30 : 0.06),
                            radius: 2, x: 0, y: 1)
            }
        }
        .overlay {
            deckShape.strokeBorder(Tactile.bevelStroke(scheme), lineWidth: 1.2)
        }
    }

    // MARK: 班级专属磁带本体

    private func cassetteBody(reelDiameter: CGFloat) -> some View {
        let shellShape = RoundedRectangle(cornerRadius: isExternalStage ? 14 : 11, style: .continuous)

        return VStack(spacing: isExternalStage ? 14 : 10) {
            // 1. 经典复古磁带顶部纸质贴纸条
            HStack(spacing: 10) {
                Text("SIDE A")
                    .font(.system(size: isExternalStage ? 13 : 10, weight: .black, design: .monospaced))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Tactile.signalOrange, in: RoundedRectangle(cornerRadius: 4, style: .continuous))

                Text(model.title(of: model.classID))
                    .font(.system(size: isExternalStage ? 18 : 14, weight: .bold))
                    .foregroundStyle(scheme == .dark ? Color.white : Color(red: 0.13, green: 0.14, blue: 0.16))

                if let fairBadge = model.fairPickBadge(for: model.pickResults) {
                    Text(fairBadge)
                        .font(.system(size: isExternalStage ? 12 : 10, weight: .semibold))
                        .foregroundStyle(Tactile.signalOrange)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(Tactile.signalOrange.opacity(0.14), in: Capsule())
                }

                Spacer(minLength: 4)

                Text("C-\(model.classCount)")
                    .font(.system(size: isExternalStage ? 15 : 12, weight: .bold, design: .monospaced))
                    .foregroundStyle(scheme == .dark ? Color.white.opacity(0.65) : Color.black.opacity(0.55))
            }
            .padding(.horizontal, isExternalStage ? 16 : 12)
            .padding(.vertical, isExternalStage ? 10 : 7)
            .background {
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(scheme == .dark
                          ? Color(red: 0.16, green: 0.17, blue: 0.20)
                          : Color(red: 0.965, green: 0.953, blue: 0.918))
                    .overlay(alignment: .bottom) {
                        Rectangle()
                            .fill(Tactile.signalOrange)
                            .frame(height: 2.5)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
            }

            // 2. 透明亚克力观测窗：左卷轴 + 中央主显舞台 + 右卷轴
            ZStack {
                // 深色亚克力仓底
                RoundedRectangle(cornerRadius: isExternalStage ? 14 : 10, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(red: 0.09, green: 0.10, blue: 0.12), Color(red: 0.05, green: 0.055, blue: 0.07)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: isExternalStage ? 14 : 10, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.12), lineWidth: 0.8)
                    }

                // 背景两只旋转齿轮卷轴（左右两侧，5~10 人群抽时自动淡化避让曲目表）
                HStack {
                    CassetteReel(
                        fillRatio: max(0.12, 1.0 - progress),
                        spinning: model.pickRolling,
                        direction: 1.0,
                        diameter: reelDiameter,
                        hubTint: Tactile.signalOrange
                    )
                    Spacer()
                    CassetteReel(
                        fillRatio: max(0.12, progress),
                        spinning: model.pickRolling,
                        direction: 1.0,
                        diameter: reelDiameter,
                        hubTint: Tactile.signalOrange
                    )
                }
                .padding(.horizontal, isExternalStage ? 26 : 16)
                .opacity(model.pickResults.count >= 5 ? 0.22 : 0.92)

                // 中央高对比度结果显示屏
                tapeWindowCenterContent
                    .padding(.horizontal, model.pickResults.count >= 5 ? 14 : (reelDiameter + 18))
                    .padding(.vertical, isExternalStage ? 20 : 14)

                // 亚克力玻璃斜角高光反光层（纯装饰，不挡交互）
                LinearGradient(
                    colors: [Color.white.opacity(0.08), .clear, .clear, Color.white.opacity(0.03)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .clipShape(RoundedRectangle(cornerRadius: isExternalStage ? 14 : 10, style: .continuous))
                .allowsHitTesting(false)
            }
            .frame(minHeight: isExternalStage ? 250 : 156)

            // 3. 磁带底部标志性梯形磁头压带槽装饰条
            HStack(spacing: 14) {
                Circle().fill(Color.black.opacity(0.55)).frame(width: 8, height: 8)
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color.black.opacity(0.45))
                    .frame(width: 24, height: 6)
                Spacer()
                Text(model.pickRolling ? "▶ PLAYING TAPE…" : "READY · \(model.pickRemaining) REMAINING")
                    .font(.system(size: isExternalStage ? 11 : 9, weight: .bold, design: .monospaced))
                    .tracking(1.0)
                    .foregroundStyle(model.pickRolling ? Tactile.signalOrange : Color.white.opacity(0.42))
                Spacer()
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color.black.opacity(0.45))
                    .frame(width: 24, height: 6)
                Circle().fill(Color.black.opacity(0.55)).frame(width: 8, height: 8)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 5)
            .background(Color.black.opacity(0.28), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
        }
        .padding(isExternalStage ? 16 : 12)
        .background {
            shellShape
                .fill(
                    LinearGradient(
                        colors: scheme == .dark
                            ? [Color(red: 0.12, green: 0.13, blue: 0.155), Color(red: 0.08, green: 0.085, blue: 0.10)]
                            : [Color(red: 0.21, green: 0.225, blue: 0.255), Color(red: 0.145, green: 0.155, blue: 0.18)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .shadow(color: Color.black.opacity(0.35), radius: 10, x: 0, y: 4)
        }
        .overlay {
            shellShape.strokeBorder(
                LinearGradient(
                    colors: [Color.white.opacity(0.18), Color.black.opacity(0.55)],
                    startPoint: .top, endPoint: .bottom
                ),
                lineWidth: 1
            )
        }
    }

    // MARK: 透明视窗中央结果（支持 1~4 人大字 + 5~10 人曲目表）

    @ViewBuilder
    private var tapeWindowCenterContent: some View {
        if model.pickResults.isEmpty {
            VStack(spacing: 6) {
                Image(systemName: "play.circle")
                    .font(.system(size: isExternalStage ? 34 : 24, weight: .light))
                    .foregroundStyle(Tactile.signalOrange.opacity(0.85))
                Text(model.classCount == 0 ? "尚未导入班级磁带" : "按 ▶ 点名放带")
                    .font(.system(size: isExternalStage ? 20 : 14, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.82))
                if model.classCount > 0 {
                    Text("A 面剩余 \(model.pickRemaining) 人待播")
                        .font(.system(size: isExternalStage ? 14 : 11, design: .monospaced))
                        .foregroundStyle(Color.white.opacity(0.45))
                }
            }
        } else if model.pickResults.count >= 5 {
            // 5~10 人群抽：磁带 A 面曲目表（Tracklist）网格
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: isExternalStage ? 148 : 112), spacing: 8)],
                spacing: 8
            ) {
                ForEach(model.pickResults, id: \.self) { no in
                    VStack(spacing: 2) {
                        if model.pickDisplayPrimary == .number {
                            Text(model.fmtNo(no))
                                .font(.system(size: (isExternalStage ? 24 : 18) * scale, weight: .bold, design: .monospaced))
                                .foregroundStyle(Tactile.signalOrange)
                            Text(model.name(no: no) ?? model.fmtNo(no))
                                .font(.system(size: (isExternalStage ? 18 : 14) * scale, weight: .semibold))
                                .foregroundStyle(Color.white)
                                .lineLimit(1)
                        } else {
                            Text(model.name(no: no) ?? model.fmtNo(no))
                                .font(.system(size: (isExternalStage ? 22 : 17) * scale, weight: .bold))
                                .foregroundStyle(Color.white)
                                .lineLimit(1)
                            Text("\(model.fmtNo(no)) 号")
                                .font(.system(size: (isExternalStage ? 15 : 12) * scale, weight: .semibold, design: .monospaced))
                                .foregroundStyle(Tactile.signalOrange)
                        }
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .frame(maxWidth: .infinity)
                    .background(Color.white.opacity(0.08),
                                in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.14), lineWidth: 0.6)
                    }
                }
            }
            .resultPop(model.celebration)
        } else if model.pickDisplayPrimary == .name && !model.pickedNames.isEmpty {
            // 姓名为主：大字白光姓名 + 国际橙学号
            let mainSize: CGFloat = {
                if isExternalStage {
                    return (model.pickResults.count >= 3 ? 48 : (multi ? 68 : 96)) * scale
                }
                return (model.pickResults.count >= 3 ? 34 : (multi ? 48 : 72)) * scale
            }()
            VStack(spacing: isExternalStage ? 10 : 6) {
                RollingNumber(text: model.pickedNames.joined(separator: "  "),
                              size: mainSize,
                              tint: .white)
                    .shadow(color: Color.white.opacity(0.18), radius: 8)
                    .resultPop(model.celebration)

                RollingNames(text: "\(model.pickResults.map { model.fmtNo($0) }.joined(separator: " · ")) 号",
                             size: (isExternalStage ? 26 : 18) * scale,
                             tint: Tactile.signalOrange)
            }
        } else {
            // 学号为主（默认）：大字高对比度发光学号 + 国际橙「号」+ 醒目姓名
            let numSize: CGFloat = {
                if isExternalStage {
                    return (model.pickResults.count >= 3 ? 54 : (multi ? 78 : 114)) * scale
                }
                return (model.pickResults.count >= 3 ? 42 : (multi ? 58 : 88)) * scale
            }()
            VStack(spacing: isExternalStage ? 10 : 4) {
                HStack(alignment: .bottom, spacing: 5) {
                    RollingNumber(text: displayNumbers, size: numSize, tint: .white)
                        .shadow(color: Color.white.opacity(0.20), radius: 8)
                    if !multi {
                        Text("号")
                            .font(.system(size: numSize * 0.28, weight: .bold, design: .rounded))
                            .foregroundStyle(Tactile.signalOrange)
                            .padding(.bottom, numSize * 0.16)
                    }
                }
                .resultPop(model.celebration)

                if !model.pickedNames.isEmpty {
                    RollingNames(text: model.pickedNames.joined(separator: "、"),
                                 size: (isExternalStage ? 30 : 21) * scale,
                                 tint: Tactile.signalOrange)
                }
            }
        }
    }
}
