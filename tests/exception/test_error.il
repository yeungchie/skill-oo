let((e inner outer caught depthSym long1000 long1001 long1500 preview i zh d topMsg)
    ; ---------- construction ----------

    e = ycException::Error("hello")
    _Assert(classp(e 'ycException::Error)  "error: base class")
    _Assert(e->message() == "hello"  "error: message")
    _Assert(e->source() == "ycException::Error"  "error: default source")
    _Assert(e->context() == nil  "error: context initially nil")
    _Assert(e->cause() == nil  "error: cause initially nil")

    e = ycException::IOError("file not found: %s" "/a/b")
    _Assert(e->message() == "file not found: /a/b"  "error: format arguments")
    _Assert(e->source() == "ycException::IOError"  "error: subclass default source")
    _Assert(classp(e 'ycException::IOError)  "error: subclass classp")
    _Assert(classp(e 'ycException::Error)  "error: subclass matches base")

    e = ycException::ValueError("plain %")
    _Assert(e->message() == "plain %"  "error: literal percent without arguments")

    e = ycException::Error("%d%%" 50)
    _Assert(e->message() == "50%"  "error: percent escape with arguments")

    e = ycException::TypeError("a %d b %d" 1 ?source "src" 2)
    _Assert(e->message() == "a 1 b 2"  "error: key between format arguments")
    _Assert(e->source() == "src"  "error: explicit source")

    e = ycException::Error("no source" ?source nil)
    _Assert(e->source() == nil  "error: explicit nil source")

    inner = ycException::ValueError("inner")
    outer = ycException::IOError("outer" ?cause inner)
    _Assert(outer->cause() == inner  "error: cause passthrough")

    d = makeTable("errorDetails")
    d['line] = 7
    d['column] = 3
    _Assert(ycException::Error("no-details")->details() == nil
        "error: details default nil")
    e = ycException::Error("detail" ?details d)
    _Assert(e->details() == d  "error: details table")
    _Assert(e->details()['line] == 7  "error: details lookup")
    _Assert(_TestSeqEq(
            e->toSkill()
            list('ycException::Error "detail" "ycException::Error" nil nil)
        )
        "error: toSkill keeps core shape")
    _Assert(_TestSeqEq(
            e->toSkill(?includeDetails t)
            list('ycException::Error "detail" "ycException::Error" nil nil d)
        )
        "error: toSkill includes details")
    _AssertError(lambda(()
        ycException::Error("x" ?details "bad")
    ) "constructor: rejects non-table details")

    e = ycException::NativeError("native")
    _Assert(classp(e 'ycException::NativeError)  "error: NativeError class")
    _Assert(e->source() == "ycException::NativeError"  "error: NativeError source")

    e = ycException::ControlError("control")
    _Assert(classp(e 'ycException::ControlError)  "error: ControlError class")

    ; ---------- snapshots and printing ----------

    e = ycException::IOError("snap" ?source "src" ?cause inner)
    _Assert(_TestSeqEq(
            e->toSkill()
            list('ycException::IOError "snap" "src" nil inner->toSkill())
        )
        "error: toSkill snapshot")

    e = ycException::IOError("printed")
    _Assert(printself(e) == "ycException::IOError(message=\"printed\", source=\"ycException::IOError\", context=nil, cause=nil, details=nil)"
        "error: printself without context")

    caught = _ExcCatch(lambda(()
        ycException::IOError("ctx" ?cause inner)->raise(?context "where")
    ))
    _Assert(printself(caught) == strcat(
            "ycException::IOError(message=\"ctx\", source=\"ycException::IOError\", "
            "context=\"where\", cause=ycException::ValueError, details=nil)"
        )
        "error: printself with context")

    long1000 = ""
    i = 0
    while(i < 1000
        long1000 = strcat(long1000 "x")
        i++
    )
    long1001 = strcat(long1000 "x")
    long1500 = long1000
    i = 0
    while(i < 500
        long1500 = strcat(long1500 "x")
        i++
    )

    e = ycException::Error(long1500)
    _Assert(e->message() == long1500  "error: long message kept complete")
    _ExcCatch(lambda(() e->raise()))
    _Assert(length(ycException::LastRaised()->message()) == 1500
        "last raised: long message kept complete")
    preview = printself(e)
    _Assert(index(preview "ycException::Error(message=\"")
        "error: long printself keeps class prefix")
    _Assert(index(preview "bytes omitted")
        "error: long printself marks truncation")
    _Assert(length(preview) < 1200  "error: long printself is shortened")

    e = ycException::Error(long1000)
    _Assert(printself(e) == lsprintf(
            "ycException::Error(message=\"%s\", source=\"ycException::Error\", context=nil, cause=nil, details=nil)"
            long1000
        )
        "error: 1000-byte message is not truncated")
    e = ycException::Error(long1001)
    _Assert(index(printself(e) "1 byte omitted")
        "error: 1001-byte message is truncated")

    zh = ""
    i = 0
    while(i < 400
        zh = strcat(zh "中")
        i++
    )
    e = ycException::Error(zh)
    _Assert(e->message() == zh  "error: long CJK message kept complete")
    preview = printself(e)
    _Assert(pcreMatchp(
            "^(?:[\\x00-\\x7F]|[\\xC2-\\xDF][\\x80-\\xBF]|[\\xE0-\\xEF][\\x80-\\xBF]{2}|[\\xF0-\\xF4][\\x80-\\xBF]{3})*$"
            preview
        )
        "error: long CJK preview is valid UTF-8")
    _Assert(index(preview "bytes omitted")
        "error: long CJK preview marks truncation")

    ; ---------- New factory ----------

    e = ycException::New('ycException::IOError "made %s" list("x") "src" nil)
    _Assert(e->message() == "made x"  "new: formats message")
    _Assert(e->source() == "src"  "new: stores source")
    _Assert(classp(e 'ycException::IOError)  "new: requested class")

    e = ycException::New('ycException::Error "detail-new" nil nil nil ?details d)
    _Assert(e->details() == d  "new: stores details")

    _AssertError(lambda(()
        ycException::New('IOError "x" nil nil nil)
    ) "new: bare symbol is not a class in this scope")

    _AssertError(lambda(()
        ycException::New(t "x" nil nil nil)
    ) "new: rejects t as class")

    _AssertError(lambda(()
        ycException::New('ycException::Error 42 nil nil nil)
    ) "new: rejects non-string format")

    _AssertError(lambda(()
        ycException::New('ycException::Error "x" "not-a-list" nil nil)
    ) "new: rejects non-list arguments")

    _AssertError(lambda(()
        ycException::New('ycException::Error "x" nil 42 nil)
    ) "new: rejects non-string source")

    _AssertError(lambda(()
        ycException::New('ycException::Error "x" nil nil "cause")
    ) "new: rejects non-Error cause")

    _AssertError(lambda(()
        ycException::New('ycException::Error "x" nil nil nil ?details "bad")
    ) "new: rejects non-table details")

    _AssertErrorMsg(lambda(()
        ycException::New('ExcNotError "x" nil nil nil)
    ) "not a ycException::Error subclass"
        "new: rejects non-Error class")

    _AssertError(lambda(()
        ycException::New('NoSuchExcClass "x" nil nil nil)
    ) "new: rejects unknown class")

    _AssertError(lambda(()
        ycException::Error(42)
    ) "constructor: rejects non-string format")

    _AssertError(lambda(()
        ycException::Error("x" ?source 42)
    ) "constructor: rejects non-string source")

    _AssertError(lambda(()
        ycException::Error("x" ?cause "bad")
    ) "constructor: rejects non-Error cause")

    ; ---------- raising and context ----------

    _AssertError(lambda(()
        ycException::Raise("not-an-error")
    ) "raise: rejects non-Error")

    _AssertError(lambda(()
        ycException::Raise(ycException::Error("x") ?context 42)
    ) "raise: rejects non-string context")

    caught = _ExcCatch(lambda(()
        ycException::Raise(ycException::Error("x") ?context "explicit")
    ))
    _Assert(caught->context() == "explicit"  "raise: explicit context")

    caught = _ExcCatch(lambda(()
        ycException::Error("x")->raise(?context "method")
    ))
    _Assert(caught->context() == "method"  "raise: method context")

    e = ycException::Error("copy" ?source "src" ?cause inner)
    caught = _ExcCatch(lambda(() e->raise(?context "copy-ctx")))
    _Assert(caught != e  "raise: copies object for new context")
    _Assert(e->context() == nil  "raise: original keeps context")
    _Assert(caught->message() == "copy"  "raise: copy keeps message")
    _Assert(caught->source() == "src"  "raise: copy keeps source")
    _Assert(caught->cause() == inner  "raise: copy keeps cause")

    caught = _ExcCatch(lambda(()
        ycException::Error("detail-raise" ?details d)->raise(?context "detail-ctx")
    ))
    _Assert(caught->details() == d  "raise: copy keeps details")
    _Assert(caught->details()['line] == 7  "raise: copy details lookup")
    _Assert(_TestSeqEq(
            caught->toSkill(?includeDetails t)
            list('ycException::Error "detail-raise" "ycException::Error" "detail-ctx" nil d)
        )
        "raise: copy toSkill includes details")

    caught = _ExcCatch(lambda(()
        ycException::Error("x")->raise(?context nil)
    ))
    _Assert(caught->context() == nil  "raise: explicit nil context")

    caught = _ExcCatch(lambda(()
        let((err)
            err = ycException::Error("again" ?source "s")
            err = _ExcCatch(lambda(() err->raise(?context "first")))
            err->raise()
        )
    ))
    _Assert(caught->context() == "first"  "raise: reraises keep context")

    caught = _ExcCatch(lambda(() _ExcCtxThrow()))
    _Assert(
        caught->context() && index(caught->context() "_ExcCtxThrow")
        "raise: automatic caller context")

    caught = _ExcCatch(lambda(()
        ycException::IOError("last-one")->raise(?context "last-ctx")
    ))
    _Assert(ycException::LastRaised() == caught
        "last raised: returns the raised object")
    _Assert(ycException::LastRaised()->context() == "last-ctx"
        "last raised: keeps resolved context")
    caught = _ExcCatch(lambda(()
        ycException::ValueError("last-two")->raise()
    ))
    _Assert(ycException::LastRaised() == caught
        "last raised: latest raise wins")

    ; ---------- native and control mapping ----------

    ycTry(
        error("native boom")
        ?except(e)
            _Assert(classp(e 'ycException::NativeError)  "try: native error class")
            _Assert(e->message() == "native boom"  "try: native error message")
            _Assert(e->source() == nil  "try: native error source unavailable")
    )

    ycTry(
        car(1)
        ?except(e)
            _Assert(and(
                    classp(e 'ycException::TypeError)
                    index(e->message() "argument")
                    e->source() == nil
                )
                "try: native argument error maps to TypeError")
    )

    ycTry(
        abs("x")
        ?except(e)
            _Assert(classp(e 'ycException::NativeError)
                "try: non-argument native error stays NativeError")
    )

    ycTry(
        error("argument rejected by caller")
        ?except(e)
            _Assert(classp(e 'ycException::NativeError)
                "try: user error containing argument stays NativeError")
    )

    _Assert(and(
            classp(ycException::PathNotFoundError("x") 'ycException::IOError)
            classp(ycException::BrokenSymlinkError("x") 'ycException::PathNotFoundError)
            classp(ycException::NotReadableError("x") 'ycException::PermissionError)
            classp(ycException::PermissionError("x") 'ycException::IOError)
        )
        "error: file subclasses inherit IOError")

    ycTry(
        throw('exc_foreign 1)
        ?except(e)
            _Assert(classp(e 'ycException::ControlError)  "try: foreign throw class")
            _Assert(index(e->message() "throw")  "try: foreign throw message")
            _Assert(e->source() == nil  "try: foreign throw source unavailable")
    )

    e = ycException::_ErrorFromInfo(nil)
    _Assert(classp(e 'ycException::NativeError)  "native: missing info class")
    _Assert(e->message() == "unknown error"  "native: missing info message")

    ycTry(
        ycException::Raise(ycException::Error("x" ?cause inner))
        ?except(e)
            _Assert(e->cause() == inner  "try: raised cause survives")
    )

    ; ---------- top-level reporting ----------

    _AssertErrorMsg(lambda(()
        ycException::IOError("top-level %s" "detail")->raise()
    ) "top-level detail" "raise: top-level displays specific message")

    errset(
        ycException::IOError(
            "outer-detail"
            ?source "src"
            ?cause ycException::ValueError("inner-detail")
        )->raise()
        nil
    )
    topMsg = when(errset.errset && 4 <= length(errset.errset)
        car(car(cdr(cdr(cdr(cdr(errset.errset))))))
    )
    _Assert(and(
            topMsg
            index(topMsg "outer-detail")
            !index(topMsg "source=")
            !index(topMsg "cause=")
        )
        "raise: top-level omits source and cause")

    _AssertErrorMsg(lambda(()
        ycException::IOError(long1500)->raise(?context nil)
    ) "*Error* IOError | "
        "raise: top-level shortens ycException class prefix")

    _AssertErrorMsg(lambda(()
        ycException::IOError("ctx-show")->raise(?context "ycUser::Run")
    ) "*Error* IOError @ycUser::Run | ctx-show"
        "raise: top-level combines short class name and context")

    errset(ycException::Error("last-top")->raise() nil)
    _Assert(ycException::LastRaised()->message() == "last-top"
        "last raised: top-level raise is recorded")

    _AssertErrorMsg(lambda(()
        ycException::IOError(long1500)->raise()
    ) "bytes omitted" "raise: top-level long message is truncated")

    errset(ycException::IOError(long1500)->raise() nil)
    _Assert(length(ycException::LastRaised()->message()) == 1500
        "last raised: top-level long message kept complete")

    caught = _ExcCatch(lambda(()
        ycException::Error("kept-last")->raise()
    ))
    ycTry(
        error("native-only")
        ?except(err)
            nil
    )
    _Assert(ycException::LastRaised() == caught
        "last raised: native error does not replace")

    _AssertErrorMsg(lambda(()
        ycTry(ycException::Error("unhandled detail")->raise())
    ) "unhandled detail" "try: top-level no-handler displays specific message")

    errset(ycException::Error("depth")->raise() nil)
    depthSym = findSymbol("_TryDepth" ?namespace "ycException")
    _Assert(!depthSym || !boundp(depthSym)
        "raise: try depth unbound at top level")

    errset(
        ycTry(
            ycException::Error("depth")->raise()
            ?except(err)
                err->raise()
        )
        nil
    )
    depthSym = findSymbol("_TryDepth" ?namespace "ycException")
    _Assert(!depthSym || !boundp(depthSym)
        "raise: try depth unbound after rethrow")

    ; ---------- warn / print ----------

    let((e returned msg)
        e = ycException::IOError("warn-message")
        muffleWarnings(
            returned = e->warn()
        )
        msg = getMuffleWarnings()
        _Assert(eq(returned e)  "warn: returns self")
        _Assert(msg && length(msg) == 1 && car(msg) == "IOError | warn-message\n"
            "warn: queues short error description")
    )

    let((e msg)
        errset(ycException::IOError("ctx-warn")->raise(?context "ycUser::Run") nil)
        e = ycException::LastRaised()
        muffleWarnings(
            e->warn()
        )
        msg = getMuffleWarnings()
        _Assert(msg && car(msg) == "IOError @ycUser::Run | ctx-warn\n"
            "warn: includes error context")
    )

    let((w e returned text)
        w = ycIO::ToString()
        e = ycException::IOError("print-message")
        let((poport)
            poport = w->port()
            returned = e->print()
        )
        w->close()
        text = w->text()
        _Assert(eq(returned e)  "print: returns self")
        _Assert(text == "IOError | print-message\n"  "print: writes default poport")
    )

    let((w e returned text)
        w = ycIO::ToString()
        errset(ycException::IOError("ctx-print")->raise(?context "ctx") nil)
        e = ycException::LastRaised()
        returned = e->print(w)
        w->close()
        text = w->text()
        _Assert(eq(returned e)  "print: context call returns self")
        _Assert(text == "IOError @ctx | ctx-print\n"  "print: includes error context")
    )

    let((p port e returned text)
        p = ycPathLib::Path("ycExceptionPrintTmp.txt")
        when(p->exists() p->unlink())
        port = p->open(?mode "w")
        e = ycException::IOError("ycIO-port")
        returned = e->print(port)
        port->close()
        text = p->readText()
        _Assert(eq(returned e)  "print: ycIO::Port returns self")
        _Assert(text == "IOError | ycIO-port\n"  "print: writes ycIO::Port")
        p->unlink()
    )

    let((p port e returned text)
        p = ycPathLib::Path("ycExceptionNativeTmp.txt")
        when(p->exists() p->unlink())
        port = outfile(p->str())
        e = ycException::IOError("native-file")
        returned = e->print(port)
        close(port)
        text = p->readText()
        _Assert(eq(returned e)  "print: native file port returns self")
        _Assert(text == "IOError | native-file\n"  "print: writes native file port")
        p->unlink()
    )

    let((w e)
        w = ycIO::ToString()
        e = ycException::IOError("raw-port")
        e->print(w->port())
        w->close()
        _Assert(w->text() == "IOError | raw-port\n"  "print: writes native output port")
    )

    let((e)
        e = ycException::IOError("bad-port")
        _AssertErrorClassMsg(lambda(() e->print(123))
            'ycException::ArgumentError "expected an output port"
            "print: rejects non-port")
        _AssertErrorClass(lambda(() e->print("bad"))
            'ycException::ArgumentError
            "print: rejects string port")
    )

    let((p port e)
        p = ycPathLib::Path("ycExceptionClosedTmp.txt")
        when(p->exists() p->unlink())
        port = p->open(?mode "w")
        port->close()
        e = ycException::IOError("closed-port")
        _AssertErrorClass(lambda(() e->print(port))
            'ycException::StateError
            "print: rejects closed ycIO port")
        p->unlink()
    )
)

_TestChildDone = t

; END
