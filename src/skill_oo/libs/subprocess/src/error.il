useNamespace("ycSubProcess")


ycExceptionDef(Error ycException:::Error ?source "ycSubProcess::Error")
    ; Error：子进程模块的运行时错误基类。
    ;
    ; **返回**
    ;   (Error) - 构造器 ycSubProcess::Error(t_fmt ...) 返回错误对象

ycExceptionDef(TimeoutError Error ?source "ycSubProcess::TimeoutError")
    ; TimeoutError：命令在等待上限内没有结束。
    ;
    ; **返回**
    ;   (TimeoutError) - 构造器 ycSubProcess::TimeoutError(t_fmt ...) 返回错误对象

ycExceptionDef(ProcessError Error ?source "ycSubProcess::ProcessError")
    ; ProcessError：进程结束异常或非零退出。
    ;
    ; **返回**
    ;   (ProcessError) - 构造器 ycSubProcess::ProcessError(t_fmt ...) 返回错误对象


unuseNamespace("ycSubProcess")

; END
