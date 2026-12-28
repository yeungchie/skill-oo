;--------------------------
; Program  : ycPretty(src/formatter.il)
; Language : Cadence Skill
;--------------------------

useNamespace("ycPretty")

defclass(_FormatterData () (
    ; _FormatterData 数据桶：Formatter 的值与各项格式选项，构造后只读。
    _value(
        \@initarg _value
        \@initform nil
    )
    _maxDepth(
        \@initarg _maxDepth
        \@initform 6
    )
    _maxItems(
        \@initarg _maxItems
        \@initform 32
    )
    _maxString(
        \@initarg _maxString
        \@initform 160
    )
    _maxLength(
        \@initarg _maxLength
        \@initform 4096
    )
    _width(
        \@initarg _width
        \@initform nil
    )
    _indent(
        \@initarg _indent
        \@initform "  "
    )
    _placeholder(
        \@initarg _placeholder
        \@initform "..."
    )
))

defclass(Formatter () (
    ; Formatter 实例：持有待格式化值与布局选项；每个配置方法返回新对象。
    _data(
        \@initarg _data
        \@initform nil
    )
    width()
    indent()
    maxDepth()
    maxItems()
    maxString()
    maxLength()
    placeholder()
    str()
    print()
))

defmethod(printself (self(Formatter))  ; -> str
    ; 返回 Formatter 的打印描述串。
    ;
    ; **返回**
    ;   (str) - 含当前布局选项的摘要
    lsprintf("<%A width=%A indent=%A maxDepth=%d maxItems=%d maxString=%d maxLength=%d placeholder=%A>"
        className(self)
        self->_data->_width
        self->_data->_indent
        self->_data->_maxDepth
        self->_data->_maxItems
        self->_data->_maxString
        self->_data->_maxLength
        self->_data->_placeholder)
)

; ---------- 构造 ----------

procedure(_MkFormatter(g_value n_maxDepth n_maxItems n_maxString n_maxLength g_width t_indent t_placeholder "gxxxxgtt")  ; -> Formatter
    ; 用已校验的选项构造 Formatter 实例（内部实现）。
    ;
    ; **参数**
    ;   g_value      (any)     - 待格式化值
    ;   n_maxDepth   (int)     - 最大展开深度
    ;   n_maxItems   (int)     - 每容器最多显示项数
    ;   n_maxString  (int)     - 字符串最多保留码点数
    ;   n_maxLength  (int)     - 总文本最多码点数
    ;   g_width      (int|nil) - 行宽
    ;   t_indent     (str)     - 每层缩进单位
    ;   t_placeholder (str)    - 截断占位符
    ;
    ; **返回**
    ;   (Formatter) - 新实例
    makeInstance('Formatter ?_data makeInstance('_FormatterData
        ?_value g_value
        ?_maxDepth n_maxDepth
        ?_maxItems n_maxItems
        ?_maxString n_maxString
        ?_maxLength n_maxLength
        ?_width g_width
        ?_indent t_indent
        ?_placeholder t_placeholder))
)

procedure(Formatter(g_value \@key (maxDepth 6) (maxItems 32) (maxString 160) (maxLength 4096) (width nil) (indent "  ") (placeholder "...") "gxxxxgtt")  ; -> Formatter
    ; 构造持有值与布局选项的格式化器。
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
    ;   (Formatter) - 新格式化器；选项非法时抛出 ArgumentError 或 RangeError
    _CheckOptions("ycPretty::Formatter" maxDepth maxItems maxString maxLength width indent placeholder)
    _MkFormatter(g_value maxDepth maxItems maxString maxLength width indent placeholder)
)

; ---------- 方法安装 ----------

inScheme(
procedure(_InstallFormatter(self "g")  ; -> t
    ; 把 Formatter 的全部方法安装到实例。
    ;
    ; **参数**
    ;   self  (Formatter) - 目标实例
    ;
    ; **返回**
    ;   (t) - 安装完成
    let((g_data)
        g_data = self->_data
        self->width = lambda((g_width "g")  ; -> Formatter
            ; 设置行宽并返回新 Formatter；原对象不变。
            ;
            ; **参数**
            ;   g_width  (int|nil) - 行宽；nil 表示不换行
            ;
            ; **返回**
            ;   (Formatter) - 新实例；非法值抛出 RangeError
            _CheckWidth("ycPretty::Formatter->width" g_width)
            _MkFormatter(
                g_data->_value
                g_data->_maxDepth g_data->_maxItems g_data->_maxString g_data->_maxLength
                g_width g_data->_indent g_data->_placeholder
            )
        )

        self->indent = lambda((g_indent "g")  ; -> Formatter
            ; 设置每层缩进单位并返回新 Formatter；原对象不变。
            ;
            ; **参数**
            ;   g_indent  (str) - 每层缩进单位
            ;
            ; **返回**
            ;   (Formatter) - 新实例；非法值抛出 ArgumentError
            _CheckText("ycPretty::Formatter->indent" "indent" g_indent nil)
            _MkFormatter(
                g_data->_value
                g_data->_maxDepth g_data->_maxItems g_data->_maxString g_data->_maxLength
                g_data->_width g_indent g_data->_placeholder
            )
        )

        self->maxDepth = lambda((g_maxDepth "g")  ; -> Formatter
            ; 设置最大展开深度并返回新 Formatter；原对象不变。
            ;
            ; **参数**
            ;   g_maxDepth  (int) - 最大展开深度
            ;
            ; **返回**
            ;   (Formatter) - 新实例；非法值抛出 RangeError
            _CheckDepth("ycPretty::Formatter->maxDepth" g_maxDepth)
            _MkFormatter(
                g_data->_value
                g_maxDepth g_data->_maxItems g_data->_maxString g_data->_maxLength
                g_data->_width g_data->_indent g_data->_placeholder
            )
        )

        self->maxItems = lambda((g_maxItems "g")  ; -> Formatter
            ; 设置每容器最多显示项数并返回新 Formatter；原对象不变。
            ;
            ; **参数**
            ;   g_maxItems  (int) - 每容器项数上限
            ;
            ; **返回**
            ;   (Formatter) - 新实例；非法值抛出 RangeError
            _CheckPositive("ycPretty::Formatter->maxItems" "maxItems" g_maxItems)
            _MkFormatter(
                g_data->_value
                g_data->_maxDepth g_maxItems g_data->_maxString g_data->_maxLength
                g_data->_width g_data->_indent g_data->_placeholder
            )
        )

        self->maxString = lambda((g_maxString "g")  ; -> Formatter
            ; 设置字符串码点上限并返回新 Formatter；原对象不变。
            ;
            ; **参数**
            ;   g_maxString  (int) - 字符串码点上限
            ;
            ; **返回**
            ;   (Formatter) - 新实例；非法值抛出 RangeError
            _CheckPositive("ycPretty::Formatter->maxString" "maxString" g_maxString)
            _MkFormatter(
                g_data->_value
                g_data->_maxDepth g_data->_maxItems g_maxString g_data->_maxLength
                g_data->_width g_data->_indent g_data->_placeholder
            )
        )

        self->maxLength = lambda((g_maxLength "g")  ; -> Formatter
            ; 设置总文本码点上限并返回新 Formatter；原对象不变。
            ;
            ; **参数**
            ;   g_maxLength  (int) - 总文本码点上限
            ;
            ; **返回**
            ;   (Formatter) - 新实例；非法值抛出 RangeError
            _CheckPositive("ycPretty::Formatter->maxLength" "maxLength" g_maxLength)
            _MkFormatter(
                g_data->_value
                g_data->_maxDepth g_data->_maxItems g_data->_maxString g_maxLength
                g_data->_width g_data->_indent g_data->_placeholder
            )
        )

        self->placeholder = lambda((g_placeholder "g")  ; -> Formatter
            ; 设置截断占位符并返回新 Formatter；原对象不变。
            ;
            ; **参数**
            ;   g_placeholder  (str) - 截断占位符
            ;
            ; **返回**
            ;   (Formatter) - 新实例；非法值抛出 ArgumentError
            _CheckText("ycPretty::Formatter->placeholder" "placeholder" g_placeholder t)
            _MkFormatter(
                g_data->_value
                g_data->_maxDepth g_data->_maxItems g_data->_maxString g_data->_maxLength
                g_data->_width g_data->_indent g_placeholder
            )
        )

        self->str = lambda(()  ; -> str
            ; 按当前选项格式化为字符串。
            ;
            ; **返回**
            ;   (str) - 格式化文本
            Format(
                g_data->_value
                ?maxDepth g_data->_maxDepth
                ?maxItems g_data->_maxItems
                ?maxString g_data->_maxString
                ?maxLength g_data->_maxLength
                ?width g_data->_width
                ?indent g_data->_indent
                ?placeholder g_data->_placeholder
            )
        )

        self->print = lambda((\@key (port nil) (newline nil) "gg")  ; -> t
            ; 按当前选项格式化并写入端口。
            ;
            ; **参数**
            ;   ?port     (any)   - 输出端口；nil 写 poport
            ;   ?newline  (t|nil) - 非 nil 时末尾追加换行
            ;
            ; **返回**
            ;   (t) - 写入成功
            let((t_text)
                t_text = Format(
                    g_data->_value
                    ?maxDepth g_data->_maxDepth
                    ?maxItems g_data->_maxItems
                    ?maxString g_data->_maxString
                    ?maxLength g_data->_maxLength
                    ?width g_data->_width
                    ?indent g_data->_indent
                    ?placeholder g_data->_placeholder
                )
                when(newline t_text = strcat(t_text "\n"))
                _WritePort(t_text port "ycPretty::Formatter->print")
            )
            t
        )
        t
    )
)
)

inScheme(
defmethod(initializeInstance (self(Formatter) \@rest _args)  ; -> t
    ; 构造 Formatter 实例时安装全部方法集。
    ;
    ; **参数**
    ;   _args  (list) - 附加初始化参数（忽略）
    ;
    ; **返回**
    ;   (t) - 安装完成
    _InstallFormatter(self)
    t
)
)

unuseNamespace("ycPretty")

; END
