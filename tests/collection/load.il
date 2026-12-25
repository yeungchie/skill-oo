;--------------------------
; Program  : ycCollection tests(load.il)
; Language : Cadence Skill
;--------------------------

let((res path dir)
    res = errset(get_filename(piport) nil)
    path = when(res && car(res) && stringp(car(res)) && car(res) != ""
        car(res)
    )
    unless(path
        error("ycCollection: can't determine the current file - load this file with an explicit path")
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
            findSymbol("KeyError" ?namespace "ycException")
            fboundp(findSymbol("KeyError" ?namespace "ycException"))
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
            findNamespace("ycCollection")
            findSymbol("Dict" ?namespace "ycCollection")
            fboundp(findSymbol("Dict" ?namespace "ycCollection"))
        )
        loadi(strcat(dir "../../src/skill_oo/libs/collection/load.il"))
    )
    _TestDir = dir
    unless(fboundp('_TestRun)
        loadi(strcat(_TestDir "../kit.il"))
    )
    loadi(strcat(_TestDir "test_init.il"))
)

; END
