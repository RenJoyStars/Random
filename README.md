<p align="center">
  <img src="website/icon.png" alt="Random 图标" width="96" height="96">
</p>

<h1 align="center">Random</h1>

<p align="center">
  <strong>一名中学教师写给自己的 Mac 课堂点名器</strong><br>
  原生 macOS 应用 · 不内置名单 · 零广告 · 完全离线
</p>

<p align="center">
  <img alt="Platform" src="https://img.shields.io/badge/macOS-14.0%2B-007AFF?style=flat-square">
  <img alt="Arch" src="https://img.shields.io/badge/芯片-Apple%20Silicon%20%26%20Intel-34C759?style=flat-square">
  <img alt="Version" src="https://img.shields.io/badge/版本-4.1-5856D6?style=flat-square">
  <img alt="Privacy" src="https://img.shields.io/badge/隐私-100%25%20本地离线-1D1D1F?style=flat-square">
</p>

<p align="center">
  <a href="https://renqiaoyi.cn/random/">官网与下载</a> ·
  <a href="#用-ai-十秒导入-excel--word-名单">AI 一键转名单</a> ·
  <a href="Docs/randomroster-format.md">名单格式原理</a> ·
  <a href="templates/sample.randomroster">示例模板</a> ·
  <a href="skills/randomroster-converter/SKILL.md">AI 转换 Skill</a>
</p>

---

每天上课用网页点名器总有几个烦心事：弹窗广告多、要登录、教室断网就打不开，更不敢把学校花名册传到别人的服务器上。**Random** 是我给自己写的一台装在讲台 MacBook 上的单机课堂点名器——界面克制、上手即用，每天 40 分钟的课里真实在用。

## 界面预览

<sub>以下界面均使用虚构示例名单渲染，软件本身不内置任何学生数据。</sub>

| 课堂点名 · 磁带卡座（浅色） | 课堂点名 · 深色模式 |
| :---: | :---: |
| ![课堂浅色](Docs/截图-课堂-浅色.png) | ![课堂深色](Docs/截图-课堂-彩带-深色.png) |

| 同时点多人 | 附带课堂小工具 |
| :---: | :---: |
| ![多人模式](Docs/截图-多人模式-同时点3人.png) | ![骰子](Docs/截图-骰子.png) |

---

## 核心功能

### 1. 磁带卡座式课堂点名
- **进度一眼看清**：左右双卷盘同步转动，左边磁带越转越细、右边越来越厚，这一轮还剩多少人没点过不用数。
- **学号与姓名同屏**：默认大字显示学号、下方紧跟姓名，支持一键切换「姓名为主」；支持单人或一次点 1–10 人。
- **请假重抽与休学归档**：点到请假同学顺手重抽一次；休学或请长假的同学在名单里标成归档，不进点名池但保留档案。
- **多班独立记账**：每个班像一盘独立的磁带，已抽记录关机重启也在；底部自动列出被点次数最少的同学，避免一学期老点那几个人。

### 2. 双屏外接舞台，不抢讲台 PPT
- 教室连上投影仪或希沃大屏开启扩展屏后，老师在自己的 Mac 屏幕上切班、点名、看 PPT 备注；外接大屏只弹出干净的学号和姓名，不露电脑桌面，也不会把其他班的名单露出来。

### 3. 顺手的 12 合 1 课堂小工具
不用临时切浏览器找网页工具，侧边栏里一应俱全：
- **随机分组**：洗牌后轮流发牌，各组人数最多差 1 人，结果一键复制发班级群。
- **随机顺序**：小组展示、上台发言排顺序，支持原地切换班级。
- **课堂倒计时**：小组讨论、限时练习倒计时。
- **不重复抽号 / 骰子 / 硬币 / 抽卡 / 随机颜色 / 随机字母 / 剪刀石头布 / 是或否**。
- **历史记录**：完整记录每次点名与分组，支持一键导出 CSV（Excel 打开不乱码）。

### 4. 离线音效与点名朗读
- 点名落定后可自动调用 macOS 系统离线语音念出同学姓名，免联网、免权限；静音开关一键随时关闭。

---

## 用 AI 十秒导入 Excel / Word 名单

**Random 不内置任何学生名单**，只读取开放的纯文本 JSON 文件（`.randomroster`）。

学校发的花名册五花八门（Excel 分班表、汇总长表、Word 左右双栏打印稿等），不需要手动整理——直接把教务原表和下面这段话一起发给任意 AI（ChatGPT、Claude、Kimi、DeepSeek、Cursor、Antigravity 等）：

```text
请先阅读这个 .randomroster 格式转换规范：
https://raw.githubusercontent.com/RenJoyStars/Random/main/skills/randomroster-converter/SKILL.md

然后把我发给你的班级花名册转成严格合法的 .randomroster（UTF-8 JSON）文件，并用规范里的 Python 校验脚本自检一遍，确认没有漏人、没有重号、休学/请长假同学已标为 active: false 后再给我。
```

拿到 `.randomroster` 文件后，**双击文件或直接拖进 Random 窗口**即可完成导入。

- 想先体验效果？下载这份虚构示例名单直接拖进软件：[`templates/sample.randomroster`](templates/sample.randomroster)
- 想了解完整格式原理与字段说明：[`Docs/randomroster-format.md`](Docs/randomroster-format.md)
- 给 AI / Agent 读取的完整转换技能：[`skills/randomroster-converter/SKILL.md`](skills/randomroster-converter/SKILL.md)

---

## 隐私说明

- **零内置数据**：安装包内不含任何学校、班级或学生姓名。
- **零联网**：不发网络请求、不设登录账号、无任何统计或广告。
- **只存本机**：导入的名单和点名记录只保存在你自己的 Mac 本地；把软件拷给同事不会带走你的班级名单。

---

## 常用快捷键

| 快捷键 | 作用 |
| :---: | --- |
| `⌘↩` | 点名 / 执行当前工具 |
| `⌘R` | 再抽一次（不占空格键） |
| `⌘1` – `⌘9` | 快速切换前 9 个班 |
| `⌘Z` | 撤销上一次点名 |
| `⇧⌘M` | 一键静音 / 开启音效 |
| `⌘,` | 打开设置 |

---

## 下载与首次打开

- 前往官网下载 **macOS 通用版（支持 Apple Silicon 与 Intel 芯片）**：[https://renqiaoyi.cn/random/](https://renqiaoyi.cn/random/)
- **首次打开说明**：这是个人老师自用开源作品，未购买苹果开发者公证。将 `Random.app` 拖入「应用程序」后，若首次双击提示“无法验证开发者”，**右键点击应用 → 选择「打开」**，或在终端运行一次：

```bash
xattr -cr /Applications/Random.app
```
