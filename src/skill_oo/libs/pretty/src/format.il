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

procedure(_CheckDepth(t_ctx g_maxDepth "tg")  ; -> nil
    ; 校验 ?maxDepth：非负整数。
    ;
    ; **参数**
    ;   t_ctx      (str) - 错误消息上下文
    ;   g_maxDepth (int) - 最大展开深度
    ;
    ; **返回**
    ;   (nil) - 合法时无返回值；非法时抛出 ycException::RangeError
    unless(fixp(g_maxDepth) && g_maxDepth >= 0
        ycException:::RangeError("%s: ?maxDepth must be a non-negative integer (%A)"
            t_ctx g_maxDepth)->raise(?context nil)
    )
    nil
)

procedure(_CheckPositive(t_ctx t_name g_value "ttg")  ; -> nil
    ; 校验正整数选项（maxItems / maxString / maxLength）。
    ;
    ; **参数**
    ;   t_ctx   (str) - 错误消息上下文
    ;   t_name  (str) - 选项名
    ;   g_value (int) - 选项值
    ;
    ; **返回**
    ;   (nil) - 合法时无返回值；非法时抛出 ycException::RangeError
    unless(fixp(g_value) && g_value >= 1
        ycException:::RangeError("%s: ?%s must be a positive integer (%A)"
            t_ctx t_name g_value)->raise(?context nil)
    )
    nil
)

procedure(_CheckText(t_ctx t_name g_value g_nonEmpty "ttgg")  ; -> nil
    ; 校验单行文本选项（indent / placeholder）。
    ;
    ; **参数**
    ;   t_ctx      (str)   - 错误消息上下文
    ;   t_name     (str)   - 选项名
    ;   g_value    (str)   - 选项值
    ;   g_nonEmpty (t|nil) - 非 nil 时禁止空串
    ;
    ; **返回**
    ;   (nil) - 合法时无返回值；非法时抛出 ycException::ArgumentError
    unless(stringp(g_value)
        ycException:::ArgumentError("%s: ?%s must be a string (%A)"
            t_ctx t_name g_value)->raise(?context nil)
    )
    when(index(g_value "\n") || index(g_value "\r")
        ycException:::ArgumentError("%s: ?%s must be a single-line string (%A)"
            t_ctx t_name g_value)->raise(?context nil)
    )
    when(g_nonEmpty && g_value == ""
        ycException:::ArgumentError("%s: ?%s must not be empty"
            t_ctx t_name)->raise(?context nil)
    )
    nil
)

procedure(_CheckOptions(t_ctx n_maxDepth n_maxItems n_maxString n_maxLength g_width n_indent t_placeholder "txxxxgxt")  ; -> nil
    ; 统一校验 Format / Print / Formatter 的布局选项。
    ;
    ; **参数**
    ;   t_ctx        (str)     - 错误消息上下文
    ;   n_maxDepth   (int)     - 最大展开深度
    ;   n_maxItems   (int)     - 每容器最多显示项数
    ;   n_maxString  (int)     - 字符串最多保留码点数
    ;   n_maxLength  (int)     - 总文本最多码点数
    ;   g_width      (int|nil) - 行宽
    ;   n_indent     (int)     - 每层缩进空格数
    ;   t_placeholder (str)    - 截断占位符
    ;
    ; **返回**
    ;   (nil) - 全部合法时无返回值；非法时抛出 ArgumentError 或 RangeError
    _CheckDepth(t_ctx n_maxDepth)
    _CheckPositive(t_ctx "maxItems" n_maxItems)
    _CheckPositive(t_ctx "maxString" n_maxString)
    _CheckPositive(t_ctx "maxLength" n_maxLength)
    _CheckWidth(t_ctx g_width)
    _CheckPositive(t_ctx "indent" n_indent)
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

procedure(_MeasureText(t_text n_widthLimit n_charLimit "txx")  ; -> list
    ; 测量文本前 n_charLimit 个码点的显示宽度与码点数。
    ;
    ; **参数**
    ;   t_text       (str) - 文本
    ;   n_widthLimit (int) - 显示宽度上限
    ;   n_charLimit  (int) - 码点预算
    ;
    ; **返回**
    ;   (list) - (显示宽度 码点数)；宽度超限时显示宽度为 -1
    prog((t_part n_len n_width)
        when(n_charLimit <= 0
            return(list(0 0))
        )
        if(!pcreExecute(#.pcreCompile("[^\\x20-\\x7e]") t_text)
        then
            n_len = min(length(t_text) n_charLimit)
            n_width = n_len
        else
            t_part = if(length(t_text) <= n_charLimit
                t_text
                ycUtf8:::Slice(t_text 1 n_charLimit ?strict nil)
            )
            when(t_part == nil
                return(list(0 0))
            )
            n_len = ycUtf8:::CharCount(t_part ?strict nil)
            n_width = _DisplayWidth(t_part)
        )
        if(n_width > n_widthLimit
            return(list(-1 n_len))
            return(list(n_width n_len))
        )
    )
)

procedure(_FormatScalar(g_value n_strlen t_ph n_limit "gxtx")  ; -> list
    ; 格式化非容器标量；受 maxString 与输出码点预算约束。
    ;
    ; **参数**
    ;   g_value  (any) - 标量值
    ;   n_strlen (int) - 字符串码点上限
    ;   t_ph     (str) - 占位符
    ;   n_limit  (int) - 输出码点预算
    ;
    ; **返回**
    ;   (list) - (至多 n_limit 个码点的字面量文本 码点数 ASCII 快路标志)
    prog((n_take t_part t_head t_lit n_count g_ascii)
        when(n_limit <= 0
            return(list("" 0 t))
        )
        if(stringp(g_value)
        then
            n_take = min(n_strlen n_limit)
            t_part = if(length(g_value) <= n_take
                g_value
                ycUtf8:::Slice(g_value 1 n_take ?strict nil)
            )
            t_head = if(t_part t_part "")
            when(n_strlen < n_limit
                && (length(t_part) < length(g_value)
                    || (!eq(t_part g_value)
                        && ycUtf8:::Slice(g_value n_strlen + 1 1 ?strict nil)))
                t_part = if(length(t_ph) <= n_limit - n_strlen
                    t_ph
                    ycUtf8:::Slice(t_ph 1 n_limit - n_strlen ?strict nil)
                )
                t_head = strcat(t_head if(t_part t_part ""))
            )
            t_lit = lsprintf("%A" t_head)
            g_ascii = !pcreExecute(#.pcreCompile("[^\\x20-\\x7e]") t_lit)
        else
            t_lit = lsprintf("%A" g_value)
            g_ascii = numberp(g_value)
                || !pcreExecute(#.pcreCompile("[^\\x20-\\x7e]") t_lit)
        )
        when(t_lit == ""
            return(list("" 0 t))
        )
        if(g_ascii
        then
            n_count = length(t_lit)
            if(n_count > n_limit
                return(list(substring(t_lit 1 n_limit) n_limit t))
                return(list(t_lit n_count t))
            )
        else
            n_count = ycUtf8:::CharCount(t_lit ?strict nil)
            if(n_count > n_limit
                return(list(ycUtf8:::Slice(t_lit 1 n_limit ?strict nil) n_limit nil))
                return(list(t_lit n_count nil))
            )
        )
    )
)

procedure(_FlatList(l_list n_depth n_items n_strlen t_ph n_limit g_seen "lxxxtxg")  ; -> list
    ; 单行格式化列表（内部实现）；文本最多 n_limit 个码点。
    ;
    ; **参数**
    ;   l_list   (list) - 列表
    ;   n_depth  (int)  - 剩余展开深度
    ;   n_items  (int)  - 每层项数上限
    ;   n_strlen (int)  - 字符串码点上限
    ;   t_ph     (str)  - 占位符
    ;   n_limit  (int)  - 输出码点预算
    ;   g_seen   (list) - 祖先容器列表
    ;
    ; **返回**
    ;   (list) - (文本 码点数 ASCII 快路标志)；文本最多 n_limit 个码点
    prog((l_out t_out n_used n_count l_res l_hare g_cycle)
        when(n_limit <= 0
            return(list("" 0 nil))
        )
        l_out = tconc(nil "(")
        n_used = 1
        when(n_used >= n_limit
            return(list(buildString(car(l_out) "") n_used nil))
        )
        n_count = 0
        l_hare = l_list
        while(l_list && n_count < n_items && n_used < n_limit && !g_cycle
            when(n_count > 0
                l_out = tconc(l_out " ")
                n_used++
                when(n_used >= n_limit
                    return(list(buildString(car(l_out) "") n_used nil))
                )
            )
            l_res = _Flat(
                car(l_list)
                n_depth - 1 n_items n_strlen t_ph n_limit - n_used
                g_seen
            )
            l_out = tconc(l_out car(l_res))
            n_used = n_used + cadr(l_res)
            l_list = cdr(l_list)
            n_count++
            when(l_hare && listp(l_hare)
                l_hare = cdr(l_hare)
                when(l_hare && listp(l_hare)
                    l_hare = cdr(l_hare)
                )
            )
            when(l_list && l_hare && eq(l_list l_hare)
                g_cycle = t
            )
        )
        when(l_list && n_used < n_limit
            l_out = tconc(l_out " ")
            n_used++
            when(n_used < n_limit
                l_res = ycUtf8:::Slice(t_ph 1 n_limit - n_used ?strict nil)
                l_out = tconc(l_out l_res)
                n_used = n_used + ycUtf8:::CharCount(l_res ?strict nil)
            )
        )
        when(n_used < n_limit
            l_out = tconc(l_out ")")
            n_used++
        )
        return(list(buildString(car(l_out) "") n_used nil))
    )
)

procedure(_FlatTable(g_table n_depth n_items n_strlen t_ph n_limit g_seen "gxxxtxg")  ; -> list
    ; 单行格式化 table（内部实现）；文本最多 n_limit 个码点。
    ;
    ; **参数**
    ;   g_table  (table) - 表
    ;   n_depth  (int)   - 剩余展开深度
    ;   n_items  (int)   - 每层项数上限
    ;   n_strlen (int)   - 字符串码点上限
    ;   t_ph     (str)   - 占位符
    ;   n_limit  (int)   - 输出码点预算
    ;   g_seen   (list)  - 祖先容器列表
    ;
    ; **返回**
    ;   (list) - (文本 码点数 ASCII 快路标志)；文本最多 n_limit 个码点
    prog((l_out t_out n_used n_count l_res)
        when(n_limit <= 0
            return(list("" 0 nil))
        )
        l_out = tconc(nil "{")
        n_used = 1
        when(n_used >= n_limit
            return(list(buildString(car(l_out) "") n_used nil))
        )
        n_count = 0
        prog(nil
            foreach(g_key g_table
                when(n_count >= n_items
                    when(n_used < n_limit
                        l_out = tconc(l_out ", ")
                        n_used = n_used + 2
                        when(n_used < n_limit
                            l_res = ycUtf8:::Slice(t_ph 1 n_limit - n_used ?strict nil)
                            l_out = tconc(l_out l_res)
                            n_used = n_used + ycUtf8:::CharCount(l_res ?strict nil)
                        )
                    )
                    return(t)
                )
                when(n_used < n_limit
                    when(n_count > 0
                        l_out = tconc(l_out ", ")
                        n_used = n_used + 2
                        when(n_used >= n_limit
                            return(t)
                        )
                    )
                    when(n_used < n_limit
                        l_res = _Flat(
                            g_key
                            n_depth - 1 n_items n_strlen t_ph n_limit - n_used
                            g_seen
                        )
                        l_out = tconc(l_out car(l_res))
                        n_used = n_used + cadr(l_res)
                    )
                    when(n_used < n_limit
                        l_out = tconc(l_out ": ")
                        n_used = n_used + 2
                        when(n_used < n_limit
                            l_res = _Flat(
                                g_table[g_key]
                                n_depth - 1 n_items n_strlen t_ph n_limit - n_used
                                g_seen
                            )
                            l_out = tconc(l_out car(l_res))
                            n_used = n_used + cadr(l_res)
                        )
                    )
                )
                n_count++
                when(n_used >= n_limit
                    return(t)
                )
            )
        )
        when(n_used < n_limit
            l_out = tconc(l_out "}")
            n_used++
        )
        t_out = buildString(car(l_out) "")
        when(n_used > n_limit
            return(list(ycUtf8:::Slice(t_out 1 n_limit ?strict nil) n_limit nil))
        )
        return(list(t_out n_used nil))
    )
)

procedure(_Flat(g_value n_depth n_items n_strlen t_ph n_limit g_seen "gxxxtxg")  ; -> list
    ; 单行格式化任意值（内部实现）；文本最多 n_limit 个码点。
    ;
    ; **参数**
    ;   g_value  (any) - 值
    ;   n_depth  (int) - 剩余展开深度
    ;   n_items  (int) - 每层项数上限
    ;   n_strlen (int) - 字符串码点上限
    ;   t_ph     (str) - 占位符
    ;   n_limit  (int) - 输出码点预算
    ;   g_seen   (list) - 祖先容器列表
    ;
    ; **返回**
    ;   (list) - (文本 码点数 ASCII 快路标志)；文本最多 n_limit 个码点
    prog((t_out n_len)
        when(n_limit <= 0
            return(list("" 0 nil))
        )
        when(!null(g_value)
            && (listp(g_value) || tablep(g_value))
            && memq(g_value g_seen)
            t_out = ycUtf8:::Slice(t_ph 1 n_limit ?strict nil)
            when(t_out == nil
                return(list("" 0 nil))
            )
            n_len = ycUtf8:::CharCount(t_out ?strict nil)
            return(list(t_out n_len nil))
        )
        cond(
            (null(g_value)
                when(n_limit < 3
                    return(list(
                        ycUtf8:::Slice("nil" 1 n_limit ?strict nil)
                        n_limit
                        nil
                    ))
                )
                return(list("nil" 3 nil))
            )
            (listp(g_value)
                if(n_depth <= 0
                then
                    t_out = ycUtf8:::Slice(t_ph 1 n_limit ?strict nil)
                    when(t_out == nil
                        return(list("" 0 nil))
                    )
                    n_len = ycUtf8:::CharCount(t_out ?strict nil)
                    return(list(t_out n_len nil))
                else
                    return(_FlatList(
                        g_value n_depth n_items n_strlen t_ph n_limit
                        cons(g_value g_seen)
                    ))
                )
            )
            (tablep(g_value)
                if(n_depth <= 0
                then
                    t_out = ycUtf8:::Slice(t_ph 1 n_limit ?strict nil)
                    when(t_out == nil
                        return(list("" 0 nil))
                    )
                    n_len = ycUtf8:::CharCount(t_out ?strict nil)
                    return(list(t_out n_len nil))
                else
                    return(_FlatTable(
                        g_value n_depth n_items n_strlen t_ph n_limit
                        cons(g_value g_seen)
                    ))
                )
            )
            (t
                return(_FormatScalar(g_value n_strlen t_ph n_limit))
            )
        )
    )
)

procedure(_FlatMeasure(g_value n_depth n_items n_strlen t_ph n_widthLimit n_charLimit g_seen "gxxxtxxg")  ; -> list
    ; 测量单行格式化前缀的显示宽度与码点数。
    ;
    ; **参数**
    ;   g_value      (any) - 值
    ;   n_depth      (int) - 剩余展开深度
    ;   n_items      (int) - 每层项数上限
    ;   n_strlen     (int) - 字符串码点上限
    ;   t_ph         (str) - 占位符
    ;   n_widthLimit (int) - 显示宽度上限
    ;   n_charLimit  (int) - 码点预算
    ;   g_seen       (list) - 祖先容器列表
    ;
    ; **返回**
    ;   (list) - (显示宽度 码点数)；显示宽度超过上限时为 -1
    prog((n_w n_c n_count l_items l_res n_room n_take g_widthOver g_charStop l_seen2 l_hare g_cycle)
        when(n_charLimit <= 0
            return(list(0 0))
        )
        when(!null(g_value)
            && (listp(g_value) || tablep(g_value))
            && memq(g_value g_seen)
            return(_MeasureText(t_ph n_widthLimit n_charLimit))
        )
        cond(
            (null(g_value)
                return(_MeasureText("nil" n_widthLimit n_charLimit))
            )
            (listp(g_value)
                if(n_depth <= 0
                then
                    return(_MeasureText(t_ph n_widthLimit n_charLimit))
                else
                    progn(
                        l_seen2 = cons(g_value g_seen)
                        n_w = 1
                        n_c = 1
                        when(n_w > n_widthLimit
                            return(list(-1 n_c))
                        )
                        when(n_c >= n_charLimit
                            return(list(n_w n_c))
                        )
                        l_items = g_value
                        n_count = 0
                        l_hare = g_value
                        while(l_items && n_count < n_items && !g_cycle
                            when(n_count > 0
                                n_w++
                                n_c++
                                when(n_w > n_widthLimit
                                    return(list(-1 n_c))
                                )
                                when(n_c >= n_charLimit
                                    return(list(n_w n_c))
                                )
                            )
                            l_res = _FlatMeasure(
                                car(l_items)
                                n_depth - 1 n_items n_strlen t_ph
                                n_widthLimit - n_w n_charLimit - n_c
                                l_seen2
                            )
                            when(car(l_res) < 0
                                return(list(-1 n_c))
                            )
                            n_w = n_w + car(l_res)
                            n_c = n_c + cadr(l_res)
                            when(n_c >= n_charLimit
                                return(list(n_w n_c))
                            )
                            l_items = cdr(l_items)
                            n_count++
                            when(l_hare && listp(l_hare)
                                l_hare = cdr(l_hare)
                                when(l_hare && listp(l_hare)
                                    l_hare = cdr(l_hare)
                                )
                            )
                            when(l_items && l_hare && eq(l_items l_hare)
                                g_cycle = t
                            )
                        )
                        when(l_items
                            n_w++
                            n_c++
                            when(n_w > n_widthLimit
                                return(list(-1 n_c))
                            )
                            when(n_c >= n_charLimit
                                return(list(n_w n_c))
                            )
                            l_res = _MeasureText(
                                t_ph n_widthLimit - n_w n_charLimit - n_c
                            )
                            when(car(l_res) < 0
                                return(list(-1 n_c))
                            )
                            n_w = n_w + car(l_res)
                            n_c = n_c + cadr(l_res)
                            when(n_c >= n_charLimit
                                return(list(n_w n_c))
                            )
                        )
                        n_w++
                        n_c++
                        when(n_w > n_widthLimit
                            return(list(-1 n_c))
                        )
                        return(list(n_w n_c))
                    )
                )
            )
            (tablep(g_value)
                if(n_depth <= 0
                then
                    return(_MeasureText(t_ph n_widthLimit n_charLimit))
                else
                    progn(
                        l_seen2 = cons(g_value g_seen)
                        n_w = 1
                        n_c = 1
                        when(n_w > n_widthLimit
                            return(list(-1 n_c))
                        )
                        when(n_c >= n_charLimit
                            return(list(n_w n_c))
                        )
                        n_count = 0
                        g_widthOver = nil
                        g_charStop = nil
                        prog(nil
                            foreach(g_key g_value
                                when(n_count >= n_items
                                    n_room = n_charLimit - n_c
                                    n_take = min(2 n_room)
                                    n_w = n_w + n_take
                                    n_c = n_c + n_take
                                    when(n_w > n_widthLimit
                                        g_widthOver = t
                                        return(t)
                                    )
                                    when(n_c >= n_charLimit
                                        g_charStop = t
                                        return(t)
                                    )
                                    l_res = _MeasureText(
                                        t_ph n_widthLimit - n_w n_charLimit - n_c
                                    )
                                    when(car(l_res) < 0
                                        g_widthOver = t
                                        return(t)
                                    )
                                    n_w = n_w + car(l_res)
                                    n_c = n_c + cadr(l_res)
                                    when(n_c >= n_charLimit
                                        g_charStop = t
                                    )
                                    return(t)
                                )
                                when(n_count > 0
                                    n_room = n_charLimit - n_c
                                    n_take = min(2 n_room)
                                    n_w = n_w + n_take
                                    n_c = n_c + n_take
                                    when(n_w > n_widthLimit
                                        g_widthOver = t
                                        return(t)
                                    )
                                    when(n_c >= n_charLimit
                                        g_charStop = t
                                        return(t)
                                    )
                                )
                                l_res = _FlatMeasure(
                                    g_key
                                    n_depth - 1 n_items n_strlen t_ph
                                    n_widthLimit - n_w n_charLimit - n_c
                                    l_seen2
                                )
                                when(car(l_res) < 0
                                    g_widthOver = t
                                    return(t)
                                )
                                n_w = n_w + car(l_res)
                                n_c = n_c + cadr(l_res)
                                when(n_c >= n_charLimit
                                    g_charStop = t
                                    return(t)
                                )
                                n_room = n_charLimit - n_c
                                n_take = min(2 n_room)
                                n_w = n_w + n_take
                                n_c = n_c + n_take
                                when(n_w > n_widthLimit
                                    g_widthOver = t
                                    return(t)
                                )
                                when(n_c >= n_charLimit
                                    g_charStop = t
                                    return(t)
                                )
                                l_res = _FlatMeasure(
                                    g_value[g_key]
                                    n_depth - 1 n_items n_strlen t_ph
                                    n_widthLimit - n_w n_charLimit - n_c
                                    l_seen2
                                )
                                when(car(l_res) < 0
                                    g_widthOver = t
                                    return(t)
                                )
                                n_w = n_w + car(l_res)
                                n_c = n_c + cadr(l_res)
                                when(n_c >= n_charLimit
                                    g_charStop = t
                                    return(t)
                                )
                                n_count++
                            )
                        )
                        when(g_widthOver
                            return(list(-1 0))
                        )
                        when(g_charStop
                            return(list(n_w n_c))
                        )
                        n_w++
                        n_c++
                        when(n_w > n_widthLimit
                            return(list(-1 n_c))
                        )
                        return(list(n_w n_c))
                    )
                )
            )
            (t
                l_res = _FormatScalar(g_value n_strlen t_ph n_charLimit)
                n_c = cadr(l_res)
                n_w = if(caddr(l_res)
                    n_c
                    _DisplayWidth(car(l_res))
                )
                if(n_w > n_widthLimit
                    return(list(-1 n_c))
                    return(list(n_w n_c))
                )
            )
        )
    )
)

; ---------- 多行布局 ----------

procedure(_RenderList(l_list n_depth n_items n_strlen t_ph n_width t_indent t_pad n_limit g_seen "lxxxtxttxg")  ; -> list
    ; 多行格式化列表（内部实现）；文本最多 n_limit 个码点。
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
    ;   n_limit  (int)  - 输出码点预算
    ;   g_seen   (list) - 祖先容器列表
    ;
    ; **返回**
    ;   (list) - (文本 码点数)；文本最多 n_limit 个码点
    prog((t_indentPart t_childPad t_linePad t_closePad n_childPadLen n_childCol l_out t_out n_used n_count l_res l_seen2 l_hare g_cycle)
        when(n_limit <= 0
            return(list("" 0))
        )
        l_seen2 = cons(l_list g_seen)
        t_indentPart = if(length(t_indent) <= n_limit
            t_indent
            substring(t_indent 1 n_limit)
        )
        t_childPad = strcat(t_pad t_indentPart)
        t_linePad = strcat("\n" t_childPad)
        t_closePad = lsprintf("\n%s)" t_pad)
        n_childPadLen = length(t_childPad)
        n_childCol = n_childPadLen
        l_out = tconc(nil "(")
        n_used = 1
        when(n_used >= n_limit
            return(list(buildString(car(l_out) "") n_used))
        )
        n_count = 0
        l_hare = l_list
        while(l_list && n_count < n_items && n_used < n_limit && !g_cycle
            l_out = tconc(l_out t_linePad)
            n_used = n_used + 1 + n_childPadLen
            when(n_used >= n_limit
                t_out = buildString(car(l_out) "")
                if(n_used > n_limit
                then
                    return(list(
                        ycUtf8:::Slice(t_out 1 n_limit ?strict nil)
                        n_limit
                    ))
                else
                    return(list(t_out n_used))
                )
            )
            l_res = _Render(
                car(l_list)
                n_depth - 1 n_items n_strlen t_ph n_width t_indent
                t_childPad n_childCol
                n_limit - n_used l_seen2
            )
            l_out = tconc(l_out car(l_res))
            n_used = n_used + cadr(l_res)
            l_list = cdr(l_list)
            n_count++
            when(l_hare && listp(l_hare)
                l_hare = cdr(l_hare)
                when(l_hare && listp(l_hare)
                    l_hare = cdr(l_hare)
                )
            )
            when(l_list && l_hare && eq(l_list l_hare)
                g_cycle = t
            )
        )
        when(l_list && n_used < n_limit
            l_out = tconc(l_out t_linePad)
            n_used = n_used + 1 + n_childPadLen
            when(n_used < n_limit
                l_res = ycUtf8:::Slice(t_ph 1 n_limit - n_used ?strict nil)
                l_out = tconc(l_out l_res)
                n_used = n_used + ycUtf8:::CharCount(l_res ?strict nil)
            )
        )
        when(n_used < n_limit
            l_out = tconc(l_out t_closePad)
            n_used = n_used + 1 + length(t_pad) + 1
        )
        t_out = buildString(car(l_out) "")
        when(n_used > n_limit
            return(list(
                ycUtf8:::Slice(t_out 1 n_limit ?strict nil)
                n_limit
            ))
        )
        return(list(t_out n_used))
    )
)

procedure(_RenderTable(g_table n_depth n_items n_strlen t_ph n_width t_indent t_pad n_limit g_seen "gxxxtxttxg")  ; -> list
    ; 多行格式化 table（内部实现）；文本最多 n_limit 个码点。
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
    ;   n_limit  (int)   - 输出码点预算
    ;   g_seen   (list)  - 祖先容器列表
    ;
    ; **返回**
    ;   (list) - (文本 码点数)；文本最多 n_limit 个码点
    prog((t_indentPart t_childPad t_linePad t_nextPad t_closePad n_childPadLen n_childCol n_keyWidth l_out t_out n_used n_count t_key t_val l_res g_over l_seen2)
        when(n_limit <= 0
            return(list("" 0))
        )
        l_seen2 = cons(g_table g_seen)
        t_indentPart = if(length(t_indent) <= n_limit
            t_indent
            substring(t_indent 1 n_limit)
        )
        t_childPad = strcat(t_pad t_indentPart)
        t_linePad = strcat("\n" t_childPad)
        t_nextPad = strcat(",\n" t_childPad)
        t_closePad = lsprintf("\n%s}" t_pad)
        n_childPadLen = length(t_childPad)
        n_childCol = n_childPadLen
        l_out = tconc(nil "{")
        n_used = 1
        when(n_used >= n_limit
            return(list(buildString(car(l_out) "") n_used))
        )
        n_count = 0
        g_over = nil
        prog(nil
            foreach(g_key g_table
                when(n_count >= n_items
                    l_out = tconc(l_out t_nextPad)
                    n_used = n_used + 2 + n_childPadLen
                    when(n_used >= n_limit
                        g_over = t
                        return(t)
                    )
                    t_val = ycUtf8:::Slice(t_ph 1 n_limit - n_used ?strict nil)
                    l_out = tconc(l_out t_val)
                    n_used = n_used + ycUtf8:::CharCount(t_val ?strict nil)
                    return(t)
                )
                if(n_count == 0
                then
                    l_out = tconc(l_out t_linePad)
                    n_used = n_used + 1 + n_childPadLen
                else
                    l_out = tconc(l_out t_nextPad)
                    n_used = n_used + 2 + n_childPadLen
                )
                when(n_used >= n_limit
                    g_over = t
                    return(t)
                )
                l_res = _Flat(
                    g_key
                    n_depth - 1 n_items n_strlen t_ph n_limit - n_used
                    l_seen2
                )
                t_key = car(l_res)
                n_keyWidth = if(caddr(l_res)
                    cadr(l_res)
                    _DisplayWidth(t_key)
                )
                l_out = tconc(l_out t_key)
                n_used = n_used + cadr(l_res)
                when(n_used >= n_limit
                    g_over = t
                    return(t)
                )
                l_out = tconc(l_out ": ")
                n_used = n_used + 2
                when(n_used >= n_limit
                    g_over = t
                    return(t)
                )
                l_res = _Render(
                    g_table[g_key]
                    n_depth - 1 n_items n_strlen t_ph n_width t_indent
                    t_childPad
                    n_childCol + n_keyWidth + 2
                    n_limit - n_used l_seen2
                )
                t_val = car(l_res)
                l_out = tconc(l_out t_val)
                n_used = n_used + cadr(l_res)
                when(n_used >= n_limit
                    g_over = t
                    return(t)
                )
                n_count++
            )
        )
        when(g_over
            t_out = buildString(car(l_out) "")
            if(n_used > n_limit
            then
                return(list(
                    ycUtf8:::Slice(t_out 1 n_limit ?strict nil)
                    n_limit
                ))
            else
                return(list(t_out n_used))
            )
        )
        when(n_used < n_limit
            l_out = tconc(l_out t_closePad)
            n_used = n_used + 1 + length(t_pad) + 1
        )
        t_out = buildString(car(l_out) "")
        when(n_used > n_limit
            return(list(
                ycUtf8:::Slice(t_out 1 n_limit ?strict nil)
                n_limit
            ))
        )
        return(list(t_out n_used))
    )
)

procedure(_Render(g_value n_depth n_items n_strlen t_ph g_width t_indent t_pad n_col n_limit g_seen "gxxxtgttxxg")  ; -> list
    ; 按宽度预算渲染任意值；文本最多 n_limit 个码点。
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
    ;   n_limit  (int)     - 输出码点预算
    ;   g_seen   (list)    - 祖先容器列表
    ;
    ; **返回**
    ;   (list) - (文本 码点数 [ASCII 快路标志])；文本最多 n_limit 个码点
    prog((n_avail t_out n_len)
        when(n_limit <= 0
            return(list("" 0))
        )
        when(!null(g_value)
            && (listp(g_value) || tablep(g_value))
            && memq(g_value g_seen)
            t_out = ycUtf8:::Slice(t_ph 1 n_limit ?strict nil)
            when(t_out == nil
                return(list("" 0))
            )
            n_len = ycUtf8:::CharCount(t_out ?strict nil)
            return(list(t_out n_len))
        )
        when(null(g_width)
            return(_Flat(g_value n_depth n_items n_strlen t_ph n_limit g_seen))
        )
        when(null(g_value) || n_depth <= 0 || (!listp(g_value) && !tablep(g_value))
            return(_Flat(g_value n_depth n_items n_strlen t_ph n_limit g_seen))
        )
        when(tablep(g_value) && length(g_value) == 0
            return(_Flat(g_value n_depth n_items n_strlen t_ph n_limit g_seen))
        )
        n_avail = g_width - n_col
        when(
            n_avail >= 0
            && car(_FlatMeasure(
                g_value n_depth n_items n_strlen t_ph
                n_avail n_limit g_seen
            )) >= 0
            return(_Flat(g_value n_depth n_items n_strlen t_ph n_limit g_seen))
        )
        if(listp(g_value)
        then
            return(_RenderList(
                g_value n_depth n_items n_strlen t_ph
                g_width t_indent t_pad n_limit g_seen
            ))
        else
            return(_RenderTable(
                g_value n_depth n_items n_strlen t_ph
                g_width t_indent t_pad n_limit g_seen
            ))
        )
    )
)

; ---------- 总长限制与输出 ----------

procedure(_CapLength(t_text n_count n_maxLength t_ph "txxt")  ; -> str
    ; 按码点数限制最终文本长度（占位符计入上限）。
    ;
    ; **参数**
    ;   t_text      (str) - 文本
    ;   n_count     (int) - 文本码点数
    ;   n_maxLength (int) - 码点上限
    ;   t_ph        (str) - 占位符
    ;
    ; **返回**
    ;   (str) - 截断后的文本
    if(n_count <= n_maxLength
        t_text
        let((t_ph_prefix n_ph)
            t_ph_prefix = if(length(t_ph) <= n_maxLength
                t_ph
                ycUtf8:::Slice(t_ph 1 n_maxLength ?strict nil)
            )
            n_ph = if(t_ph_prefix
                if(!pcreExecute(#.pcreCompile("[^\\x20-\\x7e]") t_ph_prefix)
                    length(t_ph_prefix)
                    ycUtf8:::CharCount(t_ph_prefix ?strict nil)
                )
                0
            )
            if(n_maxLength <= n_ph
                t_ph_prefix
                strcat(
                    if(!pcreExecute(#.pcreCompile("[^\\x20-\\x7e]") t_text)
                        substring(t_text 1 n_maxLength - n_ph)
                        ycUtf8:::Slice(t_text 1 n_maxLength - n_ph ?strict nil)
                    )
                    t_ph
                )
            )
        )
    )
)

procedure(_WritePort(t_text g_port t_ctx "tgt")  ; -> t
    ; 把文本写到 poport、原生输出 port 或 ycIO 包装端口。
    ;
    ; **参数**
    ;   t_text  (str)    - 输出文本
    ;   g_port  (any)    - 端口；nil 表示 poport
    ;   t_ctx   (str)    - 错误消息上下文
    ;
    ; **返回**
    ;   (t) - 写入成功；非法端口或写入失败抛出 ycException
    let((g_sym g_cls)
        cond(
            (g_port == nil
                unless(errset(printf("%s" t_text) nil)
                    ycException:::WriteError(lsprintf("%s: write to poport failed" t_ctx))->raise(?context nil)
                )
                t
            )
            (portp(g_port)
                unless(outportp(g_port)
                    ycException:::ArgumentError(lsprintf("%s: ?port must be an output port" t_ctx))->raise(?context nil)
                )
                unless(errset(fprintf(g_port "%s" t_text) nil)
                    ycException:::WriteError(lsprintf("%s: port write failed" t_ctx))->raise(?context nil)
                )
                t
            )
            (t
                g_sym = findSymbol("Port" ?namespace "ycIO")
                g_cls = when(g_sym errset(findClass(g_sym) nil))
                if(g_cls && classp(g_port car(g_cls))
                then
                    g_port->write(t_text)
                else
                    g_sym = findSymbol("StringPort" ?namespace "ycIO")
                    g_cls = when(g_sym errset(findClass(g_sym) nil))
                    if(g_cls && classp(g_port car(g_cls))
                    then
                        g_port->write(t_text)
                    else
                        ycException:::ArgumentError(lsprintf(
                            "%s: ?port must be an output port, got %A" t_ctx g_port
                        ))->raise(?context nil)
                    )
                )
                t
            )
        )
    )
)

; ---------- 公开入口 ----------

procedure(Format(g_value \@key (maxDepth 6) (maxItems 32) (maxString 160) (maxLength 4096) (width nil) (indent 2) (placeholder "...") "gxxxxgxt")  ; -> str
    ; 将任意 SKILL 值格式化为可读文本。
    ;
    ; **参数**
    ;   g_value      (any)     - 待格式化值
    ;   ?maxDepth    (int)     - 最大展开深度；默认 6
    ;   ?maxItems    (int)     - 每个容器最多显示项数；默认 32
    ;   ?maxString   (int)     - 字符串最多保留码点数；默认 160
    ;   ?maxLength   (int)     - 总文本最多码点数；默认 4096
    ;   ?width       (int|nil) - 行宽；nil 不换行（默认）
    ;   ?indent      (int)     - 每层缩进空格数；默认 2
    ;   ?placeholder (str)     - 截断占位符；默认 "..."
    ;
    ; **返回**
    ;   (str) - 格式化文本；选项非法时抛出 ArgumentError 或 RangeError
    _CheckOptions("ycPretty::Format" maxDepth maxItems maxString maxLength width indent placeholder)
    let((n_limit l_res t_indent p)
        n_limit = maxLength + 1
        unless(n_limit > 0
            n_limit = maxLength
        )
        for(i 1 min(indent n_limit)
            p = tconc(p " ")
        )
        t_indent = buildString(car(p) "")
        l_res = _Render(
            g_value maxDepth maxItems maxString placeholder width t_indent "" 0 n_limit nil
        )
        _CapLength(
            car(l_res)
            cadr(l_res)
            maxLength
            placeholder
        )
    )
)

procedure(Print(g_value \@key (port nil) (newline nil) (maxDepth 6) (maxItems 32) (maxString 160) (maxLength 4096) (width nil) (indent 2) (placeholder "...") "gggxxxxgxt")  ; -> t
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
    ;   ?indent      (int)     - 每层缩进空格数；默认 2
    ;   ?placeholder (str)     - 截断占位符；默认 "..."
    ;
    ; **返回**
    ;   (t) - 写入成功；选项或端口非法、写入失败时抛出 ycException
    let((t_text n_limit l_res t_indent p)
        _CheckOptions("ycPretty::Print" maxDepth maxItems maxString maxLength width indent placeholder)
        n_limit = maxLength + 1
        unless(n_limit > 0
            n_limit = maxLength
        )
        for(i 1 min(indent n_limit)
            p = tconc(p " ")
        )
        t_indent = buildString(car(p) "")
        l_res = _Render(
            g_value maxDepth maxItems maxString placeholder width t_indent "" 0 n_limit nil
        )
        t_text = _CapLength(
            car(l_res)
            cadr(l_res)
            maxLength
            placeholder
        )
        when(newline t_text = strcat(t_text "\n"))
        _WritePort(t_text port "ycPretty::Print")
    )
    t
)

unuseNamespace("ycPretty")

; END
