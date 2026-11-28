useNamespace("ycToml")


ycExceptionDef(DecodeError ycCodec:::DecodeError ?source "ycToml::DecodeError")
    ; DecodeError：TOML 解码失败，details 携带 line 与 column。
    ;
    ; **返回**
    ;   (DecodeError) - 构造器 ycToml::DecodeError(t_fmt ...) 返回错误对象


unuseNamespace("ycToml")

; END
