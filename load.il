;--------------------------
; Program  : skill-oo
; Language : Cadence Skill
;--------------------------

; Resolve this file's own directory, then forward to the package entry so
; source checkouts and installed packages share one loader implementation.
let((t_self)
    t_self = get_filename(piport)
    unless(pcreMatchp("/" t_self)
        t_self = strcat("./" t_self)
    )
    load(strcat(pcreReplace(pcreCompile("(?<=/)[^/]+/*$") t_self "" 0) "src/skill_oo/load.il"))
)

; END
