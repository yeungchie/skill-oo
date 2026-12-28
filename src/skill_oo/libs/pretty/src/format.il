;--------------------------
; Program  : ycPretty(src/format.il)
; Language : Cadence Skill
;--------------------------

ycNamespace:::Require("ycUtf8")
ycNamespace:::Require("ycIO")

useNamespace("ycPretty")

; ---------- 参数校验 ----------

procedure(_CheckWidth(t_ctx g_width "tg")  ; -> nil
    ; 校验 ?width：nil 或正整数。
    ;
    ; **参数**
    ;   t_ctx   (str)     - 错误消息上下文
    ;   g_width (int|nil) - 行宽
    ;
    ; **返回**
    ;   (nil) - 合法时无返回值；非法时抛出 ycException::RangeError
    unless(g_width == nil || (fixp(g_width) && g_width >= 1)
        ycException:::RangeError("%s: ?width must be nil or a positive integer (%A)"
            t_ctx g_width)->raise(?context nil)
    )
    nil
)

procedure(_CheckDepth(t_ctx n_maxDepth "tx")  ; -> nil
    ; 校验 ?maxDepth：非负整数。
    ;
    ; **参数**
    ;   t_ctx      (str) - 错误消息上下文
    ;   n_maxDepth (int) - 最大展开深度
    ;
    ; **返回**
    ;   (nil) - 合法时无返回值；非法时抛出 ycException::RangeError
    unless(fixp(n_maxDepth) && n_maxDepth >= 0
        ycException:::RangeError("%s: ?maxDepth must be a non-negative integer (%A)"
            t_ctx n_maxDepth)->raise(?context nil)
    )
    nil
)

procedure(_CheckPositive(t_ctx t_name n_value "ttx")  ; -> nil
    ; 校验正整数选项（maxItems / maxString / maxLength）。
    ;
    ; **参数**
    ;   t_ctx   (str) - 错误消息上下文
    ;   t_name  (str) - 选项名
    ;   n_value (int) - 选项值
    ;
    ; **返回**
    ;   (nil) - 合法时无返回值；非法时抛出 ycException::RangeError
    unless(fixp(n_value) && n_value >= 1
        ycException:::RangeError("%s: ?%s must be a positive integer (%A)"
            t_ctx t_name n_value)->raise(?context nil)
    )
    nil
)

procedure(_CheckText(t_ctx t_name t_value g_nonEmpty "tttg")  ; -> nil
    ; 校验单行文本选项（indent / placeholder）。
    ;
    ; **参数**
    ;   t_ctx      (str)    - 错误消息上下文
    ;   t_name     (str)    - 选项名
    ;   t_value    (str)    - 选项值
    ;   g_nonEmpty (t|nil)  - 非 nil 时禁止空串
    ;
    ; **返回**
    ;   (nil) - 合法时无返回值；非法时抛出 ycException::ArgumentError
    unless(stringp(t_value)
        ycException:::ArgumentError("%s: ?%s must be a string (%A)"
            t_ctx t_name t_value)->raise(?context nil)
    )
    when(index(t_value "\n") || index(t_value "\r")
        ycException:::ArgumentError("%s: ?%s must be a single-line string (%A)"
            t_ctx t_name t_value)->raise(?context nil)
    )
    when(g_nonEmpty && t_value == ""
        ycException:::ArgumentError("%s: ?%s must not be empty"
            t_ctx t_name)->raise(?context nil)
    )
    nil
)

procedure(_CheckOptions(t_ctx n_maxDepth n_maxItems n_maxString n_maxLength g_width t_indent t_placeholder "txxxxgtt")  ; -> nil
    ; 统一校验 Format / Print / Formatter 的布局选项。
    ;
    ; **参数**
    ;   t_ctx        (str)     - 错误消息上下文
    ;   n_maxDepth   (int)     - 最大展开深度
    ;   n_maxItems   (int)     - 每容器最多显示项数
    ;   n_maxString  (int)     - 字符串最多保留码点数
    ;   n_maxLength  (int)     - 总文本最多码点数
    ;   g_width      (int|nil) - 行宽
    ;   t_indent     (str)     - 每层缩进单位
    ;   t_placeholder (str)    - 截断占位符
    ;
    ; **返回**
    ;   (nil) - 全部合法时无返回值；非法时抛出 ArgumentError 或 RangeError
    _CheckDepth(t_ctx n_maxDepth)
    _CheckPositive(t_ctx "maxItems" n_maxItems)
    _CheckPositive(t_ctx "maxString" n_maxString)
    _CheckPositive(t_ctx "maxLength" n_maxLength)
    _CheckWidth(t_ctx g_width)
    _CheckText(t_ctx "indent" t_indent nil)
    _CheckText(t_ctx "placeholder" t_placeholder t)
    nil
)

; ---------- 单行格式化 ----------

procedure(_DisplayWidth(t_text "t")  ; -> int
    ; 计算文本显示列宽；非法 UTF-8 以替换码点处理。
    ;
    ; **参数**
    ;   t_text  (str) - 文本
    ;
    ; **返回**
    ;   (int) - 显示列宽
    ycUtf8:::Width(t_text ?strict nil)
)

procedure(_FormatScalar(g_value n_strlen t_ph "gxt")  ; -> str
    ; 格式化非容器标量；字符串按码点截断并把占位符放在引号内。
    ;
    ; **参数**
    ;   g_value  (any) - 标量值
    ;   n_strlen (int) - 字符串码点上限
    ;   t_ph     (str) - 占位符
    ;
    ; **返回**
    ;   (str) - 字面量文本
    if(stringp(g_value)
    then
        if(ycUtf8:::CharCount(g_value ?strict nil) > n_strlen
        then
            let((t_head)
                t_head = ycUtf8:::Slice(g_value 1 n_strlen ?strict nil)
                lsprintf("%A" if(t_head strcat(t_head t_ph) strcat(g_value t_ph)))
            )
        else
            lsprintf("%A" g_value)
        )
    else
        lsprintf("%A" g_value)
    )
)

procedure(_FlatList(l_list n_depth n_items n_strlen t_ph "lxxxt")  ; -> str
    ; 单行格式化列表（内部实现）。
    ;
    ; **参数**
    ;   l_list   (list) - 列表
    ;   n_depth  (int)  - 剩余展开深度
    ;   n_items  (int)  - 每层项数上限
    ;   n_strlen (int)  - 字符串码点上限
    ;   t_ph     (str)  - 占位符
    ;
    ; **返回**
    ;   (str) - `(...)` 文本
    let((l_parts n_count t_text)
        n_count = 0
        while(l_list && n_count < n_items
            l_parts = tconc(
                l_parts
                _Flat(car(l_list) n_depth - 1 n_items n_strlen t_ph)
            )
            l_list = cdr(l_list)
            n_count++
        )
        when(l_list l_parts = tconc(l_parts t_ph))
        t_text = ""
        foreach(t_part car(l_parts)
            t_text = if(t_text == "" t_part strcat(t_text " " t_part))
        )
        strcat("(" t_text ")")
    )
)

procedure(_FlatTable(g_table n_depth n_items n_strlen t_ph "gxxxt")  ; -> str
    ; 单行格式化 table（内部实现）。
    ;
    ; **参数**
    ;   g_table  (table) - 表
    ;   n_depth  (int)   - 剩余展开深度
    ;   n_items  (int)   - 每层项数上限
    ;   n_strlen (int)   - 字符串码点上限
    ;   t_ph     (str)   - 占位符
    ;
    ; **返回**
    ;   (str) - `{key: value, ...}` 文本
    let((l_parts n_count t_text)
        n_count = 0
        prog(nil
            foreach(g_key g_table
                when(n_count >= n_items
                    l_parts = tconc(l_parts t_ph)
                    return(t)
                )
                l_parts = tconc(
                    l_parts
                    lsprintf(
                        "%s: %s"
                        _Flat(g_key n_depth - 1 n_items n_strlen t_ph)
                        _Flat(g_table[g_key] n_depth - 1 n_items n_strlen t_ph)
                    )
                )
                n_count++
            )
        )
        t_text = ""
        foreach(t_part car(l_parts)
            t_text = if(t_text == "" t_part strcat(t_text ", " t_part))
        )
        strcat("{" t_text "}")
    )
)

procedure(_Flat(g_value n_depth n_items n_strlen t_ph "gxxxt")  ; -> str
    ; 单行格式化任意值（内部实现）。
    ;
    ; **参数**
    ;   g_value  (any) - 值
    ;   n_depth  (int) - 剩余展开深度
    ;   n_items  (int) - 每层项数上限
    ;   n_strlen (int) - 字符串码点上限
    ;   t_ph     (str) - 占位符
    ;
    ; **返回**
    ;   (str) - 单行文本
    cond(
        (null(g_value) "nil")
        (listp(g_value)
            if(n_depth <= 0
                t_ph
                _FlatList(g_value n_depth n_items n_strlen t_ph)
            )
        )
        (tablep(g_value)
            if(n_depth <= 0
                t_ph
                _FlatTable(g_value n_depth n_items n_strlen t_ph)
            )
        )
        (t _FormatScalar(g_value n_strlen t_ph))
    )
)

; ---------- 多行布局 ----------

procedure(_RenderList(l_list n_depth n_items n_strlen t_ph n_width t_indent t_pad "lxxxtxtt")  ; -> str
    ; 多行格式化列表（内部实现）。
    ;
    ; **参数**
    ;   l_list   (list) - 列表
    ;   n_depth  (int)  - 剩余展开深度
    ;   n_items  (int)  - 每层项数上限
    ;   n_strlen (int)  - 字符串码点上限
    ;   t_ph     (str)  - 占位符
    ;   n_width  (int)  - 行宽
    ;   t_indent (str)  - 每层缩进
    ;   t_pad    (str)  - 当前行缩进
    ;
    ; **返回**
    ;   (str) - 多行列表文本
    let((t_childPad n_childCol l_parts n_count t_text)
        t_childPad = strcat(t_pad t_indent)
        n_childCol = _DisplayWidth(t_childPad)
        n_count = 0
        while(l_list && n_count < n_items
            l_parts = tconc(
                l_parts
                _Render(
                    car(l_list)
                    n_depth - 1 n_items n_strlen t_ph n_width t_indent
                    t_childPad n_childCol
                )
            )
            l_list = cdr(l_list)
            n_count++
        )
        when(l_list l_parts = tconc(l_parts t_ph))
        t_text = ""
        foreach(t_part car(l_parts)
            t_text = strcat(t_text "\n" t_childPad t_part)
        )
        strcat("(" t_text "\n" t_pad ")")
    )
)

procedure(_RenderTable(g_table n_depth n_items n_strlen t_ph n_width t_indent t_pad "gxxxtxtt")  ; -> str
    ; 多行格式化 table（内部实现）。
    ;
    ; **参数**
    ;   g_table  (table) - 表
    ;   n_depth  (int)   - 剩余展开深度
    ;   n_items  (int)   - 每层项数上限
    ;   n_strlen (int)   - 字符串码点上限
    ;   t_ph     (str)   - 占位符
    ;   n_width  (int)   - 行宽
    ;   t_indent (str)   - 每层缩进
    ;   t_pad    (str)   - 当前行缩进
    ;
    ; **返回**
    ;   (str) - 多行 table 文本
    let((t_childPad n_childCol l_parts n_count t_text t_key)
        t_childPad = strcat(t_pad t_indent)
        n_childCol = _DisplayWidth(t_childPad)
        n_count = 0
        prog(nil
            foreach(g_key g_table
                when(n_count >= n_items
                    l_parts = tconc(l_parts t_ph)
                    return(t)
                )
                t_key = _Flat(g_key n_depth - 1 n_items n_strlen t_ph)
                l_parts = tconc(
                    l_parts
                    strcat(
                        t_key
                        ": "
                        _Render(
                            g_table[g_key]
                            n_depth - 1 n_items n_strlen t_ph n_width t_indent
                            t_childPad
                            n_childCol + _DisplayWidth(t_key) + 2
                        )
                    )
                )
                n_count++
            )
        )
        t_text = ""
        foreach(t_part car(l_parts)
            t_text = if(t_text == ""
                strcat("\n" t_childPad t_part)
                strcat(t_text ",\n" t_childPad t_part)
            )
        )
        strcat("{" t_text "\n" t_pad "}")
    )
)

procedure(_Render(g_value n_depth n_items n_strlen t_ph g_width t_indent t_pad n_col "gxxxtgttx")  ; -> str
    ; 按宽度预算渲染任意值（内部实现）。
    ;
    ; **参数**
    ;   g_value  (any)     - 值
    ;   n_depth  (int)     - 剩余展开深度
    ;   n_items  (int)     - 每层项数上限
    ;   n_strlen (int)     - 字符串码点上限
    ;   t_ph     (str)     - 占位符
    ;   g_width  (int|nil) - 行宽；nil 不换行
    ;   t_indent (str)     - 每层缩进
    ;   t_pad    (str)     - 当前行缩进
    ;   n_col    (int)     - 当前起始列
    ;
    ; **返回**
    ;   (str) - 渲染文本
    let((t_flat)
        t_flat = _Flat(g_value n_depth n_items n_strlen t_ph)
        cond(
            (null(g_width) t_flat)
            ((n_col + _DisplayWidth(t_flat)) <= g_width t_flat)
            ((null(g_value) || n_depth <= 0) t_flat)
            (listp(g_value)
                _RenderList(
                    g_value n_depth n_items n_strlen t_ph
                    g_width t_indent t_pad
                )
            )
            (tablep(g_value)
                if(length(g_value) == 0
                    t_flat
                    _RenderTable(
                        g_value n_depth n_items n_strlen t_ph
                        g_width t_indent t_pad
                    )
                )
            )
            (t t_flat)
        )
    )
)

; ---------- 总长限制与输出 ----------

procedure(_CapLength(t_text n_maxLength t_ph "txt")  ; -> str
    ; 按码点数限制最终文本长度（占位符计入上限）。
    ;
    ; **参数**
    ;   t_text      (str) - 文本
    ;   n_maxLength (int) - 码点上限
    ;   t_ph        (str) - 占位符
    ;
    ; **返回**
    ;   (str) - 截断后的文本
    if(ycUtf8:::CharCount(t_text ?strict nil) <= n_maxLength
        t_text
        let((n_ph)
            n_ph = ycUtf8:::CharCount(t_ph ?strict nil)
            if(n_maxLength <= n_ph
                ycUtf8:::Slice(t_ph 1 n_maxLength ?strict nil)
                strcat(
                    ycUtf8:::Slice(t_text 1 n_maxLength - n_ph ?strict nil)
                    t_ph
                )
            )
        )
    )
)

procedure(_WritePort(t_text g_port "tg")  ; -> t
    ; 把文本写到 poport、原生输出 port 或 ycIO 包装端口。
    ;
    ; **参数**
    ;   t_text  (str)    - 输出文本
    ;   g_port  (any)    - 端口；nil 表示 poport
    ;
    ; **返回**
    ;   (t) - 写入成功；非法端口或写入失败抛出 ycException
    let((g_cls)
        cond(
            (g_port == nil
                unless(errset(printf("%s" t_text) nil)
                    ycException:::WriteError("ycPretty::Print: write to poport failed")->raise(?context nil)
                )
                t
            )
            (portp(g_port)
                unless(outportp(g_port)
                    ycException:::ArgumentError("ycPretty::Print: ?port must be an output port")->raise(?context nil)
                )
                unless(errset(fprintf(g_port "%s" t_text) nil)
                    ycException:::WriteError("ycPretty::Print: port write failed")->raise(?context nil)
                )
                t
            )
            (t
                g_cls = errset(findClass('ycIO::Port) nil)
                if(g_cls && classp(g_port car(g_cls))
                then
                    g_port->write(t_text)
                else
                    g_cls = errset(findClass('ycIO::StringPort) nil)
                    if(g_cls && classp(g_port car(g_cls))
                    then
                        g_port->write(t_text)
                    else
                        ycException:::ArgumentError("ycPretty::Print: ?port must be an output port, got %A"
                            g_port)->raise(?context nil)
                    )
                )
                t
            )
        )
    )
)

; ---------- 公开入口 ----------

procedure(Format(g_value \@key (maxDepth 6) (maxItems 32) (maxString 160) (maxLength 4096) (width nil) (indent "  ") (placeholder "...") "gxxxxgtt")  ; -> str
    ; 将任意 SKILL 值格式化为可读文本。
    ;
    ; **参数**
    ;   g_value      (any)     - 待格式化值
    ;   ?maxDepth    (int)     - 最大展开深度；默认 6
    ;   ?maxItems    (int)     - 每个容器最多显示项数；默认 32
    ;   ?maxString   (int)     - 字符串最多保留码点数；默认 160
    ;   ?maxLength   (int)     - 总文本最多码点数；默认 4096
    ;   ?width       (int|nil) - 行宽；nil 不换行（默认）
    ;   ?indent      (str)     - 每层缩进单位；默认 "  "
    ;   ?placeholder (str)     - 截断占位符；默认 "..."
    ;
    ; **返回**
    ;   (str) - 格式化文本；选项非法时抛出 ArgumentError 或 RangeError
    _CheckOptions("ycPretty::Format" maxDepth maxItems maxString maxLength width indent placeholder)
    _CapLength(
        _Render(g_value maxDepth maxItems maxString placeholder width indent "" 0)
        maxLength
        placeholder
    )
)

procedure(Print(g_value \@key (port nil) (newline nil) (maxDepth 6) (maxItems 32) (maxString 160) (maxLength 4096) (width nil) (indent "  ") (placeholder "...") "gggxxxxgtt")  ; -> t
    ; 将任意 SKILL 值格式化并写到端口。
    ;
    ; **参数**
    ;   g_value      (any)     - 待格式化值
    ;   ?port        (any)     - 输出端口；nil 写 poport（默认），支持原生端口与 ycIO 端口
    ;   ?newline     (t|nil)   - 非 nil 时在末尾追加换行；默认 nil
    ;   ?maxDepth    (int)     - 最大展开深度；默认 6
    ;   ?maxItems    (int)     - 每个容器最多显示项数；默认 32
    ;   ?maxString   (int)     - 字符串最多保留码点数；默认 160
    ;   ?maxLength   (int)     - 总文本最多码点数；默认 4096
    ;   ?width       (int|nil) - 行宽；nil 不换行（默认）
    ;   ?indent      (str)     - 每层缩进单位；默认 "  "
    ;   ?placeholder (str)     - 截断占位符；默认 "..."
    ;
    ; **返回**
    ;   (t) - 写入成功；选项或端口非法、写入失败时抛出 ycException
    let((t_text)
        _CheckOptions("ycPretty::Print" maxDepth maxItems maxString maxLength width indent placeholder)
        t_text = _CapLength(
            _Render(g_value maxDepth maxItems maxString placeholder width indent "" 0)
            maxLength
            placeholder
        )
        when(newline t_text = strcat(t_text "\n"))
        _WritePort(t_text port)
    )
    t
)

unuseNamespace("ycPretty")

; END
