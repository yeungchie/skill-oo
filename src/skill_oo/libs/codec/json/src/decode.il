ycNamespace:::Require("ycCodec")

useNamespace("ycJson")

; 解码默认嵌套深度上限，取 800 留安全余量；可用 ?maxDepth 调整。
_MaxDecodeDepth = 800


; ---------- 结构扫描 ----------

procedure(_SkipWs(t_s n_i g_relaxed "txg")  ; -> int
    ; 跳过空白（空格/制表/换行/回车）；jsonc 模式另跳 // 与 /* */ 注释。
    ;
    ; **参数**
    ;   t_s        (str) - 输入串
    ;   n_i        (int) - 起始位置
    ;   g_relaxed  (t|nil) - jsonc 放宽开关（注释）
    ;
    ; **返回**
    ;   (int) - 首个非空白非注释字符的位置；到串尾为 length+1
    let((len c stop close)
        len = length(t_s)
        stop = nil
        while(!stop && n_i <= len
            c = charToInt(getchar(t_s n_i))
            cond(
                (c == 32 || c == 9 || c == 10 || c == 13
                    n_i++
                )
                (g_relaxed && c == 47 && n_i < len && charToInt(getchar(t_s n_i + 1)) == 47
                    n_i = n_i + 2
                    while(n_i <= len && charToInt(getchar(t_s n_i)) != 10
                        n_i++
                    )
                )
                (g_relaxed && c == 47 && n_i < len && charToInt(getchar(t_s n_i + 1)) == 42
                    close = n_i + 2
                    while(close <= len - 1
                            && !(charToInt(getchar(t_s close)) == 42
                                && charToInt(getchar(t_s close + 1)) == 47)
                        close++
                    )
                    if(close <= len - 1
                        n_i = close + 2
                        _Error(t_s n_i "unterminated block comment")
                    )
                )
                (t
                    stop = t
                )
            )
        )
        n_i
    )
)

procedure(_Value(t_s n_i g_relaxed n_depth n_max g_c "txgxxg")  ; -> list
    ; 解析任意值：按首字符派发到字符串/对象/数组/字面量/数字。
    ;
    ; **参数**
    ;   t_s        (str) - 输入串
    ;   n_i        (int) - 值首字符位置
    ;   g_relaxed  (t|nil) - jsonc 放宽开关
    ;   n_depth    (int) - 当前嵌套深度（顶层值 0）
    ;   n_max      (int) - 最大嵌套深度
    ;   g_c        (int|nil) - 已读取的首字符码；nil 表示已到串尾
    ;
    ; **返回**
    ;   (list) - (值 下一位置)；深度超限或字符非法报错
    when(!g_c
        _Error(t_s n_i "unexpected end of input")
    )
    case(g_c
        (34 _String(t_s n_i))
        (123 _Object(t_s n_i g_relaxed n_depth n_max))
        (91 _Array(t_s n_i g_relaxed n_depth n_max))
        (116 _Literal(t_s n_i g_c))
        (102 _Literal(t_s n_i g_c))
        (110 _Literal(t_s n_i g_c))
        (t
            if(g_c == 45 || (g_c >= 48 && g_c <= 57)
                _Number(t_s n_i g_c)
                _Error(t_s n_i "unexpected character")
            )
        )
    )
)

procedure(_Object(t_s n_i g_relaxed n_depth n_max "txgxx")  ; -> list
    ; 解析对象：键值对写入有序 Dict；jsonc 模式允许尾逗号。
    ;
    ; **参数**
    ;   t_s        (str) - 输入串
    ;   n_i        (int) - '{' 位置
    ;   g_relaxed  (t|nil) - jsonc 放宽开关
    ;   n_depth    (int) - 当前嵌套深度
    ;   n_max      (int) - 最大嵌套深度
    ;
    ; **返回**
    ;   (list) - (Dict 闭括号后一位置)
    let((k c r key obj done depthChecked)
        k = n_i + 1
        obj = ycCodec:::_MapNew()
        done = nil
        c = getchar(t_s k)
        c = when(c charToInt(c))
        when(c == 32 || c == 9 || c == 10 || c == 13 || (g_relaxed && c == 47)
            k = _SkipWs(t_s k g_relaxed)
            c = getchar(t_s k)
            c = when(c charToInt(c))
        )
        when(c == 125
            done = t
            k++
        )
        while(!done
            unless(c && c == 34
                _Error(t_s k "expected string key")
            )
            r = _String(t_s k)
            key = car(r)
            k = cadr(r)
            c = getchar(t_s k)
            c = when(c charToInt(c))
            when(c == 32 || c == 9 || c == 10 || c == 13 || (g_relaxed && c == 47)
                k = _SkipWs(t_s k g_relaxed)
                c = getchar(t_s k)
                c = when(c charToInt(c))
            )
            unless(c && c == 58
                _Error(t_s k "expected ':'")
            )
            k++
            c = getchar(t_s k)
            c = when(c charToInt(c))
            when(c == 32 || c == 9 || c == 10 || c == 13 || (g_relaxed && c == 47)
                k = _SkipWs(t_s k g_relaxed)
                c = getchar(t_s k)
                c = when(c charToInt(c))
            )
            unless(depthChecked
                when(n_depth + 1 > n_max
                    _Error(t_s k lsprintf("nesting too deep (limit %d)" n_max))
                )
                depthChecked = t
            )
            r = _Value(t_s k g_relaxed n_depth + 1 n_max c)
            obj->set(key car(r))
            k = cadr(r)
            c = getchar(t_s k)
            c = when(c charToInt(c))
            when(c == 32 || c == 9 || c == 10 || c == 13 || (g_relaxed && c == 47)
                k = _SkipWs(t_s k g_relaxed)
                c = getchar(t_s k)
                c = when(c charToInt(c))
            )
            case(c
                (125
                    {
                    done = t
                    k++
                    }
                )
                (44
                    {
                    k++
                    c = getchar(t_s k)
                    c = when(c charToInt(c))
                    when(c == 32 || c == 9 || c == 10 || c == 13 || (g_relaxed && c == 47)
                        k = _SkipWs(t_s k g_relaxed)
                        c = getchar(t_s k)
                        c = when(c charToInt(c))
                    )
                    when(g_relaxed && c == 125
                        done = t
                        k++
                    )
                    }
                )
                (t
                    _Error(t_s k "expected ',' or '}'")
                )
            )
        )
        list(obj k)
    )
)

procedure(_Array(t_s n_i g_relaxed n_depth n_max "txgxx")  ; -> list
    ; 解析数组：元素累积为 list（空数组即 nil）；jsonc 模式允许尾逗号。
    ;
    ; **参数**
    ;   t_s        (str) - 输入串
    ;   n_i        (int) - '[' 位置
    ;   g_relaxed  (t|nil) - jsonc 放宽开关
    ;   n_depth    (int) - 当前嵌套深度
    ;   n_max      (int) - 最大嵌套深度
    ;
    ; **返回**
    ;   (list) - (列表或 nil 闭括号后一位置)
    let((k c res r done)
        k = n_i + 1
        res = nil
        done = nil
        c = getchar(t_s k)
        c = when(c charToInt(c))
        when(c == 32 || c == 9 || c == 10 || c == 13 || (g_relaxed && c == 47)
            k = _SkipWs(t_s k g_relaxed)
            c = getchar(t_s k)
            c = when(c charToInt(c))
        )
        when(c == 93
            done = t
            k++
        )
        when(!done && n_depth + 1 > n_max
            _Error(t_s k lsprintf("nesting too deep (limit %d)" n_max))
        )
        while(!done
            r = _Value(t_s k g_relaxed n_depth + 1 n_max c)
            res = tconc(res car(r))
            k = cadr(r)
            c = getchar(t_s k)
            c = when(c charToInt(c))
            when(c == 32 || c == 9 || c == 10 || c == 13 || (g_relaxed && c == 47)
                k = _SkipWs(t_s k g_relaxed)
                c = getchar(t_s k)
                c = when(c charToInt(c))
            )
            case(c
                (93
                    {
                    done = t
                    k++
                    }
                )
                (44
                    {
                    k++
                    c = getchar(t_s k)
                    c = when(c charToInt(c))
                    when(c == 32 || c == 9 || c == 10 || c == 13 || (g_relaxed && c == 47)
                        k = _SkipWs(t_s k g_relaxed)
                        c = getchar(t_s k)
                        c = when(c charToInt(c))
                    )
                    when(g_relaxed && c == 93
                        done = t
                        k++
                    )
                    }
                )
                (t
                    _Error(t_s k "expected ',' or ']'")
                )
            )
        )
        list(car(res) k)
    )
)

procedure(_DecodeText(t_s g_relaxed n_max "tgx")  ; -> any
    ; 解析单个 JSON 文档：前导/尾随空白允许，尾随非空白字符报错。
    ;
    ; **参数**
    ;   t_s        (str) - 输入串
    ;   g_relaxed  (t|nil) - jsonc 放宽开关
    ;   n_max      (int) - 最大嵌套深度
    ;
    ; **返回**
    ;   (any) - 解析产物
    let((len k r val c)
        len = length(t_s)
        k = 1
        c = when(0 < len charToInt(getchar(t_s 1)))
        when(c == 32 || c == 9 || c == 10 || c == 13 || (g_relaxed && c == 47)
            k = _SkipWs(t_s 1 g_relaxed)
            c = getchar(t_s k)
            c = when(c charToInt(c))
        )
        r = _Value(t_s k g_relaxed 0 n_max c)
        val = car(r)
        k = cadr(r)
        when(k <= len
            k = _SkipWs(t_s k g_relaxed)
        )
        when(k <= len
            _Error(t_s k "unexpected trailing characters")
        )
        val
    )
)

procedure(Decode(t_str \@key (format "json") (maxDepth nil) "ttg")  ; -> any | list
    ; 解码文本：?format 选 "json"（严格单文档）、"jsonc"（注释与尾逗号放宽）或 "jsonl"（逐行）。
    ;
    ; **参数**
    ;   t_str     (str) - 输入文本
    ;   ?format   (str) - 格式；默认 "json"
    ;   ?maxDepth (int) - 最大嵌套深度；默认 800
    ;
    ; **返回**
    ;   (any|list) - 解码产物；"jsonl" 返回按行序的列表
    when(maxDepth == nil
        maxDepth = _MaxDecodeDepth
    )
    unless(fixp(maxDepth) && maxDepth >= 1
        ycException:::RangeError("ycJson::Decode: ?maxDepth must be a positive fixnum")->raise(?context nil)
    )
    case(format
        ("json" _DecodeText(t_str nil maxDepth))
        ("jsonc" _DecodeText(t_str t maxDepth))
        ("jsonl" _DecodeLines(t_str maxDepth))
        (t
            ycException:::ArgumentError("ycJson::Decode: unknown format %A" format)->raise(?context nil)
        )
    )
)

unuseNamespace("ycJson")

; END
