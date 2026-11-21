useNamespace("ycException")


defmacro(ycExceptionDef (s_name s_parent \@key (source nil))
    ; 一步定义 ycException::Error 的子类及其构造器。
    ;
    ; 展开为同名的 defclass 与 procedure；构造器支持格式串、?source、
    ; ?cause 与格式参数。子类名必须先在本模块 ns.il 中登记，父类必须已加载。
    ; ?source 省略时取类名的基础名；需要模块前缀时显式传入。
    ;
    ; **参数**
    ;   s_name    (sym)      - 子类名（不求值）
    ;   s_parent  (sym)      - 父类名（不求值，必须是已加载的错误类）
    ;   ?source   (str|nil)  - 生成构造器的默认来源；省略取类名基础名
    ;
    ; **返回**
    ;   (progn) - 展开为类定义与构造器定义；参数非法时以 error() 中断
    let((name parent src formals)
        name = s_name
        parent = s_parent
        unless(symbolp(name) && name != t
            error("ycExceptionDef: class name must be a symbol other than t")
        )
        unless(symbolp(parent) && parent != t
            error("ycExceptionDef: parent must be a symbol other than t")
        )
        unless(source == nil || stringp(source)
            error("ycExceptionDef: ?source must be a string or nil")
        )
        src = if(source source symbolToString(name))
        formals = list(name 't_fmt
            '\@key list('source src) list('cause nil)
            '\@rest 'l_args)
        `progn(
            defclass(,name (,parent) ())
            procedure(,formals
                ycException:::New(',name t_fmt l_args source cause)
            )
        )
    )
)


unuseNamespace("ycException")

; END
