;--------------------------
; Program  : ycSubProcess(load.il)
; Language : Cadence Skill
;--------------------------

; src/skill_oo/libs/load.il bootstraps ycPathLib before this file runs, so the loader
; only needs CurrentFile() and Path::load to reach every source below.
let((dir)
    dir = ycPathLib::CurrentFile()->parent()
    foreach(file '("ns.il" "error.il" "stream.il" "time.il" "job.il")
        dir->join("src" file)->load()
    )
)

; END
