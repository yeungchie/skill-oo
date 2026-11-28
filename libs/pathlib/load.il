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
    ; src/error.il defines exception classes at load time; standalone loading
    ; bootstraps ycException the same way the umbrella entry does.
    unless(and(
            findNamespace("ycException")
            fboundp(findSymbol("New" ?namespace "ycException"))
        )
        loadi(lsprintf("%s../exception/load.il" dir))
    )
    foreach(file '("ns.il" "error.il" "path.il" "fnmatch.il" "pure.il" "fs.il" "glob.il" "codec.il")
        let((path2)
            path2 = lsprintf("%s/src/%s" dir file)
            unless(isFile(path2)
                error("ycPathLib: not a valid file - %A" path2)
            )
            load(path2)
        )
    )
)

; END
