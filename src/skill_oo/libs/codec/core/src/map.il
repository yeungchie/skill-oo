ycNamespace:::Require("ycCollection")

useNamespace("ycCodec")

; ---------- 映射协议 ----------
;
; codec 的映射表示统一通过本组助手：解码默认产出 ycCollection::Dict，
; 编码同时接受 table 与 Dict。table 保持原生命义；Dict 额外提供插入顺序。

procedure(_MapP(g_val "g")  ; -> t | nil
    ; 判断值是否为映射：原生 table 或 ycCollection::Dict。
    ;
    ; **参数**
    ;   g_val  (any) - 待判断值
    ;
    ; **返回**
    ;   (t|nil) - 是 table 或 Dict 时为 t
    tablep(g_val) || classp(g_val 'ycCollection::Dict)
)

procedure(_MapNew()  ; -> Dict
    ; 新建解码用的有序映射。
    ;
    ; **返回**
    ;   (Dict) - 空字典
    ycCollection:::Dict()
)

procedure(_MapKeys(g_map "g")  ; -> list
    ; 返回映射的键列表；table 按原生遍历顺序，Dict 按插入顺序。
    ;
    ; **参数**
    ;   g_map  (table|Dict) - 映射
    ;
    ; **返回**
    ;   (list) - 键列表；空映射为 nil
    if(tablep(g_map)
    then
        let((keys)
            foreach(key g_map
                keys = tconc(keys key)
            )
            car(keys)
        )
    else
        g_map->keys()
    )
)

procedure(_MapSize(g_map "g")  ; -> int
    ; 返回映射的键值对数量。
    ;
    ; **参数**
    ;   g_map  (table|Dict) - 映射
    ;
    ; **返回**
    ;   (int) - 键值对数量
    if(tablep(g_map) length(g_map) g_map->size())
)

procedure(_MapGet(g_map g_key "gg")  ; -> any
    ; 读取映射值；缺键返回 ycCodec::Missing。
    ;
    ; **参数**
    ;   g_map  (table|Dict) - 映射
    ;   g_key  (any) - 键
    ;
    ; **返回**
    ;   (any) - 键对应的值；缺键为 ycCodec::Missing
    if(tablep(g_map)
        g_map[g_key]
        g_map->get(g_key ?default ycCodec:::Missing)
    )
)

procedure(_MapHas(g_map g_key "gg")  ; -> t | nil
    ; 判断映射中是否存在给定键。
    ;
    ; **参数**
    ;   g_map  (table|Dict) - 映射
    ;   g_key  (any) - 键
    ;
    ; **返回**
    ;   (t|nil) - 键存在时为 t
    if(tablep(g_map)
        g_map[g_key] != ycCodec:::Missing
        g_map->has(g_key)
    )
)

procedure(_MapSet(g_map g_key g_value "ggg")  ; -> t
    ; 写入映射键值；表用下标赋值，Dict 用 set 方法。
    ;
    ; **参数**
    ;   g_map    (table|Dict) - 映射
    ;   g_key    (any) - 键
    ;   g_value  (any) - 值
    ;
    ; **返回**
    ;   (t) - 写入完成
    if(tablep(g_map)
        g_map[g_key] = g_value
        g_map->set(g_key g_value)
    )
    t
)

unuseNamespace("ycCodec")

; END
