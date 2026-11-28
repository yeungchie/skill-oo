useNamespace("ycIni")


ycExceptionDef(DecodeError ycCodec:::DecodeError ?source "ycIni::DecodeError")
    ; DecodeError：INI 解码失败，details 携带 line 与 column。
    ;
    ; **返回**
    ;   (DecodeError) - 构造器 ycIni::DecodeError(t_fmt ...) 返回错误对象


unuseNamespace("ycIni")

; END
