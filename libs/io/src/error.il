useNamespace("ycIO")


ycExceptionDef(Error ycException:::IOError ?source "ycIO::Error")
    ; Error：ycIO 的文件打开、读写与定位失败。
    ;
    ; **返回**
    ;   (Error) - 构造器 ycIO::Error(t_fmt ...) 返回错误对象


unuseNamespace("ycIO")

; END
