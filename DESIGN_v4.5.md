# Design System: Random 4.5 — Apple Liquid Glass Flagship

## 1. Visual Theme & Atmosphere
A flagship **macOS 26 Tahoe Liquid Glass** classroom instrument. Translucent layered glass surfaces float effortlessly over a serene luminous studio canvas (light mode) or deep midnight sapphire-charcoal glass (dark mode). The interface strips away cluttered nested boxes so the **Centerpiece Classroom Stage** commands 70%+ of the viewport — unmistakable from the back row of a 50-student classroom and breathtaking on a Retina MacBook display.

- **Density:** Art Gallery Airy (`3/10`) on the main stage & website hero; Daily App Balanced (`5/10`) in the floating glass sidebar & tool dock.
- **Variance:** Offset Asymmetric (`7/10`) — floating inset translucent sidebar + generous centerpiece stage + floating bottom glass control dock; asymmetric editorial Bento on the product website.
- **Motion:** Fluid Apple Spring Physics (`7/10`) — refractive light sheen on glass rims, tactile scale-and-settle pop on student reveal, smooth morph between full window, floating capsule, and 44pt orb.

## 2. Color Palette & Roles
- **Luminous Mist Canvas** (`#F4F6FA` light / `#0D1017` dark) — Ambient backdrop with an ultra-subtle cool-daylight radial bloom (`rgba(0,122,255,0.06)`).
- **Liquid Glass Surface** (`rgba(255,255,255,0.72)` light / `rgba(28,32,42,0.68)` dark, `backdrop-filter: blur(28px) saturate(180%)`) — Floating inset sidebar, bottom control dock, floating capsule.
- **Specular Glass Rim** (`rgba(255,255,255,0.85)` top highlight / `rgba(17,24,39,0.08)` outer hairline) — Crisp refractive 1px edge that gives Liquid Glass its signature physical depth.
- **Obsidian Ink** (`#14161D` light / `#F4F6FA` dark) — Primary headlines and picked student names (never pure `#000000`).
- **Secondary Mist** (`#5E6472` light / `#969EAE` dark) — Subtle metadata, class counts, keyboard shortcut hints.
- **Apple System Blue** (`#007AFF` light / `#0A84FF` dark) — Singular calibrated brand accent for the primary Draw CTA, active class selection, progress rings, and picked student number highlight.
- **Warm Status Amber** (`#E08A1E`) / **Success Emerald** (`#1E9E5A`) — Used sparingly only for live indicator dots and completion states.

## 3. Typography Rules
- **Display / Picked Student Name:** `SF Pro Display` / `Outfit` + `Source Han Sans CN` — Bold `800`, tight tracking (`-0.03em`), dramatic centerpiece scale (`clamp(48px, 6vw, 88px)`).
- **Student Number & Timers:** `SF Mono` / `JetBrains Mono` with `tabular-nums` — razor-sharp digit alignment during rolling animation.
- **Body & Controls:** `SF Pro Text` / `PingFang SC`, `14px` base, crisp legibility.
- **Banned:** `Inter`, generic serifs, neon purple gradients, pure `#000000`.

## 4. Key Structural Innovations (v4.5 Overhaul)
1. **Floating Inset Liquid Glass Sidebar (macOS 26 Tahoe Style):** Detached 12px from window edges with `20px` rounded corners, translucent frosted material, specular top border, clean class list with mini circular progress rings (`12/50`), and compact collapsible tool switcher.
2. **Uncluttered Centerpiece Stage:** Eliminates heavy framed boxes around the picked result. The picked student (`08 号` in System Blue + `林知夏` in monumental crisp Charcoal Ink) floats cleanly in the center of the luminous stage with a delicate concentric glass ring aura.
3. **Floating Liquid Glass Control Dock:** A single sculptural pill dock hovering cleanly 20px above the bottom edge of the stage — houses count segmented pill (`1 | 2 | 3 | 5`), primary sculpted Liquid Glass Blue CTA (`开始点名 ⌘↩`), `请假重抽`, `拓展大屏`, and `悬浮窗 ⇧⌘F`.
4. **Apple-Keynote Product Website (`renqiaoyi.cn/random/`):** Full-bleed luminous hero with tilted Liquid Glass macOS App showcase, asymmetric editorial Bento showcasing the 4 flagship pillars (Liquid Glass 悬浮胶囊 · 双屏大屏同步 · 12 合一课堂工具 · `.randomroster` 跨端名册), zero fake statistics, zero AI cliché copy.
