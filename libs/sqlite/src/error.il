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


unuseNamespace("ycSQLite")

; END
