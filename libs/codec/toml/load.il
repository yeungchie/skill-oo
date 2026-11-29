;--------------------------
; Program  : ycToml(load.il)
; Language : Cadence Skill
;--------------------------

; Internal loader: load via libs/codec/load.il or libs/load.il so ycCodec core is present.

; libs/load.il bootstraps ycPathLib before this file runs; this loader only
; needs CurrentFile() and Path::load to reach every source below.
let((dir)
    dir = ycPathLib::CurrentFile()->parent()
    foreach(file '("ns.il" "error.il" "core.il" "scalar.il" "key.il" "datetime.il" "table.il" "decode.il" "encode.il")
        dir->join("src" file)->load()
    )
)

; END
