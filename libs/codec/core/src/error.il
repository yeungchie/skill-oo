useNamespace("ycCodec")


ycExceptionDef(DecodeError ycException:::DecodeError ?source "ycCodec::DecodeError")
    ; DecodeError：结构化文本解码失败的基类。
    ;
    ; **返回**
    ;   (DecodeError) - 构造器 ycCodec::DecodeError(t_fmt ...) 返回错误对象

ycExceptionDef(EncodeError ycException:::EncodeError ?source "ycCodec::EncodeError")
    ; EncodeError：结构化文本编码失败的基类。
    ;
    ; **返回**
    ;   (EncodeError) - 构造器 ycCodec::EncodeError(t_fmt ...) 返回错误对象


unuseNamespace("ycCodec")

; END
