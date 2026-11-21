procedure(_ExcCatch(g_thunk "g")  ; -> any
    ; 执行可能抛错的 thunk，取出 ycException 错误对象。
    ;
    ; **参数**
    ;   g_thunk  (funobj) - 零参 thunk
    ;
    ; **返回**
    ;   (any) - 捕获到的 Error；正常返回时为返回值；原生错误为 nil
    let((res payload)
        ycException::_TryDepth = ycException::_TryDepth + 1
        res = errset(catch('ycException::_Raise funcall(g_thunk)) nil)
        ycException::_TryDepth = ycException::_TryDepth - 1
        when(res
            payload = car(res)
            when(listp(payload) && car(payload) == 'ycException::_Raised
                payload = cadr(payload)
            )
        )
        payload
    )
)


procedure(_ExcCtxThrow()  ; -> never
    ; 在命名函数中抛出无显式上下文的错误，用于自动上下文测试。
    ;
    ; **返回**
    ;   (never) - 总是抛出
    ycException::IOError("ctx")->raise()
)


defclass(ExcNotError () ())


_TestRun("ycException" 142
    "test_error.il"
    "test_try.il"
    "test_case.il"
    "test_define.il"
)

; END
