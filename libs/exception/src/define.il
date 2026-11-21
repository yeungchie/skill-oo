useNamespace("ycException")


defmacro(ycExceptionDef (\@rest l_args)
    ; 一步定义 ycException::Error 的子类及其构造器。
    ;
    ; 展开为同名的 defclass 与 procedure；构造器支持格式串、?source、
    ; ?cause、?details 与格式参数。子类名必须先在本模块 ns.il 中登记，
    ; 父类必须已加载且属于 ycException::Error 继承链。
    ; ?source 省略时取类名的基础名；需要模块前缀时显式传入。
    ;
    ; **参数**
    ;   l_args  (list) - 子类名、父类名与可选的 ?source 值
    ;
    ; **返回**
    ;   (progn) - 展开为类定义与构造器定义；参数非法时以 error() 中断
    let((name parent src srcSet rest item formals parentClass errorClass
            nativeClass controlClass)
        name = car(l_args)
        parent = cadr(l_args)
        rest = cddr(l_args)
        unless(symbolp(name) && name != nil && name != t
            error("ycExceptionDef: class name must be a non-nil symbol other than t")
        )
        unless(symbolp(parent) && parent != nil && parent != t
            error("ycExceptionDef: parent must be a non-nil symbol other than t")
        )
        parentClass = errset(findClass(parent) nil)
        when(parentClass
            parentClass = car(parentClass)
        )
        unless(parentClass
            error("ycExceptionDef: parent %A is not a loaded class" parent)
        )
        errorClass = findClass('ycException::Error)
        unless(errorClass && subclassp(parentClass errorClass)
            error("ycExceptionDef: parent %A must be a ycException::Error subclass"
                parent)
        )
        nativeClass = findClass('ycException::NativeError)
        controlClass = findClass('ycException::ControlError)
        when(or(
                (nativeClass && subclassp(parentClass nativeClass))
                (controlClass && subclassp(parentClass controlClass))
            )
            error("ycExceptionDef: parent %A is a boundary error class and cannot be extended"
                parent)
        )
        while(rest
            item = car(rest)
            cond(
                (item == '?source
                    when(srcSet
                        error("ycExceptionDef: duplicate ?source")
                    )
                    unless(cdr(rest)
                        error("ycExceptionDef: ?source requires a value")
                    )
                    src = cadr(rest)
                    unless(src == nil || stringp(src)
                        error("ycExceptionDef: ?source must be a string or nil")
                    )
                    srcSet = t
                    rest = cddr(rest)
                )
                (t
                    error("ycExceptionDef: unknown option %A" item)
                )
            )
        )
        unless(srcSet
            src = symbolToString(name)
        )
        formals = list(name 't_fmt
            '\@key list('source src) list('cause nil) list('details nil)
            '\@rest 'l_args)
        `progn(
            defclass(,name (,parent) ())
            procedure(,formals
                ycException:::New(',name t_fmt l_args source cause
                    ?details details)
            )
        )
    )
)


unuseNamespace("ycException")

; END
