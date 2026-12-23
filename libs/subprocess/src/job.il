ycNamespace:::Require("ycPathLib")

useNamespace("ycSubProcess")


; ---------- 函数 ----------

procedure(_WaitJob(g_job g_timeout n_interval "ggx")  ; -> int | nil
    ; 等待任务结束并取回退出码；?timeout 为 nil 时分段等待，无总上限。
    ;
    ; **参数**
    ;   g_job      (AsyncJob) - 已启动的任务对象
    ;   g_timeout  (int|nil)  - 等待上限（秒）；nil 表示不限
    ;   n_interval (int)      - 等待提示间隔（秒）
    ;
    ; **返回**
    ;   (int|nil) - 退出码；进程已结束但回调仍未落地时为 nil
    if(g_timeout
    then
        g_job->wait(g_timeout n_interval)
    else
        ; ipcWait 单次上限 1,000,000 秒：按天分段等待，直到进程结束。
        while(g_job->state() != 'dead
            g_job->wait(86400 n_interval)
        )
    )
    ; 退出码由 post 回调写入，ipcWait 返回时可能尚未送达：
    ; 进程已结束而退出码仍为空时，给回调一个短宽限窗口（最多 5 秒）。
    let((tries)
        tries = 0
        while(g_job->state() == 'dead && g_job->returncode() == nil && tries < 50
            g_job->sleep(0.1)
            tries++
        )
        g_job->returncode()
    )
)


procedure(Run(g_arg \@key (timeout nil) (interval nil) \@rest l_args "gggg")  ; -> t | nil
    ; 执行命令并等待任务完成，子进程输出实时打印到终端。
    ;
    ; 非字符串参数按 %A 转换；过程字面量不要直接写在实参位置，SKILL 会先以
    ; 0 个参数求值它；需要传递过程对象时先赋给变量。
    ;
    ; **参数**
    ;   g_arg     (any)     - 命令；非字符串按 %A 转换
    ;   ?timeout  (int|nil) - 等待上限（秒）；默认 nil（不限），须为正整数
    ;   ?interval (int|nil) - 等待提示间隔（秒）；默认 nil（30），须为正整数
    ;   l_args    (list)    - 命令的其余部分；非字符串同样按 %A 转换
    ;
    ; **返回**
    ;   (t|nil) - 正常结束（退出码 0）返回 t；退出码非零返回 nil；超时抛出 ycSubProcess::TimeoutError
    let((job wait_interval code)
        unless(timeout == nil || (fixp(timeout) && timeout > 0)
            ycException:::RangeError("ycSubProcess::Run: ?timeout must be a positive integer, got %A"
                timeout)->raise(?context nil)
        )
        unless(interval == nil || (fixp(interval) && interval > 0)
            ycException:::RangeError("ycSubProcess::Run: ?interval must be a positive integer, got %A"
                interval)->raise(?context nil)
        )
        wait_interval = if(interval interval 30)
        job = apply('CreateJob g_arg ?verbose t l_args)
        ; Run 只实时打印，不消费输出流：关闭保留，避免大输出占用内存。
        job->retainOutput = nil
        job->start()
        code = _WaitJob(job timeout wait_interval)
        when(timeout && code == nil
            let((alive)
                ; 仍非 'dead 说明进程还在跑，必须 kill；'dead 则等回调收尾。
                alive = job->state() != 'dead
                when(alive
                    job->kill()
                )
                code = _WaitJob(job 5 wait_interval)
                ; 超时，或退出码始终没有落地：一律报错，绝不返回 nil 或半截结果。
                when(alive || code == nil
                    ycSubProcess::TimeoutError("ycSubProcess::Run: command timed out after %ds: %s"
                        timeout job->command())->raise(?context nil)
                )
            )
        )
        when(code == nil
            ycSubProcess::ProcessError("ycSubProcess::Run: exit status is not available after the command finished: %s"
                job->command())->raise(?context nil)
        )
        code == 0
    )
)


procedure(RunWithRead(g_arg \@key (timeout nil) (interval nil) \@rest l_args "gggg")  ; -> (returncode:int, stdout:str, stderr:str)
    ; 执行命令并等待完成，分别读取标准输出与标准错误，不向终端打印。
    ;
    ; 非字符串参数按 %A 转换；过程字面量不要直接写在实参位置，SKILL 会先以
    ; 0 个参数求值它；需要传递过程对象时先赋给变量。
    ;
    ; **参数**
    ;   g_arg     (any)     - 命令；非字符串按 %A 转换
    ;   ?timeout  (int|nil) - 等待上限（秒）；默认 nil（不限），须为正整数
    ;   ?interval (int|nil) - 等待提示间隔（秒）；默认 nil（30），须为正整数
    ;   l_args    (list)    - 命令的其余部分；非字符串同样按 %A 转换
    ;
    ; **返回**
    ;   (returncode:int, stdout:str, stderr:str) - 固定三元列表：退出码、标准输出、标准错误；
    ;                                             超时抛出 ycSubProcess::TimeoutError
    let((job wait_interval code)
        unless(timeout == nil || (fixp(timeout) && timeout > 0)
            ycException:::RangeError("ycSubProcess::RunWithRead: ?timeout must be a positive integer, got %A"
                timeout)->raise(?context nil)
        )
        unless(interval == nil || (fixp(interval) && interval > 0)
            ycException:::RangeError("ycSubProcess::RunWithRead: ?interval must be a positive integer, got %A"
                interval)->raise(?context nil)
        )
        wait_interval = if(interval interval 30)
        job = apply('CreateJob g_arg l_args)->start()
        code = _WaitJob(job timeout wait_interval)
        when(timeout && code == nil
            let((alive)
                ; 仍非 'dead 说明进程还在跑，必须 kill；'dead 则等回调收尾。
                alive = job->state() != 'dead
                when(alive
                    job->kill()
                )
                code = _WaitJob(job 5 wait_interval)
                ; 超时，或退出码始终没有落地：一律报错，绝不返回半截三元结果。
                when(alive || code == nil
                    ycSubProcess::TimeoutError("ycSubProcess::RunWithRead: command timed out after %ds: %s"
                        timeout job->command())->raise(?context nil)
                )
            )
        )
        when(code == nil
            ycSubProcess::ProcessError("ycSubProcess::RunWithRead: exit status is not available after the command finished: %s"
                job->command())->raise(?context nil)
        )
        list(
            code
            job->stdout()->text()
            job->stderr()->text()
        )
    )
)


procedure(CreateJob(g_arg \@key userData verbose (retainOutput t) \@rest l_args "ggggg")  ; -> AsyncJob
    ; 创建异步任务对象：命令各段拼接后构造 AsyncJob（未启动）。
    ;
    ; 只有一个实参时它是完整命令串，原样交给 shell（可用管道、重定向、变量）；
    ; 给了后续参数时按参数列表拼接，每个参数单独加引号保护，空格与
    ; `;` `|` `&` `>` 等元字符不再被 shell 解释。
    ; 回调通过返回对象的 callback 属性设置：job->callback->stdout = lambda(...)。
    ; 输出保留可在创建时用 ?retainOutput 指定，也可创建后修改 retainOutput 属性。
    ; 非字符串参数按 %A 转换；过程字面量不要直接写在实参位置，SKILL 会先以
    ; 0 个参数求值它；需要传递过程对象时先赋给变量。
    ;
    ; **参数**
    ;   g_arg      (any) - 命令；非字符串按 %A 转换
    ;   l_args     (list) - 命令的其余部分；非字符串同样按 %A 转换
    ;   ?userData  (any) - 随对象携带的任意数据；默认 nil
    ;   ?verbose   (t|nil) - 是否实时打印子进程输出；默认 nil
    ;   ?retainOutput (t|nil) - 是否把 stdout/stderr 输出写入 Stream；默认 t
    ;
    ; **返回**
    ;   (AsyncJob) - 未启动的任务对象，需再调用 start() 启动
    let((command)
        command = if(l_args
        then
            buildString(foreach(mapcar x cons(g_arg l_args)
                ycPathLib::ShellQuote(stringp(x) && x || lsprintf("%A" x))
            ))
        else
            stringp(g_arg) && g_arg || lsprintf("%A" g_arg)
        )
        AsyncJob(command ?userData userData ?verbose verbose ?retainOutput retainOutput)
    )
)


procedure(AsyncJob(t_command \@key userData verbose (retainOutput t) "tggg")  ; -> AsyncJob
    ; 构造 AsyncJob 实例（未启动）；一般经 CreateJob 使用，后者先拼接命令。
    ; 回调通过返回对象的 callback 属性设置：job->callback->stdout = lambda(...)。
    ; 输出保留可通过 ?retainOutput 指定，也可在创建后修改 retainOutput 属性。
    ;
    ; **参数**
    ;   t_command  (str) - 完整命令串
    ;   ?userData  (any) - 随对象携带的任意数据；默认 nil
    ;   ?verbose   (t|nil) - 是否实时打印子进程输出；默认 nil
    ;   ?retainOutput (t|nil) - 是否把 stdout/stderr 输出写入 Stream；默认 t
    ;
    ; **返回**
    ;   (AsyncJob) - 新任务对象，需再调用 start() 启动
    makeInstance('AsyncJob
        ?command      t_command
        ?userData     userData
        ?verbose      verbose && t
        ?retainOutput retainOutput && t
    )
)


; ---------- 类定义 ----------

defclass(_AsyncJobData () (
    ; _AsyncJobData 数据桶：收纳任务命令与运行期状态，仅供 AsyncJob 方法闭包读写。
    command(
        \@initarg command
    )
    ipcId(
        \@initform nil
    )
    returncode(
        \@initform nil
    )
    elapsed(
        \@initform makeInstance('Elapsed)
    )
    stdout(
        \@initform nil
    )
    stderr(
        \@initform nil
    )
))

defclass(_AsyncJobCallbackData () (
    ; _AsyncJobCallbackData 回调集合：七个回调槽默认 nil，由任务对象通过 callback 属性持有。
    stdout(
        \@initarg stdout
        \@initform nil
    )
    stderr(
        \@initarg stderr
        \@initform nil
    )
    stdoutLine(
        \@initarg stdoutLine
        \@initform nil
    )
    stderrLine(
        \@initarg stderrLine
        \@initform nil
    )
    beforeBegin(
        \@initarg beforeBegin
        \@initform nil
    )
    afterBegin(
        \@initarg afterBegin
        \@initform nil
    )
    post(
        \@initarg post
        \@initform nil
    )
))

defclass(AsyncJob () (
    ; AsyncJob 任务对象：控制子进程生命周期，状态经 _AsyncJobData 持有，构造后 start() 启动。
    ; 状态在 initializeInstance 的闭包里（_AsyncJobData），只经只读方法读取。
    ; 可写配置：callback（_AsyncJobCallbackData 对象）、userData、verbose 与 retainOutput。
    ; callback 被换成别的值时，所有回调一律跳过，任务照常运行。
    callback(
        \@initform makeInstance('_AsyncJobCallbackData)
    )
    userData(
        \@initarg userData
        \@initform nil
    )
    verbose(
        \@initarg verbose
        \@initform nil
    )
    retainOutput(
        \@initarg retainOutput
        \@initform t
    )

    ; 只读访问方法
    command()
    ipcId()
    returncode()
    elapsed()
    stdout()
    stderr()

    ; method
    start()
    wait()
    await()
    kill()
    state()
    stop()
    continue()
    send()
    close()
    signal()
    sleep()
))

defmethod(printself (self(AsyncJob))  ; -> str
    ; 返回任务对象的打印描述串，形如 <ycSubProcess::AsyncJob status=none, returncode=nil>。
    ;
    ; **返回**
    ;   (str) - lsprintf 生成；status 取 state()，returncode 取当前值
    lsprintf("<%A status=%A, returncode=%A>"
        className(self)
        self->state()
        self->returncode()
    )
)


; ---------- 构造时安装全部方法 ----------

inScheme(

defmethod(initializeInstance (self(AsyncJob) \@key command userData verbose retainOutput)
    ; 安装 AsyncJob 全部方法：start/wait/await/kill/state/stop/continue/send/close/signal/sleep。
    ; callback 由主类槽的 @initform 创建；userData 与 verbose 由 @initarg 接收。
    ;
    ; **参数**
    ;   ?command  (str)     - 完整命令串；缺省或非字符串时报错
    ;   ?userData (any)     - 随对象数据；由主类槽接收
    ;   ?verbose  (t|nil)   - 实时打印开关；由主类槽接收
    ;   ?retainOutput (t|nil) - 输出保留开关；由主类槽接收
    ;
    ; **返回**
    ;   (t) - 安装完成后返回 t
    unless(stringp(command)
        ycException:::ArgumentError("%A: ?command must be a string, got %A"
            className(self) command)->raise(?context nil)
    )
    let((data outLineBuf errLineBuf)
        outLineBuf = ""
        errLineBuf = ""
        data = makeInstance('_AsyncJobData ?command command)
        data->stdout = makeInstance('Stream ?owner self)
        data->stderr = makeInstance('Stream ?owner self)
        self->command = lambda(()  ; -> str
            ; 返回创建任务时的完整命令串。
            ;
            ; **返回**
            ;   (str) - 完整命令串
            data->command
        )
        self->ipcId = lambda(()  ; -> ipcId | nil
            ; 返回底层进程间通信 ID；未启动时为 nil。
            ;
            ; **返回**
            ;   (ipcId|nil) - 进程间通信 ID；未启动为 nil
            data->ipcId
        )
        self->returncode = lambda(()  ; -> int | nil
            ; 返回进程退出码；未结束或超时后仍为 nil。
            ;
            ; **返回**
            ;   (int|nil) - 退出码；未落地为 nil
            data->returncode
        )
        self->elapsed = lambda(()  ; -> Elapsed
            ; 返回任务耗时记录对象。
            ;
            ; **返回**
            ;   (Elapsed) - 耗时记录对象
            data->elapsed
        )
        self->stdout = lambda(()  ; -> Stream
            ; 返回标准输出流对象。
            ;
            ; **返回**
            ;   (Stream) - 标准输出流
            data->stdout
        )
        self->stderr = lambda(()  ; -> Stream
            ; 返回标准错误输出流对象。
            ;
            ; **返回**
            ;   (Stream) - 标准错误输出流
            data->stderr
        )
        procedure(_error(t_method t_formatString \@key (errorClass 'ycException::StateError) \@rest l_args "ttgg")  ; -> never
            ; 按统一格式抛出错误：消息形如 <类名>-><方法名>: <说明>。
            ;
            ; **参数**
            ;   t_method        (str) - 出错的方法名
            ;   t_formatString  (str) - 错误说明格式串（lsprintf 格式）
            ;   ?errorClass     (sym) - 错误类，默认 ycException::StateError
            ;   l_args          (list) - 变参：格式串实参
            ;
            ; **返回**
            ;   (never) - 总是抛出错误；运行时失败由调用方指定错误类
            let((msg)
                msg = lsprintf("%A->%s: %s" className(self) t_method
                    apply('lsprintf t_formatString l_args))
                ycException:::New(errorClass msg nil nil nil)->raise(?context nil)
            )
        )
        procedure(_checkStarted(t_method "t")
            ; 前置校验：任务未启动（ipcId 为 nil）时抛出 ycException::StateError。
            ;
            ; **参数**
            ;   t_method  (str) - 归属的方法名，并入错误消息
            ;
            ; **返回**
            ;   (t) - 已启动时返回 t
            unless(data->ipcId
                _error(t_method "job has not started, current status is '%s'" self->state())
            )
        )
        procedure(_callbackSlot(s_name "s")  ; -> any
            ; 读取回调集合上的指定槽。
            ; aj->callback 不是 _AsyncJobCallbackData 实例时返回 nil：
            ; 此时所有回调都跳过，任务本身照常运行。
            ;
            ; **参数**
            ;   s_name  (sym) - 槽名：'stdout、'stderr、'stdoutLine、'stderrLine、
            ;                   'beforeBegin、'afterBegin、'post
            ;
            ; **返回**
            ;   (any) - 槽值；回调集合不可用时为 nil
            when(classp(self->callback 'ycSubProcess::_AsyncJobCallbackData)
                case(s_name
                    ('stdout      self->callback->stdout)
                    ('stderr      self->callback->stderr)
                    ('stdoutLine  self->callback->stdoutLine)
                    ('stderrLine  self->callback->stderrLine)
                    ('beforeBegin self->callback->beforeBegin)
                    ('afterBegin  self->callback->afterBegin)
                    ('post        self->callback->post)
                )
            )
        )
        procedure(_lineCallback(s_stream "s")  ; -> any
            ; 返回指定输出流的行回调槽。
            ;
            ; **参数**
            ;   s_stream  (sym) - 'stdout 或 'stderr
            ;
            ; **返回**
            ;   (any) - 行回调；未设置时为 nil
            _callbackSlot(if(s_stream == 'stdout 'stdoutLine 'stderrLine))
        )
        procedure(_fireCallback(s_name g_data "sg")  ; -> t
            ; 触发指定回调槽；槽未设置或回调集合不可用时不执行。
            ; 回调抛出的错误只打印，不打断任务。
            ;
            ; **参数**
            ;   s_name  (sym) - 槽名
            ;   g_data  (any) - 传给回调的数据
            ;
            ; **返回**
            ;   (t) - 处理完成
            let((cb)
                cb = _callbackSlot(s_name)
                when(cb
                    errset(funcall(cb self g_data) t)
                )
                t
            )
        )
        procedure(_emitLines(s_stream t_text "st")  ; -> t
            ; 把新到的数据块拆成完整行并逐行触发行回调；残行留到进程结束时补发。
            ;
            ; **参数**
            ;   s_stream  (sym) - 'stdout 或 'stderr
            ;   t_text    (str) - 新到的原始数据块
            ;
            ; **返回**
            ;   (t) - 处理完成
            let((cb buf cut len pos line)
                cb = _lineCallback(s_stream)
                when(cb
                    buf = strcat(if(s_stream == 'stdout outLineBuf errLineBuf) t_text)
                    while((cut = index(buf "\n"))
                        len = length(buf)
                        ; index 返回从换行符起的子串，用长度差反推它前面的字符数。
                        pos = len - length(cut) + 1
                        line = substring(buf 1 pos)
                        buf = if(pos < len substring(buf pos + 1 len - pos) "")
                        errset(funcall(cb self line) t)
                    )
                    if(s_stream == 'stdout
                    then
                        outLineBuf = buf
                    else
                        errLineBuf = buf
                    )
                )
                t
            )
        )
        procedure(_flushLine(s_stream "s")  ; -> t
            ; 进程结束时补发没有换行符的残行，并清空对应缓冲。
            ;
            ; **参数**
            ;   s_stream  (sym) - 'stdout 或 'stderr
            ;
            ; **返回**
            ;   (t) - 处理完成
            let((cb buf)
                cb = _lineCallback(s_stream)
                when(cb
                    buf = if(s_stream == 'stdout outLineBuf errLineBuf)
                    when(buf != ""
                        errset(funcall(cb self buf) t)
                    )
                    if(s_stream == 'stdout
                    then
                        outLineBuf = ""
                    else
                        errLineBuf = ""
                    )
                )
                t
            )
        )
        self->start = lambda(()  ; -> self
            ; 启动子进程：注册 stdout/stderr/退出回调并等待到进程启动完成。
            ; 原始块回调先于行回调触发；进程结束时先补发残行，再触发 callback->post。
            ; retainOutput 为 nil 时不把原始输出写入 Stream，回调与 verbose 照常触发。
            ; 所有回调抛出的错误只打印、不打断任务。
            ; callback 不是 _AsyncJobCallbackData 实例时，全部回调跳过。
            ; 已启动（ipcId 非 nil）时抛出 ycException::StateError。
            ;
            ; **返回**
            ;   (AsyncJob) - self
            when(data->ipcId
                _error("start" "job already started, current status is '%s'" self->state())
            )
            _fireCallback('beforeBegin nil)
            ; ipcBeginProcess 自己会剥离一层反斜杠：先给 " \ $ ` 补一层转义，
            ; 抵消它的剥离，shell 最终收到原始命令串。
            data->ipcId = ipcBeginProcess(  ; #. 读期编译一次，等价于原 _rsrec 缓存
                pcreReplace(#.pcreCompile("[\"\\\\$`]") data->command "\\\\\\0" 0)
                ""
                lambda((g_cid t_data)
                    when(self->retainOutput
                        data->stdout->push(t_data)
                    )
                    when(self->verbose
                        fprintf(inSkill(IL::stdout) "%s" t_data)
                    )
                    _fireCallback('stdout t_data)
                    _emitLines('stdout t_data)
                )
                lambda((g_cid t_data)
                    when(self->retainOutput
                        data->stderr->push(t_data)
                    )
                    when(self->verbose
                        fprintf(inSkill(IL::stderr) "%s" t_data)
                    )
                    _fireCallback('stderr t_data)
                    _emitLines('stderr t_data)
                )
                lambda((g_cid n_code)
                    data->returncode = n_code
                    data->elapsed->mark()
                    _flushLine('stdout)
                    _flushLine('stderr)
                    _fireCallback('post nil)
                )
            )
            data->elapsed->mark()
            ipcWaitForProcess(data->ipcId)
            _fireCallback('afterBegin nil)
            self
        )
        self->wait = lambda((\@optional n_timeout(1000000) wait_interval(30) "xx")  ; -> self
            ; 等待进程结束或超时；间隔 wait_interval 提示一次（单位与默认值见 README）。
            ;
            ; **参数**
            ;   n_timeout   (int) - 等待超时（默认 1000000）
            ;   wait_interval  (int) - 提示打印间隔（默认 30）
            ;
            ; **返回**
            ;   (AsyncJob) - self
            _checkStarted("wait")
            ipcWait(data->ipcId wait_interval n_timeout)
            self
        )
        self->await = lambda((\@key check "g")  ; -> str
            ; 未启动则先启动，随后等待进程结束；?check 非 nil 且返回码非零时
            ; 打印 stderr 全量并抛出 ycSubProcess::ProcessError；任务处于 'stopped
            ; 时无法等到结束，会抛出 ycException::StateError。
            ;
            ; **参数**
            ;   ?check  (t|nil) - 返回码非零时是否报错；默认 nil
            ;
            ; **返回**
            ;   (str) - 进程 stdout 全量文本
            unless(data->ipcId
                self->start()
            )
            while(!data->returncode
                when(self->state() == 'stopped
                    _error("await" "job is stopped and cannot finish; continue() or kill() it first")
                )
                self->wait(1)
            )
            when(check && (data->returncode != 0)
                let((info)
                    unless(blankstrp(info = data->stderr->text())
                        fprintf(inSkill(IL::stderr) "%s" info)
                    )
                )
                _error("await" "job failed, returncode is %d" data->returncode
                    ?errorClass 'ycSubProcess::ProcessError)
            )
            data->stdout->text()
        )
        self->kill = lambda(()  ; -> t | nil
            ; 向进程发送 SIGKILL；返回底层 ipcKillProcess 的结果。
            ;
            ; **返回**
            ;   (t|nil) - 成功返回 t
            _checkStarted("kill")
            ipcKillProcess(data->ipcId)
        )
        self->state = lambda(()  ; -> sym
            ; 返回进程状态符号：'none（未启动）/ 'active / 'dead / 'stopped。
            ; 状态值刻意使用小写符号：useNamespace 会把与命名空间成员同名的
            ; 引号符号限定到命名空间，而本库导出名统一为大驼峰，小写状态值
            ; 不会与它们重名。
            ;
            ; **返回**
            ;   (sym) - 未启动为 'none，否则把 ipcId 的大驼峰状态转成小写符号
            let((state)
                state = data->ipcId && data->ipcId->state
                case(state
                    (nil      'none)
                    (Active   'active)
                    (Dead     'dead)
                    (Stopped  'stopped)
                    (t        state)
                )
            )
        )
        self->stop = lambda(()  ; -> t | nil
            ; 暂停进程，类似 Ctrl+Z；返回底层 ipcStopProcess 的结果。
            ;
            ; **返回**
            ;   (t|nil) - 成功返回 t
            _checkStarted("stop")
            ipcStopProcess(data->ipcId)
        )
        self->continue = lambda(()  ; -> t | nil
            ; 继续已暂停的进程，类似 fg；返回底层 ipcContProcess 的结果。
            ;
            ; **返回**
            ;   (t|nil) - 成功返回 t
            _checkStarted("continue")
            ipcContProcess(data->ipcId)
        )
        self->send = lambda((t_formatString \@key end("\n") \@rest l_args "ttg")  ; -> self
            ; 向子进程标准输入写入一行（lsprintf 先格式化，再补 end 结尾）。
            ;
            ; **参数**
            ;   t_formatString  (str) - 格式串
            ;   ?end            (str) - 行结尾（默认 "\n"）
            ;   l_args          (list) - 变参：格式串实参
            ;
            ; **返回**
            ;   (AsyncJob) - self；写入失败（进程已退出）时抛出 ycException::StateError
            _checkStarted("send")
            ipcWriteProcess(data->ipcId
                strcat(apply('lsprintf t_formatString l_args) end)
            ) || _error("send" "job process has expired, current status is '%s'" self->state())
            self
        )
        self->close = lambda(()  ; -> t | nil
            ; 关闭子进程标准输入通道，类似 Ctrl+D；返回底层 ipcCloseProcess 的结果。
            ;
            ; **返回**
            ;   (t|nil) - 成功返回 t
            _checkStarted("close")
            ipcCloseProcess(data->ipcId)
        )
        self->signal = lambda((s_signal "s")  ; -> t | nil
            ; 向进程发送信号；返回底层 ipcSignalProcess 的结果。
            ;
            ; **参数**
            ;   s_signal  (sym) - 信号符号：'INT 'TERM 'QUIT 'KILL
            ;
            ; **返回**
            ;   (t|nil) - 成功返回 t
            _checkStarted("signal")
            ipcSignalProcess(data->ipcId s_signal)
        )
        self->sleep = lambda((\@optional n_second(0) "n")  ; -> self
            ; 令父进程（当前会话）休眠指定秒数。
            ;
            ; **参数**
            ;   n_second  (num) - 休眠秒数（默认 0）
            ;
            ; **返回**
            ;   (AsyncJob) - self
            ipcSleepMilli(fix2(n_second * 1e3))
            self
        )
        t
    )
)

)


unuseNamespace("ycSubProcess")

; END
