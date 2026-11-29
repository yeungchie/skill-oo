procedure(_TomlTable()  ; -> table
    makeTable("ycTomlTest" ycCodec::Missing)
)

_TestRun("ycToml" 174
    "test_decode.il"
    "test_encode.il"
)

; END
