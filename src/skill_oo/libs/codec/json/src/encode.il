ycNamespace:::Require("ycCodec")

useNamespace("ycJson")

; 编码默认嵌套深度上限：实测约 1150 层触语言栈上界，取 800 留安全余量；可用 ?maxDepth 调整。
_MaxEncodeDepth = 800


; ---------- 输出 ----------

procedure(_KeyStr(g_key g_opt "gg")  ; -> str
    ; 将 table 键转为输出用字符串：字符串原样、符号取名、fixnum 转十进制。
    ;
    ; **参数**
    ;   g_key  (any) - 键值（str/sym/int）
    ;   g_opt  (table) - 编码选项表
    ;
    ; **返回**
    ;   (str) - 键的字符串形式；其他键型报错
    cond(
        (stringp(g_key) g_key)
        (g_opt["strict"]
            EncodeError("ycJson::Encode: strict mode requires string keys, got %A" g_key)->raise(?context nil)
        )
        (symbolp(g_key) symbolToString(g_key))
        (fixp(g_key) lsprintf("%d" g_key))
        (t
            EncodeError("ycJson::Encode: unsupported table key of type %s"
                symbolToString(type(g_key)))->raise(?context nil)
        )
    )
)

procedure(_IndentStr(n_level n_indent "xx")  ; -> str
    ; 生成 n_level 层、每层 n_indent 个空格的缩进串。
    ;
    ; **参数**
    ;   n_level   (int) - 层数
    ;   n_indent  (int) - 每层空格数
    ;
    ; **返回**
    ;   (str) - 缩进空白串
    let((n unit item)
        n = 0
        when(0 < n_level && 0 < n_indent
            n = n_level * n_indent
        )
        unit = " "
        item = ""
        while(0 < n
            when(remainder(n 2) == 1
                item = strcat(item unit)
            )
            n = n / 2
            when(0 < n
                unit = strcat(unit unit)
            )
        )
        item
    )
)

procedure(_EncodeString(t_s "t")  ; -> str
    ; 输出字符串：引号/反斜杠/控制字节转义，其余字节（含 UTF-8）原样透传。
    ;
    ; **参数**
    ;   t_s  (str) - 待输出字符串
    ;
    ; **返回**
    ;   (str) - 带双引号的 JSON 字符串文本
    let((len run p c)
        len = length(t_s)
        if(!pcreExecute(#.pcreCompile("[\"\\\\\\x00-\\x1f]") t_s)
        then
            lsprintf("\"%s\"" t_s)
        else
            run = 1
            p = nil
            when(0 < len
                for(k 1 len
                    c = charToInt(getchar(t_s k))
                    cond(
                        (c == 34 || c == 92 || c < 32
                            {
                            when(run < k
                                p = tconc(p substring(t_s run k - run))
                            )
                            p = tconc(p
                            case(c
                                (34 "\\\"")
                                (92 "\\\\")
                                (8 "\\b")
                                (12 "\\f")
                                (10 "\\n")
                                (13 "\\r")
                                (9 "\\t")
                                (t sprintf(nil "\\u%04x" c))
                            )
                            )
                            run = k + 1
                            }
                        )
                    )
                )
                when(run <= len
                    p = tconc(p substring(t_s run len - run + 1))
                )
            )
            lsprintf("\"%s\"" _Build(p))
        )
    )
)

procedure(_EncodeNumber(n_num "n")  ; -> str
    ; 数字输出：fixnum 直出；flonum 用 %.15g、不可回环时回退 %.17g，缺小数点/指数时补 .0。
    ;
    ; **参数**
    ;   n_num  (num) - fixnum 或 flonum
    ;
    ; **返回**
    ;   (str) - JSON 数字文本；inf/nan 报错
    if(fixp(n_num)
        lsprintf("%d" n_num)
        let((item)
            when(isNaN(n_num) || isInfinity(n_num)
                EncodeError("ycJson::Encode: cannot dump non-finite float")->raise(?context nil)
            )
            item = sprintf(nil "%.15g" n_num)
            unless(atof(item) == n_num
                item = sprintf(nil "%.17g" n_num)
            )
            unless(index(item ".") || index(item "e") || index(item "E")
                item = strcat(item ".0")
            )
            item
        )
    )
)

procedure(_EncodeValue(g_val n_depth g_opt l_p n_max "gxglx")  ; -> list
    ; 单值输出分发：nil 即空数组、t/哨兵出字面量，其余按类型派发；超深或不可表示类型报错。
    ;
    ; **参数**
    ;   g_val     (any) - 待输出值
    ;   n_depth   (int) - 当前嵌套深度（顶层 0）
    ;   g_opt     (table) - 编码选项表（indent/sortKeys/strict/nilAs/indents）
    ;   l_p       (list) - 输出片段 tconc 头容器
    ;   n_max     (int) - 最大嵌套深度
    ;
    ; **返回**
    ;   (list) - 追加片段后的 tconc 头容器
    cond(
        (g_val == nil
            tconc(l_p if(g_opt["nilAs"] == "array" "[]" "false"))
        )
        (stringp(g_val)
            tconc(l_p _EncodeString(g_val))
        )
        (numberp(g_val)
            tconc(l_p _EncodeNumber(g_val))
        )
        (listp(g_val)
            _EncodeList(g_val n_depth g_opt l_p n_max)
        )
        (g_val == t || g_val == ycCodec:::True
            tconc(l_p "true")
        )
        (g_val == ycCodec:::False
            tconc(l_p "false")
        )
        (g_val == ycCodec:::Null
            tconc(l_p "null")
        )
        (g_val == ycCodec:::Missing
            EncodeError("ycJson::Encode: cannot dump the Missing marker")->raise(?context nil)
        )
        (ycCodec:::_MapP(g_val)
            _EncodeTable(g_val n_depth g_opt l_p n_max)
        )
        (t
            EncodeError("ycJson::Encode: cannot dump value of type %s"
                symbolToString(type(g_val)))->raise(?context nil)
        )
    )
)

procedure(_EncodeList(l_arr n_depth g_opt l_p n_max "lxglx")  ; -> list
    ; 输出列表为 JSON 数组；缩进为正时逐元素换行缩进。
    ;
    ; **参数**
    ;   l_arr     (list) - 非空列表
    ;   n_depth   (int) - 当前嵌套深度
    ;   g_opt     (table) - 编码选项表
    ;   l_p       (list) - 输出片段 tconc 头容器
    ;   n_max     (int) - 最大嵌套深度
    ;
    ; **返回**
    ;   (list) - 追加数组片段后的 tconc 头容器
    when(n_depth + 1 > n_max
        EncodeError("ycJson::Encode: nesting too deep (limit %d)"
            n_max)->raise(?context nil)
    )
    let((indent2 pad padIn first)
        indent2 = g_opt["indent"]
        when(indent2 > 0
            pad = g_opt["indents"][n_depth]
            when(pad == nil
                pad = _IndentStr(n_depth indent2)
                g_opt["indents"][n_depth] = pad
            )
            padIn = g_opt["indents"][n_depth + 1]
            when(padIn == nil
                padIn = _IndentStr(n_depth + 1 indent2)
                g_opt["indents"][n_depth + 1] = padIn
            )
        )
        if(indent2 > 0
        then
            l_p = tconc(l_p "[\n")
            first = t
            foreach(item l_arr
                unless(first
                    l_p = tconc(l_p ",\n")
                )
                first = nil
                l_p = tconc(l_p padIn)
                l_p = _EncodeValue(item n_depth + 1 g_opt l_p n_max)
            )
            l_p = tconc(l_p "\n")
            l_p = tconc(l_p pad)
            tconc(l_p "]")
        else
            l_p = tconc(l_p "[")
            first = t
            foreach(item l_arr
                unless(first
                    l_p = tconc(l_p ",")
                )
                first = nil
                l_p = _EncodeValue(item n_depth + 1 g_opt l_p n_max)
            )
            tconc(l_p "]")
        )
    )
)

procedure(_EncodeTable(g_obj n_depth g_opt l_p n_max "gxglx")  ; -> list
    ; 输出映射为 JSON 对象；键限字符串/符号/fixnum，sortKeys 非 nil 时按 alphalessp 排序。
    ;
    ; **参数**
    ;   g_obj     (table|Dict) - 待输出映射
    ;   n_depth   (int) - 当前嵌套深度
    ;   g_opt     (table) - 编码选项表
    ;   l_p       (list) - 输出片段 tconc 头容器
    ;   n_max     (int) - 最大嵌套深度
    ;
    ; **返回**
    ;   (list) - 追加对象片段后的 tconc 头容器
    if(ycCodec:::_MapSize(g_obj) == 0
    then
        tconc(l_p "{}")
    else
        when(n_depth + 1 > n_max
            EncodeError("ycJson::Encode: nesting too deep (limit %d)"
                n_max)->raise(?context nil)
        )
        let((keys orig strs pad padIn ks indent2 first k g_key isTable)
            indent2 = g_opt["indent"]
            isTable = tablep(g_obj)
            keys = ycCodec:::_MapKeys(g_obj)
            orig = nil
            foreach(k keys
                unless(stringp(k)
                    orig = t
                )
            )
            if(orig
            then
                strs = nil
                foreach(k keys
                    strs = tconc(strs _KeyStr(k g_opt))
                )
                strs = car(strs)
                orig = makeTable("ycJsonKeys" ycCodec:::Missing)
                foreach(k keys
                    ks = _KeyStr(k g_opt)
                    when(orig[ks] != ycCodec:::Missing
                        EncodeError("ycJson::Encode: duplicate object key %A after string conversion"
                            ks)->raise(?context nil)
                    )
                    orig[ks] = k
                )
            else
                strs = keys
            )
            when(g_opt["sortKeys"]
                strs = sort(strs 'alphalessp)
            )
            when(indent2 > 0
                pad = g_opt["indents"][n_depth]
                when(pad == nil
                    pad = _IndentStr(n_depth indent2)
                    g_opt["indents"][n_depth] = pad
                )
                padIn = g_opt["indents"][n_depth + 1]
                when(padIn == nil
                    padIn = _IndentStr(n_depth + 1 indent2)
                    g_opt["indents"][n_depth + 1] = padIn
                )
            )
            if(indent2 > 0
            then
                l_p = tconc(l_p "{\n")
                first = t
                foreach(ks2 strs
                    unless(first
                        l_p = tconc(l_p ",\n")
                    )
                    first = nil
                    l_p = tconc(l_p padIn)
                    l_p = tconc(l_p _EncodeString(ks2))
                    l_p = tconc(l_p ": ")
                    g_key = if(orig orig[ks2] ks2)
                    l_p = _EncodeValue(
                        if(isTable g_obj[g_key] g_obj->get(g_key))
                        n_depth + 1
                        g_opt
                        l_p
                        n_max
                    )
                )
                l_p = tconc(l_p "\n")
                l_p = tconc(l_p pad)
                tconc(l_p "}")
            else
                l_p = tconc(l_p "{")
                first = t
                foreach(ks2 strs
                    unless(first
                        l_p = tconc(l_p ",")
                    )
                    first = nil
                    l_p = tconc(l_p _EncodeString(ks2))
                    l_p = tconc(l_p ":")
                    g_key = if(orig orig[ks2] ks2)
                    l_p = _EncodeValue(
                        if(isTable g_obj[g_key] g_obj->get(g_key))
                        n_depth + 1
                        g_opt
                        l_p
                        n_max
                    )
                )
                tconc(l_p "}")
            )
        )
    )
)

procedure(Encode(g_val \@key (format "json") (indent nil) (sortKeys nil) (strict nil) (nilAs "array") (finalNewline t) (maxDepth nil) "gtgggtgg")  ; -> str
    ; 编码值为文本：?format 选 "json"/"jsonc"（单值）或 "jsonl"（值列表逐行）。
    ;
    ; **参数**
    ;   g_val         (any) - 待输出值；"jsonl" 时为列表
    ;   ?format       (str) - 格式；默认 "json"
    ;   ?indent       (int) - 缩进空格数；默认 nil（紧凑输出）
    ;   ?sortKeys     (t|nil) - 对象键排序开关；默认 nil（随表序）
    ;   ?strict       (t|nil) - t 时对象键必须为字符串；默认 nil
    ;   ?nilAs        (str) - nil 的输出形式："array"（默认）或 "false"
    ;   ?finalNewline (t|nil) - jsonl 末尾换行；默认 t
    ;   ?maxDepth     (int) - 最大嵌套深度；默认 800
    ;
    ; **返回**
    ;   (str) - 文本；无法表示抛出 ycJson::EncodeError；选项非法抛出 ycException::ArgumentError 或 ycException::RangeError
    unless(nilAs == "array" || nilAs == "false"
        ycException:::ArgumentError("ycJson::Encode: unknown ?nilAs value %A" nilAs)->raise(?context nil)
    )
    when(maxDepth == nil
        maxDepth = _MaxEncodeDepth
    )
    unless(fixp(maxDepth) && maxDepth >= 1
        ycException:::RangeError("ycJson::Encode: ?maxDepth must be a positive fixnum")->raise(?context nil)
    )
    let((indent2 opt)
        indent2 = 0
        when(indent
            unless(fixp(indent)
                ycException:::ArgumentError("ycJson::Encode: ?indent must be a fixnum")->raise(?context nil)
            )
            when(indent > 0
                indent2 = indent
            )
        )
        opt = makeTable("ycJsonOpt")
        opt["indent"] = indent2
        opt["sortKeys"] = sortKeys
        opt["strict"] = strict
        opt["nilAs"] = nilAs
        when(indent2 > 0
            opt["indents"] = makeTable("ycJsonIndent" nil)
        )
        case(format
            (("json" "jsonc")
                let((p)
                    p = _EncodeValue(g_val 0 opt nil maxDepth)
                    buildString(car(p) "")
                )
            )
            ("jsonl"
                unless(listp(g_val)
                    ycException:::ArgumentError("ycJson::Encode: format \"jsonl\" expects a list")->raise(?context nil)
                )
                let((p)
                    ; jsonl 每条记录必须单行，?indent 不参与
                    opt["indent"] = 0
                    p = nil
                    foreach(item2 g_val
                        when(p
                            p = tconc(p "\n")
                        )
                        p = _EncodeValue(item2 0 opt p maxDepth)
                    )
                    when(p
                        when(finalNewline
                            p = tconc(p "\n")
                        )
                    )
                    if(p buildString(car(p) "") "")
                )
            )
            (t
                ycException:::ArgumentError("ycJson::Encode: unknown format %A" format)->raise(?context nil)
            )
        )
    )
)

unuseNamespace("ycJson")

; END
