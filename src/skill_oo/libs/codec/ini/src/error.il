useNamespace("ycIni")


ycExceptionDef(DecodeError ycException:::DecodeError ?source "ycIni::DecodeError")
    ; DecodeError：INI 解码失败，details 携带 line 与 column。
    ;
    ; **返回**
    ;   (DecodeError) - 构造器 ycIni::DecodeError(t_fmt ...) 返回错误对象

ycExceptionDef(EncodeError ycException:::EncodeError ?source "ycIni::EncodeError")
    ; EncodeError：INI 编码失败。
    ;
    ; **返回**
    ;   (EncodeError) - 构造器 ycIni::EncodeError(t_fmt ...) 返回错误对象


unuseNamespace("ycIni")

; END
