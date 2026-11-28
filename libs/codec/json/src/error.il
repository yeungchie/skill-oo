useNamespace("ycJson")


ycExceptionDef(DecodeError ycCodec:::DecodeError ?source "ycJson::DecodeError")
    ; DecodeError：JSON/JSONL 解码失败，details 携带 line 与 column。
    ;
    ; **返回**
    ;   (DecodeError) - 构造器 ycJson::DecodeError(t_fmt ...) 返回错误对象


unuseNamespace("ycJson")

; END
