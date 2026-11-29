useNamespace("ycSQLite")


ycExceptionDef(Error ycException:::Error ?source "ycSQLite::Error")
    ; Error：SQLite 模块的运行时错误基类。
    ;
    ; **返回**
    ;   (Error) - 构造器 ycSQLite::Error(t_fmt ...) 返回错误对象

ycExceptionDef(BusyError Error ?source "ycSQLite::BusyError")
    ; BusyError：数据库被锁或忙等失败。
    ;
    ; **返回**
    ;   (BusyError) - 构造器 ycSQLite::BusyError(t_fmt ...) 返回错误对象

ycExceptionDef(ConstraintError Error ?source "ycSQLite::ConstraintError")
    ; ConstraintError：唯一、非空、检查或外键约束失败。
    ;
    ; **返回**
    ;   (ConstraintError) - 构造器 ycSQLite::ConstraintError(t_fmt ...) 返回错误对象

ycExceptionDef(SessionError Error ?source "ycSQLite::SessionError")
    ; SessionError：长驻会话启动失败、提前结束或等待超时。
    ;
    ; **返回**
    ;   (SessionError) - 构造器 ycSQLite::SessionError(t_fmt ...) 返回错误对象


procedure(_ClassifyDbMessage(t_text "t")  ; -> sym
    ; 按 SQLite 引擎消息保守映射运行时错误类别。
    ;
    ; **参数**
    ;   t_text  (str) - 客户端诊断行
    ;
    ; **返回**
    ;   (sym) - BusyError / ConstraintError / 基类 Error
    let((text)
        text = lowerCase(t_text)
        cond(
            (or(
                    index(text "database is locked")
                    index(text "database table is locked")
                )
                'ycSQLite::BusyError
            )
            (or(
                    index(text "constraint failed")
                    index(text "is not unique")
                    index(text "unique constraint")
                    index(text "not null constraint")
                    index(text "may not be null")
                    index(text "foreign key constraint")
                    index(text "check constraint")
                )
                'ycSQLite::ConstraintError
            )
            (t
                'ycSQLite::Error
            )
        )
    )
)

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

procedure(_DependencyFail(t_format \@rest l_args "tg")  ; -> never
    ; 抛出依赖错误。
    ;
    ; **参数**
    ;   t_format  (str) - 消息或格式串
    ;   l_args    (list) - 格式参数
    ;
    ; **返回**
    ;   (never) - 总是抛出 ycException::DependencyError
    ycException:::DependencyError(if(l_args apply('lsprintf t_format l_args) t_format))->raise(?context nil)
)


unuseNamespace("ycSQLite")

; END
