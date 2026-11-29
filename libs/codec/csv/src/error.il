useNamespace("ycCsv")


ycExceptionDef(DecodeError ycCodec:::DecodeError ?source "ycCsv::DecodeError")
    ; DecodeError：CSV/TSV 解码失败，details 携带 line 与 column。
    ;
    ; **返回**
    ;   (DecodeError) - 构造器 ycCsv::DecodeError(t_fmt ...) 返回错误对象

ycExceptionDef(EncodeError ycCodec:::EncodeError ?source "ycCsv::EncodeError")
    ; EncodeError：CSV/TSV 编码失败。
    ;
    ; **返回**
    ;   (EncodeError) - 构造器 ycCsv::EncodeError(t_fmt ...) 返回错误对象


unuseNamespace("ycCsv")

; END
