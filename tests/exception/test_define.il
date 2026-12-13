ycExceptionDef(ExcBBError ycException::IOError ?source "test::BB")
    ; 测试用错误类：继承 IOError，默认来源 test::BB。
    ;
    ; **返回**
    ;   (ExcBBError) - 构造器返回错误对象

ycExceptionDef(ExcDefaultError ycException::ValueError)
    ; 测试用错误类：继承 ValueError，省略 ?source。
    ;
    ; **返回**
    ;   (ExcDefaultError) - 构造器返回错误对象

ycExceptionDef(ExcNilDefault ExcBBError ?source nil)
    ; 测试用错误类：显式 ?source nil，默认来源应为 nil。
    ;
    ; **返回**
    ;   (ExcNilDefault) - 构造器返回错误对象

defclass(ExcNativeChild (ycException::NativeError) ())


let((e inner caught d)
    e = ExcBBError("bb")
    _Assert(classp(e 'ExcBBError)  "define: generated class")
    _Assert(classp(e 'ycException::IOError)  "define: parent class")
    _Assert(classp(e 'ycException::Error)  "define: base class")
    _Assert(e->source() == "test::BB"  "define: default source")
    _Assert(e->message() == "bb"  "define: message")

    e = ExcBBError("x" ?source "override")
    _Assert(e->source() == "override"  "define: source override")

    e = ExcBBError("x" ?source nil)
    _Assert(e->source() == nil  "define: nil source")

    inner = ycException::ValueError("inner")
    e = ExcBBError("outer" ?cause inner)
    _Assert(e->cause() == inner  "define: cause passthrough")

    d = makeTable("defineDetails")
    d['code] = 42
    e = ExcBBError("detail" ?details d)
    _Assert(e->details() == d  "define: details argument")

    e = ExcBBError("%s-%d" "a" 7)
    _Assert(e->message() == "a-7"  "define: format arguments")

    e = ExcDefaultError("default")
    _Assert(classp(e 'ExcDefaultError)  "define: second generated class")
    _Assert(classp(e 'ycException::ValueError)  "define: second parent")
    _Assert(e->source() == "ExcDefaultError"  "define: default source from name")

    e = ExcNilDefault("nil-default")
    _Assert(classp(e 'ExcNilDefault)  "define: generated child of generated class")
    _Assert(e->source() == nil  "define: explicit nil source at definition")

    e = ycException::New('ExcBBError "factory" nil "src" inner)
    _Assert(classp(e 'ExcBBError)  "define: New factory class")
    _Assert(e->source() == "src"  "define: New factory source")
    _Assert(e->cause() == inner  "define: New factory cause")

    _Assert(printself(ExcBBError("print")) == "ExcBBError(message=\"print\", source=\"test::BB\", context=nil, cause=nil, details=nil)"
        "define: inherited printself")

    _Assert(_TestSeqEq(
            ExcBBError("snap")->toSkill()
            list('ExcBBError "snap" "test::BB" nil nil)
        )
        "define: inherited toSkill")

    _Assert(_TestSeqEq(
            ExcBBError("snap-detail" ?details d)->toSkill(?includeDetails t)
            list('ExcBBError "snap-detail" "test::BB" nil nil d)
        )
        "define: inherited toSkill details")

    caught = _ExcCatch(lambda(()
        ExcBBError("raised")->raise(?context "define-ctx")
    ))
    _Assert(classp(caught 'ExcBBError)  "define: inherited raise class")
    _Assert(caught->context() == "define-ctx"  "define: inherited raise context")

    ycTry(
        ExcBBError("try")->raise()
        ?except(ex)
            _Assert(classp(ex 'ExcBBError)  "define: try catches generated class")
    )

    ycErrorCase(ExcBBError("case")
        (ExcBBError
            _Assert(t  "define: error case matches generated class")
        )
        (t
            _Assert(nil  "define: error case wrong branch")
        )
    )

    _AssertError(lambda(()
        ExcBBError(42)
    ) "define: constructor rejects non-string format")

    _AssertError(lambda(()
        ExcBBError("x" ?source 42)
    ) "define: constructor rejects non-string source")

    _AssertError(lambda(()
        ExcBBError("x" ?cause "bad")
    ) "define: constructor rejects non-Error cause")

    _AssertError(lambda(()
        ExcBBError("x" ?details "bad")
    ) "define: constructor rejects non-table details")

    _AssertError(lambda(()
        evalstring("ycExceptionDef(42 ycException::IOError)")
    ) "define: rejects non-symbol class name")

    _AssertError(lambda(()
        evalstring("ycExceptionDef(ExcBadParent \"parent\")")
    ) "define: rejects non-symbol parent")

    _AssertError(lambda(()
        evalstring("ycExceptionDef(ExcBadSource ycException::IOError ?source 42)")
    ) "define: rejects non-string source")

    _AssertError(lambda(()
        evalstring("ycExceptionDef(nil ycException::IOError)")
    ) "define: rejects nil class name")

    _AssertError(lambda(()
        evalstring("ycExceptionDef(ExcBadNil nil)")
    ) "define: rejects nil parent")

    _AssertError(lambda(()
        evalstring("ycExceptionDef(ExcBadOpt ycException::IOError ?bogus 1)")
    ) "define: rejects unknown option")

    _AssertErrorMsg(lambda(()
        evalstring("ycExceptionDef(ExcBadNative ycException::NativeError)")
    ) "boundary error class"
        "define: rejects NativeError parent")

    _AssertErrorMsg(lambda(()
        evalstring("ycExceptionDef(ExcBadControl ycException::ControlError)")
    ) "boundary error class"
        "define: rejects ControlError parent")

    _AssertErrorMsg(lambda(()
        evalstring("ycExceptionDef(ExcBadNativeChild ExcNativeChild)")
    ) "boundary error class"
        "define: rejects NativeError subclass parent")

    _AssertErrorMsg(lambda(()
        evalstring("ycExceptionDef(ExcBadClass ycPathLib::Path)")
    ) "must be a ycException::Error subclass"
        "define: rejects non-Error parent")

    _AssertErrorMsg(lambda(()
        evalstring("ycExceptionDef(ExcUnknownClass NoSuchExcParent)")
    ) "not a loaded class"
        "define: rejects unknown parent")
    _AssertErrorClass(lambda(()
        evalstring("ycExceptionDef(ExcUnknownClass NoSuchExcParent)")
    ) 'ycException::ArgumentError
        "define: misuse is ArgumentError")

    _Assert(classp(ycException::ArgumentError("a") 'ycException::Error)
        && classp(ycException::ValueError("v") 'ycException::Error)
        && classp(ycException::TypeError("t") 'ycException::ArgumentError)
        && classp(ycException::RangeError("r") 'ycException::ValueError)
        && classp(ycException::ParseError("p") 'ycException::ValueError)
        && classp(ycException::DecodeError("d") 'ycException::ValueError)
        && classp(ycException::EncodeError("e") 'ycException::ValueError)
        && classp(ycException::KeyError("k") 'ycException::ValueError)
        && classp(ycException::StateError("s") 'ycException::Error)
        && classp(ycException::DependencyError("d") 'ycException::Error)
        && classp(ycException::NotSupportedError("n") 'ycException::Error)
        && classp(ycException::InternalError("i") 'ycException::Error)
        "define: base classes form the expected hierarchy")
    _Assert(ycException::KeyError("k")->source() == "ycException::KeyError"
        "define: KeyError default source")
)

_TestChildDone = t

; END
