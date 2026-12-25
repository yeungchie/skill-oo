useNamespace("ycGeom")


procedure(_ArgFail(t_format \@rest l_args "tg")  ; -> never
    ; 抛出参数或用法错误。
    ;
    ; **参数**
    ;   t_format  (str) - 消息或格式串
    ;   l_args    (list) - 格式参数
    ;
    ; **返回**
    ;   (never) - 总是抛出 ycException::ArgumentError
    ycException:::ArgumentError(if(l_args apply('lsprintf t_format l_args) t_format))->raise(?context nil)
)

procedure(_RangeFail(t_format \@rest l_args "tg")  ; -> never
    ; 抛出数值范围错误。
    ;
    ; **参数**
    ;   t_format  (str) - 消息或格式串
    ;   l_args    (list) - 格式参数
    ;
    ; **返回**
    ;   (never) - 总是抛出 ycException::RangeError
    ycException:::RangeError(if(l_args apply('lsprintf t_format l_args) t_format))->raise(?context nil)
)

procedure(_ValueFail(t_format \@rest l_args "tg")  ; -> never
    ; 抛出几何值错误。
    ;
    ; **参数**
    ;   t_format  (str) - 消息或格式串
    ;   l_args    (list) - 格式参数
    ;
    ; **返回**
    ;   (never) - 总是抛出 ycException::ValueError
    ycException:::ValueError(if(l_args apply('lsprintf t_format l_args) t_format))->raise(?context nil)
)

procedure(_InternalFail(t_format \@rest l_args "tg")  ; -> never
    ; 抛出内部不变量错误。
    ;
    ; **参数**
    ;   t_format  (str) - 消息或格式串
    ;   l_args    (list) - 格式参数
    ;
    ; **返回**
    ;   (never) - 总是抛出 ycException::InternalError
    ycException:::InternalError(if(l_args apply('lsprintf t_format l_args) t_format))->raise(?context nil)
)


unuseNamespace("ycGeom")

; END
