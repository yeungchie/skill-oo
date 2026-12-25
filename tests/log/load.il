;--------------------------
; Program  : ycLog tests(load.il)
; Language : Cadence Skill
;--------------------------

let((res path dir dtReady)
    res = errset(get_filename(piport) nil)
    path = when(res && car(res) && stringp(car(res)) && car(res) != ""
        car(res)
    )
    unless(path
        error("ycLog: can't determine the current file - load this file with an explicit path")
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
    dtReady = and(
        findNamespace("ycDateTime")
        findSymbol("Current" ?namespace "ycDateTime")
        fboundp(findSymbol("Current" ?namespace "ycDateTime"))
    )
    when(!dtReady
        loadi(strcat(dir "isolated.il"))
        loadi(strcat(dir "../../src/skill_oo/libs/datetime/load.il"))
    )
    unless(and(
            findNamespace("ycLang")
            findSymbol("_ycWithHas" ?namespace "ycLang")
            fboundp(findSymbol("_ycWithHas" ?namespace "ycLang"))
        )
        loadi(strcat(dir "../../src/skill_oo/libs/lang/load.il"))
    )
    unless(and(
            findNamespace("ycLog")
            findSymbol("Logger" ?namespace "ycLog")
            fboundp(findSymbol("Logger" ?namespace "ycLog"))
        )
        loadi(strcat(dir "../../src/skill_oo/libs/log/load.il"))
    )
    _TestDir = dir
    unless(fboundp('_TestRun)
        loadi(strcat(_TestDir "../kit.il"))
    )
    loadi(strcat(_TestDir "test_init.il"))
)

; END
