;--------------------------
; Program  : ycException(load.il)
; Language : Cadence Skill
;--------------------------

let((dir)
    dir = ycPathLib::CurrentFile()->parent()
    foreach(file '("ns.il" "define.il" "exception.il" "try.il" "case.il")
        dir->join("src" file)->load()
    )
)

; END
