let((v n)
    v = ycErrorCase(ycException::IOError("io")
        (ycException::IOError
            "io-hit"
        )
        (t
            "default"
        )
    )
    _Assert(v == "io-hit"  "case: single class match")

    v = ycErrorCase(ycException::IOError("io")
        (ycException::ValueError
            "value"
        )
        (t
            "default"
        )
    )
    _Assert(v == "default"  "case: default branch")

    v = ycErrorCase(ycException::IOError("io")
        (ycException::ValueError
            "value"
        )
    )
    _Assert(v == nil  "case: no match without default")

    v = ycErrorCase(ycException::ValueError("v")
        ((ycException::IOError ycException::ValueError)
            "multi"
        )
        (t
            "default"
        )
    )
    _Assert(v == "multi"  "case: multiple classes")

    v = ycErrorCase(ycException::TypeError("t")
        ((ycException::IOError ycException::ValueError)
            "multi"
        )
        ((ycException::TypeError)
            "type"
        )
        (t
            "default"
        )
    )
    _Assert(v == "type"  "case: later multi class")

    v = ycErrorCase(ycException::IOError("io")
        (ycException::Error
            "base"
        )
    )
    _Assert(v == "base"  "case: base class matches subclass")

    v = ycErrorCase(ycException::IOError("io")
        (ycException::IOError
            "specific"
        )
        (ycException::Error
            "base"
        )
    )
    _Assert(v == "specific"  "case: specific clause first")

    v = ycErrorCase(ycException::IOError("io")
        (ycException::Error
            "base"
        )
        (ycException::IOError
            "specific"
        )
    )
    _Assert(v == "base"  "case: parent clause shadows later child")

    n = 0
    v = ycErrorCase({
            n++
            ycException::IOError("once")
        }
        (ycException::IOError
            n
        )
    )
    _Assert(n == 1  "case: expression evaluated once")
    _Assert(v == 1  "case: clause sees evaluated value")

    v = ycErrorCase(ycException::ValueError("v")
        (ycException::ValueError
            1
            2
            3
        )
        (t
            0
        )
    )
    _Assert(v == 3  "case: returns last clause form")

    ycErrorCase(ycException::Error("x")
        (ycException::Error
            _Assert(t  "case: nested assertion form")
        )
    )

    v = ycErrorCase(ycException::NativeError("n")
        (ycException::NativeError
            "native"
        )
        (ycException::Error
            "base"
        )
    )
    _Assert(v == "native"  "case: NativeError clause")

    v = ycErrorCase(ycException::ControlError("c")
        (ycException::ControlError
            "control"
        )
        (ycException::Error
            "base"
        )
    )
    _Assert(v == "control"  "case: ControlError clause")

    _AssertError(lambda(()
        ycErrorCase(42
            (t
                1
            )
        )
    ) "case: rejects non-Error expression")

    _AssertError(lambda(()
        evalstring("ycErrorCase(ycException::Error(\"x\"))")
    ) "case: rejects empty clause list")

    _AssertError(lambda(()
        evalstring("ycErrorCase(ycException::Error(\"x\") (t 1) (ycException::IOError 2))")
    ) "case: rejects t before last clause")

    _AssertError(lambda(()
        evalstring("ycErrorCase(ycException::Error(\"x\") 1)")
    ) "case: rejects non-list clause")

    _AssertErrorMsg(lambda(()
        evalstring("ycErrorCase(ycException::Error(\"x\") (() 1))")
    ) "class list must not be empty" "case: rejects empty class list")

    _AssertError(lambda(()
        evalstring("ycErrorCase(ycException::Error(\"x\") (ycException::IOError))")
    ) "case: rejects empty clause body")

    _AssertError(lambda(()
        evalstring("ycErrorCase(ycException::Error(\"x\") ((ycException::IOError 1) 2))")
    ) "case: rejects non-symbol class list element")

    let((probeSym)
        makeNamespace("ycCaseProbe")
        addToNamespace("ycCaseProbe" list("ValueError"))
        probeSym = findSymbol("ValueError" ?namespace "ycCaseProbe")
        _AssertErrorClass(lambda(()
            ycException::_ResolveErrorClass(probeSym)
        ) 'ycException::ArgumentError
            "case: qualified non-class does not fall back")
    )
)

_TestChildDone = t

; END
