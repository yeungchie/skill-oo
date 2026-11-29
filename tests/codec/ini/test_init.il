procedure(_IniTable()  ; -> table
    makeTable("ycIniTest" ycCodec::Missing)
)

defmacro(_Table () list('_IniTable))

_TestRun("ycIni" 135
    "test_decode.il"
    "test_encode.il"
)

; END
