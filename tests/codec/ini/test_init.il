procedure(_IniTable()  ; -> table
    makeTable("ycIniTest" ycCodec::Missing)
)

defmacro(_Table () list('_IniTable))

procedure(_IniMapGet(g_map g_key "gg")  ; -> any（table 或 Dict 取值，缺键回 Missing）
    if(tablep(g_map)
        g_map[g_key]
        g_map->get(g_key ?default ycCodec:::Missing)
    )
)

procedure(_IniMapSize(g_map "g")  ; -> int（table 或 Dict 的键值数）
    if(tablep(g_map) length(g_map) g_map->size())
)

_TestRun("ycIni" 138
    "test_decode.il"
    "test_encode.il"
)

; END
