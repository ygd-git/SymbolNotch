import Foundation

public enum SQLCatalog {
    public static let entries: [SymbolEntry] = definitions.map(\.entry)

    public static func example(for id: String) -> (input: [String], output: [String], label: String)? {
        definitions.first { $0.entry.id == id }?.example
    }

    private enum Accent: String {
        case query = "#38BDF8"
        case join = "#2DD4BF"
        case set = "#A78BFA"
        case predicate = "#FBBF24"
        case aggregate = "#34D399"
        case conditional = "#FB923C"
        case window = "#F472B6"
    }

    private struct Definition: Sendable {
        let entry: SymbolEntry
        let example: (input: [String], output: [String], label: String)

        init(
            _ keyword: String, _ name: String, _ reading: String, _ accent: Accent,
            aliases: [String] = [],
            meaning: String, code: String, usage: String,
            input: [String], output: [String], label: String
        ) {
            let slug = keyword.lowercased().split { $0 == " " || $0 == "_" }.joined(separator: "-")
            entry = SymbolEntry(
                id: "sql-" + slug,
                symbol: keyword,
                matchTokens: [keyword] + aliases,
                name: name,
                reading: "读作「\(reading)」",
                category: .sql,
                diagram: .sql,
                plainMeaning: meaning,
                codeExample: code,
                businessExample: usage,
                accentHex: accent.rawValue
            )
            example = (input, output, label)
        }
    }

    private static let definitions: [Definition] = [
        // 排序、筛选与分组
        Definition("ORDER BY", "排序", "按指定列排序", .query,
            meaning: "按一列或多列排列结果，默认升序。空值排在前还是后因数据库而异。",
            code: "ORDER BY score", usage: "将三轮得分从低到高排列。",
            input: ["50", "20", "80"], output: ["20", "50", "80"], label: "默认升序"),
        Definition("ASC", "升序", "从小到大", .query,
            meaning: "让这一列按升序排列，例如数值从小到大、日期从早到晚。",
            code: "ORDER BY score ASC", usage: "从最低分开始查看各轮得分。",
            input: ["50", "20", "80"], output: ["20", "50", "80"], label: "从小到大"),
        Definition("DESC", "降序", "从大到小", .query,
            meaning: "让这一列按降序排列，例如数值从大到小、日期从晚到早。",
            code: "ORDER BY score DESC", usage: "把最高分排在最前面。",
            input: ["50", "20", "80"], output: ["80", "50", "20"], label: "从大到小"),
        Definition("SELECT", "选取列", "选出", .query,
            meaning: "指定结果里要显示哪些列，也可以显示计算结果。",
            code: "SELECT title, year", usage: "电影清单只显示片名和年份。",
            input: ["片名", "导演", "年份"], output: ["片名", "年份"], label: "选第1、3列"),
        Definition("WHERE", "筛选行", "满足条件的行", .query,
            meaning: "分组前逐行检查，只留下条件为真的行。",
            code: "WHERE score >= 60", usage: "只看达到六十分的轮次。",
            input: ["50", "60", "80"], output: ["60", "80"], label: ">= 60"),
        Definition("DISTINCT", "去重", "去掉重复行", .query,
            meaning: "所选列的值都相同才算重复，只保留一行。去重时空值视为相同。",
            code: "SELECT DISTINCT color", usage: "列出画盒中不重复的颜色。",
            input: ["红", "蓝", "红"], output: ["红", "蓝"], label: "同色只留一次"),
        Definition("GROUP BY", "分组", "按列分组", .query,
            meaning: "把分组列取值相同的行归到一组，方便按组统计。",
            code: "GROUP BY team  -- 每队统计 COUNT(*)", usage: "统计各队参加了几场比赛。",
            input: ["A", "B", "A"], output: ["A:2", "B:1"], label: "分组计数"),
        Definition("HAVING", "筛选组", "筛选分组结果", .query,
            meaning: "分组后按条件保留整组，可以用每组的计数、总和等作判断。",
            code: "GROUP BY team HAVING COUNT(*) >= 2", usage: "只看参赛至少两场的队伍。",
            input: ["A:2", "B:1"], output: ["A:2"], label: "组内至少两行"),
        Definition("LIMIT", "限制行数", "最多取几行", .query,
            meaning: "限制返回行数。要稳定取前几行，先排好顺序。部分数据库用其他写法。",
            code: "ORDER BY id LIMIT 2", usage: "按编号显示前两首歌。",
            input: ["1", "2", "3", "4"], output: ["1", "2"], label: "最多取两行"),
        Definition("OFFSET", "跳过行数", "跳过前几行", .query,
            meaning: "跳过开头若干行，常配合固定排序做分页。不同数据库写法有别。",
            code: "ORDER BY id LIMIT 2 OFFSET 2", usage: "每页两首歌，跳过第一页。",
            input: ["1", "2", "3", "4"], output: ["3", "4"], label: "跳过两行"),

        // 两表的键分别为 1,2 和 2,3；等值连接只画合并后的键，交叉连接画成对的键。
        Definition("INNER JOIN", "内连接", "只取匹配行", .join, aliases: ["JOIN"],
            meaning: "按条件把左右两表的行配对，只返回匹配成功的组合。",
            code: "… INNER JOIN … ON a.id = b.id", usage: "找出两本图鉴都收录的鸟。",
            input: ["1,2", "2,3"], output: ["2"], label: "两边都有的键"),
        Definition("LEFT JOIN", "左连接", "保留左表", .join, aliases: ["LEFT OUTER JOIN"],
            meaning: "保留左表全部行，配上右表的匹配行。没匹配上时右侧补空值。",
            code: "… LEFT JOIN … ON a.id = b.id", usage: "列出左册所有鸟，附上右册的插图。",
            input: ["1,2", "2,3"], output: ["1", "2"], label: "保留左表的键"),
        Definition("RIGHT JOIN", "右连接", "保留右表", .join, aliases: ["RIGHT OUTER JOIN"],
            meaning: "保留右表全部行，配上左表的匹配行。没匹配上时左侧补空值。",
            code: "… RIGHT JOIN … ON a.id = b.id", usage: "列出右册所有鸟，附上左册的简介。",
            input: ["1,2", "2,3"], output: ["2", "3"], label: "保留右表的键"),
        Definition("FULL OUTER JOIN", "全外连接", "两表都保留", .join, aliases: ["FULL JOIN"],
            meaning: "匹配行配对，没匹配的行也保留，缺的一侧补空值。部分数据库不支持。",
            code: "… FULL OUTER JOIN … ON a.id = b.id", usage: "对照两本图鉴，不漏掉任何一种鸟。",
            input: ["1,2", "2,3"], output: ["1", "2", "3"], label: "两边的键都留"),
        Definition("CROSS JOIN", "交叉连接", "两两组合", .join,
            meaning: "左表每一行都和右表每一行配对，结果行数等于两表行数相乘。",
            code: "… CROSS JOIN …", usage: "两种尺码搭配两种颜色，共四种组合。",
            input: ["1,2", "2,3"], output: ["12", "13", "22", "23"], label: "两两配对"),

        // 集合运算：每个输入格代表一个查询的单列结果。
        Definition("UNION", "合并去重", "合并并去重", .set,
            meaning: "把两份查询结果上下合并，完全相同的行只留一份。",
            code: "VALUES (1),(2) UNION VALUES (2),(3)", usage: "合并两张歌单，同一首歌只留一次。",
            input: ["1,2", "2,3"], output: ["1", "2", "3"], label: "合并后去重"),
        Definition("UNION ALL", "全部合并", "合并不去重", .set,
            meaning: "把两份查询结果上下合并，重复行也全部保留。",
            code: "VALUES (1),(2) UNION ALL VALUES (2),(3)", usage: "合并两天的播放记录，重播也保留。",
            input: ["1,2", "2,3"], output: ["1", "2", "2", "3"], label: "保留重复行"),
        Definition("INTERSECT", "交集", "取共同的行", .set,
            meaning: "只取两份查询结果中都有的行，默认去重。",
            code: "VALUES (1),(2) INTERSECT VALUES (2),(3)", usage: "找出两张歌单都有的歌。",
            input: ["1,2", "2,3"], output: ["2"], label: "共有行去重"),
        Definition("EXCEPT", "差集", "前者减后者", .set,
            meaning: "只取第一份结果有、第二份没有的行，默认去重。有的数据库用 MINUS。",
            code: "VALUES (1),(2) EXCEPT VALUES (2),(3)", usage: "找出第一张歌单独有的歌。",
            input: ["1,2", "2,3"], output: ["1"], label: "左减右再去重"),

        // 条件判断：按 WHERE 的规则，只展示判断为真的行。
        Definition("IN", "列表匹配", "在列表中", .predicate,
            meaning: "与列表中任意一个值相等就为真。要匹配空值请用 IS NULL。",
            code: "WHERE lane IN (1, 3)", usage: "只查看一号和三号泳道。",
            input: ["1", "2", "3"], output: ["1", "3"], label: "IN (1, 3)"),
        Definition("NOT IN", "排除列表", "不在列表中", .predicate,
            meaning: "与每项都不相等才为真。列表含空值时，没匹配的结果是未知而非真。",
            code: "WHERE lane NOT IN (1, 3)", usage: "排除一号和三号泳道。",
            input: ["1", "2", "3", "NULL"], output: ["2"], label: "NOT IN (1, 3)"),
        Definition("BETWEEN", "区间判断", "在两端之间", .predicate,
            meaning: "大于等于下限且小于等于上限，两端都算在内。",
            code: "WHERE temp BETWEEN 20 AND 25", usage: "找出气温在二十到二十五度的日子。",
            input: ["19", "20", "23", "25"], output: ["20", "23", "25"], label: "20至25含两端"),
        Definition("LIKE", "模式匹配", "按模式匹配", .predicate,
            meaning: "用模式匹配文本，% 代表零个或多个字符，_ 代表一个字符。",
            code: "WHERE title LIKE '春%'", usage: "找出片名以春字开头的电影。",
            input: ["春雨", "秋风", "春"], output: ["春雨", "春"], label: "以春开头"),
        Definition("IS NULL", "判断空值", "是空值", .predicate,
            meaning: "检查值是否为 NULL。请用 IS NULL 而非 = NULL；零是非空值。",
            code: "WHERE score IS NULL", usage: "找出还没有录入成绩的轮次。",
            input: ["0", "NULL", "8"], output: ["NULL"], label: "只留空值"),
        Definition("IS NOT NULL", "判断非空", "不是空值", .predicate,
            meaning: "检查值是否不是 NULL，数字零也属于非空值。",
            code: "WHERE score IS NOT NULL", usage: "查看已有成绩的轮次，包括零分。",
            input: ["0", "NULL", "8"], output: ["0", "8"], label: "排除空值"),
        Definition("EXISTS", "存在记录", "存在结果行", .predicate,
            meaning: "子查询只要返回一行就为真，即使那一行的值全是空值。",
            code: "WHERE EXISTS (SELECT 1 WHERE x > 0)", usage: "找出至少有一颗卫星的行星。",
            input: ["水星", "金星", "地球"], output: ["地球"], label: "有卫星"),
        Definition("NOT EXISTS", "不存在记录", "没有结果行", .predicate,
            meaning: "只有子查询一行都没返回时才为真，返回空值也算有行。",
            code: "WHERE NOT EXISTS (SELECT 1 WHERE x > 0)", usage: "找出没有卫星的行星。",
            input: ["水星", "金星", "地球"], output: ["水星", "金星"], label: "没有卫星"),

        // 聚合与条件表达式
        Definition("COUNT", "计数", "数一数", .aggregate,
            meaning: "COUNT(*) 数所有行，COUNT(列) 只数该列非空的行，重复值也计数。",
            code: "COUNT(*), COUNT(score)", usage: "数一数已经录入了几次成绩。",
            input: ["8", "NULL", "8"], output: ["2"], label: "数非空值"),
        Definition("SUM", "求和", "加总", .aggregate,
            meaning: "把所有非空数值加起来，没有非空值时返回 NULL。",
            code: "SUM(points)", usage: "把各轮得分加成总分。",
            input: ["2", "NULL", "6"], output: ["8"], label: "2 + 6"),
        Definition("AVG", "平均值", "求平均", .aggregate,
            meaning: "用非空数值的总和除以非空值的个数，没有非空值时返回 NULL。",
            code: "AVG(points)", usage: "只用已记录的得分计算平均分。",
            input: ["2", "NULL", "6"], output: ["4"], label: "(2 + 6) / 2"),
        Definition("MIN", "最小值", "取最小值", .aggregate,
            meaning: "在非空值里取最小的一个，没有非空值时返回 NULL。",
            code: "MIN(seconds)", usage: "找出跑完一圈的最短用时。",
            input: ["52", "49", "NULL"], output: ["49"], label: "最短用时"),
        Definition("MAX", "最大值", "取最大值", .aggregate,
            meaning: "在非空值里取最大的一个，没有非空值时返回 NULL。",
            code: "MAX(seconds)", usage: "找出跑完一圈的最长用时。",
            input: ["52", "49", "NULL"], output: ["52"], label: "最长用时"),
        Definition("COALESCE", "首个非空值", "取第一个非空值", .conditional,
            meaning: "从左到右取第一个不是 NULL 的参数，全部为空时返回 NULL。",
            code: "COALESCE(score, bonus, 0)", usage: "缺少得分就用奖励分，再缺就用零。",
            input: ["NULL", "5", "0"], output: ["5"], label: "首个非空值"),
        Definition("NULLIF", "相等置空", "相等就返回空值", .conditional,
            meaning: "两个参数相等就返回 NULL，否则返回第一个参数。",
            code: "NULLIF(attempts, 0)", usage: "算命中率前把零次尝试转为空值。",
            input: ["0", "0"], output: ["NULL"], label: "两值相等"),
        Definition("CASE WHEN", "条件分支", "如果条件成立", .conditional,
            meaning: "依次判断，取第一个为真的分支。都不满足时取 ELSE，省略则返回空值。",
            code: "CASE WHEN score >= 60 THEN 1 ELSE 0 END", usage: "把得分标记为达标或未达。",
            input: ["50", "60", "80"], output: ["0", "1", "1"], label: "六十分起达标"),

        // 窗口函数：三种排名沿用相同分数，凸显并列时的差别。
        Definition("ROW_NUMBER", "行号", "逐行编号", .window,
            meaning: "每组从一开始逐行编号，同分也不共用编号。可加唯一键确定同分顺序。",
            code: "ROW_NUMBER() OVER (ORDER BY pts DESC,id)", usage: "按得分编序号，同分按编号先后排。",
            input: ["9", "9", "7"], output: ["1", "2", "3"], label: "同分不同号"),
        Definition("RANK", "跳号排名", "并列后跳号", .window,
            meaning: "排序值相同的行并列，下一名按前面已有的行数加一计算。",
            code: "RANK() OVER (ORDER BY score DESC)", usage: "两人并列第一，下一位排第三。",
            input: ["9", "9", "7"], output: ["1", "1", "3"], label: "并列后跳号"),
        Definition("DENSE_RANK", "连续排名", "并列不跳号", .window,
            meaning: "排序值相同的行并列，下一种排序值的名次只加一。",
            code: "DENSE_RANK() OVER (ORDER BY score DESC)", usage: "两人并列第一，下一位排第二。",
            input: ["9", "9", "7"], output: ["1", "1", "2"], label: "并列不跳号"),
        Definition("PARTITION BY", "窗口分组", "按组划分窗口", .window,
            meaning: "让窗口函数在各组内分别计算，不把同组的多行合成一行。",
            code: "COUNT(*) OVER (PARTITION BY team)", usage: "为每名队员标出所在队的人数。",
            input: ["A", "A", "B"], output: ["2", "2", "1"], label: "每行标出队员数"),
        Definition("OVER", "定义窗口", "在窗口内计算", .window,
            meaning: "指定窗口函数对哪些行计算，保留每一行。空括号表示整个结果集。",
            code: "SUM(points) OVER ()", usage: "在每轮得分旁都显示全场总分。",
            input: ["2", "3", "4"], output: ["9", "9", "9"], label: "每行标总分")
    ]
}
