;--------------------------
; Program  : ycPretty tests(load.il)
; Language : Cadence Skill
;--------------------------

let((res path dir)
    res = errset(get_filename(piport) nil)
    path = when(res && car(res) && stringp(car(res)) && car(res) != ""
        car(res)
    )
    unless(path
        error("ycPretty: can't determine the current file - load this file with an explicit path")
    )
    unless(pcreMatchp("^[~/]|^\\.{1,2}/" path)
        path = strcat("./" path)
    )
    dir = simplifyFilename(pcreReplace(pcreCompile("(?<=/)[^/]+/*$") path "" 0) t)
    unless(pcreMatchp("/$" dir)
        dir = strcat(dir "/")
    )
    unless(findNamespace("ycNamespace")
        loadi(strcat(dir "../../src/skill_oo/libs/namespace.il"))
    )
    unless(and(
            findNamespace("ycException")
            fboundp(findSymbol("New" ?namespace "ycException"))
        )
        loadi(strcat(dir "../../src/skill_oo/libs/exception/load.il"))
    )
    unless(and(
            findNamespace("ycPathLib")
            findSymbol("Path" ?namespace "ycPathLib")
            fboundp(findSymbol("Path" ?namespace "ycPathLib"))
        )
        loadi(strcat(dir "../../src/skill_oo/libs/pathlib/load.il"))
    )
    unless(and(
            findNamespace("ycUtf8")
            findSymbol("Decode" ?namespace "ycUtf8")
            fboundp(findSymbol("Decode" ?namespace "ycUtf8"))
        )
        loadi(strcat(dir "../../src/skill_oo/libs/utf8/load.il"))
    )
    ; 先加载 ycPretty，再加载可选的 ycIO，回归验证 ycIO 缺席时的独立加载。
    unless(and(
            findNamespace("ycPretty")
            findSymbol("Format" ?namespace "ycPretty")
            fboundp(findSymbol("Format" ?namespace "ycPretty"))
        )
        loadi(strcat(dir "../../src/skill_oo/libs/pretty/load.il"))
    )
    unless(and(
            findNamespace("ycIO")
            findSymbol("Open" ?namespace "ycIO")
            fboundp(findSymbol("Open" ?namespace "ycIO"))
        )
        loadi(strcat(dir "../../src/skill_oo/libs/io/load.il"))
    )
    _TestDir = dir
    unless(fboundp('_TestRun)
        loadi(strcat(_TestDir "../kit.il"))
    )
    loadi(strcat(_TestDir "test_init.il"))
)

; END
