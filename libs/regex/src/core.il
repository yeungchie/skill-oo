useNamespace("ycRegEx")


; ---------- string/list helper ----------

procedure(_Suffix(t_str n_pos "tx")  ; -> str
    ; 返回从 n_pos 到串尾的子串（1-based）。
    ;
    ; **参数**
    ;   t_str  (str) - 源串
    ;   n_pos  (int) - 1-based 起始位置
    ;
    ; **返回**
    ;   (str) - n_pos 超出串长返回 ""；n_pos < 2 返回全串
    cond(
        (n_pos > length(t_str) "")
        (n_pos < 2 t_str)
        (t substring(t_str n_pos length(t_str) - n_pos + 1))
    )
)

procedure(_Prefix(t_str n_len "tx")  ; -> str
    ; 返回串的前 n_len 个字符（1-based，越界收敛到串边界）。
    ;
    ; **参数**
    ;   t_str  (str) - 源串
    ;   n_len  (int) - 期望的前缀长度
    ;
    ; **返回**
    ;   (str) - n_len < 1 返回 ""；n_len 超过串长返回全串
    cond(
        (n_len < 1 "")
        (n_len > length(t_str) t_str)
        (t substring(t_str 1 n_len))
    )
)

procedure(_SplitBy(t_str t_delim "tt")  ; -> list[str]
    ; 按字面分隔串拆分源串，保留空段与原有顺序。
    ;
    ; **参数**
    ;   t_str    (str) - 源串
    ;   t_delim  (str) - 字面分隔串（非正则）
    ;
    ; **返回**
    ;   (list[str]) - 逐段结果，恒含末段；t_delim 为空串时不拆、返回单元素列表 (t_str)
    let((res cur i len d hit)
        cur = ""
        len = length(t_str)
        d = length(t_delim)
        i = 1
        while(i <= len
            hit = d > 0 && d <= len - i + 1 && substring(t_str i d) == t_delim
            when(hit
                res = tconc(res cur)
                cur = ""
            )
            unless(hit
                cur = strcat(cur substring(t_str i 1))
            )
            if(hit
                i = i + d
                i++
            )
        )
        car(tconc(res cur))
    )
)

procedure(_CountSub(t_str t_sub "tt")  ; -> int
    ; 统计子串在源串中的非重叠出现次数。
    ;
    ; **参数**
    ;   t_str  (str) - 源串
    ;   t_sub  (str) - 字面子串（非正则）
    ;
    ; **返回**
    ;   (int) - 非重叠命中次数；t_sub 为空串返回 0
    let((c i len d hit)
        c = 0
        len = length(t_str)
        d = length(t_sub)
        i = 1
        while(i <= len
            hit = d > 0 && d <= len - i + 1 && substring(t_str i d) == t_sub
            when(hit
                c++
            )
            if(hit
                i = i + d
                i++
            )
        )
        c
    )
)

procedure(_Nth1(l_list n_i "lx")  ; -> any | nil
    ; 取列表的第 n_i 个元素（1-based）。
    ;
    ; **参数**
    ;   l_list  (list) - 源列表
    ;   n_i     (int)  - 1-based 序号
    ;
    ; **返回**
    ;   (any|nil) - 序号越界、n_i < 1 或列表为空时返回 nil
    unless(l_list == nil || n_i < 1
        if(n_i == 1
            car(l_list)
            _Nth1(cdr(l_list) n_i - 1)
        )
    )
)

procedure(_Backref(n_k "x")  ; -> str
    ; 返回引擎两参模板的组反向引用 `\{n}`。
    ;
    ; **参数**
    ;   n_k  (int) - 捕获组序号（≥ 1）
    ;
    ; **返回**
    ;   (str) - 形如 `\{1}`、`\{10}` 的模板片段
    lsprintf("\\{%d}" n_k)
)

procedure(_FoldCat(l_list "l")  ; -> str
    ; 依次拼接字符串列表为单个串。
    ;
    ; **参数**
    ;   l_list  (list) - 元素为 str 的列表
    ;
    ; **返回**
    ;   (str) - 按序 strcat 的结果；空列表返回 ""
    let((res)
        res = ""
        foreach(item l_list
            res = strcat(res item)
        )
        res
    )
)


; ---------- flags / compile ----------

procedure(_FlagsFromValue(g_flags t_ctx "gt")  ; -> str
    ; 把 ?flags 入参归一为 "(?imsx)" 式内联修饰串（仅含出现的标志）。
    ;
    ; **参数**
    ;   g_flags  (sym|str|nil) - 修饰标志：nil 或 "" 不修饰；符号/字符串逐字符拆（大小写不敏感）
    ;   t_ctx    (str)         - 出错上下文名（拼入错误消息）
    ;
    ; **返回**
    ;   (str) - 无修饰返回 ""；否则按 i m s x 固定序去重拼成 "(?imsx)" 式串；
    ;           遇 'g' 抛出 ycException::NotSupportedError 提示全局匹配已是默认；
    ;           非符号/字符串或未知字母抛出 ycException::ArgumentError
    let((item letters c in i len)
        cond(
            (g_flags == nil
                item = ""
            )
            (symbolp(g_flags)
                item = symbolToString(g_flags)
            )
            (stringp(g_flags)
                item = g_flags
            )
            (t
                ycException:::ArgumentError("%A: flags must be a symbol or string, got %A"
                    t_ctx g_flags)->raise(?context nil)
            )
        )
        letters = ""
        len = length(item)
        i = 1
        while(i <= len
            c = substring(item i 1)
            case(c
                (("i" "I")
                    letters = strcat(letters "i")
                )
                (("m" "M")
                    letters = strcat(letters "m")
                )
                (("s" "S")
                    letters = strcat(letters "s")
                )
                (("x" "X")
                    letters = strcat(letters "x")
                )
                (("g" "G")
                    ycException:::NotSupportedError("%A: flag 'g' is not supported; global matching is the default, use ?first t for first-only"
                        t_ctx)->raise(?context nil)
                )
                (t
                    ycException:::ArgumentError("%A: unknown flag '%s' (use 'I 'M 'S 'X)"
                        t_ctx c)->raise(?context nil)
                )
            )
            i++
        )
        in = ""
        when(index(letters "i")
            in = strcat(in "i")
        )
        when(index(letters "m")
            in = strcat(in "m")
        )
        when(index(letters "s")
            in = strcat(in "s")
        )
        when(index(letters "x")
            in = strcat(in "x")
        )
        if(in == ""
            ""
            lsprintf("(?%s)" in)
        )
    )
)

procedure(_OptsList(g_opts t_ctx "gt")  ; -> list
    ; 把选项参数归一为符号列表。
    ;
    ; **参数**
    ;   g_opts  (sym|list|nil) - 选项符号或符号列表
    ;   t_ctx   (str)          - 出错上下文名（拼入错误消息）
    ;
    ; **返回**
    ;   (list) - 选项符号列表；nil 返回 nil
    cond(
        (g_opts == nil nil)
        (symbolp(g_opts) list(g_opts))
        (listp(g_opts) g_opts)
        (t ycException:::ArgumentError("%A: options must be a symbol or list of symbols, got %A"
            t_ctx g_opts)->raise(?context nil))
    )
)

procedure(_CompileOptsBits(g_opts t_ctx "gt")  ; -> int
    ; 把编译选项符号列表转成引擎位值。
    ;
    ; **参数**
    ;   g_opts  (sym|list|nil) - caseLess / multiLine / dotAll / extended / anchored /
    ;                            dollar_endonly / ungreedy / no_auto_capture / firstline
    ;   t_ctx   (str)          - 出错上下文名（拼入错误消息）
    ;
    ; **返回**
    ;   (int) - pcreGenCompileOptBits 的位值；无选项返回 0
    let((args)
        foreach(opt _OptsList(g_opts t_ctx)
            case(opt
                (caseLess args = append(args list('?caseLess t)))
                (multiLine args = append(args list('?multiLine t)))
                (dotAll args = append(args list('?dotAll t)))
                (extended args = append(args list('?extended t)))
                (anchored args = append(args list('?anchored t)))
                (dollar_endonly args = append(args list('?dollar_endonly t)))
                (ungreedy args = append(args list('?ungreedy t)))
                (no_auto_capture args = append(args list('?no_auto_capture t)))
                (firstline args = append(args list('?firstline t)))
                (t ycException:::ArgumentError("%A: unknown compile option %A"
                    t_ctx opt)->raise(?context nil))
            )
        )
        apply('pcreGenCompileOptBits args)
    )
)

procedure(_ExecOptsBits(g_opts t_ctx "gt")  ; -> int
    ; 把执行选项符号列表转成引擎位值。
    ;
    ; **参数**
    ;   g_opts  (sym|list|nil) - anchored / notbol / noteol / notempty
    ;   t_ctx   (str)          - 出错上下文名（拼入错误消息）
    ;
    ; **返回**
    ;   (int) - pcreGenExecOptBits 的位值；无选项返回 0
    let((args)
        foreach(opt _OptsList(g_opts t_ctx)
            case(opt
                (anchored args = append(args list('?anchored t)))
                (notbol args = append(args list('?notbol t)))
                (noteol args = append(args list('?noteol t)))
                (notempty args = append(args list('?notempty t)))
                (t ycException:::ArgumentError("%A: unknown execution option %A"
                    t_ctx opt)->raise(?context nil))
            )
        )
        apply('pcreGenExecOptBits args)
    )
)

procedure(_CompileChecked(t_str t_ctx n_opts "ttx")  ; -> compiled
    ; 编译模式串；原生诊断照常打印，失败统一转成带上下文的 ycException::ParseError。
    ;
    ; **参数**
    ;   t_str  (str) - 待编译的正则串
    ;   t_ctx  (str) - 出错上下文名（拼入错误消息）
    ;
    ; **返回**
    ;   (compiled) - 编译成功返回对象；失败不返回
    let((res)
        res = errset(pcreCompile(t_str n_opts) t)
        if(res && pcreObjectp(car(res))
            car(res)
            ycException:::ParseError("%A: pattern compilation failed" t_ctx)->raise(?context nil)
        )
    )
)

procedure(_MkPattern(g_pat t_flags t_ctx n_opts "gttx")  ; -> Pattern
    ; 按模式串构造 Pattern：一次生成忠实（不加锚）、span（\A(?:…)）、full（\A(?:…)\z）三个编译对象。
    ;
    ; **参数**
    ;   g_pat    (any) - 模式串（期望 string）
    ;   t_flags  (str) - 内联 flags 串（如 "(?i)"，无 flags 为 ""）
    ;   t_ctx    (str) - 出错上下文名（拼入错误消息）
    ;   n_opts   (int) - 编译选项位值（0 表示无额外选项）
    ;
    ; **返回**
    ;   (Pattern) - 非串模式抛出 ycException::ArgumentError，编译失败抛出 ycException::ParseError，
    ;               否则返回新实例
    let((faithful span full g)
        unless(stringp(g_pat)
            ycException:::ArgumentError("%A: pattern must be a string, got %A"
                t_ctx g_pat)->raise(?context nil)
        )
        faithful = _CompileChecked(strcat(t_flags g_pat) t_ctx n_opts)
        span = _CompileChecked(lsprintf("%s\\A(?:%s)" t_flags g_pat) t_ctx n_opts)
        full = _CompileChecked(lsprintf("%s\\A(?:%s)\\z" t_flags g_pat) t_ctx n_opts)
        g = pcreSubpatCount(faithful)
        makeInstance('Pattern ?_data makeInstance('_PatternData
            ?pattern g_pat ?flags t_flags ?compileOpts n_opts ?pcre faithful
            ?span span ?full full ?nGroups g))
    )
)

procedure(_AsPat(g_pat t_flags t_ctx n_opts "gttx")  ; -> Pattern
    ; 双表皮入口：模式串现编译，已编译 Pattern 直接复用。
    ;
    ; **参数**
    ;   g_pat    (any) - 模式串或 Pattern，其他类型抛出 ycException::ArgumentError
    ;   t_flags  (str) - 内联 flags 串；g_pat 为 Pattern 时必须为 ""
    ;                    （带 flags 时抛出 ycException::ArgumentError）
    ;   t_ctx    (str) - 出错上下文名（拼入错误消息）
    ;
    ; **返回**
    ;   (Pattern) - 字符串走 _MkPattern；Pattern 经 ->pattern() 校验为串后原样返回
    if(stringp(g_pat)
        _MkPattern(g_pat t_flags t_ctx n_opts)
        let((pat)
            when(n_opts != 0
                ycException:::ArgumentError("%A: cannot pass compile options with a compiled pattern"
                    t_ctx)->raise(?context nil)
            )
            unless(t_flags == ""
                ycException:::ArgumentError("%A: cannot pass flags with a compiled pattern"
                    t_ctx)->raise(?context nil)
            )
            pat = errset(g_pat->pattern() nil)
            unless(pat && stringp(car(pat))
                ycException:::ArgumentError("%A: expected string pattern or Pattern, got %A"
                    t_ctx g_pat)->raise(?context nil)
            )
            g_pat
        )
    )
)


; ---------- module-level free functions ----------

procedure(Compile(g_pat \@key flags compileOpts "ggg")  ; -> Pattern
    ; 编译模式串并返回可复用的 Pattern（双表皮 API 的编译入口）。
    ;
    ; **参数**
    ;   g_pat   (str|Pattern) - 模式串（源串反斜杠按 2 写，如 "\\d+"）或已编译 Pattern；
    ;                           传 Pattern 时直接复用、原样返回该实例（不再重编译），此时不能带 flags
    ;   ?flags  (sym|str|nil) - 修饰标志 'I 'M 'S 'X（大小写皆可，默认 nil 不修饰）
    ;   ?compileOpts (sym|list|nil) - 编译选项符号或列表，默认 nil
    ;
    ; **返回**
    ;   (Pattern) - 编译失败抛出 ycException::ParseError；非法 pattern、类型非法，
    ;               或 Pattern 与 flags/compileOpts 同用时抛出 ycException::ArgumentError
    _AsPat(g_pat _FlagsFromValue(flags "ycRegEx::Compile") "ycRegEx::Compile"
        _CompileOptsBits(compileOpts "ycRegEx::Compile"))
)

procedure(Match(g_pat t_subj \@key flags execOpts "gtgg")  ; -> Matched | nil
    ; 在主题串开头做锚定匹配。
    ;
    ; **参数**
    ;   g_pat   (str|Pattern) - 模式串或已编译 Pattern
    ;   t_subj  (str)         - 主题串
    ;   ?flags  (sym|str|nil) - 修饰标志 'I 'M 'S 'X（默认 nil）
    ;   ?execOpts (sym|list|nil) - 执行选项符号或列表；默认 nil
    ;
    ; **返回**
    ;   (Matched|nil) - 主题串起始处命中返回 Matched，未命中返回 nil
    let((p)
        p = _AsPat(g_pat _FlagsFromValue(flags "ycRegEx::Match") "ycRegEx::Match" 0)
        p->match(t_subj ?execOpts execOpts)
    )
)

procedure(Search(g_pat t_subj \@key flags execOpts "gtgg")  ; -> Matched | nil
    ; 在主题串中搜索首个匹配。
    ;
    ; **参数**
    ;   g_pat   (str|Pattern) - 模式串或已编译 Pattern
    ;   t_subj  (str)         - 主题串
    ;   ?flags  (sym|str|nil) - 修饰标志 'I 'M 'S 'X（默认 nil）
    ;   ?execOpts (sym|list|nil) - 执行选项符号或列表；默认 nil
    ;
    ; **返回**
    ;   (Matched|nil) - 命中返回 Matched（span 惰性），未命中返回 nil
    let((p)
        p = _AsPat(g_pat _FlagsFromValue(flags "ycRegEx::Search") "ycRegEx::Search" 0)
        p->search(t_subj ?execOpts execOpts)
    )
)

procedure(Fullmatch(g_pat t_subj \@key flags execOpts "gtgg")  ; -> Matched | nil
    ; 整串匹配（要求匹配覆盖整个主题串）。
    ;
    ; **参数**
    ;   g_pat   (str|Pattern) - 模式串或已编译 Pattern
    ;   t_subj  (str)         - 主题串
    ;   ?flags  (sym|str|nil) - 修饰标志 'I 'M 'S 'X（默认 nil）
    ;   ?execOpts (sym|list|nil) - 执行选项符号或列表；默认 nil
    ;
    ; **返回**
    ;   (Matched|nil) - 匹配覆盖整个主题串返回 Matched，否则返回 nil
    let((p)
        p = _AsPat(g_pat _FlagsFromValue(flags "ycRegEx::Fullmatch") "ycRegEx::Fullmatch" 0)
        p->fullmatch(t_subj ?execOpts execOpts)
    )
)

procedure(Findall(g_pat t_subj \@key flags execOpts "gtgg")  ; -> list
    ; 返回主题串中全部匹配的结果列表。
    ;
    ; **参数**
    ;   g_pat   (str|Pattern) - 模式串或已编译 Pattern
    ;   t_subj  (str)         - 主题串
    ;   ?flags  (sym|str|nil) - 修饰标志 'I 'M 'S 'X（默认 nil）
    ;   ?execOpts (sym|list|nil) - 执行选项符号或列表；默认 nil
    ;
    ; **返回**
    ;   (list) - 0 组整体串列表 / 1 组扁平组值列表 / ≥2 组每匹配一个子列表
    let((p)
        p = _AsPat(g_pat _FlagsFromValue(flags "ycRegEx::Findall") "ycRegEx::Findall" 0)
        p->findall(t_subj ?execOpts execOpts)
    )
)

procedure(Finditer(g_pat t_subj \@key flags execOpts "gtgg")  ; -> list[Matched]
    ; 返回全部匹配的 Matched 列表。
    ;
    ; **参数**
    ;   g_pat   (str|Pattern) - 模式串或已编译 Pattern
    ;   t_subj  (str)         - 主题串
    ;   ?flags  (sym|str|nil) - 修饰标志 'I 'M 'S 'X（默认 nil）
    ;   ?execOpts (sym|list|nil) - 执行选项符号或列表；默认 nil
    ;
    ; **返回**
    ;   (list[Matched]) - 全量 Matched 列表；慢路径逐位置扫描
    let((p)
        p = _AsPat(g_pat _FlagsFromValue(flags "ycRegEx::Finditer") "ycRegEx::Finditer" 0)
        p->finditer(t_subj ?execOpts execOpts)
    )
)

procedure(Partialp(g_pat t_subj \@key flags execOpts "gtgg")  ; -> t | nil
    ; 判断主题串是否为部分匹配或完整匹配。
    ;
    ; **参数**
    ;   g_pat   (str|Pattern) - 模式串或已编译 Pattern
    ;   t_subj  (str)         - 主题串
    ;   ?flags  (sym|str|nil) - 修饰标志 'I 'M 'S 'X（默认 nil）
    ;   ?execOpts (sym|list|nil) - 执行选项符号或列表（默认 nil）
    ;
    ; **返回**
    ;   (t|nil) - 主题串可完成该模式（含完整匹配）时为 t，否则为 nil
    let((p)
        p = _AsPat(g_pat _FlagsFromValue(flags "ycRegEx::Partialp") "ycRegEx::Partialp" 0)
        p->partialp(t_subj ?execOpts execOpts)
    )
)

procedure(Split(g_pat t_subj \@key flags first execOpts "gtggg")  ; -> list[str]
    ; 按模式切分主题串。
    ;
    ; **参数**
    ;   g_pat   (str|Pattern) - 模式串或已编译 Pattern
    ;   t_subj  (str)         - 主题串
    ;   ?flags  (sym|str|nil) - 修饰标志 'I 'M 'S 'X（默认 nil）
    ;   ?first  (t|nil)       - t 时只切首处，nil（默认）切分全部
    ;   ?execOpts (sym|list|nil) - 执行选项符号或列表；默认 nil
    ;
    ; **返回**
    ;   (list[str]) - 切分段列表（保留捕获组段）
    let((p)
        p = _AsPat(g_pat _FlagsFromValue(flags "ycRegEx::Split") "ycRegEx::Split" 0)
        p->split(t_subj ?first first ?execOpts execOpts)
    )
)

procedure(Sub(g_pat t_repl t_subj \@key flags first execOpts "gttggg")  ; -> str
    ; 替换主题串中的匹配；参数序为模式、替换模板、主题串。
    ;
    ; **参数**
    ;   g_pat   (str|Pattern) - 模式串或已编译 Pattern
    ;   t_repl  (str)         - 替换模板（引擎方言，展开 \1、&、\0）
    ;   t_subj  (str)         - 主题串
    ;   ?flags  (sym|str|nil) - 修饰标志 'I 'M 'S 'X（默认 nil）
    ;   ?first  (t|nil)       - t 时只替换首处，nil（默认）替换全部
    ;   ?execOpts (sym|list|nil) - 执行选项符号或列表；默认 nil
    ;
    ; **返回**
    ;   (str) - 替换后的串
    let((p)
        p = _AsPat(g_pat _FlagsFromValue(flags "ycRegEx::Sub") "ycRegEx::Sub" 0)
        p->sub(t_repl t_subj ?first first ?execOpts execOpts)
    )
)

procedure(Subn(g_pat t_repl t_subj \@key flags first execOpts "gttggg")  ; -> (str, int)
    ; 同 Sub，另返回实际替换次数。
    ;
    ; **参数**
    ;   g_pat   (str|Pattern) - 模式串或已编译 Pattern
    ;   t_repl  (str)         - 替换模板（引擎方言，见 README）
    ;   t_subj  (str)         - 主题串
    ;   ?flags  (sym|str|nil) - 修饰标志 'I 'M 'S 'X（默认 nil）
    ;   ?first  (t|nil)       - t 时只替换首处，nil（默认）替换全部
    ;   ?execOpts (sym|list|nil) - 执行选项符号或列表；默认 nil
    ;
    ; **返回**
    ;   (str, int) - (替换后的串, 实际替换次数)
    let((p)
        p = _AsPat(g_pat _FlagsFromValue(flags "ycRegEx::Subn") "ycRegEx::Subn" 0)
        p->subn(t_repl t_subj ?first first ?execOpts execOpts)
    )
)

procedure(GetRecursionLimit()  ; -> int
    ; 返回正则匹配引擎的当前最大递归深度（进程级设置）。
    ;
    ; **参数**
    ;   无
    ;
    ; **返回**
    ;   (int) - 当前最大递归深度（默认 10000000）
    pcreGetRecursionLimit()
)

procedure(SetRecursionLimit(n_limit "x")  ; -> t
    ; 设置正则匹配引擎的最大递归深度（进程级设置）。
    ;
    ; **参数**
    ;   n_limit  (int) - 最大递归深度
    ;
    ; **返回**
    ;   (t) - 设置成功
    pcreSetRecursionLimit(n_limit)
)

unuseNamespace("ycRegEx")

; END
