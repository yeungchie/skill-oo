; --- 字面量 ---
_Assert(ycJson::Decode("true") == ycCodec::True  "decode: true")
_Assert(ycJson::Decode("false") == ycCodec::False  "decode: false")
_Assert(ycJson::Decode("null") == ycCodec::Null  "decode: null")
_Assert(!(ycJson::Decode("null") == nil)  "decode: null is not nil")
_Assert(ycJson::Decode("  false \n\t") == ycCodec::False  "decode: literal with surrounding whitespace")
_AssertError(lambda(() ycJson::Decode(""))  "decode: empty input errors")
_AssertError(lambda(() ycJson::Decode("   "))  "decode: blank input errors")
_AssertError(lambda(() ycJson::Decode("tru"))  "decode: truncated true errors")
_AssertError(lambda(() ycJson::Decode("TRUE"))  "decode: uppercase TRUE errors")
_AssertError(lambda(() ycJson::Decode("False"))  "decode: capitalized False errors")
_AssertError(lambda(() ycJson::Decode("nullx"))  "decode: nullx errors")
_AssertErrorMsg(lambda(() ycJson::Decode("true x")) "unexpected trailing characters"  "decode: trailing chars message")
_AssertErrorClassMsg(lambda(() ycJson::Decode("tru"))
    'ycJson::DecodeError
    "line 1"
    "decode: syntax error is typed as DecodeError")
let((e)
    ycTry(
        ycJson::Decode("{\n  \"a\": }")
        ?except(err)
            e = err
    )
    _Assert(e && classp(e 'ycJson::DecodeError)
        && e->details()["line"] == 2
        && e->details()["column"] > 0
        "decode: DecodeError details carry line and column")
)

; --- 数字 ---
_Assert(ycJson::Decode("42") == 42  "decode: 42")
_Assert(fixp(ycJson::Decode("42"))  "decode: 42 is fixnum")
_Assert(ycJson::Decode("-7") == -7  "decode: -7")
_Assert(ycJson::Decode("0") == 0  "decode: 0")
_Assert(ycJson::Decode("-0") == 0  "decode: -0 -> 0")
_Assert(fixp(ycJson::Decode("-0"))  "decode: -0 is fixnum")
_Assert(ycJson::Decode("3.14") == 3.14  "decode: 3.14")
_Assert(floatp(ycJson::Decode("3.14"))  "decode: 3.14 is flonum")
_Assert(ycJson::Decode("1e3") == 1000.0  "decode: 1e3")
_Assert(floatp(ycJson::Decode("1e3"))  "decode: 1e3 is flonum")
_Assert(ycJson::Decode("1e999") == atof("1e999")  "decode: exponent overflow becomes infinity")
_Assert(ycJson::Decode("1E-2") == 0.01  "decode: 1E-2")
_Assert(ycJson::Decode("2.5e+2") == 250.0  "decode: 2.5e+2")
_Assert(ycJson::Decode("2147483647") == 2147483647  "decode: fixnum max")
_Assert(fixp(ycJson::Decode("2147483647"))  "decode: fixnum max stays fixnum")
_Assert(fixp(ycJson::Decode("1000000000"))  "decode: ten-digit int fixnum")
_Assert(fixp(ycJson::Decode("-1000000000"))  "decode: ten-digit negative int fixnum")
_Assert(fixp(ycJson::Decode("999999999"))  "decode: small int fast path")
_Assert(fixp(ycJson::Decode("-99999999"))  "decode: small negative int fast path")
_Assert(floatp(ycJson::Decode("2147483648"))  "decode: overflow int becomes flonum")
_Assert(ycJson::Decode("2147483648") == atof("2147483648")  "decode: overflow value preserved")
_Assert(ycJson::Decode("-2147483648") == -atof("2147483648")  "decode: fixnum min")
_Assert(fixp(ycJson::Decode("-2147483648"))  "decode: fixnum min stays fixnum")
_Assert(floatp(ycJson::Decode("99999999999999999999"))  "decode: huge int becomes flonum")
_AssertError(lambda(() ycJson::Decode("+1"))  "decode: +1 errors")
_AssertError(lambda(() ycJson::Decode("-"))  "decode: lone minus errors")
_AssertErrorClassMsg(lambda(() ycJson::Decode("-"))
    'ycJson::DecodeError
    "line 1, column 1"
    "decode: lone minus is DecodeError")
_AssertError(lambda(() ycJson::Decode(".5"))  "decode: .5 errors")
_AssertError(lambda(() ycJson::Decode("5."))  "decode: 5. errors")
_AssertError(lambda(() ycJson::Decode("01"))  "decode: 01 errors")
_AssertError(lambda(() ycJson::Decode("-01"))  "decode: -01 errors")
_AssertError(lambda(() ycJson::Decode("1e"))  "decode: 1e errors")
_AssertError(lambda(() ycJson::Decode("1e+"))  "decode: 1e+ errors")
_AssertError(lambda(() ycJson::Decode("1.e3"))  "decode: 1.e3 errors")
_AssertError(lambda(() ycJson::Decode("1.2.3"))  "decode: 1.2.3 errors")
_AssertError(lambda(() ycJson::Decode("--1"))  "decode: --1 errors")
_AssertError(lambda(() ycJson::Decode("Infinity"))  "decode: Infinity errors")
_AssertError(lambda(() ycJson::Decode("NaN"))  "decode: NaN errors")
_AssertError(lambda(() ycJson::Decode("0x10"))  "decode: 0x10 errors")

; --- 字符串 ---
_Assert(ycJson::Decode("\"\"") == ""  "decode: empty string")
_Assert(ycJson::Decode("\"abc\"") == "abc"  "decode: plain string")
_Assert(ycJson::Decode("\"a\\\"b\"") == strcat("a" intToChar(34) "b")  "decode: escaped quote")
_Assert(ycJson::Decode("\"a\\\\b\"") == strcat("a" intToChar(92) "b")  "decode: escaped backslash")
_Assert(ycJson::Decode("\"a\\/b\"") == "a/b"  "decode: escaped slash")
_Assert(
    ycJson::Decode("\"\\b\\f\\n\\r\\t\"")
        == strcat(intToChar(8) intToChar(12) intToChar(10) intToChar(13) intToChar(9))
    "decode: short escapes"
)
_Assert(ycJson::Decode("\"\\u0041\"") == "A"  "decode: \\u0041")
_Assert(ycJson::Decode("\"\\u4E2D\"") == "中"  "decode: \\u4E2D")
_Assert(ycJson::Decode("\"\\u00e9\"") == strcat(intToChar(195) intToChar(169))  "decode: \\u00e9 to utf-8 bytes")
_Assert(ycJson::Decode("\"\\u0000\"") == ""  "decode: \\u0000 dropped")
_Assert(ycJson::Decode("\"a\\u0000b\"") == "ab"  "decode: \\u0000 dropped in middle")
_Assert(
    ycJson::Decode("\"\\ud83d\\ude00\"")
        == strcat(intToChar(240) intToChar(159) intToChar(152) intToChar(128))
    "decode: surrogate pair to utf-8 bytes"
)
_Assert(ycJson::Decode("\"中\"") == "中"  "decode: utf-8 passes through")
_AssertError(lambda(() ycJson::Decode("\"\\ud800\""))  "decode: lone high surrogate errors")
_AssertError(lambda(() ycJson::Decode("\"\\udc00\""))  "decode: lone low surrogate errors")
_AssertError(lambda(() ycJson::Decode("\"\\ud800x\""))  "decode: high surrogate without pair errors")
_AssertError(lambda(() ycJson::Decode("\"\\ud800\\u0041\""))  "decode: high surrogate with non-low errors")
_AssertError(lambda(() ycJson::Decode("\"\\u12g4\""))  "decode: invalid hex digit errors")
_AssertError(lambda(() ycJson::Decode("\"\\u12\""))  "decode: short \\u escape errors")
_AssertError(lambda(() ycJson::Decode("\"\\x\""))  "decode: invalid escape errors")
_AssertError(lambda(() ycJson::Decode("\"abc"))  "decode: unterminated string errors")
_AssertError(lambda(() ycJson::Decode(strcat("\"" "a" intToChar(10) "b" "\"")))  "decode: raw control char errors")

; --- 数组 ---
_Assert(ycJson::Decode("[]") == nil  "decode: empty array -> nil")
_AssertJsonDumpEq(ycJson::Decode("[1,2,3]") list(1 2 3)  "decode: [1,2,3]")
_AssertJsonDumpEq(ycJson::Decode("[ 1 , 2 ]") list(1 2)  "decode: array with inner whitespace")
_AssertJsonDumpEq(ycJson::Decode("[[]]") list(nil)  "decode: nested empty array")
_AssertJsonDumpEq(ycJson::Decode("[true,false,null]") list(ycCodec::True ycCodec::False ycCodec::Null)  "decode: literal array")
_AssertJsonDumpEq(ycJson::Decode("[1,[2,[3]]]") list(1 list(2 list(3)))  "decode: nested arrays")
_Assert(car(ycJson::Decode("[7]")) == 7  "decode: single element value")
_AssertError(lambda(() ycJson::Decode("[1,]"))  "decode: strict rejects trailing comma")
_AssertError(lambda(() ycJson::Decode("[,1]"))  "decode: rejects leading comma")
_AssertError(lambda(() ycJson::Decode("[1,,2]"))  "decode: rejects double comma")
_AssertError(lambda(() ycJson::Decode("[1"))  "decode: rejects unterminated array")
_AssertError(lambda(() ycJson::Decode("]"))  "decode: rejects stray close bracket")
_AssertError(lambda(() ycJson::Decode("[1]]"))  "decode: rejects extra close bracket")

; --- 对象 ---
_Assert(_JsonMapSize(ycJson::Decode("{}")) == 0  "decode: empty object")
_Assert(let((t_v) t_v = ycJson::Decode("{\"\":1}") _JsonMapGet(t_v "") == 1)  "decode: empty object key")
let((v)
    v = ycJson::Decode("{\"a\":1}")
    _Assert(classp(v 'ycCollection::Dict)  "decode: object is Dict")
    _Assert(_JsonMapSize(v) == 1  "decode: object single key count")
    _Assert(_JsonMapGet(v "a") == 1  "decode: object value")
    _Assert(_JsonMapGet(v "zz") == ycCodec::Missing  "decode: missing key returns Missing")
)
let((v)
    v = ycJson::Decode("{\"a\":null,\"b\":false,\"c\":true}")
    _Assert(_JsonMapGet(v "a") == ycCodec::Null  "decode: object null value")
    _Assert(_JsonMapGet(v "b") == ycCodec::False  "decode: object false value")
    _Assert(_JsonMapGet(v "c") == ycCodec::True  "decode: object true value")
)
_Assert(let((t_v) t_v = ycJson::Decode("{\"a\":1,\"a\":2}") _JsonMapSize(t_v) == 1)  "decode: duplicate keys collapse")
_Assert(let((t_v) t_v = ycJson::Decode("{\"a\":1,\"a\":2}") _JsonMapGet(t_v "a") == 2)  "decode: duplicate keys last wins")
let((v e in)
    v = ycJson::Decode("{\"a\":{\"b\":[1]}}")
    e = makeTable("ycTest")
    in = makeTable("ycTest")
    in["b"] = list(1)
    e["a"] = in
    _AssertJsonDumpEq(v e  "decode: nested object")
)
_AssertError(lambda(() ycJson::Decode("{"))  "decode: rejects unterminated object")
_AssertError(lambda(() ycJson::Decode("{\"a\"}"))  "decode: rejects key without colon")
_AssertError(lambda(() ycJson::Decode("{\"a\":}"))  "decode: rejects missing value")
_AssertError(lambda(() ycJson::Decode("{\"a\":1,}"))  "decode: strict rejects object trailing comma")
_AssertError(lambda(() ycJson::Decode("{a:1}"))  "decode: rejects non-string key")
_AssertError(lambda(() ycJson::Decode("{\"a\" 1}"))  "decode: rejects missing colon")
_AssertError(lambda(() ycJson::Decode("{\"a\":1 \"b\":2}"))  "decode: rejects missing comma")
_AssertError(lambda(() ycJson::Decode("{,}"))  "decode: rejects comma without key")

; --- 嵌套深度 ---
_Assert(errset(ycJson::Decode(_NestArrays(800)) nil) != nil  "decode: 800-deep nesting ok")
_AssertError(lambda(() ycJson::Decode(_NestArrays(801)))  "decode: 801-deep nesting errors")
_AssertErrorMsg(lambda(() ycJson::Decode(_NestArrays(801))) "nesting too deep"  "decode: deep nesting message")
_Assert(errset(ycJson::Decode(_NestArrays(900) ?maxDepth 1000) nil) != nil  "decode: custom maxDepth allows deeper nesting")
_AssertError(lambda(() ycJson::Decode("[]" ?maxDepth 0))  "decode: maxDepth zero errors")
_AssertErrorClass(lambda(() ycJson::Decode("[]" ?maxDepth 0)) 'ycException::RangeError
    "decode: maxDepth zero is RangeError")
_AssertError(lambda(() ycJson::Decode("[]" ?maxDepth "x"))  "decode: maxDepth type error")
_AssertErrorClass(lambda(() ycJson::Decode("[]" ?maxDepth 1.5)) 'ycException::RangeError
    "decode: float maxDepth is RangeError")

; --- 错误位置 ---
_AssertErrorMsg(lambda(() ycJson::Decode("x")) "line 1, column 1"  "decode: error position line 1")
_AssertErrorMsg(lambda(() ycJson::Decode("\n\nx")) "line 3, column 1"  "decode: error position counts newlines")
_AssertErrorMsg(lambda(() ycJson::Decode("[1,\n2\n,x]")) "line 3, column 2"  "decode: array error position")
_AssertErrorMsg(lambda(() ycJson::Decode("{\"a\": 1,\n \"b\" 2}")) "line 2, column 6"  "decode: object error position")
_AssertErrorMsg(lambda(() ycJson::Decode("\"abc")) "unterminated string"  "decode: unterminated string message")
_AssertErrorMsg(lambda(() ycJson::Decode("1.")) "column 2"  "decode: decimal error points at the dot")
_AssertErrorMsg(lambda(() ycJson::Decode("1e")) "column 2"  "decode: exponent error points at the marker")
_AssertErrorMsg(lambda(() ycJson::Decode("01")) "column 2"  "decode: leading zero points at the digit")

; --- 类型校验 ---
_AssertError(lambda(() ycJson::Decode(5))  "decode: rejects non-string input")
_AssertErrorClass(lambda(() ycJson::Decode("1" ?format "xml")) 'ycException::ArgumentError
    "decode: unknown format is ArgumentError")
_AssertErrorClass(lambda(() ycJson::Decode(nil)) 'ycException::TypeError
    "decode: rejects nil input as TypeError")
_AssertErrorClass(lambda(() ycJson::Decode("1" ?format 5)) 'ycException::TypeError
    "decode: non-string format is TypeError")

_Assert(ycJson::Decode("1 // c" ?format "jsonc") == 1  "decode: jsonc format dispatch")
_AssertErrorMsg(lambda(() ycJson::Decode("1" ?format "xml")) "unknown format"  "decode: unknown format errors")
_AssertErrorClass(lambda(() ycJson::Decode("x")) 'ycException::DecodeError  "decode: DecodeError inherits ycException::DecodeError")

; --- ycErrorCase 类名简写 ---
useNamespace("ycJson")
_Assert(ycErrorCase(ycJson::EncodeError("x")
        (EncodeError "local")
        (ycException::EncodeError "base")
        (t "other")
    ) == "local"
    "case: unqualified picks current namespace")
_Assert(ycErrorCase(ycException::ValueError("v")
        (ValueError "base")
        (t "other")
    ) == "base"
    "case: unqualified falls back to ycException")
_Assert(ycErrorCase(ycException::TypeError("t")
        ((ValueError TypeError) "multi")
        (t "other")
    ) == "multi"
    "case: unqualified multi-class list")
unuseNamespace("ycJson")

_TestChildDone = t

; END
