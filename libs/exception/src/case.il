useNamespace("ycException")


procedure(_ResolveErrorClass(s_class "s")  ; -> sym
    ; 解析 ycErrorCase 分支中的类名：全限定名原样解析；未限定名先在当前命名空间
    ; 查找同名符号，找到但不是 Error 子类时直接报错，不回落；找不到再回退到
    ; ycException::同名类。
    ;
    ; **参数**
    ;   s_class  (sym) - 分支中的类符号
    ;
    ; **返回**
    ;   (sym) - 解析后的限定类名；类不存在或不是 Error 子类时抛出 ycException::ArgumentError
    let((cls t_name errorClass sym)
        t_name = symbolToString(s_class)
        cls = findClass(s_class)
        unless(cls || getSymbolNamespace(s_class) != getSymbolNamespace('t)
            sym = findSymbol(t_name ?namespace "ycException")
            when(sym
                cls = findClass(sym)
            )
        )
        unless(cls
            _Fail("ycErrorCase: class not found: %A" s_class)
        )
        errorClass = findClass('ycException::Error)
        unless(errorClass && subclassp(cls errorClass)
            _Fail("ycErrorCase: %A is not a ycException::Error subclass" s_class)
        )
        className(cls)
    )
)


defmacro(ycErrorCase (g_expr \@rest l_clauses)
    ; 按错误类分派：像 case 一样写类名分支，匹配继承链。
    ;
    ; 每个分支是一个表：首元素为类符号、类符号列表或 t；t 必须最后。
    ; 表达式只求值一次；无匹配且无 t 时返回 nil。分支先写具体子类，
    ; 再写父类，否则父类分支会截走子类。
    ; 未限定类名先在当前命名空间查找同名符号，找到但不是 Error 子类时直接报错，
    ; 不回落；找不到再回退到 ycException::同名类。已限定类名原样解析。
    ;
    ; **参数**
    ;   g_expr     (form) - 待检查的错误表达式（不求值，交给展开）
    ;   l_clauses  (list) - 类分支表
    ;
    ; **返回**
    ;   (any) - 匹配分支的最后一个表达式值；无匹配为 nil；参数非法时抛出 ycException::ArgumentError
    let((v clauses clause target forms tests test sawDefault errClass resolved)
        errClass = 'ycException::Error
        v = gensym()
        unless(l_clauses
            _Fail("ycErrorCase: at least one clause is required")
        )
        foreach(clause l_clauses
            unless(listp(clause) && clause
                _Fail("ycErrorCase: each clause must be a non-empty list")
            )
            target = car(clause)
            forms = cdr(clause)
            unless(forms
                _Fail("ycErrorCase: clause requires at least one body form")
            )
            cond(
                (target == t
                    when(sawDefault
                        _Fail("ycErrorCase: t clause must be last")
                    )
                    sawDefault = t
                    test = t
                )
                (target == nil
                    _Fail("ycErrorCase: class list must not be empty")
                )
                (symbolp(target)
                    when(sawDefault
                        _Fail("ycErrorCase: t clause must be last")
                    )
                    unless(target != nil && target != t
                        _Fail("ycErrorCase: class name must be a symbol other than t or nil")
                    )
                    resolved = _ResolveErrorClass(target)
                    test = list('classp v list('quote resolved))
                )
                (listp(target)
                    when(sawDefault
                        _Fail("ycErrorCase: t clause must be last")
                    )
                    unless(target
                        _Fail("ycErrorCase: class list must not be empty")
                    )
                    tests = nil
                    foreach(cls target
                        unless(symbolp(cls) && cls != nil && cls != t
                            _Fail("ycErrorCase: class list elements must be symbols other than t or nil")
                        )
                        resolved = _ResolveErrorClass(cls)
                        tests = tconc(tests list('classp v list('quote resolved)))
                    )
                    test = cons('or cdr(tests))
                )
                (t
                    _Fail("ycErrorCase: clause head must be a class symbol, a class list, or t")
                )
            )
            clauses = tconc(clauses cons(test forms))
        )
        clauses = car(clauses)
        `let((,v)
            ,v = ,g_expr
            unless(classp(,v ',errClass)
                _Fail("ycErrorCase: expected a ycException::Error, got %A" ,v)
            )
            cond(,@clauses)
    )
)
)


unuseNamespace("ycException")

; END
