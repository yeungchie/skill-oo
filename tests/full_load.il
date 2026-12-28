;--------------------------
; Program  : skill-oo full load regression
; Language : Cadence Skill
;--------------------------
; 通过公开入口 skill-oo/load.il 一次加载全部模块，检查命名空间、
; 代表函数与错误类均可用；模块间若有符号冲突，加载阶段即报错；
; 同时验证重复加载会跳过重载。

let((res path dir l_bad)
    res = errset(get_filename(piport) nil)
    path = when(res && car(res) && stringp(car(res)) && car(res) != ""
        car(res)
    )
    unless(path
        error("full load: can't determine the current file - load this file with an explicit path")
    )
    unless(pcreMatchp("^[~/]|^\\.{1,2}/" path)
        path = strcat("./" path)
    )
    dir = simplifyFilename(pcreReplace(pcreCompile("(?<=/)[^/]+/*$") path "" 0) t)
    load(strcat(dir "../load.il"))

    unless(boundp('_ycSkillOOLoaded)
        error("full load: load marker is not set")
    )
    let((cache)
        cache = evalstring("ycPathLib::_PathCache")
        load(strcat(dir "../load.il"))
        unless(eq(cache evalstring("ycPathLib::_PathCache"))
            error("full load: repeated load reloaded modules")
        )
    )

    foreach(ns list(
            "ycNamespace"
            "ycException"
            "ycPathLib"
            "ycIO"
            "ycLang"
            "ycRegEx"
            "ycSubProcess"
            "ycCodec"
            "ycJson"
            "ycYaml"
            "ycCsv"
            "ycToml"
            "ycIni"
            "ycUtf8"
            "ycString"
            "ycUnits"
            "ycRadix"
            "ycGeom"
            "ycTextwrap"
            "ycTabulate"
            "ycPretty"
            "ycDateTime"
            "ycLog"
            "ycQueue"
            "ycSQLite"
        )
        unless(findNamespace(ns)
            l_bad = tconc(l_bad ns)
        )
    )

    foreach(item list(
            list("ycIO" "Open")
            list("ycRegEx" "Compile")
            list("ycSubProcess" "CreateJob")
            list("ycCodec" "Type")
            list("ycJson" "Decode")
            list("ycYaml" "Decode")
            list("ycCsv" "Decode")
            list("ycToml" "Decode")
            list("ycIni" "Decode")
            list("ycUtf8" "Decode")
            list("ycString" "Width")
            list("ycUnits" "Parse")
            list("ycRadix" "Parse")
            list("ycGeom" "Point")
            list("ycTextwrap" "Wrap")
            list("ycTabulate" "Render")
            list("ycPretty" "Format")
            list("ycDateTime" "Parse")
            list("ycLog" "Logger")
            list("ycQueue" "FIFO")
            list("ycSQLite" "Open")
        )
        unless(fboundp(findSymbol(cadr(item) ?namespace car(item)))
            l_bad = tconc(l_bad lsprintf("%s::%s" car(item) cadr(item)))
        )
    )

    foreach(item list(
            list("ycException" "Error")
            list("ycException" "ArgumentError")
            list("ycException" "StateError")
            list("ycException" "DecodeError")
            list("ycSubProcess" "Error")
            list("ycSQLite" "Error")
            list("ycJson" "DecodeError")
            list("ycYaml" "DecodeError")
            list("ycCsv" "DecodeError")
            list("ycToml" "DecodeError")
            list("ycIni" "DecodeError")
        )
        unless(findClass(findSymbol(cadr(item) ?namespace car(item)))
            l_bad = tconc(l_bad lsprintf("%s::%s" car(item) cadr(item)))
        )
    )

    when(car(l_bad)
        error("full load: missing %A" car(l_bad))
    )
)

let((l_bad)
    unless(and(
            classp(ycJson::DecodeError("x") 'ycException::DecodeError)
            classp(ycYaml::DecodeError("x") 'ycException::DecodeError)
            classp(ycCsv::DecodeError("x") 'ycException::DecodeError)
            classp(ycToml::DecodeError("x") 'ycException::DecodeError)
            classp(ycIni::DecodeError("x") 'ycException::DecodeError)
            classp(ycJson::EncodeError("x") 'ycException::EncodeError)
            classp(ycYaml::EncodeError("x") 'ycException::EncodeError)
            classp(ycCsv::EncodeError("x") 'ycException::EncodeError)
            classp(ycToml::EncodeError("x") 'ycException::EncodeError)
            classp(ycIni::EncodeError("x") 'ycException::EncodeError)
        )
        l_bad = tconc(l_bad "format error inheritance")
    )
    when(car(l_bad)
        error("full load: missing %A" car(l_bad))
    )
)

printf("FULL LOAD PASSED\n")

; END
