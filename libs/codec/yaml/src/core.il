useNamespace("ycYaml")

; ---------- 基础工具 ----------

_MaxDecodeDepth = 800
_MaxEncodeDepth = 800
_Anchors = makeTable("yamlAnchors" nil)
_DefinedAnchors = makeTable("yamlDefinedAnchors" nil)
_ActiveAnchors = makeTable("yamlActiveAnchors" nil)

procedure(_Nth1(n_i l_list "xl")  ; -> any
    ; 以 1-based 索引读取列表元素。
    ;
    ; **参数**
    ;   n_i     (int) - 1-based 索引
    ;   l_list  (list) - 列表
    ;
    ; **返回**
    ;   (any) - 元素；越界为 nil
    nth(n_i - 1 l_list)
)

procedure(_Build(l_p "l")  ; -> str
    ; 将 tconc 头容器（或 nil）拼接为字符串。
    ;
    ; **参数**
    ;   l_p  (list) - tconc 头容器、普通列表或 nil
    ;
    ; **返回**
    ;   (str) - 各片段顺序拼接
    cond(
        (l_p && listp(car(l_p))
            buildString(car(l_p) "")
        )
        (l_p
            buildString(l_p "")
        )
        (t "")
    )
)

procedure(_JoinBuild(l_p t_sep "lt")  ; -> str
    ; 将片段列表按分隔符拼接；兼容 tconc 头容器与普通列表。
    ;
    ; **参数**
    ;   l_p    (list) - 片段列表
    ;   t_sep  (str) - 分隔符
    ;
    ; **返回**
    ;   (str) - 拼接结果；空列表为空串
    cond(
        (l_p && listp(car(l_p))
            buildString(car(l_p) t_sep)
        )
        (l_p
            buildString(l_p t_sep)
        )
        (t "")
    )
)

procedure(_Ltrim(t_s "t")  ; -> str
    ; 去除字符串左侧空白。
    ;
    ; **参数**
    ;   t_s  (str) - 输入串
    ;
    ; **返回**
    ;   (str) - 去左侧空白后的串
    let((len i)
        len = length(t_s)
        i = 1
        while(i <= len && (_Code(t_s i) == 32 || _Code(t_s i) == 9)
            i++
        )
        _Tail(t_s i)
    )
)

procedure(_Code(t_s n_i "tx")  ; -> int | nil
    ; 取字节索引处的字符码（1-based）；索引越界返回 nil。
    ;
    ; **参数**
    ;   t_s  (str) - 输入串
    ;   n_i  (int) - 1-based 字节索引
    ;
    ; **返回**
    ;   (int|nil) - 该字符的码值；越界为 nil
    let((c)
        c = getchar(t_s n_i)
        when(c
            charToInt(c)
        )
    )
)

procedure(_Utf8Str(n_cp "x")  ; -> str
    ; 将 Unicode 码点编码为 UTF-8 字节串。
    ;
    ; **参数**
    ;   n_cp  (int) - 码点
    ;
    ; **返回**
    ;   (str) - UTF-8 字节串
    cond(
        (n_cp < 128
            strcat(intToChar(n_cp))
        )
        (n_cp < 2048
            strcat(intToChar(192 + n_cp/64) intToChar(128 + remainder(n_cp 64)))
        )
        (n_cp < 65536
            strcat(
                intToChar(224 + n_cp/4096)
                intToChar(128 + remainder(n_cp/64 64))
                intToChar(128 + remainder(n_cp 64))
            )
        )
        (t
            strcat(
                intToChar(240 + n_cp/262144)
                intToChar(128 + remainder(n_cp/4096 64))
                intToChar(128 + remainder(n_cp/64 64))
                intToChar(128 + remainder(n_cp 64))
            )
        )
    )
)

procedure(_Tail(t_s n_i "tx")  ; -> str
    ; 取从位置 n_i 起的剩余文本；越界返回空串。
    ;
    ; **参数**
    ;   t_s  (str) - 输入串
    ;   n_i  (int) - 1-based 起始位置
    ;
    ; **返回**
    ;   (str) - 剩余文本或空串
    if(n_i > length(t_s) "" substring(t_s n_i length(t_s) - n_i + 1))
)

procedure(_LineCol(t_s n_i "tx")  ; -> list
    ; 按字节索引计算行列：行/列均 1-based。
    ;
    ; **参数**
    ;   t_s  (str) - 输入串
    ;   n_i  (int) - 1-based 字节索引
    ;
    ; **返回**
    ;   (list) - (行 列)
    let((line last)
        line = 1
        last = 0
        when(1 < n_i
            for(k 1 n_i - 1
                when(_Code(t_s k) == 10
                    line++
                    last = k
                )
            )
        )
        list(line n_i - last)
    )
)

procedure(_ErrorLine(t_msg n_line n_col "txx")  ; -> never
    ; 按统一格式报错：ycYaml::Decode: <说明> at line <行>, column <列>。
    ;
    ; **参数**
    ;   t_msg   (str) - 错误说明（英文短语）
    ;   n_line  (int) - 行号
    ;   n_col   (int) - 列号
    ;
    ; **返回**
    ;   (never) - 总是抛出 ycYaml::DecodeError
    let((d)
        d = makeTable("ycYamlDecode")
        d["line"] = n_line
        d["column"] = n_col
        ycYaml::DecodeError("ycYaml::Decode: %s at line %d, column %d"
            t_msg n_line n_col ?details d)->raise(?context nil)
    )
)

procedure(_Fail(t_format \@rest l_args "tg")  ; -> never
    ; 抛出不带行列位置的 YAML 解码错误。
    ;
    ; **参数**
    ;   t_format  (str) - 消息或格式串
    ;   l_args    (list) - 格式参数
    ;
    ; **返回**
    ;   (never) - 总是抛出 ycYaml::DecodeError
    ycYaml::DecodeError(if(l_args apply('lsprintf t_format l_args) t_format))->raise(?context nil)
)

procedure(_Rtrim(t_s "t")  ; -> str
    ; 删除行尾空格与制表符。
    ;
    ; **参数**
    ;   t_s  (str) - 输入串
    ;
    ; **返回**
    ;   (str) - 去尾后的串
    let((end c)
        end = length(t_s)
        c = 0
        while(end > 0 && (c = _Code(t_s end)) && (c == 32 || c == 9)
            end--
        )
        if(end == 0
            ""
            substring(t_s 1 end)
        )
    )
)

procedure(_ChompCr(t_line "t")  ; -> str
    ; 删除行尾单个 CR（CRLF 输入）。
    ;
    ; **参数**
    ;   t_line  (str) - 单行文本
    ;
    ; **返回**
    ;   (str) - 去 CR 后的行
    let((len)
        len = length(t_line)
        if(len > 0 && _Code(t_line len) == 13
            substring(t_line 1 len - 1)
            t_line
        )
    )
)

procedure(_SplitLines(t_s "t")  ; -> list
    ; 按 LF 拆行并去掉行尾 CR。
    ;
    ; **参数**
    ;   t_s  (str) - 输入文本
    ;
    ; **返回**
    ;   (list[str]) - 行列表；空串为 nil
    let((res start len k)
        len = length(t_s)
        start = 1
        for(k2 1 len
            when(_Code(t_s k2) == 10
                res = tconc(res _ChompCr(substring(t_s start k2 - start)))
                start = k2 + 1
            )
        )
        when(start <= len
            res = tconc(res _ChompCr(substring(t_s start len - start + 1)))
        )
        car(res)
    )
)

procedure(_LineIndent(t_line n_line "tx")  ; -> int
    ; 计算行首空格数；缩进内的制表符报错。
    ;
    ; **参数**
    ;   t_line  (str) - 单行文本
    ;   n_line  (int) - 行号（错误消息）
    ;
    ; **返回**
    ;   (int) - 行首空格数
    let((i c stop)
        i = 0
        stop = nil
        while(!stop && i < length(t_line)
            c = _Code(t_line i + 1)
            cond(
                (c == 32 i = i + 1)
                (c == 9 _ErrorLine("tab character in indentation" n_line i + 1))
                (t stop = t)
            )
        )
        i
    )
)

procedure(_QuoteStart(t_s n_i g_flow "txg")  ; -> t | nil
    ; 判断引号是否位于标量起始位置：前一字符为空白；流式上下文中还包括 `:`、`[`、`{`、`,`。
    ;
    ; **参数**
    ;   t_s    (str) - 输入串
    ;   n_i    (int) - 引号位置（1-based）
    ;   g_flow (t|nil) - 是否位于流式集合内
    ;
    ; **返回**
    ;   (t|nil) - 可视为引号起始时为 t
    if(n_i <= 1
        t
        let((prev)
            prev = _Code(t_s n_i - 1)
            if(g_flow
                or(
                    prev == 32
                    prev == 9
                    prev == 58
                    prev == 91
                    prev == 123
                    prev == 44
                )
                prev == 32 || prev == 9
            )
        )
    )
)

procedure(_StripComment(t_line "t")  ; -> str
    ; 删除引号外的注释：`#` 位于行首或前一字符为空白时生效。
    ;
    ; **参数**
    ;   t_line  (str) - 单行文本
    ;
    ; **返回**
    ;   (str) - 去注释后的文本
    let((len i c cut prev sq dq esc flow)
        len = length(t_line)
        i = 1
        cut = nil
        sq = nil
        dq = nil
        esc = nil
        flow = 0
        while(i <= len && !cut
            c = _Code(t_line i)
            prev = if(i > 1 _Code(t_line i - 1) 0)
            cond(
                (dq
                    when(esc
                        esc = nil
                    )
                    when(!esc && c == 92
                        esc = t
                    )
                    when(!esc && c == 34
                        dq = nil
                    )
                    i++
                )
                (sq
                    when(c == 39
                        if(_Code(t_line i + 1) == 39
                            i++
                            sq = nil
                        )
                    )
                    i++
                )
                (c == 34 && _QuoteStart(t_line i flow > 0)
                    dq = t
                    i++
                )
                (c == 39 && _QuoteStart(t_line i flow > 0)
                    sq = t
                    i++
                )
                (c == 91 || c == 123
                    flow++
                    i++
                )
                (c == 93 || c == 125
                    when(flow > 0
                        flow--
                    )
                    i++
                )
                (c == 35 && (i == 1 || prev == 32 || prev == 9)
                    cut = i
                )
                (t
                    i++
                )
            )
        )
        if(cut
            if(cut == 1
                ""
                _Rtrim(substring(t_line 1 cut - 1))
            )
            t_line
        )
    )
)

procedure(_Blankp(t_line "t")  ; -> t | nil
    ; 判断行是否为空白或注释行。
    ;
    ; **参数**
    ;   t_line  (str) - 单行文本
    ;
    ; **返回**
    ;   (t|nil) - 空白/注释为 t
    _Rtrim(_StripComment(t_line)) == ""
)

unuseNamespace("ycYaml")

; END
