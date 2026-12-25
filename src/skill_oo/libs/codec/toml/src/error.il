useNamespace("ycToml")


ycExceptionDef(DecodeError ycException:::DecodeError ?source "ycToml::DecodeError")
    ; DecodeError：TOML 解码失败，details 携带 line 与 column。
    ;
    ; **返回**
    ;   (DecodeError) - 构造器 ycToml::DecodeError(t_fmt ...) 返回错误对象

ycExceptionDef(EncodeError ycException:::EncodeError ?source "ycToml::EncodeError")
    ; EncodeError：TOML 编码失败。
    ;
    ; **返回**
    ;   (EncodeError) - 构造器 ycToml::EncodeError(t_fmt ...) 返回错误对象


unuseNamespace("ycToml")

; END
