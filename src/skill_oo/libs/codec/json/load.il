;--------------------------
; Program  : ycJson(load.il)
; Language : Cadence Skill
;--------------------------

; Internal loader: load via src/skill_oo/libs/codec/load.il or src/skill_oo/libs/load.il so ycCodec core is present.

; The codec umbrella (or src/skill_oo/libs/load.il) bootstraps ycPathLib first; this
; loader only needs CurrentFile() and Path::load to reach every source below.
let((dir)
    dir = ycPathLib::CurrentFile()->parent()
    foreach(file '("ns.il" "error.il" "core.il" "scalar.il" "decode.il" "encode.il" "jsonl.il")
        dir->join("src" file)->load()
    )
)

; END
