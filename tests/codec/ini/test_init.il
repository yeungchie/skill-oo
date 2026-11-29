procedure(_IniTable()  ; -> table
    makeTable("ycIniTest" ycCodec::Missing)
)

defmacro(_Table () list('_IniTable))

_TestRun("ycIni" 134
    "test_decode.il"
    "test_encode.il"
)

; END
