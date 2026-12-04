<p align="center">
  <img src="website/icon.png" alt="Random 图标" width="96" height="96">
</p>

<h1 align="center">Random</h1>

<p align="center">
  <strong>中学一线老师写的开源课堂点名器</strong><br>
  支持 macOS · Windows · 在线网页版 · 本地单文件离线版
</p>

<p align="center">
  <img alt="macOS" src="https://img.shields.io/badge/macOS-14.0%2B%20通用版-007AFF?style=flat-square">
  <img alt="Windows" src="https://img.shields.io/badge/Windows-10%2F11%20便携版-0078D4?style=flat-square">
  <img alt="Web" src="https://img.shields.io/badge/网页版-电脑%2F手机%2F平板-34C759?style=flat-square">
  <img alt="Version" src="https://img.shields.io/badge/版本-4.1-5856D6?style=flat-square">
  <img alt="Privacy" src="https://img.shields.io/badge/隐私-100%25%20本地离线-1D1D1F?style=flat-square">
</p>

<p align="center">
  <a href="https://renqiaoyi.cn/random/">官网高速下载</a> ·
  <a href="https://renqiaoyi.cn/random/app/">在线直接使用</a> ·
  <a href="https://github.com/RenJoyStars/Random/releases/tag/v4.1">GitHub Releases</a> ·
  <a href="#用-ai-十秒导入-excel--word-名单">AI 一键转名单</a> ·
  <a href="Docs/randomroster-format.md">名单格式原理</a> ·
  <a href="skills/randomroster-converter/SKILL.md">AI 转换 Skill</a>
</p>

---

每天上课用网页点名器总有几个烦心事：弹窗广告多、要扫码登录、教室断网就打不开，更不敢把学校花名册传到别人的服务器上。**Random** 是我给自己写的一台讲台课堂点名器——不内置名单、不联网、零广告，每天 40 分钟的课里真实在用，现已支持 **macOS、Windows 桌面端与全平台离线网页版**，免费开源送给同行。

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

### 2. 自动识别副屏，投屏也能安心点名
- 教室连上投影仪或希沃大屏开启扩展屏后，讲台电脑留着看 PPT 演讲者备注与切班操作；外接大屏只弹出干净的学号和姓名，不露桌面也不露其他班名单，按 `Esc` 可一键关闭大屏舞台。

### 3. 顺手的 12 合 1 课堂小工具
侧边栏内置日常上课高频工具，不用临时切浏览器到处找：
- **随机分组**：洗牌后轮流发牌，各组人数最多差 1 人，结果一键复制发班级群。
- **随机顺序**：小组展示、上台发言排顺序，支持原地切换班级。
- **课堂倒计时**：小组讨论、限时练习倒计时。
- **不重复抽号 / 骰子 / 硬币 / 抽卡 / 随机颜色 / 随机字母 / 剪刀石头布 / 是或否**。
- **历史记录**：完整留存每次点名与分组，支持一键导出 CSV（Excel 打开不乱码）。

### 4. 离线音效与点名朗读
- 全部音效由代码本地实时合成，点名落定后可调用系统离线语音念出姓名，免联网、免权限，随时一键静音。

---

## 用 AI 十秒导入 Excel / Word 名单

**Random 不内置任何学生名单**，只读取开放的纯文本 JSON 文件（`.randomroster`）。

学校发的花名册五花八门（Excel 分班表、汇总长表、Word 左右双栏打印稿等），不需要手工整理——直接把教务原表和下面这段指令一起发给任意 AI（**豆包、DeepSeek、Kimi、通义千问、元宝、WorkBuddy、ChatGPT、Claude** 等）：

```text
请先阅读这个 .randomroster 格式转换规范：
https://renqiaoyi.cn/random/SKILL.md

然后把我发给你的班级花名册转成严格合法的 .randomroster（UTF-8 JSON）文件，并用规范里的 Python 校验脚本自检一遍，确认没有漏人、没有重号、休学/请长假同学已标为 active: false 后再给我。
```

拿到 `.randomroster` 文件后，**直接拖进 Random 窗口**即可完成导入。

- 想先体验效果：下载虚构示例名单直接拖入 [`templates/sample.randomroster`](templates/sample.randomroster)
- 完整格式原理与字段说明：[`Docs/randomroster-format.md`](Docs/randomroster-format.md)
- 给 AI 读取的转换规范：[`skills/randomroster-converter/SKILL.md`](skills/randomroster-converter/SKILL.md)（国内直连：`https://renqiaoyi.cn/random/SKILL.md`）

---

## 下载与使用

| 版本 | 适用设备 | 获取方式 |
| --- | --- | --- |
| **macOS 通用版**（`3.4 MB`） | macOS 14.0+（Apple Silicon & Intel） | [官网高速下载](https://renqiaoyi.cn/random/) · [Release v4.1](https://github.com/RenJoyStars/Random/releases/tag/v4.1) |
| **Windows 便携版 / 安装版**（`3.4 MB` / `1.4 MB`） | Windows 10 / 11（64 位） | [官网高速下载](https://renqiaoyi.cn/random/) · [Release v4.1](https://github.com/RenJoyStars/Random/releases/tag/v4.1) |
| **在线网页版**（支持 PWA 离线） | 电脑 / 手机 / 平板浏览器免安装 | [https://renqiaoyi.cn/random/app/](https://renqiaoyi.cn/random/app/) |
| **本地网页离线版**（单文件 `608 KB`） | 任意电脑浏览器，拷进 U 盘断网双击即用 | [官网下载](https://renqiaoyi.cn/random/) · [Release v4.1](https://github.com/RenJoyStars/Random/releases/tag/v4.1) |

> **首次打开说明**：全部代码开源可查、100% 本地运行、绝不上传任何学生名单。因个人开源未购买商业代码签名公证：
> - **macOS**：拖进「应用程序」后若首次提示无法验证，**右键应用 → 选择「打开」** 即可；
> - **Windows**：若弹出 SmartScreen 蓝色保护提示，点击 **「更多信息 → 仍要运行」** 即可。

---

## 常用快捷键

| 快捷键 | 作用 |
| :---: | --- |
| `⌘↩` / `Ctrl+Enter` | 点名 / 执行当前工具 |
| `⌘R` / `Ctrl+R` | 再抽一次（不占空格键） |
| `⌘Z` / `Ctrl+Z` | 撤销上一次点名 |
| `Esc` | 关闭外接大屏舞台 |

---

## 隐私承诺

- **零内置名单**：所有平台安装包与网页版均不含任何学校、班级或学生姓名。
- **零联网**：不发网络请求、不设登录账号、无任何统计埋点或广告。
- **只存本机**：导入的名单和点名记录仅保存在你自己的电脑或浏览器本地，拷给同事不会带走你的班级名单。
