<p align="center">
  <img src="website/icon.png" alt="Random" width="76" height="76">
</p>

<h1 align="center">Random</h1>

<p align="center">
  <strong>为真实课堂而生的开源抽签仪器</strong><br>
  <sub>零广告 · 纯离线 · 教室双屏同步 · macOS / Windows / 在线网页 / 离线单页全端通用</sub>
</p>

<p align="center">
  <img alt="macOS" src="https://img.shields.io/badge/macOS-Universal-1D1D1F?style=flat-square">
  <img alt="Windows" src="https://img.shields.io/badge/Windows-Portable-0071E3?style=flat-square">
  <img alt="Web" src="https://img.shields.io/badge/Web%20%26%20Offline-PWA-6E6E73?style=flat-square">
  <img alt="License" src="https://img.shields.io/badge/License-MIT-6E6E73?style=flat-square">
</p>

<p align="center">
  <a href="https://renqiaoyi.cn/random/">官网下载</a>
  &nbsp;·&nbsp;
  <a href="https://renqiaoyi.cn/random/app/">在线使用</a>
  &nbsp;·&nbsp;
  <a href="https://github.com/RenJoyStars/Random/releases/latest">Releases</a>
  &nbsp;·&nbsp;
  <a href="Docs/randomroster-format.md">名册规范</a>
</p>

<p align="center">
  <img src="Docs/v46-lobby-hero.png" alt="Random macOS 主界面" width="88%">
</p>

---

## 核心特性

| 模块 | 说明 |
| :--- | :--- |
| **无边界主舞台** | 原生 Apple Liquid Glass 极简舞台，学号与姓名居中纵排，支持公平点名、本轮不重复与单人/多人抽取 |
| **教室双屏同步** | 讲台控制端与投影大屏实时分离，超大字号同步揭晓，支持浮层快显与常驻大屏 |
| **悬浮胶囊** | 讲课时按 `⇧⌘F` 收起为毛玻璃悬浮胶囊，支持边缘磁吸与 `44pt` 迷你进度球折叠 |
| **12 合一工具台** | 内置班级点名、随机分组、随机顺序、抽小组/声部、倒计时、随机数、骰子、硬币、抽卡、颜色、字母、猜拳与是或否 |
| **跨端统一名册** | 纯本地存储，不内置任何学生名单；标准 `.randomroster` 文件在 macOS、Windows、在线版与离线单页间无缝通用 |

## 快速开始

- **直接使用**：访问 [官网下载页](https://renqiaoyi.cn/random/#download) 获取 macOS 通用版 / Windows 便携版 / 纯离线单页，或直接打开 [在线网页版](https://renqiaoyi.cn/random/app/)。
- **从源码构建（macOS）**：使用 Xcode 打开 `Random.xcodeproj`，选择 `Random` Scheme 编译运行。
- **从源码构建（Windows）**：进入 `pc/src-tauri` 执行 `cargo tauri build`。

## 开源协议

本项目基于 [MIT License](LICENSE) 开源。
