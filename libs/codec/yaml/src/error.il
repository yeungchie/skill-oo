useNamespace("ycYaml")


ycExceptionDef(DecodeError ycCodec:::DecodeError ?source "ycYaml::DecodeError")
    ; DecodeError：YAML 解码失败，details 携带 line 与 column。
    ;
    ; **返回**
    ;   (DecodeError) - 构造器 ycYaml::DecodeError(t_fmt ...) 返回错误对象


unuseNamespace("ycYaml")

; END
