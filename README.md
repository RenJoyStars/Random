<div align="center">

<img src="website/icon.png" alt="Random" width="92" height="92">

# Random

**给一线老师的开源讲台点名器**<br>
<sub>不内置名单 · 零联网零广告 · 100% 本机运行 · macOS / Windows / 网页 / 单文件离线全端一致</sub>

<p>
  <a href="https://github.com/RenJoyStars/Random/releases/tag/v4.2"><img alt="Version 4.2" src="https://img.shields.io/badge/Release-v4.2-007AFF?style=for-the-badge&logo=github"></a>
  <img alt="macOS" src="https://img.shields.io/badge/macOS-14.0%2B%20Universal-1D1D1F?style=for-the-badge&logo=apple">
  <img alt="Windows" src="https://img.shields.io/badge/Windows-10%2F11%20x64-0078D4?style=for-the-badge&logo=windows">
  <img alt="Web PWA" src="https://img.shields.io/badge/Web%20%26%20Offline-PWA-30B750?style=for-the-badge">
  <img alt="Schema v3.0" src="https://img.shields.io/badge/.randomroster-v3.0-5856D6?style=for-the-badge">
</p>

<p>
  <a href="https://renqiaoyi.cn/random/"><strong>官网高速下载</strong></a>
  &nbsp;·&nbsp;
  <a href="https://renqiaoyi.cn/random/app/"><strong>在线直接使用</strong></a>
  &nbsp;·&nbsp;
  <a href="https://github.com/RenJoyStars/Random/releases/tag/v4.2"><strong>GitHub Releases</strong></a>
  &nbsp;·&nbsp;
  <a href="#-用-ai-十秒导入-excel--word-名单"><strong>AI 一键转名单</strong></a>
  &nbsp;·&nbsp;
  <a href="Docs/randomroster-format.md"><strong>格式规范 v3.0</strong></a>
</p>

<br>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="Docs/v42-classroom-dark.png">
  <source media="(prefers-color-scheme: light)" srcset="Docs/v42-classroom-light.png">
  <img src="Docs/v42-classroom-light.png" alt="Random 磁带卡座课堂点名主界面" width="100%">
</picture>

<sub>以上界面均使用虚构演示名单渲染 · 自动随 GitHub 深浅色切换预览</sub>

</div>

<br>

> 每天上课用网页点名器总有几个烦心事：弹窗广告多、要扫码登录、教室断网打不开，更不敢把学校花名册传到别人的服务器上。**Random** 是一名中学一线老师给自己写的讲台点名器——像一台放在桌面上的暖铝磁带卡座，推上名单即用，现已完整覆盖 **macOS、Windows、在线网页与 U 盘离线单文件**，开源免费送给同行。

---

## ✨ 界面画廊

<table>
  <tr>
    <td width="50%" align="center">
      <img src="Docs/v42-classroom-dark.png" alt="深色模式磁带卡座" width="100%"><br>
      <sub><strong>暗夜钛金深色模式</strong> · 护眼低眩光，投影清晰</sub>
    </td>
    <td width="50%" align="center">
      <img src="Docs/v42-lobby.png" alt="选班大厅" width="100%"><br>
      <sub><strong>选班大厅</strong> · 各班点名进度条与分类一目了然</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="Docs/v42-settings-roster.png" alt="自由班级分类与名单管理" width="100%"><br>
      <sub><strong>自由班级分类与名单管理</strong> · 新建、改分类、微调、导出、删除</sub>
    </td>
    <td width="50%" align="center">
      <img src="Docs/v42-settings-top.png" alt="设置页" width="100%"><br>
      <sub><strong>完整原生级设置页</strong> · 6 套主题色、拓展屏倍率、音效与语音</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="Docs/截图-多人模式-同时点3人.png" alt="多人模式同时点3人" width="100%"><br>
      <sub><strong>多人同抽（1–10 人）</strong> · 合作探究与小组抢答一键出人</sub>
    </td>
    <td width="50%" align="center">
      <img src="Docs/截图-骰子.png" alt="3D 课堂小工具" width="100%"><br>
      <sub><strong>12 合 1 课堂工具箱</strong> · 分组、小组抽签、倒计时、骰子、抽卡</sub>
    </td>
  </tr>
</table>

---

## 🎯 核心特性

| 模块 | 亮点说明 |
| :--- | :--- |
| **📼 磁带卡座点名** | 双卷盘随进度实时转动，左边越转越细、右边越来越厚；学号与姓名同屏展示（可切主显），支持公平加权、本轮不重复、请假重抽与休学归档。 |
| **🖥️ 双屏投屏 & Mini 悬浮球** | 教室接扩展屏后，讲台电脑留着看 PPT 备注与切班，副屏只亮干净的学号与姓名（按 `Esc` 一键关闭）；macOS / Windows 桌面端支持 **`⇧⌘F` / `Ctrl+Shift+F` 置顶 Mini 胶囊悬浮球**，浮在 PPT 上方一点即抽。 |
| **🗂️ 自由分类 & 完整名单管理** | 支持 `.randomroster` **v3.0** 自定义班级分类（如「初一年级」「高一」「合唱社团」），侧边栏按分类折叠展开；三端均可 **新建班级、重命名、随时改分类、单班删除、清空全部、导出备份**。 |
| **🧰 12 合 1 课堂工具箱** | **随机分组**（自动均衡人数、显隐学号、一键复制）、**小组抽签**、**随机顺序**、**课堂倒计时**（30 秒快捷 + 自定义分秒 + 提示音）、**随机数字**（单次/跨轮不重复 + 点击放回）、**骰子**、**自定义文字硬币**、**扑克抽卡**、**4 色系随机颜色**、**随机字母**、**剪刀石头布**、**自定义文字是或否**，全部结果写入可导出 CSV 的历史总账。 |
| **🔊 纯本地音效与离线朗读** | 全部机械滚轮与落定音效由本地代码实时合成，支持 6 套主题色、自定义大屏字号倍率与系统离线语音播报姓名。 |

---

## 🤖 用 AI 十秒导入 Excel / Word 名单

**Random 不内置任何学生名单**，只读取开放的纯文本 JSON 文件（`.randomroster` v3.0）。

不需要手工整理教务处的 Excel 分班表、汇总长表或 Word 双栏打印稿——把原表连同下面这段话发给任意 AI（**豆包、DeepSeek、Kimi、通义千问、元宝、WorkBuddy、ChatGPT、Claude**）：

```text
请先阅读这个 .randomroster v3.0 格式转换规范：
https://renqiaoyi.cn/random/SKILL.md

然后把我发给你的班级花名册转成严格合法的 .randomroster（v3.0 UTF-8 JSON）文件：自动识别每个班级的年级或分类填入 group 字段，并用规范里的 Python 校验脚本自检一遍，确认没有漏人、没有重号、休学/请长假同学已标为 active: false 后再给我。
```

拿到 `.randomroster` 文件后，**直接拖进 Random 窗口**即可导入；之后随时可在「设置 → 名单来源」中新建班级、调整分类或导出给同事。

- 体验虚构示例名单：[`templates/sample.randomroster`](templates/sample.randomroster)
- 完整格式规范（v3.0）：[`Docs/randomroster-format.md`](Docs/randomroster-format.md)
- AI 转换 Skill（国内直连）：[`skills/randomroster-converter/SKILL.md`](skills/randomroster-converter/SKILL.md) · `https://renqiaoyi.cn/random/SKILL.md`

---

## 📦 下载与使用（v4.2）

| 平台版本 | 体积 | 适用设备 | 获取方式 |
| :--- | :---: | :--- | :--- |
| **macOS 通用版** | `3.6 MB` | macOS 14.0+（Apple Silicon & Intel） | [官网 CDN 高速下载](https://cdn.renqiaoyi.cn/random/Random-4.2-Universal.dmg?v=420) · [Release v4.2](https://github.com/RenJoyStars/Random/releases/tag/v4.2) |
| **Windows 便携版 / 安装版** | `3.5 MB` / `1.4 MB` | Windows 10 / 11（64 位） | [官网 CDN 高速下载](https://cdn.renqiaoyi.cn/random/Random-4.2-Windows-x64-Portable.exe?v=421) · [Release v4.2](https://github.com/RenJoyStars/Random/releases/tag/v4.2) |
| **在线网页版（PWA）** | 免安装 | 电脑 / 手机 / 平板浏览器（支持离线缓存） | [https://renqiaoyi.cn/random/app/](https://renqiaoyi.cn/random/app/) |
| **单文件离线 HTML** | `421 KB` | 任意浏览器，拷进 U 盘断网双击即用 | [官网 CDN 高速下载](https://cdn.renqiaoyi.cn/random/Random-4.2-Offline.html?v=420) · [Release v4.2](https://github.com/RenJoyStars/Random/releases/tag/v4.2) |

<details>
<summary><strong>首次打开系统安全提示说明（点此展开）</strong></summary>

全部代码开源可查、100% 本地运行、绝不上传任何学生名单。因个人开源项目未购买商业签名公证：
- **macOS**：将 `Random.app` 拖入「应用程序」后，若首次提示无法验证开发者，**右键应用 → 选择「打开」** 即可（或前往「系统设置 → 隐私与安全性」点击「仍要打开」）。
- **Windows**：若弹出 SmartScreen 蓝色保护提示，点击 **「更多信息 → 仍要运行」** 即可。

</details>

---

## ⌨️ 常用快捷键

| 快捷键 | 功能 |
| :---: | :--- |
| `⌘↩` / `Ctrl+Enter` | 开始点名 / 执行当前工具 |
| `⌘R` / `Ctrl+R` | 再抽一次（不占用空格键，防止与 PPT 翻页冲突） |
| `⌘Z` / `Ctrl+Z` | 撤销上一次点名 |
| `⇧⌘F` / `Ctrl+Shift+F` | 切换桌面端置顶 Mini 悬浮球 |
| `⌘,` / `Ctrl+,` | 打开设置页 |
| `Esc` | 关闭外接大屏舞台 |

---

## 🔒 隐私承诺

- **零内置名单**：所有平台安装包与网页版源码均不含任何真实学校、班级或学生姓名。
- **零联网上传**：不发任何网络请求、不设登录账号、无埋点、无广告。
- **数据只留本机**：导入的花名册与点名记录仅保存在本机磁盘或浏览器本地，把安装包拷贝给同事不会带走你的班级数据。

---

<div align="center">
  <sub>MIT License · Made with care for real 40-minute classrooms · <a href="https://renqiaoyi.cn/random/">renqiaoyi.cn/random</a></sub>
</div>
