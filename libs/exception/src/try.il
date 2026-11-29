useNamespace("ycException")


procedure(_Catch(g_thunk)  ; -> any
    ; 内部捕获助手：在动态 _TryDepth 绑定下执行 thunk。
    ;
    ; **参数**
    ;   g_thunk  (funobj) - 零参 thunk
    ;
    ; **返回**
    ;   (any) - 捕获到的 Error；正常返回时为返回值；原生错误为 nil
    let((res payload outer)
        outer = 0
        when(boundp('_TryDepth) && fixp(_TryDepth) && _TryDepth > 0
            outer = _TryDepth
        )
        let(((_TryDepth (outer + 1)))
            res = errset(catch('_Raise funcall(g_thunk)) nil)
        )
        when(res
            payload = car(res)
            when(listp(payload) && car(payload) == _Raised
                payload = cadr(payload)
            )
        )
        payload
    )
)


procedure(_Try(g_body g_except g_finally)  ; -> any
    ; ycTry 的运行时实现：执行本体、分派错误并保证清理段执行。
    ;
    ; **参数**
    ;   g_body     (funobj) - 零参本体
    ;   g_except   (funobj|nil) - 错误处理器；nil 表示继续抛出
    ;   g_finally  (funobj|nil) - 零参清理段
    ;
    ; **返回**
    ;   (any) - 本体或处理器的返回值；无处理器时错误继续抛出
    let((res info err result outer)
        outer = 0
        when(boundp('_TryDepth) && fixp(_TryDepth) && _TryDepth > 0
            outer = _TryDepth
        )
        let(((_TryDepth (outer + 1)))
            res = errset(catch('_Raise funcall(g_body)) nil)
            unless(res
                info = errset.errset
            )
        )
        unwindProtect(
            result = cond(
                (!res
                    err = _ErrorFromInfo(info)
                    if(g_except
                    then
                        funcall(g_except err)
                    else
                        Raise(err)
                    )
                )
                (and(
                        listp(car(res))
                        car(car(res)) == _Raised
                    )
                    err = cadr(car(res))
                    if(g_except
                    then
                        funcall(g_except err)
                    else
                        Raise(err)
                    )
                )
                (t
                    car(res)
                )
            )
            when(g_finally
                funcall(g_finally)
            )
        )
        result
    )
)


unuseNamespace("ycException")


defmacro(ycTry (\@rest l_args)
    ; 语句级捕获：本体在最前，?except 与 ?finally 作为分段关键字。
    ;
    ; ?except 与 ?except() 等效；?except(e) 把错误对象绑定到局部变量 e。
    ; ?finally 在正常返回、抛出与原生错误路径上都执行。宏形参只能用 @rest，
    ; 关键字在展开期扫描；隐藏变量用 gensym() 生成。
    ;
    ; **参数**
    ;   l_args  (list) - 本体形式，后接可选的 ?except / ?finally 段
    ;
    ; **返回**
    ;   (any) - 展开为 ycException::_Try(...)；参数或分段非法时抛出 ycException::ArgumentError
    let((stage bodyForms exceptForms finallyForms exceptVar sawExcept sawFinally
            bodyList exceptList finallyList exceptLambda finallyLambda tmp)
        stage = 'body
        foreach(item l_args
            cond(
                ((item == '?except)
                    when(sawExcept
                        _Fail("ycTry: duplicate ?except")
                    )
                    when(sawFinally
                        _Fail("ycTry: ?except must appear before ?finally")
                    )
                    sawExcept = t
                    stage = 'except
                )
                ((listp(item) && car(item) == '?except)
                    when(sawExcept
                        _Fail("ycTry: duplicate ?except")
                    )
                    when(sawFinally
                        _Fail("ycTry: ?except must appear before ?finally")
                    )
                    unless(cdr(item) == nil
                        unless(length(cdr(item)) == 1
                            _Fail("ycTry: ?except(...) accepts at most one binding")
                        )
                        exceptVar = cadr(item)
                        unless(symbolp(exceptVar)
                                && exceptVar != nil
                                && exceptVar != t
                            _Fail("ycTry: ?except(...) binding must be a symbol other than t or nil")
                        )
                    )
                    sawExcept = t
                    stage = 'except
                )
                ((item == '?finally)
                    when(sawFinally
                        _Fail("ycTry: duplicate ?finally")
                    )
                    sawFinally = t
                    stage = 'finally
                )
                ((listp(item) && car(item) == '?finally)
                    when(sawFinally
                        _Fail("ycTry: duplicate ?finally")
                    )
                    unless(cdr(item) == nil
                        _Fail("ycTry: ?finally does not accept a binding")
                    )
                    sawFinally = t
                    stage = 'finally
                )
                ((and
                        listp(item)
                        symbolp(car(item))
                        pcreMatchp("^\\?" symbolToString(car(item)))
                    )
                    _Fail("ycTry: unknown keyword %A" car(item))
                )
                ((symbolp(item) && pcreMatchp("^\\?" symbolToString(item)))
                    _Fail("ycTry: unknown keyword %A" item)
                )
                (t
                    cond(
                        (stage == 'body
                            bodyForms = tconc(bodyForms item)
                        )
                        (stage == 'except
                            exceptForms = tconc(exceptForms item)
                        )
                        (t
                            finallyForms = tconc(finallyForms item)
                        )
                    )
                )
            )
        )
        unless(car(bodyForms)
            _Fail("ycTry: body is empty")
        )
        when(sawExcept
            unless(car(exceptForms)
                _Fail("ycTry: ?except requires at least one handler form")
            )
        )
        bodyList = car(bodyForms)
        exceptList = car(exceptForms)
        finallyList = car(finallyForms)
        exceptLambda = if(sawExcept
        then
            if(exceptVar
            then
                `lambda((,exceptVar) ,@exceptList)
            else
                tmp = gensym()
                `lambda((,tmp) ,@exceptList)
            )
        else
            nil
        )
        finallyLambda = if(sawFinally
        then
            `lambda(() ,@finallyList)
        else
            nil
        )
        `ycException::_Try(
            lambda(() ,@bodyList)
            ,exceptLambda
            ,finallyLambda
        )
    )
)

; END
