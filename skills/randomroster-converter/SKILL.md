---
name: randomroster-converter
description: 将教师提供的任意班级花名册（Excel .xlsx/.xls、CSV、Word .docx、PDF 表格或纯文本名单）准确转换为课堂点名器 Random（macOS / Windows / 网页版）使用的 .randomroster v3.0（UTF-8 JSON，含班级分类 group）文件，并执行确定性格式与人数校验。当用户说「把名单转成 randomroster」「导入 Random 点名器」「把 Excel/Word 花名册做成点名名单」时触发。
---

# Random `.randomroster` 名单转换技能（v3.0）

本技能用于帮助教师把学校教务处下发的任意格式花名册，无损转换为全平台课堂点名器 **Random**（macOS / Windows / 离线网页版通用）可直接导入的 `.randomroster`（v3.0 UTF-8 JSON）文件。

---

## 一、输出格式硬规矩（对照 `RosterFormat.swift`）

输出文件扩展名为 `.randomroster`，内容为 **UTF-8（无 BOM）合法 JSON**：

```json
{
  "schemaVersion": "3.0",
  "name": "2026 秋季学期花名册",
  "updatedAt": "2026-09-01",
  "source": "原始文件名",
  "classes": [
    {
      "id": "C101",
      "title": "初一 1 班",
      "group": "初一年级",
      "students": [
        { "name": "林知夏", "no": 1 },
        { "name": "陈屿", "no": 2 },
        { "name": "叶青岚", "no": 3, "active": false, "status": "休学", "note": "休学一学期" },
        { "name": "唐予安" }
      ]
    }
  ]
}
```

### 字段约束

1. **`classes`**（必填，非空数组）：
   - `id`（必填，字符串）：全文件唯一，去首尾空格后非空。推荐直接用班号（如 `"701"`、`"101"`、`"G1-1"`）。
   - `title`（选填，字符串）：界面上显示的班级全称（如 `"初一 1 班"`、`"高一(3)班"`）。
   - **`group`（v3.0 推荐填写，字符串）**：班级所属分类/年级，用于 Random 侧边栏折叠分组显示（例如 `"初一年级"`、`"高二年级"`、`"小学三年级"`、`"音乐社团"`）。请根据表头、Sheet 名、文件名或班号自动归纳填写；同一批班级请使用一致的分类名；导入后老师也可在 Random 内随时自由调整。
   - `students`（必填，数组）：每班至少有 1 名在读学生（`active != false`）。
2. **`students[]`**（支持字符串或对象，可混用）：
   - 仅姓名时可简写为 `"姓名"`；有学号或状态备注时写对象 `{ "name": "姓名", "no": 1 }`。
   - `name`（必填）：去首尾空格与不可见字符，**严禁改写或猜测生僻字**；中文姓名内部因对齐插入的空格（如 `"张  三"`）应合并为 `"张三"`，英文/少数民族姓名保留正常空格或间隔号 `·`。
   - `no`（选填，整数 `>= 1`）：支持班内序号（`1`–`99`）或学校全号（Random 会对 `>= 100` 的数字自动取末两位，末两位为 `00` 时保留 `100`）。**同班在读学生的班内序号绝不能重复**。
   - `active`（选填，布尔值，默认 `true`）：遇到原表标注「休学 / 转出 / 退学 / 长假 / 借读离校」的学生，**不要静默删除**，写成 `"active": false, "status": "休学"`（并在 `note` 记录原备注），这样既不进课堂抽签池，又方便老师核对总人数。

---

## 二、常见教务文件解析指南

### 1. Excel（`.xlsx` / `.xls`）与 CSV
优先用 Python（`openpyxl` / `xlrd` / `csv`）读取，自动判断以下 4 种常见排布：
- **形态 A · 一班一个 Sheet**：Sheet 名即班名（跳过「汇总」「总表」「封面」「目录」等非班级页，除非只有汇总表）。
- **形态 B · 多班汇总长表**：表内有「班级」列 + 「姓名」列（+ 可选「学号/序号」「备注/状态」列），按班级列分组。
- **形态 C · 单表分段标题行**：一张 Sheet 里上下分段，每段顶部有一行合并单元格写着「初一(1)班」「初一(2)班」。
- **形态 D · 左右多栏打印表**：为了省纸，一页里左右并排两套「序号 | 姓名 | 序号 | 姓名」，需识别重复表头列并拆成一列读取，**切忌漏掉右半边学生**。

### 2. Word（`.docx`）
优先用 `python-docx` 读取：
- 优先遍历 `doc.tables`（大部分教务花名册是 Word 表格，同样注意检测左右双栏/三栏重复表头）。
- 若表格为空，再遍历 `doc.paragraphs`，按班级标题行分段，支持顿号、逗号、空格、制表符、换行分隔的姓名列表。

### 3. 必做清洗动作
- 剔除表头行（「序号」「学号」「姓名」「性别」「备注」「签名」等）。
- 剔除尾部统计行（「合计」「总计」「共 48 人」「男生 XX 人」「制表人」「班主任」等）。
- 剔除纯空行、纯数字无姓名的空占位行。

---

## 三、交付前强制校验脚本

生成 `.randomroster` 后，务必运行以下校验逻辑（与 Random 客户端 `RosterFormat.swift` 100% 同源），确认 **0 报错** 再交付给用户，并向用户汇报：**总班级数、各班在读人数、归档（`active: false`）人数**，方便老师一眼核对是否漏人。

```python
import json, sys

def seat_no(raw: int) -> int:
    if raw < 100:
        return raw
    tail = raw % 100
    return 100 if tail == 0 else tail

def validate_randomroster(path: str):
    with open(path, "r", encoding="utf-8") as f:
        data = json.load(f)

    classes = data.get("classes")
    assert isinstance(classes, list) and len(classes) > 0, "classes 不能为空"

    seen_ids = set()
    summary = []
    for c in classes:
        cid = str(c.get("id", "")).strip()
        assert cid, "存在空的班级 id"
        assert cid not in seen_ids, f"班级 id 重复: {cid}"
        seen_ids.add(cid)

        students = c.get("students")
        assert isinstance(students, list), f"班级 {cid} 缺少 students 数组"

        active_count = 0
        archived_count = 0
        seen_seat = set()

        for s in students:
            if isinstance(s, str):
                name, no, active = s.strip(), None, True
            elif isinstance(s, dict):
                name = str(s.get("name", "")).strip()
                no = s.get("no", None)
                active = s.get("active", True)
                if active is None:
                    active = True
            else:
                raise AssertionError(f"班级 {cid} 存在非法学生项: {s}")

            assert name, f"班级 {cid} 存在空白姓名"
            if isinstance(no, str):
                no = no.strip()
                no = int(no) if no else None
            if no is not None:
                assert isinstance(no, int) and no >= 1, f"班级 {cid} 学号不合法: {no}"

            if active:
                active_count += 1
                if no is not None:
                    sn = seat_no(no)
                    assert sn not in seen_seat, f"班级 {cid} 班内序号重复: {sn}（原始 {no}）"
                    seen_seat.add(sn)
            else:
                archived_count += 1

        assert active_count > 0, f"班级 {cid} 没有在读学生"
        summary.append((cid, c.get("title") or cid, active_count, archived_count))

    print(f"校验通过：共 {len(summary)} 个班级")
    for cid, title, act, arc in summary:
        extra = f"（另有 {arc} 人归档）" if arc else ""
        print(f"  - {cid} | {title}: {act} 人{extra}")

if __name__ == "__main__":
    validate_randomroster(sys.argv[1])
```

## 四、隐私提醒

- 转换全程只在用户本地或用户主动选择的会话中完成；不要把包含真实学生姓名的 `.randomroster` 文件上传到公开仓库或公共图床。
