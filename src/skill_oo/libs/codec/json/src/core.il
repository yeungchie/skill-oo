useNamespace("ycJson")

; ---------- 基础工具 ----------

procedure(_Code(t_s n_i "tx")  ; -> int | nil
    ; 取字节索引处的字符码（1-based）；索引越界返回 nil。
    ;
    ; **参数**
    ;   t_s  (str) - 输入串
    ;   n_i  (int) - 1-based 字节索引
    ;
    ; **返回**
    ;   (int|nil) - 该字节的字符码；越界时为 nil
    let((c)
        c = getchar(t_s n_i)
        when(c
            charToInt(c)
        )
    )
)

procedure(_Digitp(g_c "g")  ; -> t | nil
    ; 判断字符码是否为 ASCII 数字（nil 安全）。
    ;
    ; **参数**
    ;   g_c  (any) - 字符码或 nil
    ;
    ; **返回**
    ;   (t|nil) - 48..57 时为 t，否则 nil
    g_c && g_c >= 48 && g_c <= 57
)

procedure(_LineCol(t_s n_i "tx")  ; -> list
    ; 按字节索引计算行列：行/列均 1-based，列按行内字节偏移。
    ;
    ; **参数**
    ;   t_s  (str) - 输入串
    ;   n_i  (int) - 1-based 字节索引
    ;
    ; **返回**
    ;   (list) - (行 列) 两元素表
    let((line last)
        line = 1
        last = 0
        when(1 < n_i
            for(k 1 n_i - 1
                when(_Code(t_s k) == 10
                    line++
                    last = k
                )
            )
        )
        list(line n_i - last)
    )
)

procedure(_Error(t_s n_i t_msg "txt")  ; -> never
    ; 抛出 ycJson::DecodeError，消息格式：ycJson::Decode: <说明> at line <行>, column <列>。
    ;
    ; **参数**
    ;   t_s    (str) - 输入串
    ;   n_i    (int) - 1-based 字节索引（错误位置）
    ;   t_msg  (str) - 错误说明（英文短语）
    ;
    ; **返回**
    ;   (never) - 总是抛出 ycJson::DecodeError，不返回
    let((pos d)
        pos = _LineCol(t_s n_i)
        d = makeTable("ycJsonDecode")
        d["line"] = car(pos)
        d["column"] = cadr(pos)
        ycJson::DecodeError("ycJson::Decode: %s at line %d, column %d"
            t_msg car(pos) cadr(pos) ?details d)->raise(?context nil)
    )
)

procedure(_Build(l_p "l")  ; -> str
    ; 将 tconc 头容器（或 nil）拼接为字符串。
    ;
    ; **参数**
    ;   l_p  (list) - tconc 头容器或 nil
    ;
    ; **返回**
    ;   (str) - 各片段顺序拼接
    buildString(car(l_p) "")
)


; ---------- 解码入口 ----------

unuseNamespace("ycJson")

; END
