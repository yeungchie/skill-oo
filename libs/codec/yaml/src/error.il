useNamespace("ycYaml")


ycExceptionDef(DecodeError ycException:::DecodeError ?source "ycYaml::DecodeError")
    ; DecodeError：YAML 解码失败，details 携带 line 与 column。
    ;
    ; **返回**
    ;   (DecodeError) - 构造器 ycYaml::DecodeError(t_fmt ...) 返回错误对象

ycExceptionDef(EncodeError ycException:::EncodeError ?source "ycYaml::EncodeError")
    ; EncodeError：YAML 编码失败。
    ;
    ; **返回**
    ;   (EncodeError) - 构造器 ycYaml::EncodeError(t_fmt ...) 返回错误对象


unuseNamespace("ycYaml")

; END
