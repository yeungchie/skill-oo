useNamespace("ycPathLib")


; ---------- 模块级 helper（不导出） ----------

; 实例驻留表：规范串 → Path（同串共享同一实例，== 为真）。构造后禁止再写
; self->_data 及其字段（别名污染——纪律非语言强制）；绕过本函数直接
; makeInstance 的实例不共享，请走 Path()/_AsPath()/_MkPath()。
; 驻留表有界：超过 _PathCacheCap 条整体清空重计（丢共享只弱化 == 快路径，不改正确性）。
_PathCache = makeTable("pathCache" nil)
_PathCacheCap = 8192
_PathCacheN = 0

procedure(_AsPath(g_x "g")  ; -> Path | nil
    ; 把任意可字符串化值转换为驻留的 Path 实例。
    ;
    ; **参数**
    ;   g_x  (any) - string 直接解析；其他对象取其 ->str() 结果
    ;
    ; **返回**
    ;   (Path|nil) - 解析结果按规范串驻留返回 Path；g_x 非 string 且 ->str()
    ;                失败或结果非 string 时返回 nil
    let((item parse)
        if(stringp(g_x)
            item = g_x
            item = car(errset(g_x->str() nil))
        )
        when(stringp(item)
            parse = _ParsePath(item)
            _MkPath(car(parse) cdr(parse))
        )
    )
)

procedure(_ParsePath(t_path "t")  ; -> (str . list[str])
    ; 词法解析路径串为 (锚 . 部件列表)，不访问磁盘。
    ;
    ; **参数**
    ;   t_path  (str) - 路径串
    ;
    ; **返回**
    ;   (str . list[str]) - 点对 (锚 . 部件)：锚为 "/"（以 / 开头）或 ""；
    ;                       部件按 / 拆分并丢弃空部件与 "." 部件，".." 保留
    cons(
        pcreMatchp("^/" t_path) && "/" || ""
        setof(t_s parseString(t_path "/") t_s != "" && t_s != ".")
    )
)

procedure(_PathKey(t_anchor l_parts "tl")  ; -> str
    ; 由锚与部件列表生成路径规范串，用作驻留表键。
    ;
    ; **参数**
    ;   t_anchor  (str)  - 锚，"/" 或 ""
    ;   l_parts   (list) - 部件列表（元素为 str）
    ;
    ; **返回**
    ;   (str) - 与 ->str() 同式：根且无部件为 "/"，空锚且无部件为 "."，
    ;           否则锚与部件按 / 拼接
    cond(
        (l_parts == nil && t_anchor == "/" "/")
        (l_parts == nil ".")
        (t strcat(t_anchor buildString(l_parts "/")))
    )
)

procedure(_MkPath(t_anchor l_parts "tl")  ; -> Path
    ; 按锚与部件从驻留表取（或新建）Path 实例，同规范串共享同一实例。
    ;
    ; **参数**
    ;   t_anchor  (str)  - 锚，"/" 或 ""
    ;   l_parts   (list) - 部件列表（元素为 str）
    ;
    ; **返回**
    ;   (Path) - 按规范串查 _PathCache：命中即复用，未命中新建登记；
    ;            超过 _PathCacheCap 条整表清空重计（丢共享只弱化 == 快路径，不改正确性）
    let((key hit)
        key = _PathKey(t_anchor l_parts)
        hit = _PathCache[key]
        when(hit == nil
            hit = makeInstance('Path ?_data
                makeInstance('_PathData ?anchor t_anchor ?parts l_parts))
            _PathCache[key] = hit
            _PathCacheN++
            when(_PathCacheN > _PathCacheCap
                _PathCache = makeTable("pathCache" nil)
                _PathCacheN = 0
            )
        )
        hit
    )
)

procedure(_LastItem(l_parts "l")  ; -> str
    ; 返回列表的最后一个元素。
    ;
    ; **参数**
    ;   l_parts  (list) - 元素列表（str）
    ;
    ; **返回**
    ;   (str) - 非空列表返回最后一个元素；空列表返回 ""
    cond(
        (l_parts == nil "")
        (cdr(l_parts) == nil car(l_parts))
        (t _LastItem(cdr(l_parts)))
    )
)

procedure(_DropLast(l_parts "l")  ; -> list
    ; 返回去掉最后一个元素的列表。
    ;
    ; **参数**
    ;   l_parts  (list) - 元素列表
    ;
    ; **返回**
    ;   (list|nil) - 元素数 >= 2 时返回去掉末元素的新列表；空或单元素列表返回 nil
    unless(l_parts == nil
        unless(cdr(l_parts) == nil
            cons(car(l_parts) _DropLast(cdr(l_parts)))
        )
    )
)

procedure(_DropFirstN(l_parts n_count "lx")  ; -> list
    ; 返回去掉前 n_count 个元素后的列表。
    ;
    ; **参数**
    ;   l_parts  (list) - 源列表
    ;   n_count  (int)  - 要去掉的元素个数
    ;
    ; **返回**
    ;   (list|nil) - n_count <= 0 返回原列表；去掉数 >= 列表长度时返回 nil
    if(n_count <= 0
        l_parts
        _DropFirstN(cdr(l_parts) n_count - 1)
    )
)

procedure(_DotIndex(t_name "t")  ; -> int | nil
    ; 找出串中最后一个 "." 的位置（1-based）。
    ;
    ; **参数**
    ;   t_name  (str) - 源串
    ;
    ; **返回**
    ;   (int|nil) - 最后一个 "." 的 1-based 位置；没有 "." 返回 nil
    let((found i)
        i = 1
        while(i <= length(t_name)
            when(substring(t_name i 1) == "."
                found = i
            )
            i++
        )
        found
    )
)

procedure(_LstripDots(t_str "t")  ; -> str
    ; 去掉串首连续的 "."。
    ;
    ; **参数**
    ;   t_str  (str) - 源串
    ;
    ; **返回**
    ;   (str) - 自首个非 "." 字符起的后缀；空串或全为 "." 返回 ""
    let((i)
        i = 1
        while(i <= length(t_str) && substring(t_str i 1) == "."
            i++
        )
        if(i > length(t_str)
            ""
            substring(t_str i)
        )
    )
)

procedure(_SplitKeep(t_str t_sep "tt")  ; -> list[str]
    ; 按单字符分隔符拆分串，保留空字段（顺序不变）。
    ;
    ; **参数**
    ;   t_str  (str) - 源串
    ;   t_sep  (str) - 单字符分隔符
    ;
    ; **返回**
    ;   (list[str]) - 含首尾空字段的字段列表；空串返回单元素 ("")
    let((res cur i len)
        cur = ""
        len = length(t_str)
        i = 1
        while(i <= len
            when(substring(t_str i 1) == t_sep
                res = tconc(res cur)
                cur = ""
            )
            unless(substring(t_str i 1) == t_sep
                cur = strcat(cur substring(t_str i 1))
            )
            i++
        )
        car(tconc(res cur))
    )
)

procedure(_EndsWith(t_str t_suf "tt")  ; -> t | nil
    ; 判断 t_str 是否以 t_suf 结尾。
    ;
    ; **参数**
    ;   t_str  (str) - 源串
    ;   t_suf  (str) - 后缀
    ;
    ; **返回**
    ;   (t|nil) - 后缀匹配返回 t；t_suf 为空串返回 t；不匹配返回 nil
    let((ls rs)
        ls = length(t_str)
        rs = length(t_suf)
        if(rs == 0
            t
            rs <= ls && substring(t_str ls - rs + 1 rs) == t_suf
        )
    )
)

procedure(_StrMember(t_str l_list "tl")  ; -> t | nil
    ; 判断字符串是否出现在列表中（按 == 比较）。
    ;
    ; **参数**
    ;   t_str   (str)  - 待查找字符串
    ;   l_list  (list) - 候选字符串列表
    ;
    ; **返回**
    ;   (t|nil) - 找到相等元素返回 t，否则返回 nil
    let((found)
        foreach(item l_list
            when(item == t_str
                found = t
            )
        )
        found
    )
)

ShellQuote.rec = pcreCompile("\\A[A-Za-z0-9_./:=@%+,^-]+\\z")

procedure(ShellQuote(t_str "t")  ; -> str
    ; 把串转成可安全拼进 shell 命令的形式。
    ;
    ; 仅含安全字符（字母、数字与 `_ . / : = @ % + , ^ -`）时原样返回；
    ; 其余一律单引号包裹（内部单引号写成 '\''），空串得到 ''。
    ;
    ; **参数**
    ;   t_str  (str) - 原始串
    ;
    ; **返回**
    ;   (str) - 可直接拼进命令串的形式
    if(pcreExecute(ShellQuote.rec t_str)
        t_str
        strcat("'"
            buildString(
                foreach(mapcar t_c parseString(t_str "" t)
                    if(t_c == "'" "'\\''" t_c)
                )
                ""
            )
            "'"
        )
    )
)


; ---------- 模块级入口 ----------

procedure(Path(\@rest g_args "g")  ; -> Path
    ; 构造路径对象：零参得 "."，多段按 / 连接，绝对段丢弃此前拼接。
    ;
    ; **参数**
    ;   g_args  (list) - 变参：每段为 string 或 Path（取 str() 再解析），其他类型抛出 ycException::ArgumentError；
    ;                    零段等价 Path("")
    ;
    ; **返回**
    ;   (Path) - 驻留后的路径实例；解析为词法规则（丢弃空/ "." 部件、".." 保留），不访问磁盘
    let((p_res)
        p_res = _AsPath("")
        when(g_args
            foreach(g g_args
                unless(_AsPath(g)
                    ycException:::ArgumentError("%A: expected string or Path, got %A"
                        'ycPathLib::Path g)->raise(?context nil)
                )
            )
            p_res = _AsPath(car(g_args))
            foreach(g cdr(g_args)
                p_res = p_res->join(g)
            )
        )
        p_res
    )
)

procedure(Cwd()  ; -> Path
    ; 返回当前工作目录的 Path。
    ;
    ; **返回**
    ;   (Path) - 基于 getWorkingDir() 构造
    Path(getWorkingDir())
)

procedure(Home()  ; -> Path
    ; 返回 HOME 环境变量对应的 Path。
    ;
    ; **返回**
    ;   (Path) - $HOME 路径；HOME 未设置或为空串时抛出 ycException::StateError
    let((t_home)
        t_home = getShellEnvVar("HOME")
        when(t_home == nil || t_home == ""
            ycException:::StateError("%A: home directory is not known"
                'ycPathLib::Home)->raise(?context nil)
        )
        Path(t_home)
    )
)

procedure(CurrentFile(\@rest l_args "g")  ; -> Path
    ; 返回当前正在加载的文件路径；带路径段时以其父目录为基准拼接。
    ;
    ; **参数**
    ;   l_args  (list) - 可选路径段；省略返回当前文件本身，提供时按当前文件父目录拼接；
    ;                    无当前文件时直接按这些段构造 Path（相对路径以当前工作目录为基准）
    ;
    ; **返回**
    ;   (Path) - 文件加载期间无参数返回该文件，带参数返回父目录与各段的拼接结果；
    ;            CIW 等无当前文件的场景下，无参数抛出 ycException::StateError，
    ;            带参数返回 Path(l_args)
    prog((res file p)
        res = errset(get_filename(piport) nil)
        file = when(res && car(res) && stringp(car(res)) && (car(res) != "")
            car(res)
        )
        unless(file && isFile(file)
            if(l_args
                return(apply('Path l_args))
                ycException:::StateError(
                    "%A: no current file - call it at the top level of a file while it is being loaded (not from the CIW)"
                    'ycPathLib::CurrentFile
                )->raise(?context nil)
            )
        )
        p = Path(file)
        when(l_args
            p = apply(p->parent()->join l_args)
        )
        return(p)
    )
)


; ---------- 类定义 ----------

; 数据桶：Path 状态（anchor + parts）收敛为单一 _data 槽，obj->? 不罗列 _ 字段
defclass(_PathData () (
    ; _PathData 数据桶：收纳 Path 的 anchor（锚）与 parts（部件列表），构造后禁写。
    anchor(
        \@initarg anchor
        \@initform ""
    )
    parts(
        \@initarg parts
        \@initform nil
    )
))

defclass(Path () (
    ; Path 实例：不可变路径对象，同规范串驻留共享同一实例。
    ; 状态桶（_PathData：anchor + parts），构造后禁写
    _data(
        \@initarg _data
        \@initform nil
    )

    ; pure path
    str()
    name()
    stem()
    suffix()
    suffixes()
    parent()
    parents()
    parts()
    isAbsolute()
    join()
    relativeTo()
    isRelativeTo()
    withName()
    withSuffix()
    match()
    expandUser()
    expandVars()
    absolute()
    resolve()

    ; file system
    exists()
    isDir()
    isFile()
    isSymlink()
    readable()
    writable()
    executable()
    size()
    mtime()
    mkdir()
    rmdir()
    unlink()
    rename()
    touch()
    open()
    readText()
    writeText()
    load()
    loadi()
    iterdir()

    ; glob
    glob()
    rglob()
    globUp()

    ; codec
    readJson()
    readYaml()
    readCsv()
    readToml()
    readIni()
))

defmethod(printself (self(Path))  ; -> str
    ; 返回 Path 的打印描述串，形如 ycPathLib::Path("/a/b")（命名空间限定构造调用形式，顶层 evalstring 可复得同一驻留实例）。
    ;
    ; **返回**
    ;   (str) - lsprintf 按 %A(%A) 模板生成（类名取 className，参数为路径串）
    lsprintf("%A(%A)" className(self) self->str())
)


; ---------- 构造时安装全部方法 ----------

inScheme(
defmethod(initializeInstance (self(Path) \@rest _args)
    ; 构造 Path 实例时安装全部方法集：纯路径、文件系统、glob 与 codec。
    ;
    ; **参数**
    ;   _args  (list) - 变参：附加初始化参数，本实现忽略
    ;
    ; **返回**
    ;   (t) - 依次调用 _InstallPure、_InstallFs、_InstallGlob、_InstallCodec 后返回 t
    _InstallPure(self)
    _InstallFs(self)
    _InstallGlob(self)
    _InstallCodec(self)
    t
)
)

unuseNamespace("ycPathLib")

; END
