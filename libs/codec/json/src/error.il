useNamespace("ycJson")


ycExceptionDef(DecodeError ycException:::DecodeError ?source "ycJson::DecodeError")
    ; DecodeError：JSON/JSONL 解码失败，details 携带 line 与 column。
    ;
    ; **返回**
    ;   (DecodeError) - 构造器 ycJson::DecodeError(t_fmt ...) 返回错误对象

ycExceptionDef(EncodeError ycException:::EncodeError ?source "ycJson::EncodeError")
    ; EncodeError：JSON/JSONL 编码失败。
    ;
    ; **返回**
    ;   (EncodeError) - 构造器 ycJson::EncodeError(t_fmt ...) 返回错误对象


unuseNamespace("ycJson")

; END
