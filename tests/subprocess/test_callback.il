;--------------------------
; Program  : ycSubProcess callback tests(test_callback.il)
; Language : Cadence Skill
;--------------------------

_TestCBLifecycle = nil
_TestCBStdout = ""
_TestCBStderr = ""
_TestCBLines = nil
_TestCBErrLines = nil
_TestCBOrder = nil
_TestCBUserData = nil
_TestCBBeforeState = nil
_TestCBAfterState = nil
_TestCBPostCode = nil
_TestCBLifecycleData = "sentinel"

_TestCBBeforeHook = lambda((g_job g_data "gg")
    _TestCBLifecycle = tconc(_TestCBLifecycle 'beforeBegin)
    _TestCBBeforeState = g_job->state()
    _TestCBUserData = g_job->userData
    _TestCBLifecycleData = g_data
    nil
)

_TestCBAfterHook = lambda((g_job g_data "gg")
    _TestCBLifecycle = tconc(_TestCBLifecycle 'afterBegin)
    _TestCBAfterState = g_job->state()
    _TestCBLifecycleData = g_data
    nil
)

_TestCBPostHook = lambda((g_job g_data "gg")
    _TestCBLifecycle = tconc(_TestCBLifecycle 'post)
    _TestCBOrder = tconc(_TestCBOrder 'post)
    _TestCBPostCode = g_job->returncode()
    _TestCBLifecycleData = g_data
    nil
)

_TestCBStdoutHook = lambda((g_job g_data "gg")
    _TestCBStdout = strcat(_TestCBStdout g_data)
    _TestCBOrder = tconc(_TestCBOrder 'stdout)
    nil
)

_TestCBStderrHook = lambda((g_job g_data "gg")
    _TestCBStderr = strcat(_TestCBStderr g_data)
    nil
)

_TestCBStdoutLineHook = lambda((g_job g_data "gg")
    _TestCBLines = tconc(_TestCBLines g_data)
    _TestCBOrder = tconc(_TestCBOrder 'stdoutLine)
    nil
)

_TestCBStderrLineHook = lambda((g_job g_data "gg")
    _TestCBErrLines = tconc(_TestCBErrLines g_data)
    nil
)

_TestCBBadLineHook = lambda((g_job g_data "gg")
    error("intentional line callback failure")
)

let((aj events)
    _TestCBLifecycle = nil
    _TestCBUserData = nil
    _TestCBBeforeState = nil
    _TestCBAfterState = nil
    _TestCBPostCode = nil
    _TestCBLifecycleData = "sentinel"
    aj = ycSubProcess::CreateJob("cat" ?userData "UD-1")
    aj->callback->beforeBegin = _TestCBBeforeHook
    aj->callback->afterBegin = _TestCBAfterHook
    aj->callback->post = _TestCBPostHook
    aj->start()
    aj->send("a")
    aj->wait(1)
    aj->close()
    aj->await()
    events = car(_TestCBLifecycle)
    _Assert(events != nil "the lifecycle callbacks receive events")
    _Assert(car(events) == 'beforeBegin "beforeBegin is the first event")
    _Assert(cadr(events) == 'afterBegin "afterBegin is the second event")
    _Assert(car(reverse(events)) == 'post "post is the last event")
    _Assert(_TestCBBeforeState == 'none "beforeBegin sees the none state")
    _Assert(_TestCBAfterState == 'active "afterBegin sees the active state")
    _Assert(_TestCBPostCode == 0 "post sees the final returncode")
    _Assert(_TestCBUserData == "UD-1" "the callback observes the job userData")
    _Assert(_TestCBLifecycleData == nil "lifecycle callbacks receive nil data")
)

let((aj lines)
    _TestCBStdout = ""
    _TestCBLines = nil
    aj = ycSubProcess::CreateJob("printf" "a\nb\n")
    aj->callback->stdout = _TestCBStdoutHook
    aj->callback->stdoutLine = _TestCBStdoutLineHook
    aj->start()->wait()
    lines = car(_TestCBLines)
    _Assert(_TestCBStdout == "a\nb\n" "the stdout callback receives raw chunks")
    _Assert(lines != nil "the stdout line callback receives lines")
    _Assert(car(lines) == "a\n" "the first stdout line keeps its newline")
    _Assert(cadr(lines) == "b\n" "the second stdout line keeps its newline")
    _Assert(length(lines) == 2 "the stdout line callback sees exactly two lines")
    _Assert(aj->stdout()->text() == "a\nb\n" "line callbacks do not consume the stream")
)

let((aj)
    _TestCBStderr = ""
    aj = ycSubProcess::CreateJob("sh -c 'echo err >&2'")
    aj->callback->stderr = _TestCBStderrHook
    aj->start()->wait()
    _Assert(_TestCBStderr == "err\n" "the stderr callback receives raw chunks")
)

let((aj lines)
    _TestCBLines = nil
    aj = ycSubProcess::CreateJob("sh -c 'printf a; sleep 0.2; echo b; echo c'")
    aj->callback->stdoutLine = _TestCBStdoutLineHook
    aj->start()->wait()
    lines = car(_TestCBLines)
    _Assert(lines != nil "a line split across chunks is delivered")
    _Assert(car(lines) == "ab\n" "the split line joins the earlier chunk")
    _Assert(cadr(lines) == "c\n" "the following line is delivered separately")
    _Assert(length(lines) == 2 "the split output yields exactly two lines")
)

let((aj lines)
    _TestCBErrLines = nil
    aj = ycSubProcess::CreateJob("sh -c 'echo err1 >&2; echo err2 >&2'")
    aj->callback->stderrLine = _TestCBStderrLineHook
    aj->start()->wait()
    lines = car(_TestCBErrLines)
    _Assert(lines != nil "the stderr line callback receives lines")
    _Assert(car(lines) == "err1\n" "the first stderr line keeps its newline")
    _Assert(cadr(lines) == "err2\n" "the second stderr line keeps its newline")
    _Assert(length(lines) == 2 "the stderr line callback sees exactly two lines")
)

let((aj lines)
    _TestCBLines = nil
    aj = ycSubProcess::CreateJob("printf" "tail")
    aj->callback->stdoutLine = _TestCBStdoutLineHook
    aj->start()->wait()
    lines = car(_TestCBLines)
    _Assert(lines != nil "the final partial line is delivered")
    _Assert(car(lines) == "tail" "the final partial line has no newline")
    _Assert(index(car(lines) "\n") == nil "the callback can see the missing newline")
    _Assert(length(lines) == 1 "the final partial line is delivered once")
)

let((aj lines)
    _TestCBLines = nil
    aj = ycSubProcess::CreateJob("printf" "a\r\n\r\nb")
    aj->callback->stdoutLine = _TestCBStdoutLineHook
    aj->start()->wait()
    lines = car(_TestCBLines)
    _Assert(length(lines) == 3 "CRLF and empty lines are delivered as lines")
    _Assert(car(lines) == "a\r\n" "CRLF is preserved in the line data")
    _Assert(cadr(lines) == "\r\n" "an empty CRLF line is delivered")
    _Assert(caddr(lines) == "b" "the final CRLF partial line is delivered")
)

let((aj events)
    _TestCBOrder = nil
    aj = ycSubProcess::CreateJob("printf" "a\nb\n")
    aj->callback->stdout = _TestCBStdoutHook
    aj->callback->stdoutLine = _TestCBStdoutLineHook
    aj->callback->post = _TestCBPostHook
    aj->start()->wait()
    events = car(_TestCBOrder)
    _Assert(car(events) == 'stdout "the raw stdout callback fires before line callbacks")
    _Assert(member('stdoutLine events) "line events are present in the event order")
    _Assert(car(reverse(events)) == 'post "post fires after output callbacks")
)

let((aj)
    aj = ycSubProcess::CreateJob("printf" "x\n")
    aj->callback->stdoutLine = _TestCBBadLineHook
    _TestErrorBegin("the failing stdout line callback is expected")
    _Assert(aj->await() == "x\n" "a failing line callback does not interrupt the job")
    _TestErrorEnd()
    _Assert(aj->returncode() == 0 "the job finishes with returncode 0 despite the callback error")
)

let((aj lines)
    _TestCBLines = nil
    aj = ycSubProcess::AsyncJob("echo direct")
    aj->callback->stdoutLine = _TestCBStdoutLineHook
    aj->start()->wait()
    lines = car(_TestCBLines)
    _Assert(car(lines) == "direct\n" "the direct constructor accepts a line callback")
)

let((aj)
    aj = ycSubProcess::CreateJob("true")
    _Assert(aj->callback != nil "the job owns a callback data object")
    _Assert(aj->callback->stdout == nil "stdout defaults to nil")
    _Assert(aj->callback->stderr == nil "stderr defaults to nil")
    _Assert(aj->callback->stdoutLine == nil "stdoutLine defaults to nil")
    _Assert(aj->callback->stderrLine == nil "stderrLine defaults to nil")
    _Assert(aj->callback->beforeBegin == nil "beforeBegin defaults to nil")
    _Assert(aj->callback->afterBegin == nil "afterBegin defaults to nil")
    _Assert(aj->callback->post == nil "post defaults to nil")
)

let((aj blocks lines saved)
    blocks = 0
    lines = 0
    aj = ycSubProcess::CreateJob("printf" "z\n")
    saved = aj->callback
    aj->callback->stdout = lambda((g_job g_data "gg")
        blocks = blocks + 1
        nil
    )
    aj->callback->stdoutLine = lambda((g_job g_data "gg")
        lines = lines + 1
        nil
    )
    aj->callback = 5
    _Assert(aj->await() == "z\n" "a replaced callback object leaves the job running")
    _Assert(blocks == 0 "no block callback runs when the callback object is replaced")
    _Assert(lines == 0 "no line callback runs when the callback object is replaced")
    aj->callback = saved
    _Assert(aj->callback->stdout != nil "the saved callback object can be restored")
)

let((aj blocks proc)
    blocks = 0
    proc = lambda((g_job g_data "gg") nil)
    aj = ycSubProcess::CreateJob("printf" "y\n")
    aj->callback->stdout = lambda((g_job g_data "gg")
        blocks = blocks + 1
        nil
    )
    aj->callback = proc
    _Assert(aj->await() == "y\n" "a procedure callback object leaves the job running")
    _Assert(blocks == 0 "no callback runs when the callback object is a procedure")
)

let((aj blocks)
    blocks = 0
    aj = ycSubProcess::CreateJob("printf" "x\n")
    aj->callback->stdout = lambda((g_job g_data "gg")
        blocks = blocks + 1
        nil
    )
    aj->callback = nil
    _Assert(aj->await() == "x\n" "a nil callback object leaves the job running")
    _Assert(blocks == 0 "no callback runs when the callback object is nil")
)

let((aj outBlocks outLines errBlocks errLines)
    outBlocks = ""
    outLines = nil
    errBlocks = ""
    errLines = nil
    aj = ycSubProcess::CreateJob("sh -c 'printf \"out\\n\"; printf \"err\\n\" >&2'")
    aj->retainOutput = nil
    aj->callback->stdout = lambda((g_job g_data "gg")
        outBlocks = strcat(outBlocks g_data)
        nil
    )
    aj->callback->stdoutLine = lambda((g_job g_data "gg")
        outLines = tconc(outLines g_data)
        nil
    )
    aj->callback->stderr = lambda((g_job g_data "gg")
        errBlocks = strcat(errBlocks g_data)
        nil
    )
    aj->callback->stderrLine = lambda((g_job g_data "gg")
        errLines = tconc(errLines g_data)
        nil
    )
    aj->start()->wait()
    _Assert(outBlocks == "out\n" "raw stdout callback still runs when retainOutput is nil")
    _Assert(car(car(outLines)) == "out\n" "stdoutLine callback still runs when retainOutput is nil")
    _Assert(errBlocks == "err\n" "raw stderr callback still runs when retainOutput is nil")
    _Assert(car(car(errLines)) == "err\n" "stderrLine callback still runs when retainOutput is nil")
    _Assert(aj->stdout()->isEmpty() == t "stdout stream stays empty when retainOutput is nil")
    _Assert(aj->stderr()->isEmpty() == t "stderr stream stays empty when retainOutput is nil")
)

_TestChildDone = t

; END
