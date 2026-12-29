makeNamespace("ExcDefNS")
addToNamespace("ExcDefNS" list("NsError"))
useNamespace("ExcDefNS")

ycExceptionDef(NsError ycException::ValueError ?source "ExcDefNS::NsError")

unuseNamespace("ExcDefNS")

let((e)
    e = ExcDefNS::NsError("ns")
    _Assert(classp(e 'ExcDefNS::NsError)  "namespace: generated class")
    _Assert(classp(e 'ycException::ValueError)  "namespace: parent class")
    _Assert(e->source() == "ExcDefNS::NsError"  "namespace: source")
    _Assert(e->message() == "ns"  "namespace: message")
    _AssertErrorMsg(lambda(() ExcDefNS::NsError("visible")->raise(?context nil))
        "*Error* ExcDefNS::NsError | visible"
        "namespace: non-ycException class keeps namespace prefix")
)

_TestChildDone = t

; END
