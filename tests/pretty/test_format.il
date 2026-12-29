_TestFormatDone = nil

; ---- scalars ----
_Assert(ycPretty::Format(nil) == "nil"  "format: nil")
_Assert(ycPretty::Format(t) == "t"  "format: t")
_Assert(ycPretty::Format(42) == "42"  "format: fixnum")
_Assert(ycPretty::Format(-7) == "-7"  "format: negative fixnum")
_Assert(ycPretty::Format(3.14) == "3.14"  "format: float")
_Assert(ycPretty::Format('getVersion) == "getVersion"  "format: symbol")
_Assert(ycPretty::Format("hello") == "\"hello\""  "format: string")
_Assert(
    ycPretty::Format(strcat("a" intToChar(10) "b")) == "\"a\\nb\""
    "format: string escape"
)
_Assert(ycPretty::Format("中文") == "\"中文\""  "format: unicode string")

; ---- lists ----
_Assert(ycPretty::Format(list(1 2 3)) == "(1 2 3)"  "format: list")
_Assert(ycPretty::Format(list(1 2 list(3 4))) == "(1 2 (3 4))"  "format: nested list")
_Assert(
    ycPretty::Format(list(list(1) list(1))) == "((1) (1))"
    "format: equal sibling containers are not cycles"
)
let((x)
    x = list(1)
    _Assert(
        ycPretty::Format(list(x x)) == "((1) (1))"
        "format: shared sibling container is not an ancestor cycle"
    )
)
_Assert(ycPretty::Format(list('getVersion)) == "(getVersion)"  "format: function-like list")
_Assert(ycPretty::Format(list('plus 1 2)) == "(plus 1 2)"  "format: operator-like list")
_Assert(ycPretty::Format(list(1 nil 3)) == "(1 nil 3)"  "format: list with nil")
_Assert(ycPretty::Format(list(1 "x")) == "(1 \"x\")"  "format: list with string")

; ---- tables ----
let((tbl)
    tbl = makeTable("prettyEmpty" nil)
    _Assert(ycPretty::Format(tbl) == "{}"  "format: empty table")
)
let((tbl)
    tbl = makeTable("prettySym" nil)
    tbl['a] = list(1 2)
    _Assert(ycPretty::Format(tbl) == "{a: (1 2)}"  "format: table symbol key")
)
let((tbl)
    tbl = makeTable("prettyStr" nil)
    tbl["a"] = 1
    _Assert(ycPretty::Format(tbl) == "{\"a\": 1}"  "format: table string key")
)
let((tbl)
    tbl = makeTable("prettyNested" nil)
    tbl['a] = makeTable("inner" nil)
    _Assert(ycPretty::Format(tbl) == "{a: {}}"  "format: table with nested empty table")
)
let((inner outer)
    inner = makeTable("prettyInner" nil)
    inner['a] = 1
    outer = makeTable("prettyOuter" nil)
    outer['x] = inner
    _Assert(ycPretty::Format(outer) == "{x: {a: 1}}"  "format: nested table")
)

; ---- limits and placeholder ----
_Assert(
    ycPretty::Format(list(1 2 3 4 5) ?maxItems 3) == "(1 2 3 ...)"
    "format: maxItems list"
)
let((tbl)
    tbl = makeTable("prettyTrunc" nil)
    tbl[1] = 1
    tbl[2] = 2
    _Assert(
        index(ycPretty::Format(tbl ?maxItems 1) ", ...}") != nil
        "format: maxItems table"
    )
)
_Assert(
    ycPretty::Format(list(1 list(2 list(3))) ?maxDepth 1) == "(1 ...)"
    "format: maxDepth 1"
)
_Assert(
    ycPretty::Format(list(1 list(2 list(3))) ?maxDepth 2) == "(1 (2 ...))"
    "format: maxDepth 2"
)
_Assert(
    ycPretty::Format(list(1 2) ?maxDepth 0) == "..."
    "format: maxDepth 0"
)
_Assert(
    ycPretty::Format("abcdef" ?maxString 3) == "\"abc...\""
    "format: maxString"
)
_Assert(
    ycPretty::Format("中文测试" ?maxString 2) == "\"中文...\""
    "format: maxString unicode"
)
_Assert(
    ycPretty::Format(
        strcat(intToChar(255) intToChar(255))
        ?maxString 1
    ) == strcat("\"" ycUtf8:::Encode(list(65533)) "...\"")
    "format: maxString invalid utf8"
)
_Assert(
    ycPretty::Format(list(1 2 3) ?maxItems 1 ?placeholder "~") == "(1 ~)"
    "format: placeholder list"
)
_Assert(
    ycPretty::Format("abcdef" ?maxString 3 ?placeholder "~") == "\"abc~\""
    "format: placeholder string"
)
_Assert(
    ycPretty::Format(list(1 2 3) ?maxLength 5) == "(1..."
    "format: maxLength"
)
_Assert(
    ycPretty::Format(list(1 2 3) ?maxLength 2) == ".."
    "format: maxLength shorter than placeholder"
)

; ---- print ----
let((w)
    w = ycIO::ToString()
    ycPretty::Print(list(1 2) ?port w)
    w->close()
    _Assert(w->text() == "(1 2)"  "print: string port")
)
let((w)
    w = ycIO::ToString()
    ycPretty::Print(1 ?port w ?newline t)
    w->close()
    _Assert(w->text() == "1\n"  "print: newline")
)
let((w)
    w = ycIO::ToString()
    ycPretty::Print(list(1 2 3 4) ?maxItems 2 ?port w)
    w->close()
    _Assert(w->text() == "(1 2 ...)"  "print: options")
)
let((w)
    w = ycIO::ToString()
    ycPretty::Print(list(1 2) ?port w->port())
    w->close()
    _Assert(w->text() == "(1 2)"  "print: raw port")
)
let((w)
    w = ycIO::ToString()
    let((poport)
        poport = w->port()
        ycPretty::Print(list(1 2))
    )
    w->close()
    _Assert(w->text() == "(1 2)"  "print: poport")
)
_AssertErrorClass(
    lambda(() ycPretty::Print(1 ?port 123))
    'ycException::ArgumentError
    "print: invalid port"
)
let((w)
    w = ycIO::ToString()
    w->close()
    _AssertErrorClass(
        lambda(() ycPretty::Print(1 ?port w))
        'ycException::StateError
        "print: closed port"
    )
)

; ---- errors ----
_AssertErrorMsg(
    lambda(() ycPretty::Format(1 ?width 0))
    "ycPretty::Format: ?width must be nil or a positive integer"
    "format: zero width"
)
_AssertErrorClass(
    lambda(() ycPretty::Format(1 ?width 0))
    'ycException::RangeError
    "format: zero width class"
)
_AssertErrorMsg(
    lambda(() ycPretty::Format(1 ?width 1.5))
    "ycPretty::Format: ?width must be nil or a positive integer"
    "format: float width"
)
_AssertErrorMsg(
    lambda(() ycPretty::Format(1 ?width "x"))
    "ycPretty::Format: ?width must be nil or a positive integer"
    "format: string width"
)
_AssertErrorMsg(
    lambda(() ycPretty::Format(1 ?maxDepth -1))
    "ycPretty::Format: ?maxDepth must be a non-negative integer"
    "format: negative maxDepth"
)
_AssertErrorMsg(
    lambda(() ycPretty::Format(1 ?maxItems 0))
    "ycPretty::Format: ?maxItems must be a positive integer"
    "format: zero maxItems"
)
_AssertErrorMsg(
    lambda(() ycPretty::Format(1 ?maxString 0))
    "ycPretty::Format: ?maxString must be a positive integer"
    "format: zero maxString"
)
_AssertErrorMsg(
    lambda(() ycPretty::Format(1 ?maxLength 0))
    "ycPretty::Format: ?maxLength must be a positive integer"
    "format: zero maxLength"
)
_AssertErrorMsg(
    lambda(() ycPretty::Format(1 ?maxDepth 1.5))
    "argument for keyword ?maxDepth should be an integer"
    "format: float maxDepth type"
)
_AssertErrorMsg(
    lambda(() ycPretty::Format(1 ?indent "  "))
    "argument for keyword ?indent should be an integer"
    "format: non-integer indent"
)
_AssertErrorMsg(
    lambda(() ycPretty::Format(1 ?placeholder 5))
    "argument for keyword ?placeholder should be a string"
    "format: non-string placeholder"
)
_AssertErrorMsg(
    lambda(() ycPretty::Format(1 ?indent 0))
    "ycPretty::Format: ?indent must be a positive integer"
    "format: zero indent"
)
_AssertErrorMsg(
    lambda(() ycPretty::Format(1 ?placeholder ""))
    "ycPretty::Format: ?placeholder must not be empty"
    "format: empty placeholder"
)
_AssertErrorMsg(
    lambda(() ycPretty::Format(1 ?placeholder strcat("a" intToChar(10) "b")))
    "ycPretty::Format: ?placeholder must be a single-line string"
    "format: multiline placeholder"
)

_TestChildDone = t

; END
