useNamespace("ycException")


; _TryDepth 由 _Try 在动态作用域内局部绑定。_Throw 用 boundp/fixp 判断
; 当前是否有捕获者；因此 _Throw 必须保持动态作用域，不能放进 inScheme。
; _Raised 是唯一载荷标记对象，避免正常返回同形列表被误判为抛出。
_Raised = makeTable("ycException::Raised")

; 错误消息进入显示路径时的默认上限；只影响 printself / 顶层描述，不改写
; message()、toSkill() 或捕获到的错误对象。
_MaxMessageBytes = 1000

; 最近一次进入 Raise / raise 的错误对象；供 LastRaised 查询完整数据。
_LastRaisedError = nil


; ---------- error data ----------

defclass(_ErrorData () (
    ; _ErrorData 数据桶：错误消息、来源、抛出上下文、原因链与结构化详情。
    message(
        \@initarg message
        \@initform ""
    )
    source(
        \@initarg source
        \@initform nil
    )
    context(
        \@initarg context
        \@initform nil
    )
    cause(
        \@initarg cause
        \@initform nil
    )
    details(
        \@initarg details
        \@initform nil
    )
))


; ---------- error classes ----------

defclass(Error () (
    ; Error 错误基类：所有 ycException 错误类都继承它。
    _data(
        \@initarg _data
        \@initform nil
    )
    message()
    source()
    context()
    cause()
    details()
    raise()
    warn()
    print()
    toSkill()
))


inScheme(
procedure(_InstallError(self "g")  ; -> t
    ; 安装 Error 及其子类共用的访问器、输出与抛出方法。
    ;
    ; **参数**
    ;   self  (Error) - 错误实例
    ;
    ; **返回**
    ;   (t) - 安装完成
    unless(self->_data
        self->_data = makeInstance('_ErrorData)
    )
    self->message = lambda(()  ; -> str
        ; 返回完整的错误消息。
        ;
        ; **返回**
        ;   (str) - 构造时格式化后的完整消息
        self->_data->message
    )
    self->source = lambda(()  ; -> str | nil
        ; 返回错误来源。
        ;
        ; **返回**
        ;   (str|nil) - 来源标签、模块名或定义期默认来源；自动包装的原生错误为 nil
        self->_data->source
    )
    self->context = lambda(()  ; -> str | nil
        ; 返回最近一次抛出点的上下文。
        ;
        ; **返回**
        ;   (str|nil) - 抛出点上下文；尚未抛出过时为 nil
        self->_data->context
    )
    self->cause = lambda(()  ; -> Error | nil
        ; 返回原因链的上一级错误。
        ;
        ; **返回**
        ;   (Error|nil) - 原因错误；无原因时为 nil
        self->_data->cause
    )
    self->details = lambda(()  ; -> table | nil
        ; 返回错误附带的结构化详情表。
        ;
        ; **返回**
        ;   (table|nil) - 构造时传入的详情表；未提供时为 nil
        self->_data->details
    )
    self->raise = lambda((\@key (context '_Unset))  ; -> never
        ; 抛出自身；内部委托给函数式 Raise。
        ;
        ; **参数**
        ;   ?context  (str|nil) - 覆盖抛出上下文；省略时沿用已有上下文或自动取调用者
        ;
        ; **返回**
        ;   (never) - 总是抛出错误对象，不返回
        Raise(self ?context context)
    )
    self->warn = lambda(()  ; -> self
        ; 以原生 warn 队列输出当前错误描述，不抛出；描述末尾追加换行。
        ;
        ; **返回**
        ;   (Error) - self
        warn("%s\n" _TopDescription(self))
        self
    )
    self->print = lambda((\@optional g_port "g")  ; -> self
        ; 将当前错误描述写入输出端口，末尾追加换行，不抛出错误对象本身。
        ;
        ; **参数**
        ;   g_port  (any) - 可选输出端口；省略或 nil 写 poport；支持原生输出端口与 ycIO 端口
        ;
        ; **返回**
        ;   (Error) - self
        let((t_text g_sym g_cls g_ok)
            t_text = strcat(_TopDescription(self) "\n")
            cond(
                (g_port == nil
                    unless(errset(printf("%s" t_text) nil)
                        WriteError("%A->print: write to poport failed"
                            className(self))->raise(?context nil)
                    )
                )
                (portp(g_port)
                    unless(outportp(g_port)
                        _Fail("%A->print: expected an output port, got %A"
                            className(self) g_port)
                    )
                    unless(errset(fprintf(g_port "%s" t_text) nil)
                        WriteError("%A->print: port write failed"
                            className(self))->raise(?context nil)
                    )
                )
                (t
                    g_sym = when(findNamespace("ycIO")
                        findSymbol("Port" ?namespace "ycIO")
                    )
                    g_cls = when(g_sym errset(findClass(g_sym) nil))
                    g_ok = g_cls && classp(g_port car(g_cls))
                    unless(g_ok
                        g_sym = when(findNamespace("ycIO")
                            findSymbol("StringPort" ?namespace "ycIO")
                        )
                        g_cls = when(g_sym errset(findClass(g_sym) nil))
                        g_ok = g_cls && classp(g_port car(g_cls))
                    )
                    unless(g_ok
                        _Fail("%A->print: expected an output port or ycIO port, got %A"
                            className(self) g_port)
                    )
                    g_port->write(t_text)
                )
            )
            self
        )
    )
    self->toSkill = lambda((\@key (includeDetails nil))  ; -> list
        ; 返回错误快照。
        ;
        ; **参数**
        ;   ?includeDetails (t|nil) - 非 nil 时在快照末尾附带 details 表
        ;
        ; **返回**
        ;   (list) - (类名 消息 来源 上下文 原因快照 [details])
        let((res)
            res = list(
                className(self)
                self->_data->message
                self->_data->source
                self->_data->context
                if(self->_data->cause
                    self->_data->cause->toSkill(?includeDetails includeDetails)
                    nil
                )
            )
            when(includeDetails
                res = append(res list(self->_data->details))
            )
            res
        )
    )
    t
)
)


defmethod(initializeInstance (self(Error) \@rest _args)
    ; 为 Error 及全部子类安装访问器与抛出方法。
    ;
    ; **参数**
    ;   self  (Error) - 新建实例
    ;
    ; **返回**
    ;   (t) - 安装完成
    _InstallError(self)
)


procedure(_PreviewText(t_text n_max)  ; -> str
    ; 生成显示用文本预览；超长时按 UTF-8 字符边界裁剪。
    ;
    ; **参数**
    ;   t_text  (str) - 原始文本
    ;   n_max   (int) - 最大字节数
    ;
    ; **返回**
    ;   (str) - 不超过上限时返回原文；超长时保留前缀并附省略标记
    let((n_len t_preview n_cut)
        n_len = length(t_text)
        if(n_len > n_max
        then
            ; substring 按字节截断；去掉可能落在多字节字符中间的不完整尾部。
            t_preview = pcreReplace(
                pcreCompile("[\\xC2-\\xDF]$|[\\xE0-\\xEF][\\x80-\\xBF]?$|[\\xF0-\\xF4][\\x80-\\xBF]{0,2}$")
                substring(t_text 1 n_max)
                ""
                0
            )
            n_cut = n_len - length(t_preview)
            lsprintf("%s ... (%d byte%s omitted)"
                t_preview n_cut if(n_cut == 1 "" "s"))
        else
            t_text
        )
    )
)


defmethod(printself (self(Error))  ; -> str
    ; 返回错误对象的打印描述串。
    ;
    ; **参数**
    ;   self  (Error) - 错误实例
    ;
    ; **返回**
    ;   (str) - 类名(字段=值, ...) 形式；message 只显示前 1000 字节，
    ;           cause 只显示类名、不展开原因链
    let((g_cause)
        g_cause = when(self->_data->cause className(self->_data->cause))
        lsprintf("%A(message=%A, source=%A, context=%A, cause=%A, details=%A)"
            className(self)
            _PreviewText(self->_data->message _MaxMessageBytes)
            self->_data->source
            self->_data->context
            g_cause
            self->_data->details)
    )
)


procedure(Error(t_fmt \@key (source "ycException::Error") (cause nil) (details nil) \@rest l_args)  ; -> Error
    ; 构造通用错误对象。
    ;
    ; **参数**
    ;   t_fmt    (str)      - 消息或格式串
    ;   ?source  (str|nil)  - 默认来源；显式 nil 表示无来源
    ;   ?cause   (Error|nil) - 原因错误
    ;   ?details (table|nil) - 结构化详情表
    ;   l_args   (list)     - 格式参数；为空时 t_fmt 原样作为消息
    ;
    ; **返回**
    ;   (Error) - 新错误对象
    New('Error t_fmt l_args source cause ?details details)
)


ycExceptionDef(IOError Error ?source "ycException::IOError")
    ; IOError：文件、端口等底层 I/O 失败。
    ;
    ; **返回**
    ;   (IOError) - 构造器 ycException::IOError(t_fmt ...) 返回错误对象

ycExceptionDef(PathNotFoundError IOError ?source "ycException::PathNotFoundError")
    ; PathNotFoundError：目标路径不存在。
    ;
    ; **返回**
    ;   (PathNotFoundError) - 构造器 ycException::PathNotFoundError(t_fmt ...) 返回错误对象

ycExceptionDef(BrokenSymlinkError PathNotFoundError ?source "ycException::BrokenSymlinkError")
    ; BrokenSymlinkError：符号链接存在，但目标路径不存在。
    ;
    ; **返回**
    ;   (BrokenSymlinkError) - 构造器 ycException::BrokenSymlinkError(t_fmt ...) 返回错误对象

ycExceptionDef(NotFileError IOError ?source "ycException::NotFileError")
    ; NotFileError：目标路径存在，但不是普通文件。
    ;
    ; **返回**
    ;   (NotFileError) - 构造器 ycException::NotFileError(t_fmt ...) 返回错误对象

ycExceptionDef(NotDirectoryError IOError ?source "ycException::NotDirectoryError")
    ; NotDirectoryError：目标路径存在，但不是目录。
    ;
    ; **返回**
    ;   (NotDirectoryError) - 构造器 ycException::NotDirectoryError(t_fmt ...) 返回错误对象

ycExceptionDef(AlreadyExistsError IOError ?source "ycException::AlreadyExistsError")
    ; AlreadyExistsError：创建目标时路径已经存在。
    ;
    ; **返回**
    ;   (AlreadyExistsError) - 构造器 ycException::AlreadyExistsError(t_fmt ...) 返回错误对象

ycExceptionDef(DirectoryNotEmptyError IOError ?source "ycException::DirectoryNotEmptyError")
    ; DirectoryNotEmptyError：删除目录时目录非空。
    ;
    ; **返回**
    ;   (DirectoryNotEmptyError) - 构造器 ycException::DirectoryNotEmptyError(t_fmt ...) 返回错误对象

ycExceptionDef(PermissionError IOError ?source "ycException::PermissionError")
    ; PermissionError：目标路径权限不允许所需操作。
    ;
    ; **返回**
    ;   (PermissionError) - 构造器 ycException::PermissionError(t_fmt ...) 返回错误对象

ycExceptionDef(NotReadableError PermissionError ?source "ycException::NotReadableError")
    ; NotReadableError：目标路径不可读。
    ;
    ; **返回**
    ;   (NotReadableError) - 构造器 ycException::NotReadableError(t_fmt ...) 返回错误对象

ycExceptionDef(NotWritableError PermissionError ?source "ycException::NotWritableError")
    ; NotWritableError：目标路径不可写。
    ;
    ; **返回**
    ;   (NotWritableError) - 构造器 ycException::NotWritableError(t_fmt ...) 返回错误对象

ycExceptionDef(NotExecutableError PermissionError ?source "ycException::NotExecutableError")
    ; NotExecutableError：目标路径不可执行。
    ;
    ; **返回**
    ;   (NotExecutableError) - 构造器 ycException::NotExecutableError(t_fmt ...) 返回错误对象

ycExceptionDef(OpenError IOError ?source "ycException::OpenError")
    ; OpenError：无法打开目标文件或端口。
    ;
    ; **返回**
    ;   (OpenError) - 构造器 ycException::OpenError(t_fmt ...) 返回错误对象

ycExceptionDef(ReadError IOError ?source "ycException::ReadError")
    ; ReadError：读取目标时底层失败。
    ;
    ; **返回**
    ;   (ReadError) - 构造器 ycException::ReadError(t_fmt ...) 返回错误对象

ycExceptionDef(WriteError IOError ?source "ycException::WriteError")
    ; WriteError：写入目标时底层失败。
    ;
    ; **返回**
    ;   (WriteError) - 构造器 ycException::WriteError(t_fmt ...) 返回错误对象

ycExceptionDef(FlushError IOError ?source "ycException::FlushError")
    ; FlushError：刷新目标缓冲时失败。
    ;
    ; **返回**
    ;   (FlushError) - 构造器 ycException::FlushError(t_fmt ...) 返回错误对象

ycExceptionDef(SeekError IOError ?source "ycException::SeekError")
    ; SeekError：定位目标端口时失败。
    ;
    ; **返回**
    ;   (SeekError) - 构造器 ycException::SeekError(t_fmt ...) 返回错误对象

ycExceptionDef(OperationError IOError ?source "ycException::OperationError")
    ; OperationError：无法归入更具体类别的文件系统操作失败。
    ;
    ; **返回**
    ;   (OperationError) - 构造器 ycException::OperationError(t_fmt ...) 返回错误对象

ycExceptionDef(ArgumentError Error ?source "ycException::ArgumentError")
    ; ArgumentError：调用方传参或调用方式错误。
    ;
    ; **返回**
    ;   (ArgumentError) - 构造器 ycException::ArgumentError(t_fmt ...) 返回错误对象

ycExceptionDef(ValueError Error ?source "ycException::ValueError")
    ; ValueError：取值非法或格式不符。
    ;
    ; **返回**
    ;   (ValueError) - 构造器 ycException::ValueError(t_fmt ...) 返回错误对象

ycExceptionDef(TypeError ArgumentError ?source "ycException::TypeError")
    ; TypeError：参数类型不符。
    ;
    ; **返回**
    ;   (TypeError) - 构造器 ycException::TypeError(t_fmt ...) 返回错误对象

ycExceptionDef(RangeError ValueError ?source "ycException::RangeError")
    ; RangeError：索引、长度、数值或时间越界。
    ;
    ; **返回**
    ;   (RangeError) - 构造器 ycException::RangeError(t_fmt ...) 返回错误对象

ycExceptionDef(ParseError ValueError ?source "ycException::ParseError")
    ; ParseError：输入文本的语法或结构无法解析。
    ;
    ; **返回**
    ;   (ParseError) - 构造器 ycException::ParseError(t_fmt ...) 返回错误对象

ycExceptionDef(DecodeError ValueError ?source "ycException::DecodeError")
    ; DecodeError：输入文本解码失败。
    ;
    ; **返回**
    ;   (DecodeError) - 构造器 ycException::DecodeError(t_fmt ...) 返回错误对象

ycExceptionDef(EncodeError ValueError ?source "ycException::EncodeError")
    ; EncodeError：值无法表示为目标格式。
    ;
    ; **返回**
    ;   (EncodeError) - 构造器 ycException::EncodeError(t_fmt ...) 返回错误对象

ycExceptionDef(KeyError ValueError ?source "ycException::KeyError")
    ; KeyError：字典或映射中不存在请求的键。
    ;
    ; **返回**
    ;   (KeyError) - 构造器 ycException::KeyError(t_fmt ...) 返回错误对象

ycExceptionDef(StateError Error ?source "ycException::StateError")
    ; StateError：对象或资源的当前状态不允许该操作。
    ;
    ; **返回**
    ;   (StateError) - 构造器 ycException::StateError(t_fmt ...) 返回错误对象

ycExceptionDef(DependencyError Error ?source "ycException::DependencyError")
    ; DependencyError：操作依赖的模块或特性尚未加载。
    ;
    ; **返回**
    ;   (DependencyError) - 构造器 ycException::DependencyError(t_fmt ...) 返回错误对象

ycExceptionDef(NotSupportedError Error ?source "ycException::NotSupportedError")
    ; NotSupportedError：请求的格式、特性或操作不受支持。
    ;
    ; **返回**
    ;   (NotSupportedError) - 构造器 ycException::NotSupportedError(t_fmt ...) 返回错误对象

ycExceptionDef(InternalError Error ?source "ycException::InternalError")
    ; InternalError：内部不变量被破坏或进入“本不该发生”的分支。
    ;
    ; **返回**
    ;   (InternalError) - 构造器 ycException::InternalError(t_fmt ...) 返回错误对象

ycExceptionDef(NativeError Error ?source "ycException::NativeError")
    ; NativeError：原生 error() 的包装。
    ;
    ; **返回**
    ;   (NativeError) - 构造器 ycException::NativeError(t_fmt ...) 返回错误对象

ycExceptionDef(ControlError Error ?source "ycException::ControlError")
    ; ControlError：外来 throw 的包装；原始载荷不可恢复。
    ;
    ; **返回**
    ;   (ControlError) - 构造器 ycException::ControlError(t_fmt ...) 返回错误对象


; ---------- construction ----------

procedure(New(s_class t_fmt l_args g_source g_cause \@key (details nil))  ; -> Error
    ; 构造指定错误类的实例；供各构造器与跨模块子类共用。
    ;
    ; **参数**
    ;   s_class  (sym)       - 错误类名
    ;   t_fmt    (str)       - 消息或格式串
    ;   l_args   (list)      - 格式参数；为空时 t_fmt 原样作为消息
    ;   g_source (str|nil)   - 来源
    ;   g_cause  (Error|nil) - 原因错误
    ;   ?details (table|nil) - 结构化详情表
    ;
    ; **返回**
    ;   (Error) - 指定类的新实例；参数非法或类不是 Error 子类时抛出 ycException::ArgumentError
    let((res err msg)
        unless(symbolp(s_class) && s_class != t
            _Fail("ycException::New: class must be a symbol other than t, got %A"
                s_class)
        )
        unless(stringp(t_fmt)
            _Fail("ycException::New: message format must be a string, got %A"
                t_fmt)
        )
        unless(listp(l_args)
            _Fail("ycException::New: format arguments must be a list, got %A"
                l_args)
        )
        unless(g_source == nil || stringp(g_source)
            _Fail("ycException::New: source must be a string or nil, got %A"
                g_source)
        )
        unless(g_cause == nil || classp(g_cause 'Error)
            _Fail("ycException::New: cause must be an Error or nil, got %A"
                g_cause)
        )
        unless(details == nil || tablep(details)
            _Fail("ycException::New: details must be a table or nil, got %A"
                details)
        )
        msg = if(l_args apply('lsprintf t_fmt l_args) t_fmt)
        res = errset(
            makeInstance(s_class ?_data makeInstance('_ErrorData
                ?message msg
                ?source g_source
                ?cause g_cause
                ?details details
            ))
            nil
        )
        unless(res
            _Fail("ycException::New: cannot construct %A: %A"
                s_class errset.errset)
        )
        err = car(res)
        unless(classp(err 'Error)
            _Fail("ycException::New: %A is not a ycException::Error subclass"
                s_class)
        )
        err
    )
)


; ---------- raising ----------

procedure(Raise(g_err \@key (context '_Unset))  ; -> never
    ; 抛出错误对象；函数式入口，与 e->raise(...) 等价。
    ;
    ; **参数**
    ;   g_err    (Error)     - 待抛出的错误对象
    ;   ?context (str|nil)   - 覆盖上下文；省略时沿用已有上下文或自动取调用者
    ;
    ; **返回**
    ;   (never) - 总是抛出错误对象，不返回；参数非法时抛出 ycException::ArgumentError
    unless(classp(g_err 'Error)
        _Fail("ycException::Raise: expected a ycException::Error, got %A"
            g_err)
    )
    unless(context == '_Unset || context == nil || stringp(context)
        _Fail("ycException::Raise: context must be a string or nil, got %A"
            context)
    )
    _Throw(_ResolveContext(g_err context))
)


procedure(LastRaised()  ; -> Error | nil
    ; 返回最近一次通过 Raise / raise 抛出的错误对象。
    ;
    ; **返回**
    ;   (Error|nil) - 最近一次抛出的错误对象；尚未抛出过时为 nil
    _LastRaisedError
)


procedure(_ResolveContext(g_err g_context)  ; -> Error
    ; 解析抛出上下文；需要换上下文时生成同类型副本。
    ;
    ; **参数**
    ;   g_err      (Error)   - 原错误对象
    ;   g_context  (str|nil|sym) - 上下文值或 _Unset 哨兵
    ;
    ; **返回**
    ;   (Error) - 上下文符合要求的对象；原对象保持不变
    let((ctx)
        ctx = if(g_context == '_Unset
        then
            if(g_err->context()
            then
                g_err->context()
            else
                _AutoContext()
            )
        else
            g_context
        )
        if(ctx == g_err->context()
        then
            g_err
        else
            _WithContext(g_err ctx)
        )
    )
)


procedure(_WithContext(g_err g_context)  ; -> Error
    ; 复制错误对象并替换上下文。
    ;
    ; **参数**
    ;   g_err      (Error)   - 原错误对象
    ;   g_context  (str|nil) - 新上下文
    ;
    ; **返回**
    ;   (Error) - 同类型副本；消息、来源、上下文、原因链与 details 保持不变
    makeInstance(className(g_err) ?_data makeInstance('_ErrorData
        ?message g_err->message()
        ?source g_err->source()
        ?context g_context
        ?cause g_err->cause()
        ?details g_err->details()
    ))
)


procedure(_Throw(g_err)  ; -> never
    ; 以内部标签抛出错误载荷。
    ;
    ; **参数**
    ;   g_err  (Error) - 待抛出的错误对象
    ;
    ; **返回**
    ;   (never) - 总是抛出，不返回；参数非法时抛出 ycException::ArgumentError
    unless(classp(g_err 'Error)
        _Fail("ycException: _Throw: expected a ycException::Error, got %A"
            g_err)
    )
    ; 先记录再抛出；顶层无 ycTry 时退化为原生 error() 输出，之后仍可查询完整错误数据。
    _LastRaisedError = g_err
    if(boundp('_TryDepth) && fixp(_TryDepth) && _TryDepth > 0
    then
        throw('_Raise list(_Raised g_err))
    else
        error("%s" _TopDescription(g_err))
    )
)


procedure(_TopDescription(g_err)  ; -> str
    ; 生成顶层错误描述：类名、可选上下文与消息预览。
    ;
    ; **参数**
    ;   g_err  (Error) - 错误对象
    ;
    ; **返回**
    ;   (str) - 可读的单行描述；超长消息按显示上限裁剪
    let((text t_name)
        t_name = lsprintf("%A" className(g_err))
        when(length(t_name) > 13 && substring(t_name 1 13) == "ycException::"
            t_name = substring(t_name 14)
        )
        text = t_name
        when(g_err->context()
            text = lsprintf("%s @%s" text g_err->context())
        )
        lsprintf("%s | %s" text _PreviewText(g_err->message() _MaxMessageBytes))
    )
)


; ---------- auto context ----------

procedure(_IsInternalFrame(t_base)  ; -> t | nil
    ; 判断函数基础名是否属于异常模块内部帧。
    ;
    ; **参数**
    ;   t_base  (str) - 去命名空间前缀后的函数名
    ;
    ; **返回**
    ;   (t|nil) - 内部帧为 t
    member(t_base list(
        "Raise"
        "raise"
        "_Throw"
        "_WithContext"
        "_ResolveContext"
        "_AutoContext"
        "_Try"
        "load"
        "eval"
        "apply"
        "funcall"
    ))
)


procedure(_AutoContext()  ; -> str | nil
    ; 尽力从调用栈自动获取抛出点上下文。
    ;
    ; getCallingFunction 不可用时静默回退 nil；匿名帧与字符串帧被跳过。
    ;
    ; **返回**
    ;   (str|nil) - 第一个非内部的命名函数；取不到时为 nil
    let((i f name base prev res)
        i = 1
        while(i <= 16 && !res
            f = errset(getCallingFunction(i) nil)
            when(f
                f = car(f)
            )
            when(symbolp(f)
                name = symbolToString(f)
                base = pcreReplace(pcreCompile("^.*::") name "" 0)
                unless(name == prev || _IsInternalFrame(base)
                    res = name
                )
                prev = name
            )
            i++
        )
        res
    )
)


; ---------- native mapping ----------

procedure(_ErrorFromInfo(g_info)  ; -> Error
    ; 把 errset.errset 信息包装为 TypeError、NativeError 或 ControlError。
    ;
    ; 原生参数错误（消息含 argument 关键字）归类为 TypeError；其余原生
    ; 错误为 NativeError，外来 throw 为 ControlError。errset.errset 不提供
    ; 原始调用函数，自动包装时 source 固定为 nil。
    ;
    ; **参数**
    ;   g_info  (list|nil) - errset.errset 的内容
    ;
    ; **返回**
    ;   (Error) - 包装后的错误对象；信息缺失时为 NativeError("unknown error")
    prog((kind message item msgList)
        unless(g_info
            return(New('NativeError "unknown error" nil nil nil))
        )
        kind = car(g_info)
        when(symbolp(kind)
            kind = symbolToString(kind)
        )
        foreach(item g_info
            when(listp(item)
                msgList = item
            )
        )
        when(msgList
            message = car(msgList)
        )
        when(stringp(message)
            message = pcreReplace(pcreCompile("^\\*Error\\* ") message "" 0)
        )
        unless(stringp(message)
            message = "unknown error"
        )
        return(New(
            if(kind == "throw"
            then
                'ControlError
            else
                ; 只对本来会归为 NativeError 的原生错误按 argument 关键字细分。
                if(pcreMatchp("(?i)argument (#[0-9]+|for keyword|should be)" message)
                then
                    'TypeError
                else
                    'NativeError
                )
            )
            message
            nil
            nil
            nil
        ))
    )
)


unuseNamespace("ycException")

; END
