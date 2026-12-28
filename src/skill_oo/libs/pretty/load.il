;--------------------------
; Program  : ycPretty(load.il)
; Language : Cadence Skill
;--------------------------

let((dir)
    dir = ycPathLib::CurrentFile()->parent()
    foreach(file '("ns.il" "format.il" "formatter.il")
        dir->join("src" file)->load()
    )
)

; END
