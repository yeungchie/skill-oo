let((v e res caught)
    ; ---------- normal return ----------

    _TryOrder = nil
    v = ycTry(1 2 3)
    _Assert(v == 3  "try: returns last body value")

    ; ---------- handlers ----------

    v = ycTry(
        ycException::Raise(ycException::Error("x"))
        ?except(e)
            e->message()
    )
    _Assert(v == "x"  "try: handler return value")

    v = ycTry(
        ycException::Raise(ycException::Error("x"))
        ?except
            "bare"
    )
    _Assert(v == "bare"  "try: ?except without binding")

    v = ycTry(
        ycException::Raise(ycException::Error("x"))
        ?except()
            "empty"
    )
    _Assert(v == "empty"  "try: ?except() without binding")

    v = ycTry(
        1
        ?except(e)
            "not-run"
    )
    _Assert(v == 1  "try: handler not run on success")

    ; ---------- finally ----------

    _TryOrder = nil
    v = ycTry(
        _TryOrder = tconc(_TryOrder 'body)
        7
        ?finally
            _TryOrder = tconc(_TryOrder 'finally)
    )
    _Assert(v == 7  "try: finally keeps return value")
    _Assert(_TestSeqEq(car(_TryOrder) list('body 'finally))
        "try: finally runs on success")

    _TryOrder = nil
    v = ycTry(
        _TryOrder = tconc(_TryOrder 'body)
        ycException::Raise(ycException::Error("x"))
        ?except(e)
            _TryOrder = tconc(_TryOrder 'except)
            "handled"
        ?finally
            _TryOrder = tconc(_TryOrder 'finally)
    )
    _Assert(v == "handled"  "try: handler value with finally")
    _Assert(_TestSeqEq(car(_TryOrder) list('body 'except 'finally))
        "try: handler runs before finally")

    _TryOrder = nil
    v = ycTry(
        _TryOrder = tconc(_TryOrder 'body)
        error("native")
        ?except(e)
            _TryOrder = tconc(_TryOrder 'except)
            classp(e 'ycException::NativeError)
        ?finally
            _TryOrder = tconc(_TryOrder 'finally)
    )
    _Assert(v  "try: native error reaches handler")
    _Assert(_TestSeqEq(car(_TryOrder) list('body 'except 'finally))
        "try: finally runs on native error")

    _TryOrder = nil
    v = ycTry(
        _TryOrder = tconc(_TryOrder 'body)
        throw('exc_try_foreign 1)
        ?except(e)
            _TryOrder = tconc(_TryOrder 'except)
            classp(e 'ycException::ControlError)
        ?finally
            _TryOrder = tconc(_TryOrder 'finally)
    )
    _Assert(v  "try: foreign throw reaches handler")
    _Assert(_TestSeqEq(car(_TryOrder) list('body 'except 'finally))
        "try: finally runs on foreign throw")

    _TryOrder = nil
    v = _ExcCatch(lambda(()
        ycTry(
            _TryOrder = tconc(_TryOrder 'body)
            ycException::Raise(ycException::Error("x"))
            ?finally
                _TryOrder = tconc(_TryOrder 'finally)
        )
    ))
    _Assert(classp(v 'ycException::Error)  "try: rethrows without handler")
    _Assert(_TestSeqEq(car(_TryOrder) list('body 'finally))
        "try: finally runs before rethrow")

    v = _ExcCatch(lambda(()
        ycTry(error("native-no-handler"))
    ))
    _Assert(classp(v 'ycException::NativeError)
        "try: native error rethrown without handler")

    _AssertErrorMsg(lambda(()
        ycTry(error("native-detail"))
    ) "native-detail" "try: top-level native error keeps message")

    ; ---------- grouping and nesting ----------

    v = ycTry(
        {
            _TryOrder = tconc(_TryOrder 'block)
            _TryOrder = tconc(_TryOrder 'block2)
            9
        }
    )
    _Assert(v == 9  "try: brace grouping")

    _TryOrder = nil
    v = ycTry(
        ycTry(
            ycException::Raise(ycException::Error("inner"))
            ?except(e)
                _TryOrder = tconc(_TryOrder 'inner)
                "inner-value"
        )
        ?finally
            _TryOrder = tconc(_TryOrder 'outer)
    )
    _Assert(v == "inner-value"  "try: nested inner handler")
    _Assert(_TestSeqEq(car(_TryOrder) list('inner 'outer))
        "try: nested order inner then outer")

    v = _ExcCatch(lambda(()
        ycTry(
            ycTry(1)
            ycException::Raise(ycException::Error("outer-after-inner"))
            ?except(e)
                "outer-caught"
        )
    ))
    _Assert(v == "outer-caught"
        "try: outer catch survives inner try")

    _TryOrder = nil
    v = _ExcCatch(lambda(()
        ycTry(
            ycTry(
                ycException::Raise(ycException::Error("inner"))
                ?except(e)
                    e->raise()
                ?finally
                    _TryOrder = tconc(_TryOrder 'inner_finally)
            )
            ?except(e)
                _TryOrder = tconc(_TryOrder 'outer)
                "outer-value"
        )
    ))
    _Assert(v == "outer-value"  "try: inner rethrow reaches outer")
    _Assert(_TestSeqEq(car(_TryOrder) list('inner_finally 'outer))
        "try: inner finally before outer handler")

    caught = _ExcCatch(lambda(()
        ycTry(
            ycException::Raise(ycException::Error("x"))
            ?except(e)
                e->raise(?context "rethrown")
        )
    ))
    _Assert(caught->context() == "rethrown"  "try: handler rethrow context")

    ; ---------- marker and native compatibility ----------

    v = ycTry(
        ycException::Error("returned")
        ?except(e)
            "caught"
    )
    _Assert(classp(v 'ycException::Error)
        "try: normal Error return is not a throw")
    _Assert(v->message() == "returned"  "try: normal Error value kept")

    v = ycTry(
        errset(ycException::Error("swallowed")->raise() nil)
        ?except(e)
            "caught"
    )
    _Assert(v == nil  "try: inner errset swallows raise")

    let((markerSym)
        markerSym = findSymbol("_Raised" ?namespace "ycException")
        v = ycTry(
            list(markerSym ycException::Error("normal-marker"))
            ?except(e)
                "caught"
        )
        _Assert(car(v) == markerSym
            "try: normal marker-shaped list is not a throw")
    )

    res = errset(
        ycTry(
            ycException::Raise(ycException::Error("x"))
            ?except(e)
                e->raise()
        )
        nil
    )
    _Assert(res == nil  "try: errset catches rethrow")
    _Assert(car(errset.errset) == "error"
        "try: top-level rethrow becomes native error")
    _AssertErrorMsg(lambda(()
        ycTry(
            ycException::Raise(ycException::Error("rethrow-detail"))
            ?except(e)
                e->raise()
        )
    ) "rethrow-detail" "try: top-level rethrow keeps message")

    _TryOrder = nil
    res = errset(
        ycTry(
            ycException::Raise(ycException::Error("x"))
            ?except(e)
                error("handler-native")
            ?finally
                _TryOrder = tconc(_TryOrder 'finally)
        )
        nil
    )
    _Assert(res == nil  "try: handler native error propagates")
    _Assert(_TestSeqEq(car(_TryOrder) list('finally))
        "try: finally runs when handler errors")

    res = errset(
        ycTry(
            ycException::Raise(ycException::Error("x"))
            ?except(e)
                "handled"
            ?finally
                error("cleanup")
        )
        nil
    )
    _Assert(res == nil  "try: finally error overrides result")

    ; ---------- expansion errors ----------

    _AssertError(lambda(()
        evalstring("ycTry(?except(e) e)")
    ) "try: empty body rejected")

    _AssertError(lambda(()
        evalstring("ycTry(1 ?except(e) e ?except(f) f)")
    ) "try: duplicate ?except rejected")

    _AssertError(lambda(()
        evalstring("ycTry(1 ?finally 2 ?finally 3)")
    ) "try: duplicate ?finally rejected")

    _AssertError(lambda(()
        evalstring("ycTry(1 ?finally 2 ?except(e) e)")
    ) "try: ?except after ?finally rejected")

    _AssertError(lambda(()
        evalstring("ycTry(1 ?bogus 2)")
    ) "try: unknown keyword rejected")

    _AssertError(lambda(()
        evalstring("ycTry(1 ?bogus() 2)")
    ) "try: unknown list keyword rejected")

    _AssertError(lambda(()
        evalstring("ycTry(1 ?except(a b) a)")
    ) "try: multiple handler bindings rejected")

    _AssertError(lambda(()
        evalstring("ycTry(1 ?except(nil) 1)")
    ) "try: nil handler binding rejected")

    _AssertError(lambda(()
        evalstring("ycTry(1 ?except(t) 1)")
    ) "try: t handler binding rejected")

    _AssertError(lambda(()
        evalstring("ycTry(1 ?finally(e) e)")
    ) "try: ?finally binding rejected")

    v = ycTry(
        1
        ?except(e)
            "never"
        ?finally()
            2
    )
    _Assert(v == 1  "try: ?finally() accepted")
)

_TestChildDone = t

; END
