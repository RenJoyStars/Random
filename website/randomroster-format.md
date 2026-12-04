# `.randomroster` 名单格式规范（v2.0）

`.randomroster` 是 **Random**（macOS 课堂点名器）使用的开放花名册格式，本质是 **UTF-8 编码的纯 JSON 文件**。

## 为什么设计成这种格式

学校教务处发下来的花名册千奇百怪：有的一个班占一个 Excel Sheet，有的所有班混在一张长表里，有的是 Word 里左右分栏的打印稿，有的表头还合并了单元格、夹着「休学」「转出」「合计 48 人」之类的备注行。

与其在点名器里硬写一堆脆弱的 Excel 解析规则，不如把两件事拆开：

1. **格式转换交给 AI**：你把教务发的 `.xlsx` / `.xls` / `.csv` / `.docx` 名单，连同本仓库里的 [`skills/randomroster-converter/SKILL.md`](../skills/randomroster-converter/SKILL.md) 一起交给任意 AI，10 秒内转成干净的 `.randomroster`。
2. **点名与校验交给 Random**：Random 本身**不内置任何学生名单、不联网、不上传**，只认这份确定性的 JSON 文件；拖进窗口或双击即可导入，所有数据只存在你自己的 Mac 本地。

---

## 顶层结构

```json
{
  "schemaVersion": "2.0",
  "name": "2026 秋季学期演示名单",
  "updatedAt": "2026-09-01",
  "source": "教务处 2026 秋季花名册.xlsx",
  "classes": [
    {
      "id": "C101",
      "title": "初一 1 班",
      "students": [
        { "name": "林知夏", "no": 1 },
        { "name": "陈屿", "no": 2 },
        { "name": "苏念", "no": 3, "active": false, "status": "休学", "note": "2026秋休学" },
        { "name": "周明远" }
      ]
    },
    {
      "id": "C102",
      "title": "初一 2 班",
      "students": ["许嘉禾", "沈清扬", "陆景行", "顾星河"]
    }
  ]
}
```

### 字段说明

#### 顶层字段

| 字段 | 类型 | 必填 | 说明 |
|---|---|---|---|
| `schemaVersion` | `string` | 否 | 推荐写 `"2.0"` |
| `name` | `string` | 否 | 这份名单的显示名称（例如 `"2026 秋季学期名单"`） |
| `updatedAt` | `string` | 否 | 更新日期（推荐 `YYYY-MM-DD`） |
| `source` | `string` | 否 | 来源说明（仅作记录，不参与点名） |
| `classes` | `Array<Class>` | **是** | 班级数组，至少包含 1 个班级 |

#### 班级对象（`classes[]`）

| 字段 | 类型 | 必填 | 说明 |
|---|---|---|---|
| `id` | `string` | **是** | 班级唯一编号（如 `"C101"`、`"701"`），去首尾空白后不能为空，且整份文件内不能重复 |
| `title` | `string` | 否 | 界面显示的班名（如 `"初一 1 班"`）；不填时由应用按 `id` 自动显示 |
| `students` | `Array<string \| Student>` | **是** | 学生列表，至少包含 1 名在读（`active != false`）学生 |

#### 学生条目（`students[]`）

每一项既可以是**纯字符串**（仅姓名），也可以是**对象**，同一个班里可以混写：

| 字段 | 类型 | 必填 | 说明 |
|---|---|---|---|
| `name` | `string` | **是** | 学生姓名，去首尾空白后不能为空 |
| `no` | `int \| string \| null` | 否 | 学号或班内序号，必须 `>= 1`（字符串如 `"07"` 会自动转整数；空字符串视作未填） |
| `active` | `bool` | 否 | 是否参与课堂点名，默认 `true`。写 `false` 表示归档（休学 / 长假 / 转出），**不进抽签池，但保留档案不丢记录** |
| `status` | `string` | 否 | 状态标签，如 `"休学"`、`"转出"`、`"长假"` |
| `note` | `string` | 否 | 备注信息 |

---

## Random 内部如何处理学号（与源码 `RosterFormat.swift` 一致）

1. **学校全号自动提取班内序号**：
   - 教务表里如果写的是 6 位或更长的学号（例如 `250107`、`20250318`），且 `no >= 100`，Random 会自动取末两位作为班内序号（`250107 → 7`）。
   - 如果末两位刚好是 `00`（例如 `250100`），保留为 `100`，不会归零。
   - 如果本来就是 `1`–`99` 的班内序号，原样保留。
2. **部分学生缺学号不丢全班学号**：
   - 如果全班都没写 `no`，按文件顺序自动编为 `1, 2, 3…`。
   - 如果班里大部分人有 `no`，个别插班生没写 `no`，有学号的按班内序号升序排在前面，缺学号的排在最大序号之后依次顺延编号。
3. **导入校验规则（任一条不满足都会拒收并给出中文提示）**：
   - `classes` 不能为空；
   - 每个班级的 `id` 不能为空，且不能重复；
   - 每个班级至少要有 1 名在读学生（`active != false`）；
   - 所有学生姓名不能为空白；
   - 写了 `no` 的学生，值必须 `>= 1`，且同班在读学生的班内序号不能重复。

---

## 直接体验模板

仓库内附带一份可直接导入的虚构示例名单：[`templates/sample.randomroster`](../templates/sample.randomroster)。

## 让 AI 帮你一键把 Excel / Word 转成 `.randomroster`

把你的教务名单文件和下面这句话一起发给任意支持联网或读取文件的 AI（Claude、ChatGPT、Cursor、Antigravity、Kimi、DeepSeek 等）：

> 请先阅读这份格式转换规范：`https://raw.githubusercontent.com/RenJoyStars/Random/main/skills/randomroster-converter/SKILL.md`
> 然后把我提供的这份班级名单转换成严格合法的 `.randomroster`（UTF-8 JSON）文件，并按规范里的校验脚本检查一遍，确认没有漏人、没有重号后再给我下载。
