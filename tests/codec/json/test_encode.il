; --- 字面量与哨兵 ---
_Assert(ycJson::Encode(nil) == "[]"  "encode: nil -> []")
_Assert(ycJson::Encode(t) == "true"  "encode: t -> true")
_Assert(ycJson::Encode(ycCodec::False) == "false"  "encode: False -> false")
_Assert(ycJson::Encode(ycCodec::Null) == "null"  "encode: Null -> null")
_AssertError(lambda(() ycJson::Encode(ycCodec::Missing))  "encode: Missing errors")
_AssertErrorClass(lambda(() ycJson::Encode(ycCodec::Missing)) 'ycJson::EncodeError
    "encode: Missing is EncodeError")
_AssertError(lambda(() ycJson::Encode('foo))  "encode: plain symbol errors")
_Assert(ycJson::Encode(nil ?nilAs "false") == "false"  "encode: nilAs false")
_Assert(ycJson::Encode(nil ?nilAs "array") == "[]"  "encode: nilAs array")
_AssertError(lambda(() ycJson::Encode(nil ?nilAs "null"))  "encode: nilAs null invalid")

; --- 数字 ---
_Assert(ycJson::Encode(42) == "42"  "encode: fixnum 42")
_Assert(ycJson::Encode(-7) == "-7"  "encode: fixnum -7")
_Assert(ycJson::Encode(2147483647) == "2147483647"  "encode: fixnum max")
_Assert(ycJson::Encode(0.1) == "0.1"  "encode: 0.1")
_Assert(ycJson::Encode(1.5) == "1.5"  "encode: 1.5")
_Assert(ycJson::Encode(1.0) == "1.0"  "encode: 1.0 keeps decimal point")
_Assert(ycJson::Encode(atof("-0")) == "-0.0"  "encode: negative zero")
_Assert(ycJson::Encode(1e20) == "1e+20"  "encode: 1e20 exponent form")
_Assert(ycJson::Encode(1e-7) == "1e-07"  "encode: 1e-7 exponent form")
_Assert(atof(ycJson::Encode(1.0 / 3.0)) == 1.0 / 3.0  "encode: 1/3 roundtrips")
_Assert(atof(ycJson::Encode(0.1 + 0.2)) == 0.1 + 0.2  "encode: 0.1+0.2 roundtrips")
_Assert(atof(ycJson::Encode(123456.789e10)) == 123456.789e10  "encode: large flonum roundtrips")
_AssertError(lambda(() ycJson::Encode(atof("1e999")))  "encode: infinity errors")

; --- 字符串 ---
_Assert(ycJson::Encode("") == "\"\""  "encode: empty string")
_Assert(ycJson::Encode("abc") == "\"abc\""  "encode: plain string")
_Assert(ycJson::Encode("中") == "\"中\""  "encode: utf-8 passes through")
_Assert(ycJson::Encode("/") == "\"/\""  "encode: slash not escaped")
_Assert(ycJson::Encode("100%") == "\"100%\""  "encode: percent string fast path")
_Assert(
    ycJson::Encode(strcat("a" intToChar(127) "b"))
        == strcat("\"" "a" intToChar(127) "b" "\"")
    "encode: DEL byte passes through"
)
_Assert(ycJson::Encode(strcat("a" intToChar(34) "b")) == strcat("\"" "a" "\\\"" "b" "\"")  "encode: escaped quote")
_Assert(ycJson::Encode(strcat("a" intToChar(92) "b")) == strcat("\"" "a" "\\\\" "b" "\"")  "encode: escaped backslash")
_Assert(
    ycJson::Encode(strcat(intToChar(8) intToChar(12) intToChar(10) intToChar(13) intToChar(9) intToChar(1)))
        == strcat("\"" "\\b" "\\f" "\\n" "\\r" "\\t" "\\u0001" "\"")
    "encode: control characters"
)

; --- 数组 ---
_Assert(ycJson::Encode(list(1 2 3)) == "[1,2,3]"  "encode: list of fixnums")
_Assert(ycJson::Encode(list("a" "b")) == "[\"a\",\"b\"]"  "encode: list of strings")
_Assert(ycJson::Encode(list(t ycCodec::False ycCodec::Null)) == "[true,false,null]"  "encode: list of literals")
_Assert(ycJson::Encode(list(nil)) == "[[]]"  "encode: list containing empty array")
_Assert(ycJson::Encode(list(nil nil)) == "[[],[]]"  "encode: list of empty arrays")
_Assert(ycJson::Encode(ycJson::Decode("{\"a\":[]}")) == "{\"a\":[]}"  "encode: empty array value round-trips")
_Assert(ycJson::Encode(list(1 list(2 list(3)))) == "[1,[2,[3]]]"  "encode: nested lists")
_AssertError(lambda(() ycJson::Encode(list('foo)))  "encode: list with symbol errors")

; --- 对象 ---
_Assert(ycJson::Encode(makeTable("ycTest")) == "{}"  "encode: empty table")
let((v)
    v = makeTable("ycTest")
    v[""] = 1
    _Assert(ycJson::Encode(v) == "{\"\":1}"  "encode: empty object key")
)
let((d)
    d = ycCollection::Dict(list(list("b" 1) list("a" 2)))
    _Assert(ycJson::Encode(d) == "{\"b\":1,\"a\":2}"  "encode: dict keeps order")
    _Assert(ycJson::Encode(d ?sortKeys t) == "{\"a\":2,\"b\":1}"  "encode: dict sorts keys")
)
let((v)
    v = makeTable("ycTest")
    v["b"] = 1
    v["a"] = 2
    _Assert(ycJson::Encode(v ?sortKeys t) == "{\"a\":2,\"b\":1}"  "encode: sorts keys when requested")
    _Assert(
        index(ycJson::Encode(v) "\"a\":2")
            && index(ycJson::Encode(v) "\"b\":1")
        "encode: default contains both entries"
    )
)
let((v)
    v = makeTable("ycTest")
    v['k] = 1
    v[3] = 2
    _Assert(ycJson::Encode(v ?sortKeys t) == "{\"3\":2,\"k\":1}"  "encode: symbol and fixnum keys")
)
let((v)
    v = makeTable("ycTest")
    v['k] = 1
    v[3] = 2
    _AssertError(lambda(() ycJson::Encode(v ?strict t))  "encode: strict rejects non-string keys")
)
let((v)
    v = makeTable("ycTest")
    v["a"] = 1
    v['a] = 2
    _AssertError(lambda(() ycJson::Encode(v))  "encode: stringified key collision errors")
)
let((v)
    v = makeTable("ycTest")
    v["1"] = 1
    v[1] = 2
    _AssertError(lambda(() ycJson::Encode(v))  "encode: fixnum and string key collision errors")
)
let((v)
    v = makeTable("ycTest")
    v["a"] = nil
    _Assert(ycJson::Encode(v) == "{\"a\":[]}"  "encode: nil table value as empty array")
)
let((v)
    v = makeTable("ycTest")
    v["a"] = ycCodec::Missing
    _AssertError(lambda(() ycJson::Encode(v))  "encode: Missing value errors")
)
let((v)
    v = makeTable("ycTest")
    v[strcat("a" intToChar(10) "b")] = 1
    _Assert(ycJson::Encode(v) == "{\"a\\nb\":1}"  "encode: key with control char escaped")
)
_AssertError(
    lambda(() ycJson::Encode(let((t_v) t_v = makeTable("ycTest") t_v[1.5] = 2 t_v)))
    "encode: flonum key errors"
)

; --- 缩进输出 ---
let((v)
    v = makeTable("ycTest")
    v["a"] = list(1 2)
    _Assert(ycJson::Encode(v ?indent 2) == "{\n  \"a\": [\n    1,\n    2\n  ]\n}"  "encode: indent nested object")
)
_Assert(ycJson::Encode(list(1 2) ?indent 2) == "[\n  1,\n  2\n]"  "encode: indent array")
_Assert(ycJson::Encode(list(list(1 2)) ?indent 3) == "[\n   [\n      1,\n      2\n   ]\n]"  "encode: nested indent three spaces")
_Assert(ycJson::Encode("x" ?indent 2) == "\"x\""  "encode: indent irrelevant for scalar")
_Assert(ycJson::Encode(5 ?indent 0) == "5"  "encode: indent zero is compact")
_Assert(ycJson::Encode(list(1 2) ?indent -1) == "[1,2]"  "encode: negative indent is compact")
_Assert(ycJson::Encode(makeTable("ycTest") ?indent 2) == "{}"  "encode: indent empty object")
_AssertError(lambda(() ycJson::Encode(5 ?indent "x"))  "encode: indent type error")
_AssertErrorClass(lambda(() ycJson::Encode(5 ?indent 1.5)) 'ycException::ArgumentError
    "encode: float indent is ArgumentError")

; --- 嵌套深度 ---
_Assert(errset(ycJson::Encode(_NestArrayValue(800)) nil) != nil  "encode: 800-deep nesting ok")
_AssertError(lambda(() ycJson::Encode(_NestArrayValue(801)))  "encode: 801-deep nesting errors")
_Assert(errset(ycJson::Encode(_NestArrayValue(900) ?maxDepth 1000) nil) != nil  "encode: custom maxDepth allows deeper nesting")
_AssertError(lambda(() ycJson::Encode(list(list(1)) ?maxDepth 1))  "encode: maxDepth rejects deeper than limit")
_AssertError(lambda(() ycJson::Encode(1 ?maxDepth 0))  "encode: maxDepth zero errors")
_AssertError(lambda(() ycJson::Encode(1 ?maxDepth "x"))  "encode: maxDepth type error")
_AssertErrorClass(lambda(() ycJson::Encode(1 ?maxDepth 1.5)) 'ycException::RangeError
    "encode: float maxDepth is RangeError")

; --- 往返一致性 ---
let((v item)
    v = ycJson::Decode("{\"a\":[1,2.5,true,false,null,\"x\\u4e2d\"],\"b\":{}}")
    item = ycJson::Encode(v)
    _AssertJsonDumpEq(ycJson::Decode(item) v  "encode: dump/parse roundtrip composite")
)

_Assert(ycJson::Encode(ycCodec::True) == "true"  "encode: True -> true")
_Assert(ycJson::Encode("x" ?format "jsonc") == "\"x\""  "encode: jsonc format behaves as json")
_Assert(ycJson::Encode(list(1) ?format "jsonl") == "1\n"  "encode: jsonl format dispatch")
_Assert(ycJson::Encode(list(list(1 2)) ?format "jsonl" ?indent 2) == strcat("[1,2]" intToChar(10))  "encode: jsonl ignores indent")
_AssertJsonDumpEq(ycJson::Decode(ycJson::Encode(list(list(1 2)) ?format "jsonl" ?indent 2) ?format "jsonl") list(list(1 2))  "encode: jsonl indent roundtrip")
_AssertErrorMsg(lambda(() ycJson::Encode(1 ?format "xml")) "unknown format"  "encode: unknown format errors")
_AssertErrorClass(lambda(() ycJson::Encode(1 ?format 5)) 'ycException::TypeError
    "encode: format type error is TypeError")
_AssertErrorClass(lambda(() ycJson::Encode(1 ?nilAs 5)) 'ycException::TypeError
    "encode: nilAs type error is TypeError")
_AssertErrorClass(lambda(() ycJson::Encode(1 ?format "xml")) 'ycException::ArgumentError
    "encode: unknown format is ArgumentError")
_AssertErrorClass(lambda(() ycJson::Encode(nil ?nilAs "null")) 'ycException::ArgumentError
    "encode: unknown nilAs is ArgumentError")
_AssertErrorClass(lambda(() ycJson::Encode(5 ?format "jsonl")) 'ycException::ArgumentError
    "encode: jsonl non-list is ArgumentError")
_TestChildDone = t

; END
