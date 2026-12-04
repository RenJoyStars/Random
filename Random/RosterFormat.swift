import Foundation

// MARK: - 规范名单格式（.randomroster）
//
// 这是 Random 读取「外部名单」用的标准格式，可分享给其他老师。
// 由 random-roster-import skill 把任意 Excel 自动转换而来，再由本 app 读取。
//
// 设计要点：
// - 纯 JSON，UTF-8，人可直接读写、便于排查。
// - 学生既可以是字符串（仅姓名），也可以是对象（带可选学号 no）。
//   不写学号时，Random 内部按 1、2、3… 顺序补。
// - 校验集中在 validate()，任何不合规都抛出带中文说明的错误。

struct RosterFormat: Codable {
    var schemaVersion: String? = nil
    var name: String?
    var updatedAt: String? = nil
    var source: String? = nil
    var classes: [RosterClassEntry]
}

struct RosterClassEntry: Codable {
    var id: String
    var title: String?
    var group: String? = nil
    var students: [RosterStudentEntry]
}

/// 单个学生：字符串（仅姓名）或对象（姓名 + 可选学号/在读状态/状态标签/备注）。
enum RosterStudentEntry: Codable {
    case name(String)
    case record(name: String, no: Int?, active: Bool? = nil, status: String? = nil, note: String? = nil)

    var nameValue: String {
        switch self {
        case .name(let s): return s
        case .record(let n, _, _, _, _): return n
        }
    }

    var noValue: Int? {
        switch self {
        case .name: return nil
        case .record(_, let no, _, _, _): return no
        }
    }

    /// 默认在读；仅显式写 `"active": false`（如休学/请长假）才退出课堂点名池。
    var isActive: Bool {
        switch self {
        case .name: return true
        case .record(_, _, let active, _, _): return active ?? true
        }
    }

    var statusValue: String? {
        switch self {
        case .name: return nil
        case .record(_, _, _, let status, _): return status
        }
    }

    var noteValue: String? {
        switch self {
        case .name: return nil
        case .record(_, _, _, _, let note): return note
        }
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if let s = try? c.decode(String.self) {
            self = .name(s)
            return
        }
        let obj = try c.decode(StudentObject.self)
        self = .record(name: obj.name, no: obj.no, active: obj.active,
                       status: obj.status, note: obj.note)
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        switch self {
        case .name(let s):
            try c.encode(s)
        case .record(let n, let no, let active, let status, let note):
            try c.encode(StudentObject(name: n, no: no, active: active,
                                       status: status, note: note))
        }
    }

    private struct StudentObject: Codable {
        var name: String
        var no: Int?
        var active: Bool?
        var status: String?
        var note: String?

        enum CodingKeys: String, CodingKey {
            case name, no, active, status, note
        }

        init(name: String, no: Int?, active: Bool?, status: String?, note: String?) {
            self.name = name
            self.no = no
            self.active = active
            self.status = status
            self.note = note
        }

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            name = try c.decode(String.self, forKey: .name)
            active = try c.decodeIfPresent(Bool.self, forKey: .active)
            status = try c.decodeIfPresent(String.self, forKey: .status)
            note = try c.decodeIfPresent(String.self, forKey: .note)
            if let intNo = try? c.decodeIfPresent(Int.self, forKey: .no) {
                no = intNo
            } else if let strNo = try c.decodeIfPresent(String.self, forKey: .no) {
                let trimmed = strNo.trimmingCharacters(in: .whitespacesAndNewlines)
                if trimmed.isEmpty {
                    no = nil
                } else if let parsed = Int(trimmed) {
                    no = parsed
                } else {
                    throw DecodingError.dataCorruptedError(
                        forKey: .no, in: c,
                        debugDescription: "学号「\(strNo)」不是有效数字"
                    )
                }
            } else {
                no = nil
            }
        }
    }
}

enum RosterError: LocalizedError {
    case emptyClasses
    case emptyClassID
    case duplicateClassID(String)
    case emptyStudents(String)
    case emptyName(String)
    case duplicateStudentNo(String, Int)
    case invalidStudentNo(String, Int)

    var errorDescription: String? {
        switch self {
        case .emptyClasses:        return "名单里至少要有一个班级"
        case .emptyClassID:        return "有班级的编号（id）为空"
        case .duplicateClassID(let id): return "班级编号重复：\(id)"
        case .emptyStudents(let id):   return "班级 \(id) 没有学生"
        case .emptyName(let id):       return "班级 \(id) 里有空白的姓名"
        case .duplicateStudentNo(let id, let no):
            return "班级 \(id) 里有重复的学号 \(no)，一个学号只能对应一个人"
        case .invalidStudentNo(let id, let no):
            return "班级 \(id) 里学号 \(no) 不合法，学号必须从 1 开始"
        }
    }
}

extension RosterFormat {

    /// 从文件 / 数据解析并校验。
    static func parse(_ data: Data) throws -> RosterFormat {
        let fmt = try JSONDecoder().decode(RosterFormat.self, from: data)
        try fmt.validate()
        return fmt
    }

    static func parse(url: URL) throws -> RosterFormat {
        let data = try Data(contentsOf: url)
        return try parse(data)
    }

    /// 规范校验：非空、班级 id 唯一、每班至少一人、姓名不能空白。
    func validate() throws {
        guard !classes.isEmpty else { throw RosterError.emptyClasses }
        var seen = Set<String>()
        for c in classes {
            let id = c.id.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !id.isEmpty else { throw RosterError.emptyClassID }
            guard !seen.contains(id) else { throw RosterError.duplicateClassID(id) }
            seen.insert(id)
            let activeStudents = c.students.filter(\.isActive)
            guard !activeStudents.isEmpty else { throw RosterError.emptyStudents(id) }
            for s in c.students {
                guard !s.nameValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                    throw RosterError.emptyName(id)
                }
                if let rawNo = s.noValue, rawNo < 1 {
                    throw RosterError.invalidStudentNo(id, rawNo)
                }
            }

            // 学号校验：对所有写了学号的在读学生检查唯一性（允许全班部分写学号）
            var seenNo = Set<Int>()
            for s in activeStudents {
                guard let rawNo = s.noValue else { continue }
                let seat = RosterFormat.seatNo(rawNo)
                guard seenNo.insert(seat).inserted else {
                    throw RosterError.duplicateStudentNo(id, seat)
                }
            }
        }
    }

    /// 学校学号 → 班内序号。
    /// 花名册里可能写 6 位全号（`240165`），也可能直接写班内序号（`65`），两种都接受。
    /// 若末两位恰好为 `00`（如 `240100`），保留为 100 而不归零。
    static func seatNo(_ raw: Int) -> Int {
        guard raw >= 100 else { return raw }
        let tail = raw % 100
        return tail == 0 ? 100 : tail
    }

    /// 转成 app 内部用的班级列表（去首尾空白，自动过滤 `active == false` 的归档生）。
    ///
    /// - 全班都没写 `no`：按文件顺序平铺，`numbers = nil`（兼容 v1 纯姓名名单）。
    /// - 只要有至少一人写了 `no`：有学号的按班内序号升序排在前面，未写学号的按文件原顺序
    ///   追加在末尾并从最大班内序号之后顺延编号，绝不因个别插班生缺学号而丢失全班学号。
    func toSchoolClasses() -> [ClassRoster.SchoolClass] {
        classes.map { entry in
            let id = entry.id.trimmingCharacters(in: .whitespacesAndNewlines)
            let rawGroup = entry.group?.trimmingCharacters(in: .whitespacesAndNewlines)
            let group = (rawGroup?.isEmpty == false) ? rawGroup : nil
            let activeStudents = entry.students.filter(\.isActive)
            let hasAnyNumber = activeStudents.contains { $0.noValue != nil }

            guard hasAnyNumber else {
                let names = activeStudents.map {
                    $0.nameValue.trimmingCharacters(in: .whitespacesAndNewlines)
                }
                return ClassRoster.SchoolClass(id: id, names: names,
                                               numbers: nil, titleOverride: entry.title, group: group)
            }

            let numbered = activeStudents
                .compactMap { s -> (seat: Int, raw: Int, name: String)? in
                    guard let raw = s.noValue else { return nil }
                    return (
                        seat: RosterFormat.seatNo(raw),
                        raw: raw,
                        name: s.nameValue.trimmingCharacters(in: .whitespacesAndNewlines)
                    )
                }
                .sorted { a, b in
                    a.seat == b.seat ? a.raw < b.raw : a.seat < b.seat
                }

            let unnumbered = activeStudents
                .filter { $0.noValue == nil }
                .map { $0.nameValue.trimmingCharacters(in: .whitespacesAndNewlines) }

            var names = numbered.map(\.name)
            var numbers = numbered.map(\.seat)
            var nextSeat = (numbers.max() ?? 0) + 1
            for name in unnumbered {
                names.append(name)
                numbers.append(nextSeat)
                nextSeat += 1
            }

            return ClassRoster.SchoolClass(id: id, names: names,
                                           numbers: numbers, titleOverride: entry.title, group: group)
        }
    }

    /// 由当前内存中的班级列表构造可导出的 `.randomroster` 结构（保留自定义分类与学号）。
    static func from(
        classes: [ClassRoster.SchoolClass],
        name: String?,
        namesProvider: (String) -> [String],
        numbersProvider: (String) -> [Int]?
    ) -> RosterFormat {
        let df = ISO8601DateFormatter()
        let entries: [RosterClassEntry] = classes.map { cls in
            let names = namesProvider(cls.id)
            let nums = numbersProvider(cls.id)
            let students: [RosterStudentEntry] = names.enumerated().map { idx, n in
                let seat = (nums != nil && idx < nums!.count) ? nums![idx] : (idx + 1)
                return .record(name: n, no: seat, active: true)
            }
            let cleanGroup = cls.group?.trimmingCharacters(in: .whitespacesAndNewlines)
            return RosterClassEntry(
                id: cls.id,
                title: cls.titleOverride,
                group: (cleanGroup?.isEmpty == false) ? cleanGroup : nil,
                students: students
            )
        }
        return RosterFormat(
            schemaVersion: "3.0",
            name: name ?? "Random 导出名单",
            updatedAt: df.string(from: Date()),
            source: "Random 4.2",
            classes: entries
        )
    }

    /// 美化输出（写入文件用）。
    func prettyJSON() throws -> Data {
        try JSONEncoder().with {
            $0.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        }.encode(self)
    }
}

extension JSONEncoder {
    /// 链式设置。
    func with(_ configure: (JSONEncoder) -> Void) -> JSONEncoder {
        configure(self)
        return self
    }
}
