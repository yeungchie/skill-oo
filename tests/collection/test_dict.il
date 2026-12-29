; ---------- 1. 构造与默认 ----------

let((d)
    d = ycCollection::Dict()
    _Assert(d->size() == 0  "dict: new dict size is 0")
    _Assert(d->isEmpty() == t  "dict: new dict is empty")
    _Assert(d->keys() == nil  "dict: new dict keys is nil")
    _Assert(d->values() == nil  "dict: new dict values is nil")
    _Assert(d->items() == nil  "dict: new dict items is nil")
    _Assert(printself(d) == "<ycCollection::Dict size=0>"  "dict: printself format")
)

; ---------- 2. 直接 makeInstance ----------

let((d)
    d = makeInstance('ycCollection::Dict)
    _Assert(d->size() == 0  "dict: makeInstance size is 0")
    d->set("a" 1)
    _Assert(d->get("a") == 1  "dict: makeInstance set/get works")
    _AssertErrorClass(lambda(() makeInstance('ycCollection::Dict "bad"))
        'ycException::ArgumentError
        "dict: makeInstance validates initial value")
)

let((d)
    d = makeInstance('ycCollection::Dict list(list("a" 1) list("b" 2)))
    _Assert(d->size() == 2  "dict: makeInstance accepts initial list")
    _AssertSameSeq(d->keys() list("a" "b")  "dict: makeInstance keeps item order")
)

; ---------- 3. set / get / 顺序 ----------

let((d)
    d = ycCollection::Dict()
    _Assert(eq(d->set("a" 1) d)  "dict: set returns self")
    d->set("b" 2)->set("c" 3)
    _Assert(d->size() == 3  "dict: size after three sets")
    _AssertSameSeq(d->keys() list("a" "b" "c")  "dict: keys keep insertion order")
    _AssertSameSeq(d->values() list(1 2 3)  "dict: values keep insertion order")
    _AssertSameSeq(d->items() list(list("a" 1) list("b" 2) list("c" 3))
        "dict: items keep insertion order")
    _Assert(d->get("a") == 1  "dict: get first")
    _Assert(d->get("b") == 2  "dict: get middle")
    _Assert(d->get("c") == 3  "dict: get last")
    _Assert(printself(d) == "<ycCollection::Dict size=3>"  "dict: printself shows size")
)

let((d)
    d = ycCollection::Dict()
    d->set("a" 1)->set("b" 2)->set("c" 3)
    d->set("b" 20)
    _AssertSameSeq(d->keys() list("a" "b" "c")  "dict: overwrite keeps position")
    _Assert(d->get("b") == 20  "dict: overwrite updates value")
    _Assert(d->size() == 3  "dict: overwrite keeps size")
)

let((d)
    d = ycCollection::Dict()
    d->set("a" 1)
    d->set("a" 2)
    _Assert(d->size() == 1  "dict: duplicate key keeps one entry")
    _Assert(d->get("a") == 2  "dict: duplicate key keeps latest value")
)

; ---------- 4. has ----------

let((d)
    d = ycCollection::Dict()
    _Assert(d->has("a") == nil  "dict: has missing key is nil")
    d->set("a" 1)
    _Assert(d->has("a") == t  "dict: has existing key is t")
    d->delete("a")
    _Assert(d->has("a") == nil  "dict: has after delete is nil")
)

let((d)
    d = ycCollection::Dict()
    d->set("nil" nil)
    _Assert(d->has("nil") == t  "dict: nil value still counts as present")
    _Assert(d->get("nil") == nil  "dict: nil value reads back as nil")
    _AssertSameSeq(d->items() list(list("nil" nil))  "dict: nil value appears in items")
)

; ---------- 5. 缺键契约 ----------

let((d)
    d = ycCollection::Dict()
    _AssertErrorClassMsg(lambda(() d->get("missing"))
        'ycException::KeyError "key not found"
        "dict: get missing raises KeyError")
    _Assert(d->get("missing" ?default 0) == 0  "dict: get ?default returns given value")
    _Assert(d->get("missing" ?default nil) == nil  "dict: get ?default nil is allowed")
    _AssertErrorClass(lambda(() d->get("missing" ?default 'ycLang:::NoneArg))
        'ycException::KeyError
        "dict: explicit NoneArg keeps missing-key error")
)

; ---------- 6. delete ----------

let((d)
    d = ycCollection::Dict()
    d->set("a" 1)->set("b" 2)->set("c" 3)
    _Assert(d->delete("b") == 2  "dict: delete returns old value")
    _Assert(d->size() == 2  "dict: delete reduces size")
    _AssertSameSeq(d->keys() list("a" "c")  "dict: delete keeps remaining order")
    _Assert(d->has("b") == nil  "dict: deleted key is absent")
    _AssertErrorClass(lambda(() d->get("b"))
        'ycException::KeyError
        "dict: deleted key lookup raises KeyError")
    d->set("b" 20)
    _AssertSameSeq(d->keys() list("a" "c" "b")  "dict: reinserted key moves to the end")
)

let((d)
    d = ycCollection::Dict()
    _AssertErrorClassMsg(lambda(() d->delete("missing"))
        'ycException::KeyError "key not found"
        "dict: delete missing raises KeyError")
    _Assert(d->delete("missing" ?default nil) == nil  "dict: delete ?default nil is allowed")
    _Assert(d->delete("missing" ?default 7) == 7  "dict: delete ?default returns given value")
)

let((d)
    d = ycCollection::Dict()
    d->set("a" nil)
    _Assert(d->delete("a") == nil  "dict: delete nil value returns nil")
    _Assert(d->isEmpty()  "dict: deleting nil value empties dict")
)

; ---------- 7. keys / values / items 是拷贝 ----------

let((d ks vs is)
    d = ycCollection::Dict()
    d->set("a" 1)->set("b" 2)
    ks = d->keys()
    vs = d->values()
    is = d->items()
    rplaca(ks "z")
    rplaca(vs 99)
    rplaca(car(is) "z")
    _AssertSameSeq(d->keys() list("a" "b")  "dict: keys result is a copy")
    _AssertSameSeq(d->values() list(1 2)  "dict: values result is a list")
    _AssertSameSeq(d->items() list(list("a" 1) list("b" 2))
        "dict: items result is a copy")
)

; ---------- 8. 键类型 ----------

let((d)
    d = ycCollection::Dict()
    d->set(list(1 2) "pair")
    _Assert(d->get(list(1 2)) == "pair"  "dict: list key matches structurally")
    _Assert(d->has(list(1 2)) == t  "dict: list key membership is structural")
    _Assert(d->delete(list(1 2)) == "pair"  "dict: list key delete works")
    _Assert(d->isEmpty()  "dict: list key delete empties dict")
)

let((d)
    d = ycCollection::Dict()
    d->set(list("a" list(1 2)) "nested")
    _Assert(d->get(list("a" list(1 2))) == "nested"  "dict: nested list key")
)

let((d)
    d = ycCollection::Dict()
    d->set('sym "symbol")
    d->set("sym" "string")
    _Assert(d->size() == 2  "dict: symbol and string keys are distinct")
    _Assert(d->get('sym) == "symbol"  "dict: symbol key value")
    _Assert(d->get("sym") == "string"  "dict: string key value")
)

let((d)
    d = ycCollection::Dict()
    d->set(1 "int")
    d->set(1.0 "float")
    _Assert(d->size() == 2  "dict: integer and float keys are distinct")
    _Assert(d->get(1) == "int"  "dict: integer key value")
    _Assert(d->get(1.0) == "float"  "dict: float key value")
    _Assert(d->get(2 ?default "miss") == "miss"  "dict: missing numeric key")
)

let((d)
    d = ycCollection::Dict()
    d->set(nil "nilkey")
    _Assert(d->size() == 1  "dict: nil key is supported")
    _Assert(d->has(nil) == t  "dict: nil key is present")
    _Assert(d->get(nil) == "nilkey"  "dict: nil key value")
    _AssertSameSeq(d->keys() list(nil)  "dict: nil key appears in keys")
    _Assert(d->delete(nil) == "nilkey"  "dict: nil key delete")
)

; ---------- 9. clear 与 copy ----------

let((d)
    d = ycCollection::Dict()
    d->set("a" 1)->set("b" 2)
    _Assert(eq(d->clear() d)  "dict: clear returns self")
    _Assert(d->isEmpty()  "dict: clear empties dict")
    _Assert(d->size() == 0  "dict: clear resets size")
    _Assert(d->keys() == nil  "dict: clear resets keys")
)

let((d c)
    d = ycCollection::Dict()
    d->set("a" 1)->set("b" nil)
    c = d->copy()
    _Assert(c != d  "dict: copy returns a new object")
    _AssertSameSeq(c->keys() list("a" "b")  "dict: copy keeps order")
    _Assert(c->get("a") == 1  "dict: copy keeps value")
    _Assert(c->has("b") == t  "dict: copy keeps nil value presence")
    c->set("c" 3)
    _Assert(d->size() == 2  "dict: copy is independent")
    _Assert(c->size() == 3  "dict: copy accepts new keys")
)

; ---------- 10. toTable ----------

let((d)
    _Assert(tablep(ycCollection::Dict()->toTable())
        "dict: toTable of empty dict returns a table")
)

let((d tbl)
    d = ycCollection::Dict()
    d->set("a" 1)->set("b" nil)
    tbl = d->toTable()
    _Assert(tablep(tbl)  "dict: toTable returns a table")
    _Assert(tbl["a"] == 1  "dict: toTable keeps values")
    _Assert(tbl["b"] == nil  "dict: toTable keeps nil values")
)

let((d tbl)
    d = ycCollection::Dict()
    d->set(list(1 2) "pair")
    tbl = d->toTable()
    _Assert(tbl[list(1 2)] == "pair"  "dict: toTable keeps list keys")
)

let((d tbl)
    d = ycCollection::Dict()
    d->set("a" 1)
    tbl = d->toTable()
    tbl["a"] = 99
    _Assert(d->get("a") == 1  "dict: table change does not affect dict")
    d->delete("a")
    _Assert(tbl["a"] == 99  "dict: dict change does not affect table")
)

let((d tbl)
    d = ycCollection::Dict()
    d->set("a" 1)
    tbl = d->toTable(?default nil)
    _Assert(tbl["missing"] == nil  "dict: toTable ?default nil")
)

let((d tbl)
    d = ycCollection::Dict()
    d->set("a" 1)
    tbl = d->toTable(?default "none")
    _Assert(tbl["missing"] == "none"  "dict: toTable ?default value")
)

; ---------- 11. 初始项 ----------

let((d)
    d = ycCollection::Dict(list(list("a" 1) list("b" 2)))
    _AssertSameSeq(d->keys() list("a" "b")  "dict: initial list keeps order")
    _Assert(d->get("a") == 1  "dict: initial list value a")
    _Assert(d->get("b") == 2  "dict: initial list value b")
)

let((d)
    d = ycCollection::Dict(list(list("a" 1) list("a" 2)))
    _Assert(d->size() == 1  "dict: initial list duplicate keys collapse")
    _Assert(d->get("a") == 2  "dict: initial list duplicate keys keep latest")
)

let((d src)
    src = makeTable("ycTest")
    src["b"] = 2
    src["a"] = 1
    d = ycCollection::Dict(src)
    _Assert(d->size() == 2  "dict: table initial size")
    _Assert(d->get("a") == 1 && d->get("b") == 2  "dict: table initial values")
)

_AssertErrorClass(lambda(() ycCollection::Dict("bad"))
    'ycException::ArgumentError
    "dict: initial value rejects non-list")
_AssertErrorClass(lambda(() ycCollection::Dict(list("bad")))
    'ycException::ArgumentError
    "dict: initial list rejects non-pair entries")
_AssertErrorClass(lambda(() ycCollection::Dict(list(list("a"))))
    'ycException::ArgumentError
    "dict: initial list rejects one-element entries")
_AssertErrorClass(lambda(() ycCollection::Dict(list(list("a" 1 2))))
    'ycException::ArgumentError
    "dict: initial list rejects three-element entries")

; ---------- 12. 链式与空操作 ----------

let((d)
    d = ycCollection::Dict()
    _Assert(eq(d->set("a" 1)->set("b" 2), d)  "dict: set chain returns self")
    _Assert(d->delete("a") == 1  "dict: delete returns old value")
)

; ---------- 13. getIn 路径读取 ----------

let((d sub)
    sub = ycCollection::Dict(list(
        list("x" 1)
        list("nested" ycCollection::Dict(list(list("y" 2))))
        list("nilv" nil)
    ))
    d = ycCollection::Dict(list(
        list("sub" sub)
        list("num" 7)
        list("nilv" nil)
    ))
    _Assert(d->getIn(list("sub" "x")) == 1  "dict: getIn reads nested value")
    _Assert(d->getIn(list("sub" "nested" "y")) == 2  "dict: getIn reads deep path")
    _Assert(d->getIn(list("sub" "nilv")) == nil  "dict: getIn final nil value")
    _Assert(d->getIn(list("sub" "nilv") ?default "fallback") == nil
        "dict: getIn existing nil value keeps nil")
    _Assert(eq(d->getIn(list()) d)  "dict: getIn empty path returns self")
    _Assert(eq(d->getIn(list("sub")) sub)  "dict: getIn final Dict returns same instance")
    _Assert(d->get("sub")->get("x") == 1  "dict: get chain into nested dict still works")
)

let((d)
    d = ycCollection::Dict(list(
        list(list(1 2) "pair")
        list(nil "nilkey")
    ))
    _Assert(d->getIn(list(list(1 2))) == "pair"  "dict: getIn accepts list key")
    _Assert(d->getIn(list(nil)) == "nilkey"  "dict: getIn accepts nil key")
)

let((d)
    d = ycCollection::Dict(list(
        list("sub" ycCollection::Dict(list(list("x" 1))))
        list("num" 7)
        list("nilv" nil)
    ))
    _Assert(d->getIn(list("sub" "missing") ?default "none") == "none"
        "dict: getIn ?default returns given value")
    _Assert(d->getIn(list("missing" "x") ?default 0) == 0
        "dict: getIn ?default covers missing intermediate key")
    _Assert(d->getIn(list("missing") ?default nil) == nil
        "dict: getIn ?default nil is allowed")
    _AssertErrorClassMsg(lambda(() d->getIn(list("sub" "missing")))
        'ycException::KeyError "key not found"
        "dict: getIn missing final key raises KeyError")
    _AssertErrorClassMsg(lambda(() d->getIn(list("missing" "x")))
        'ycException::KeyError "key not found"
        "dict: getIn missing intermediate key raises KeyError")
    _AssertErrorClass(lambda(() d->getIn(list("missing") ?default 'ycLang:::NoneArg))
        'ycException::KeyError
        "dict: getIn explicit NoneArg keeps missing-key error")
    _AssertErrorClassMsg(lambda(() d->getIn(list("num" "x")))
        'ycException::TypeError "expected Dict"
        "dict: getIn non-Dict intermediate raises TypeError")
    _AssertErrorClassMsg(lambda(() d->getIn(list("num" "x") ?default 0))
        'ycException::TypeError "expected Dict"
        "dict: getIn ?default does not hide TypeError")
    _AssertErrorClassMsg(lambda(() d->getIn(list("nilv" "x") ?default 0))
        'ycException::TypeError "expected Dict"
        "dict: getIn nil intermediate raises TypeError")
    _AssertErrorClassMsg(lambda(() d->getIn(list("sub" "x" "y")))
        'ycException::TypeError "expected Dict"
        "dict: getIn scalar final value cannot descend")
)

let((d)
    d = ycCollection::Dict()
    _AssertErrorClassMsg(lambda(() d->getIn("sub"))
        'ycException::ArgumentError "path must be a list"
        "dict: getIn rejects string path")
    _AssertErrorClass(lambda(() d->getIn(7))
        'ycException::ArgumentError
        "dict: getIn rejects integer path")
    _AssertErrorClass(lambda(() d->getIn('sub))
        'ycException::ArgumentError
        "dict: getIn rejects symbol path")
)

_TestChildDone = t

; END
