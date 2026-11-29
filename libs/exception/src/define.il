useNamespace("ycException")


defmacro(ycExceptionDef (s_name s_parent \@key (source '_Unset))
    ; 一步定义 ycException::Error 的子类及其构造器。
    ;
    ; 展开为同名的 defclass 与 procedure；构造器支持格式串、?source、
    ; ?cause、?details 与格式参数。子类名必须先在本模块 ns.il 中登记，
    ; 父类必须已加载且属于 ycException::Error 继承链。
    ; ?source 省略时取类名的基础名；需要模块前缀时显式传入。
    ;
    ; **参数**
    ;   s_name    (sym)     - 子类名，不参与求值
    ;   s_parent  (sym)     - 父类名，不参与求值
    ;   ?source   (str|nil) - 生成构造器的默认来源；省略时取类名基础名
    ;
    ; **返回**
    ;   (progn) - 展开为类定义与构造器定义；参数非法时以 error() 中断
    let((src formals parentClass errorClass nativeClass controlClass)
        unless(symbolp(s_name) && s_name != nil && s_name != t
            error("ycExceptionDef: class name must be a non-nil symbol other than t")
        )
        unless(symbolp(s_parent) && s_parent != nil && s_parent != t
            error("ycExceptionDef: parent must be a non-nil symbol other than t")
        )
        unless(source == '_Unset || source == nil || stringp(source)
            error("ycExceptionDef: ?source must be a string or nil")
        )
        src = if(source == '_Unset symbolToString(s_name) source)
        parentClass = errset(findClass(s_parent) nil)
        when(parentClass
            parentClass = car(parentClass)
        )
        unless(parentClass
            error("ycExceptionDef: parent %A is not a loaded class" s_parent)
        )
        errorClass = findClass('ycException::Error)
        unless(errorClass && subclassp(parentClass errorClass)
            error("ycExceptionDef: parent %A must be a ycException::Error subclass"
                s_parent)
        )
        nativeClass = findClass('ycException::NativeError)
        controlClass = findClass('ycException::ControlError)
        when(or(
                (nativeClass && subclassp(parentClass nativeClass))
                (controlClass && subclassp(parentClass controlClass))
            )
            error("ycExceptionDef: parent %A is a boundary error class and cannot be extended"
                s_parent)
        )
        formals = list(s_name 't_fmt
            '\@key list('source src) list('cause nil) list('details nil)
            '\@rest 'l_args)
        `progn(
            defclass(,s_name (,s_parent) ())
            procedure(,formals
                ycException:::New(',s_name t_fmt l_args source cause
                    ?details details)
            )
        )
    )
)


unuseNamespace("ycException")

; END
