procedure(_Table()  ; -> table
    makeTable("ycTomlTest" ycCodec::Missing)
)

_TestRun("ycToml" 171
    "test_decode.il"
    "test_encode.il"
)

; END
