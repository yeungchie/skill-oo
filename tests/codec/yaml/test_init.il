procedure(_Dump(g_v "g")  ; -> str
    ycYaml::Encode(g_v ?flow t ?sortKeys t ?finalNewline nil)
)

procedure(_AssertYamlDumpEq(g_a g_b t_msg "ggt")  ; -> t | nil
    let(((a nil) (b nil) (ok nil) (perf nil))
        perf = measureTime(
            a = _Dump(g_a)
            b = _Dump(g_b)
            ok = a == b
        )
        unless(ok
            printf("  expected: %s\n" b)
            printf("  actual: %s\n" a)
        )
        _TestReport(ok t_msg caddr(perf))
    )
)

procedure(_YamlMapGet(g_map g_key "gg")  ; -> any（table 或 Dict 取值，缺键回 Missing）
    if(tablep(g_map)
        g_map[g_key]
        g_map->get(g_key ?default ycCodec:::Missing)
    )
)

procedure(_YamlMapSize(g_map "g")  ; -> int（table 或 Dict 的键值数）
    if(tablep(g_map) length(g_map) g_map->size())
)

_TestRun("ycYaml" 240
    "test_decode.il"
    "test_encode.il"
)

; END
