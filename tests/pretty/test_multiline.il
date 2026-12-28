_TestMultilineDone = nil

; ---- width layout ----
_Assert(
    ycPretty::Format(list(1 2) ?width 5) == "(1 2)"
    "width: exact fit stays single line"
)
_Assert(
    ycPretty::Format(list(1 2) ?width 4) == "(\n  1\n  2\n)"
    "width: list breaks"
)
_Assert(
    ycPretty::Format(list(1 2) ?width 4 ?indent 4) == "(\n    1\n    2\n)"
    "width: custom indent"
)
_Assert(
    ycPretty::Format(list(1 list(2 3) 4) ?width 6)
        == "(\n  1\n  (\n    2\n    3\n  )\n  4\n)"
    "width: nested list breaks"
)
_Assert(
    ycPretty::Format("abcdef" ?width 3) == "\"abcdef\""
    "width: scalar overflows without breaking"
)
_Assert(
    ycPretty::Format(list(1 2) ?width 4 ?placeholder "~") == "(\n  1\n  2\n)"
    "width: placeholder not used for line breaks"
)
let((tbl)
    tbl = makeTable("prettyEmptyWidth" nil)
    _Assert(
        ycPretty::Format(tbl ?width 1) == "{}"
        "width: empty table stays single line"
    )
)

; ---- table layout ----
let((tbl)
    tbl = makeTable("prettyMultiline" nil)
    tbl['a] = list(1 2)
    _Assert(
        ycPretty::Format(tbl ?width 8) == "{\n  a: (\n    1\n    2\n  )\n}"
        "width: table breaks with list value"
    )
)
let((tbl t_out)
    tbl = makeTable("prettyTwo" nil)
    tbl[1] = 1
    tbl[2] = 2
    t_out = ycPretty::Format(tbl ?width 5)
    _Assert(
        t_out == "{\n  1: 1,\n  2: 2\n}" || t_out == "{\n  2: 2,\n  1: 1\n}"
        "width: table entries separated by commas"
    )
)

; ---- limits with multiline ----
let((t_out)
    t_out = ycPretty::Format(list(1 2 3) ?width 5 ?maxLength 8)
    _Assert(
        ycUtf8::CharCount(t_out) == 8 && index(t_out "...") != nil
        "multiline: maxLength caps total length"
    )
)
_Assert(
    ycPretty::Format(list(1 2 3) ?width 5 ?maxItems 2) == "(\n  1\n  2\n  ...\n)"
    "multiline: truncated list item"
)

_TestChildDone = t

; END
