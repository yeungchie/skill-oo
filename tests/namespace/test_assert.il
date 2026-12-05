; ycNamespace 断言用例：AssertFunction / AssertVariable。

makeNamespace("ycNamespaceTest")
addToNamespace("ycNamespaceTest"
    mapcar('symbolToString '(
        Fn  ; proc
        Var  ; var
    ))
)
procedure(Fn() t)
Var = 1
unuseNamespace("ycNamespaceTest")

; ---- AssertFunction ----
_Assert(ycNamespace:::AssertFunction("Fn" "missing Fn" ?namespace "ycNamespaceTest") == t
    "assertFunction: string name and namespace")
_Assert(ycNamespace:::AssertFunction('Fn "missing Fn" ?namespace 'ycNamespaceTest) == t
    "assertFunction: symbol name and namespace")
_Assert(ycNamespace:::AssertFunction("car" "missing car") == t
    "assertFunction: global builtin without namespace")
_AssertErrorMsg(lambda(() ycNamespace:::AssertFunction("Nope" "fn not found: Nope" ?namespace "ycNamespaceTest"))
    "fn not found: Nope"
    "assertFunction: missing function reports prompt")
_AssertErrorMsg(lambda(() ycNamespace:::AssertFunction("Var" "not a function: Var" ?namespace "ycNamespaceTest"))
    "not a function: Var"
    "assertFunction: variable is not a function")
_AssertErrorMsg(lambda(() ycNamespace:::AssertFunction("car" "namespace missing" ?namespace "ycNoSuchNs"))
    "namespace missing"
    "assertFunction: absent namespace reports prompt")
_AssertErrorMsg(lambda(() ycNamespace:::AssertFunction("ycNoSuchGlobalFn" "global fn missing"))
    "global fn missing"
    "assertFunction: missing global function reports prompt")
_AssertError(lambda(() ycNamespace:::AssertFunction(3 "bad name type"))
    "assertFunction: non-string name rejected")
_AssertError(lambda(() ycNamespace:::AssertFunction("Fn" "bad namespace type" ?namespace 3))
    "assertFunction: non-string namespace rejected")

; ---- AssertVariable ----
_Assert(ycNamespace:::AssertVariable("Var" "missing Var" ?namespace "ycNamespaceTest") == t
    "assertVariable: string name and namespace")
_Assert(ycNamespace:::AssertVariable('Var "missing Var" ?namespace 'ycNamespaceTest) == t
    "assertVariable: symbol name and namespace")
_Assert(ycNamespace:::AssertVariable("_TestCount" "missing _TestCount") == t
    "assertVariable: global without namespace")
_AssertErrorMsg(lambda(() ycNamespace:::AssertVariable("Nope" "var not found: Nope" ?namespace "ycNamespaceTest"))
    "var not found: Nope"
    "assertVariable: missing variable reports prompt")
_AssertErrorMsg(lambda(() ycNamespace:::AssertVariable("Fn" "fn is not a variable: Fn" ?namespace "ycNamespaceTest"))
    "fn is not a variable: Fn"
    "assertVariable: function is not a variable")
_AssertErrorMsg(lambda(() ycNamespace:::AssertVariable("Var" "namespace missing" ?namespace "ycNoSuchNs"))
    "namespace missing"
    "assertVariable: absent namespace reports prompt")
_AssertError(lambda(() ycNamespace:::AssertVariable(3 "bad name type"))
    "assertVariable: non-string name rejected")

_TestChildDone = t

; END
