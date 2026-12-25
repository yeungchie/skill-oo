;--------------------------
; Program  : ycPathLib(load.il)
; Language : Cadence Skill
;--------------------------

let((res path dir)
    res = errset(get_filename(piport) nil)
    path = when(res && car(res) && stringp(car(res)) && car(res) != ""
        car(res)
    )
    unless(path
        error("ycPathLib: can't determine the current file - load this file with an explicit path")
    )
    unless(pcreMatchp("^[~/]|^\\.{1,2}/" path)
        path = strcat("./" path)
    )
    dir = simplifyFilename(pcreReplace(pcreCompile("(?<=/)[^/]+/*$") path "" 0) t)
    unless(pcreMatchp("/$" dir)
        dir = strcat(dir "/")
    )
    unless(and(
            findNamespace("ycPathLib")
            findSymbol("Path" ?namespace "ycPathLib")
            fboundp(findSymbol("Path" ?namespace "ycPathLib"))
        )
        loadi(strcat(dir "../../src/skill_oo/libs/load.il"))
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
        printf("ycPathLib: re-running tests with previously loaded code; restart CIW if you edited src/skill_oo/libs/pathlib/src/\n")
    )
    _TestPathlibDir = dir
)

ycNamespace:::Require("ycIO")
unless(fboundp('ycIO:::Open)
    loadi(strcat(_TestPathlibDir "../../src/skill_oo/libs/io/load.il"))
)

unless(and(
        findNamespace("ycCodec")
        findSymbol("Type" ?namespace "ycCodec")
        fboundp(findSymbol("Type" ?namespace "ycCodec"))
    )
    loadi(strcat(_TestPathlibDir "../../src/skill_oo/libs/codec/load.il"))
)
_TestDir = _TestPathlibDir
unless(fboundp('_TestRun)
    loadi(strcat(_TestDir "../kit.il"))
)
loadi(strcat(_TestDir "test_init.il"))

; END
