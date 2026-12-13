procedure(_TomlTable()  ; -> table
    makeTable("ycTomlTest" ycCodec::Missing)
)

procedure(_TomlMapGet(g_map g_key "gg")  ; -> any（table 或 Dict 取值，缺键回 Missing）
    if(tablep(g_map)
        g_map[g_key]
        g_map->get(g_key ?default ycCodec:::Missing)
    )
)

procedure(_TomlMapSize(g_map "g")  ; -> int（table 或 Dict 的键值数）
    if(tablep(g_map) length(g_map) g_map->size())
)

_TestRun("ycToml" 177
    "test_decode.il"
    "test_encode.il"
)

; END
