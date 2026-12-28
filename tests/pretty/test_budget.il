_TestBudgetDone = nil

let((tbl n_i out l_perf)
    tbl = makeTable("prettyBudget" nil)
    n_i = 1
    while(n_i <= 8
        tbl[n_i] = tbl
        n_i++
    )
    l_perf = measureTime(
        out = ycPretty::Format(tbl ?maxDepth 6 ?maxItems 8 ?maxLength 64)
    )
    _Assert(
        ycUtf8::CharCount(out ?strict nil) == 64
        "budget: cyclic flat length capped"
    )
    _Assert(index(out "...") != nil  "budget: cyclic flat placeholder")
    _Assert(caddr(l_perf) < 0.2  "budget: cyclic flat stops early")
    out = ycPretty::Format(tbl
        ?maxDepth 6
        ?maxItems 8
        ?maxLength 64
        ?width 40)
    _Assert(
        ycUtf8::CharCount(out ?strict nil) == 64 && index(out intToChar(10)) != nil
        "budget: cyclic narrow width capped and multiline"
    )
    l_perf = measureTime(
        out = ycPretty::Format(tbl
            ?maxDepth 6
            ?maxItems 8
            ?maxLength 64
            ?width 2147483647)
    )
    _Assert(
        ycUtf8::CharCount(out ?strict nil) == 64 && index(out "...") != nil
        "budget: cyclic wide layout capped"
    )
    _Assert(
        index(out intToChar(10)) == nil
        "budget: wide layout uses flat prefix within budget"
    )
    _Assert(
        caddr(l_perf) < 0.2
        "budget: cyclic width probe stops at maxLength"
    )
    _Assert(
        ycPretty::Formatter(tbl ?maxDepth 4 ?maxItems 8 ?maxLength 48)->str()
            == ycPretty::Format(tbl ?maxDepth 4 ?maxItems 8 ?maxLength 48)
        "budget: formatter matches format"
    )
    _Assert(
        ycPretty::Format(list(1 2 3) ?maxLength 2147483647) == "(1 2 3)"
        "budget: max fixnum maxLength"
    )
)

let((v n_i out l_perf)
    v = list(0 0)
    n_i = 0
    while(n_i < 16
        v = list(v v)
        n_i++
    )
    l_perf = measureTime(
        out = ycPretty::Format(v
            ?maxDepth 30
            ?maxItems 32
            ?maxLength 64
            ?width 100000)
    )
    _Assert(
        ycUtf8::CharCount(out ?strict nil) == 64 && index(out "...") != nil
        "budget: shared dag capped"
    )
    _Assert(
        caddr(l_perf) < 0.2
        "budget: width probe stops on shared dag"
    )
)

let((l_buf t_long out l_perf n_i)
    l_buf = cons(nil nil)
    n_i = 0
    while(n_i < 20000
        l_buf = tconc(l_buf "a")
        n_i++
    )
    t_long = buildString(car(l_buf) "")
    l_perf = measureTime(
        out = ycPretty::Format(t_long ?maxString 1000000000 ?maxLength 32)
    )
    _Assert(
        ycUtf8::CharCount(out ?strict nil) == 32 && index(out "...") != nil
        "budget: long string capped"
    )
    _Assert(
        caddr(l_perf) < 0.2
        "budget: long string stops at output budget"
    )
)

let((l_buf t_ph out l_perf n_i)
    l_buf = cons(nil nil)
    n_i = 0
    while(n_i < 20000
        l_buf = tconc(l_buf "x")
        n_i++
    )
    t_ph = buildString(car(l_buf) "")
    l_perf = measureTime(
        out = ycPretty::Format(list(1 2 3)
            ?maxLength 4
            ?placeholder t_ph)
    )
    _Assert(
        out == "xxxx" && caddr(l_perf) < 0.2
        "budget: long placeholder stops at output budget"
    )
    l_perf = measureTime(
        out = ycPretty::Format("abcdef"
            ?maxString 3
            ?maxLength 32
            ?placeholder t_ph)
    )
    _Assert(
        out == ycUtf8:::Slice(t_ph 1 32 ?strict nil)
            && caddr(l_perf) < 0.2
        "budget: long placeholder inside truncated string stops at output budget"
    )
)

let((l_lst out l_perf)
    l_lst = list(1 "ab" list(2 3))
    rplacd(cdr(cdr(l_lst)) l_lst)
    l_perf = measureTime(
        out = ycPretty::Format(l_lst
            ?maxDepth 100
            ?maxItems 1000000000
            ?maxLength 64
            ?width 2147483647)
    )
    _Assert(
        out == "(1 \"ab\" (2 3) ...)"
        "budget: cyclic list wide layout stops on spine cycle"
    )
    _Assert(
        caddr(l_perf) < 0.2
        "budget: cyclic list width probe stops at maxLength"
    )
)

let((l_a l_b l_self m_a m_b out l_perf)
    l_a = list(1)
    l_b = list(2)
    rplacd(l_a l_b)
    rplacd(l_b l_a)
    l_perf = measureTime(
        out = ycPretty::Format(l_a
            ?maxDepth 2147483647
            ?maxItems 2147483647
            ?maxLength 4096
            ?width 2147483647)
    )
    _Assert(
        out == "(1 2 ...)" && caddr(l_perf) < 0.2
        "budget: front mutual cdr cycle stops on spine cycle"
    )
    l_perf = measureTime(
        out = ycPretty::Format(l_a
            ?maxDepth 2147483647
            ?maxItems 2147483647
            ?maxLength 4096
            ?width 4)
    )
    _Assert(
        ycUtf8::CharCount(out ?strict nil) < 64
            && index(out "...") != nil
            && caddr(l_perf) < 0.2
        "budget: front mutual cdr cycle stops in multiline layout"
    )
    l_self = list(1)
    rplacd(l_self l_self)
    l_perf = measureTime(
        out = ycPretty::Format(l_self
            ?maxDepth 2147483647
            ?maxItems 2147483647
            ?maxLength 4096
            ?width 2147483647)
    )
    _Assert(
        out == "(1 ...)" && caddr(l_perf) < 0.2
        "budget: self cdr cycle stops on spine cycle"
    )
    m_a = list(1)
    m_b = list(2)
    rplaca(m_a m_b)
    rplaca(m_b m_a)
    l_perf = measureTime(
        out = ycPretty::Format(m_a
            ?maxDepth 2147483647
            ?maxItems 2147483647
            ?maxLength 4096
            ?width 2147483647)
    )
    _Assert(
        out == "((...))" && caddr(l_perf) < 0.2
        "budget: front mutual car cycle stops on ancestor revisit"
    )
)

let((t_ind out l_perf n_i)
    t_ind = " "
    n_i = 0
    while(n_i < 20
        t_ind = strcat(t_ind t_ind)
        n_i++
    )
    l_perf = measureTime(
        out = ycPretty::Format(list(1 2 3)
            ?maxLength 64
            ?width 1
            ?indent t_ind)
    )
    _Assert(
        ycUtf8::CharCount(out ?strict nil) == 64 && caddr(l_perf) < 0.2
        "budget: long indent stops at output budget"
    )
)

let((a b out l_perf)
    a = makeTable("budgetFrontA" nil)
    b = makeTable("budgetFrontB" nil)
    a['next] = b
    b['next] = a
    l_perf = measureTime(
        out = ycPretty::Format(a
            ?maxDepth 2147483647
            ?maxItems 2147483647
            ?maxLength 4096
            ?width 2147483647)
    )
    _Assert(
        out == "{next: {next: ...}}" && caddr(l_perf) < 0.2
        "budget: mutual table cycle stops on ancestor revisit"
    )
)

let((l_lst out l_perf)
    l_lst = list(1)
    rplaca(l_lst l_lst)
    l_perf = measureTime(
        out = ycPretty::Format(l_lst
            ?maxDepth 2147483647
            ?maxItems 2147483647
            ?maxLength 4096
            ?width 2147483647)
    )
    _Assert(
        out == "(...)" && caddr(l_perf) < 0.2
        "budget: nested list cycle stops on ancestor revisit"
    )
)

_TestChildDone = t

; END
