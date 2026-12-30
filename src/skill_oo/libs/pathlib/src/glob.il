useNamespace("ycPathLib")


procedure(_CollapseStars(l_segs "l")  ; -> list[str] | nil
    ; 折叠路径 pattern 段列表中连续重复的 "**"，每段连续游程只保留第一个。
    ;
    ; **参数**
    ;   l_segs  (list) - 路径 pattern 段列表（元素为 str）
    ;
    ; **返回**
    ;   (list[str]|nil) - 折叠后的段列表；空入参返回 nil
    let((res prev)
        foreach(item l_segs
            unless(item == "**" && prev == "**"
                res = tconc(res item)
                prev = item
            )
        )
        car(res)
    )
)

procedure(_GlobDirs(g_dir "g")  ; -> list[Path]
    ; 递归收集目录树的真实目录：起点自身加全部真实子目录。
    ;
    ; **参数**
    ;   g_dir  (Path) - 起点目录
    ;
    ; **返回**
    ;   (list[Path]) - g_dir 自身及全部真实子目录（深度递归）；符号链接目录不进入也不列出
    let((res)
        res = list(g_dir)
        foreach(item _DirNames(g_dir->str())
            let((p_sub)
                p_sub = g_dir->join(item)
                when(p_sub->isDir() && !p_sub->isSymlink()
                    res = append(res _GlobDirs(p_sub))
                )
            )
        )
        res
    )
)

procedure(_GlobTree(g_dir "g")  ; -> list[Path]
    ; 递归收集目录树的全部条目：起点自身加每个子项。
    ;
    ; **参数**
    ;   g_dir  (Path) - 起点目录
    ;
    ; **返回**
    ;   (list[Path]) - g_dir 自身与全部条目；真实目录递归进入，符号链接目录只产出条目不进入
    let((res)
        res = list(g_dir)
        foreach(item _DirNames(g_dir->str())
            let((p_sub)
                p_sub = g_dir->join(item)
                if(p_sub->isDir() && !p_sub->isSymlink()
                    res = append(res _GlobTree(p_sub))
                    res = append(res list(p_sub))
                )
            )
        )
        res
    )
)

procedure(_GlobChain(g_dir l_segs "gl")  ; -> list[Path] | nil
    ; 按 pattern 段逐级递归匹配，返回符合剩余 pattern 段的路径列表。
    ;
    ; **参数**
    ;   g_dir   (Path) - 当前所在目录
    ;   l_segs  (list) - 剩余 pattern 段："" 锚定当前目录，".." 字面拼接，"**" 递归展开，其余段按通配符匹配条目名
    ;
    ; **返回**
    ;   (list[Path]|nil) - 匹配路径列表（终端段产出匹配条目；终端 "**" 与 "" 锚点另含 g_dir 自身；
    ;                      非终端段仅沿目录递归）；无匹配返回 nil
    let((first rest res)
        first = car(l_segs)
        rest = cdr(l_segs)
        case(first
            ((nil "")
                res = list(g_dir)
            )
            (".."
                res = _GlobChain(g_dir->join("..") rest)
            )
            ("**"
                if(rest == nil
                    res = _GlobTree(g_dir)
                    foreach(p_sp _GlobDirs(g_dir)
                        res = append(res _GlobChain(p_sp rest))
                    )
                )
            )
            (t
                foreach(item _DirNames(g_dir->str())
                    when(_Fnmatch1(item first)
                        let((p_child)
                            p_child = g_dir->join(item)
                            if(rest == nil
                                res = cons(p_child res)
                                when(p_child->isDir()
                                    res = append(res _GlobChain(p_child rest))
                                )
                            )
                        )
                    )
                )
            )
        )
        res
    )
)

procedure(_GlobPattern(g_base t_pattern t_method "gtt")  ; -> list[Path] | nil
    ; 以 g_base 为起点执行 glob pattern：校验、解析、遍历并去重。
    ;
    ; **参数**
    ;   g_base     (Path) - 匹配起点目录
    ;   t_pattern  (str)  - 相对 pattern；尾部 "/" 要求匹配项为目录
    ;   t_method   (str)  - 调用方方法名（"glob" 或 "rglob"），用于错误消息前缀
    ;
    ; **返回**
    ;   (list[Path]|nil) - 按字符串去重的匹配列表（顺序未定义）；g_base 非目录或无匹配返回 nil；绝对 pattern 抛
    ;                      "<类名>-><方法名>: non-relative patterns are unsupported"；解析后无有效段（如 ""、"."）抛
    ;                      "<类名>-><方法名>: unacceptable pattern"
    let((parse segs)
        when(pcreMatchp("^/" t_pattern)
            ycException:::ArgumentError("%A->%s: non-relative patterns are unsupported"
                className(g_base) t_method)->raise(?context nil)
        )
        parse = _ParsePath(t_pattern)
        segs = cdr(parse)
        when(segs == nil
            ycException:::ArgumentError("%A->%s: unacceptable pattern: '%s'"
                className(g_base) t_method t_pattern)->raise(?context nil)
        )
        when(_EndsWith(t_pattern "/")
            segs = append(segs list(""))
        )
        segs = _CollapseStars(segs)
        when(g_base->isDir()
            let((res seen)
                seen = makeTable("globSeen" nil)
                foreach(p _GlobChain(g_base segs)
                    unless(seen[p->str()]
                        seen[p->str()] = t
                        res = tconc(res p)
                    )
                )
                car(res)
            )
        )
    )
)

inScheme(
procedure(_InstallGlob(self "g")  ; -> any
    ; 把 glob 方法安装到 Path 类（由 initializeInstance 调用）。
    ;
    ; **返回**
    ;   (any) - 返回最后一条安装赋值的结果，调用方忽略

procedure(_error(t_method t_formatString \@key (errorClass 'ycException::OperationError) \@rest l_args "ttgg")  ; -> never
    ; 按统一格式抛出错误：消息形如 <类名>-><方法名>: <说明>。
    ;
    ; **参数**
    ;   t_method        (str) - 出错的方法名
    ;   t_formatString  (str) - 错误说明格式串（lsprintf 格式）
    ;   ?errorClass     (sym) - 错误类，默认 ycException::OperationError
    ;   l_args          (list) - 变参：格式串实参
    ;
    ; **返回**
    ;   (never) - 总是抛出错误；语法/用法错误由调用方指定具体类别
    let((msg)
        msg = lsprintf("%A->%s: %s" className(self) t_method
            apply('lsprintf t_formatString l_args))
        ycException:::New(errorClass msg nil nil nil)->raise(?context nil)
    )
)

self->iterdir = lambda(()  ; -> list[Path] | nil
    ; 列出直接子项的 Path 列表（不含 "."/".."）。
    ;
    ; **返回**
    ;   (list[Path]|nil) - 空目录返回 nil；非目录抛出 ycException::NotDirectoryError /
    ;                      BrokenSymlinkError / PathNotFoundError；含点开头名与子目录，顺序未定义
    let((str)
        str = self->str()
        unless(self->isDir()
            _error("iterdir" "not a directory: '%s'" str
                ?errorClass if(self->exists()
                    'ycException::NotDirectoryError
                    if(self->isSymlink()
                        'ycException::BrokenSymlinkError
                        'ycException::PathNotFoundError)))
        )
        mapcar(lambda((t_s "t") self->join(t_s))
            _DirNames(str)
        )
    )
)

self->glob = lambda((t_pattern "t")  ; -> list[Path] | nil
    ; 按 pattern 匹配后代条目，返回 Path 列表（分段 fnmatch，整段 "**" 递归，终端 "**" 产出起点自身）。
    ;
    ; **参数**
    ;   t_pattern  (str) - 相对 pattern（"*" "?" 与字符类，段不跨部件；点开头名不特殊）
    ;
    ; **返回**
    ;   (list[Path]|nil) - 去重后的匹配列表（顺序未定义）；起点非目录或无匹配返回 nil；
    ;                      绝对 pattern 或无有效段 pattern 抛出 ycException::ArgumentError
    _GlobPattern(self t_pattern "glob")
)

self->rglob = lambda((t_pattern "t")  ; -> list[Path] | nil
    ; 递归匹配，等价于 glob("**/" + t_pattern)。
    ;
    ; **参数**
    ;   t_pattern  (str) - 相对 pattern，可为空（空时等价 glob("**/")）
    ;
    ; **返回**
    ;   (list[Path]|nil) - 同 glob；绝对 pattern 在拼接 "**/" 之前检查并抛出 ycException::ArgumentError
    when(pcreMatchp("^/" t_pattern)
        _error("rglob" "non-relative patterns are unsupported" ?errorClass 'ycException::ArgumentError)
    )
    _GlobPattern(self strcat("**/" t_pattern) "rglob")
)

self->globUp = lambda((g_pattern \@key first "gg")  ; -> list[Path] | nil
    ; 从当前路径向上逐级按 glob 模式匹配直接子项，按由近及远的顺序返回全部命中的相对路径。
    ;
    ; 起点为本路径；本路径是已存在的普通文件时从其父目录开始。每级目录的直接
    ; 子项按 fnmatch 规则匹配 g_pattern（*、?、字符类 [seq]/[!seq]；点开头名不特殊；
    ; 模式针对单个条目名，不含 /）。起点先经 resolve() 规范化为绝对路径（折叠
    ; "."/".." 并解析符号链接），再沿 parent() 上移到文件系统根。
    ; 返回路径相对于起点目录：同一目录命中为 "<匹配路径>"，上一级为 "../<匹配路径>"，
    ; 再上一级为 "../../<匹配路径>"。同一层命中按路径字符串升序排列。
    ;
    ; **参数**
    ;   g_pattern  (str) - 单个条目名的 glob 模式；非字符串、空串、"."、".." 或含 "/" 抛出 ycException::ArgumentError
    ;   first      (t|nil) - 默认 nil 返回全部命中；t 时找到首个命中即停止，仅返回该条目（仍为单元素列表）
    ;
    ; **返回**
    ;   (list[Path]|nil) - 从起点目录到根依次命中的相对路径列表；无命中返回 nil
    let((p_start p_dir p_up t_prefix l_res l_levelStrs t_rel)
        unless(stringp(g_pattern)
            _error("globUp" "expected string, got %A" g_pattern
                ?errorClass 'ycException::ArgumentError)
        )
        when(g_pattern == "" || g_pattern == "." || g_pattern == ".." || index(g_pattern "/") != nil
            _error("globUp" "Invalid pattern '%s'" g_pattern
                ?errorClass 'ycException::ArgumentError)
        )
        p_start = if(self->isFile()
            self->parent()
            self
        )
        p_dir = p_start->resolve()
        t_prefix = ""
        while(p_dir
            l_levelStrs = nil
            foreach(t_name _DirNames(p_dir->str())
                when(_Fnmatch1(t_name g_pattern)
                    l_levelStrs = tconc(l_levelStrs t_name)
                )
            )
            when(car(l_levelStrs)
                l_levelStrs = sort(car(l_levelStrs) 'alphalessp)
                when(first
                    l_levelStrs = list(car(l_levelStrs))
                )
                foreach(t_rel l_levelStrs
                    l_res = tconc(l_res Path(strcat(t_prefix t_rel)))
                )
                when(first
                    p_dir = nil
                )
            )
            when(p_dir
                p_up = p_dir->parent()
                if(p_up->str() == p_dir->str()
                    then
                    p_dir = nil
                    else
                    p_dir = p_up
                    t_prefix = strcat("../" t_prefix)
                )
            )
        )
        car(l_res)
    )
)

))


unuseNamespace("ycPathLib")

; END
