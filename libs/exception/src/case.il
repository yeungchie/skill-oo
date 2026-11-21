useNamespace("ycException")


defmacro(ycErrorCase (g_expr \@rest l_clauses)
    ; 按错误类分派：像 case 一样写类名分支，匹配继承链。
    ;
    ; 每个分支是一个表：首元素为类符号、类符号列表或 t；t 必须最后。
    ; 表达式只求值一次；无匹配且无 t 时返回 nil。分支先写具体子类，
    ; 再写父类，否则父类分支会截走子类。
    ;
    ; **参数**
    ;   g_expr     (form) - 待检查的错误表达式（不求值，交给展开）
    ;   l_clauses  (list) - 类分支表
    ;
    ; **返回**
    ;   (any) - 匹配分支的最后一个表达式值；无匹配为 nil；参数非法时以 error() 中断
    let((v clauses clause target forms tests test sawDefault errClass)
        errClass = 'Error
        v = gensym()
        unless(l_clauses
            error("ycErrorCase: at least one clause is required")
        )
        foreach(clause l_clauses
            unless(listp(clause) && clause
                error("ycErrorCase: each clause must be a non-empty list")
            )
            target = car(clause)
            forms = cdr(clause)
            unless(forms
                error("ycErrorCase: clause requires at least one body form")
            )
            cond(
                (target == t
                    when(sawDefault
                        error("ycErrorCase: t clause must be last")
                    )
                    sawDefault = t
                    test = t
                )
                (target == nil
                    error("ycErrorCase: class list must not be empty")
                )
                (symbolp(target)
                    when(sawDefault
                        error("ycErrorCase: t clause must be last")
                    )
                    unless(target != nil && target != t
                        error("ycErrorCase: class name must be a symbol other than t or nil")
                    )
                    test = list('classp v list('quote target))
                )
                (listp(target)
                    when(sawDefault
                        error("ycErrorCase: t clause must be last")
                    )
                    unless(target
                        error("ycErrorCase: class list must not be empty")
                    )
                    tests = nil
                    foreach(cls target
                        unless(symbolp(cls) && cls != nil && cls != t
                            error("ycErrorCase: class list elements must be symbols other than t or nil")
                        )
                        tests = tconc(tests list('classp v list('quote cls)))
                    )
                    test = cons('or cdr(tests))
                )
                (t
                    error("ycErrorCase: clause head must be a class symbol, a class list, or t")
                )
            )
            clauses = tconc(clauses cons(test forms))
        )
        clauses = car(clauses)
        `let((,v)
            ,v = ,g_expr
            unless(classp(,v ',errClass)
                error("ycErrorCase: expected a ycException::Error, got %A" ,v)
            )
            cond(,@clauses)
    )
)
)


unuseNamespace("ycException")

; END
