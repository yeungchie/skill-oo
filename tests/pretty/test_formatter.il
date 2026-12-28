_TestFormatterDone = nil

; ---- chain and immutability ----
let((f f2)
    f = ycPretty::Formatter(list(1 2 3))
    _Assert(f->str() == "(1 2 3)"  "formatter: str")
    f2 = f->maxItems(2)
    _Assert(f2->str() == "(1 2 ...)"  "formatter: maxItems")
    _Assert(f->str() == "(1 2 3)"  "formatter: original unchanged")
)
_Assert(
    ycPretty::Formatter(list(1 2 3))->width(5)->indent("\t")->str()
        == "(\n\t1\n\t2\n\t3\n)"
    "formatter: width and indent chain"
)
_Assert(
    ycPretty::Formatter("abcdef")->maxString(3)->placeholder("~")->str()
        == "\"abc~\""
    "formatter: maxString and placeholder"
)
_Assert(
    ycPretty::Formatter(list(1 2 3))->maxLength(4)->str() == "(..."
    "formatter: maxLength"
)
_Assert(
    ycPretty::Formatter(list(1 list(2 list(3))))->maxDepth(2)->str()
        == "(1 (2 ...))"
    "formatter: maxDepth"
)
_Assert(
    ycPretty::Formatter(list(1 2 3))->maxDepth(0)->str() == "..."
    "formatter: maxDepth zero"
)
_Assert(
    ycPretty::Formatter(list(1 2))->width(4)->width(nil)->str() == "(1 2)"
    "formatter: width reset to nil"
)

; ---- print and printself ----
let((w)
    w = ycIO::ToString()
    ycPretty::Formatter(1)->print(?port w ?newline t)
    w->close()
    _Assert(w->text() == "1\n"  "formatter: print")
)
let((f)
    f = ycPretty::Formatter(list(1 2))
    _Assert(
        index(printself(f) "ycPretty::Formatter") != nil
            && index(printself(f) "placeholder=\"...\"") != nil
        "formatter: printself"
    )
)

; ---- errors ----
_AssertErrorMsg(
    lambda(() ycPretty::Formatter(1 ?maxDepth -1))
    "ycPretty::Formatter: ?maxDepth must be a non-negative integer"
    "formatter: bad maxDepth"
)
_AssertErrorMsg(
    lambda(() ycPretty::Formatter(1 ?indent 5))
    "argument for keyword ?indent should be a string"
    "formatter: bad indent type"
)
let((f)
    f = ycPretty::Formatter(1)
    _AssertErrorClass(
        lambda(() f->width(0))
        'ycException::RangeError
        "formatter: width setter range"
    )
    _AssertErrorMsg(
        lambda(() f->indent(strcat("a" intToChar(10) "b")))
        "ycPretty::Formatter->indent: ?indent must be a single-line string"
        "formatter: indent setter newline"
    )
    _AssertErrorMsg(
        lambda(() f->placeholder(""))
        "ycPretty::Formatter->placeholder: ?placeholder must not be empty"
        "formatter: placeholder setter empty"
    )
    _AssertErrorClass(
        lambda(() f->maxDepth(-1))
        'ycException::RangeError
        "formatter: maxDepth setter range"
    )
    _AssertErrorClass(
        lambda(() f->maxItems(0))
        'ycException::RangeError
        "formatter: maxItems setter range"
    )
    _AssertErrorClass(
        lambda(() f->maxString(0))
        'ycException::RangeError
        "formatter: maxString setter range"
    )
    _AssertErrorClass(
        lambda(() f->maxLength(0))
        'ycException::RangeError
        "formatter: maxLength setter range"
    )
    _AssertErrorClass(
        lambda(() f->indent(5))
        'ycException::ArgumentError
        "formatter: indent setter type"
    )
    _AssertErrorClass(
        lambda(() f->maxDepth(1.5))
        'ycException::RangeError
        "formatter: maxDepth setter type"
    )
    _AssertErrorMsg(
        lambda(() f->maxDepth(1.5))
        "ycPretty::Formatter->maxDepth: ?maxDepth must be a non-negative integer"
        "formatter: maxDepth setter type context"
    )
    _AssertErrorMsg(
        lambda(() f->print(?port 123))
        "ycPretty::Formatter->print: ?port must be an output port"
        "formatter: print port context"
    )
)

_TestChildDone = t

; END
