;--------------------------
; Program  : ycCollection(load.il)
; Language : Cadence Skill
;--------------------------

unless(and(
        findNamespace("ycCollection")
        findSymbol("Dict" ?namespace "ycCollection")
        fboundp(findSymbol("Dict" ?namespace "ycCollection"))
    )
    ; src/skill_oo/libs/load.il bootstraps ycPathLib before this file runs, so the loader
    ; only needs CurrentFile() and Path::load to reach every source below.
    let((dir)
        dir = ycPathLib::CurrentFile()->parent()
        foreach(file '("ns.il" "dict.il")
            dir->join("src" file)->load()
        )
    )
)

; END
