useNamespace("ycJson")


; ---------- jsonl 切分与辅助 ----------

procedure(_LineSplit(t_s "t")  ; -> list
    ; 按 \n 切分文本为段列表（保留空段，供行号对应；末尾换行保留末尾空段）。
    ;
    ; **参数**
    ;   t_s  (str) - 输入文本
    ;
    ; **返回**
    ;   (list) - 各行文本（不含 \n；行尾 \r 原样保留）
    if(t_s == ""
        nil
        parseString(t_s "\n" t)
    )
)

procedure(_Newlines(n_n "x")  ; -> str
    ; 生成 n_n 个换行符组成的串（jsonl 错误路径的行号前缀）。
    ;
    ; **参数**
    ;   n_n  (int) - 换行个数
    ;
    ; **返回**
    ;   (str) - n_n 个 "\n" 组成的串
    let((n unit item)
        n = n_n
        unit = "\n"
        item = ""
        while(0 < n
            when(remainder(n 2) == 1
                item = strcat(item unit)
            )
            n = n / 2
            when(0 < n
                unit = strcat(unit unit)
            )
        )
        item
    )
)

procedure(_DecodeLines(t_str n_max "tx")  ; -> list
    ; 逐行解码 JSON Lines：空行/全空白行跳过，各非空行须为完整文档，错误带原始行号。
    ;
    ; **参数**
    ;   t_str  (str) - JSON Lines 文本
    ;   n_max  (int) - 最大嵌套深度
    ;
    ; **返回**
    ;   (list) - 按行序的解码产物列表；无有效行时为 nil
    let((lines res line idx ok lineLen linePos lineChar blank)
        lines = _LineSplit(t_str)
        res = nil
        idx = 0
        ok = errset(
            while(lines
                line = car(lines)
                idx++
                lineLen = length(line)
                linePos = 1
                blank = t
                while(blank && linePos <= lineLen
                    lineChar = charToInt(getchar(line linePos))
                    unless(lineChar == 32 || lineChar == 9 || lineChar == 13
                        blank = nil
                    )
                    linePos++
                )
                unless(blank
                    res = tconc(res _DecodeText(line nil n_max))
                )
                lines = cdr(lines)
            )
            nil
        )
        if(ok
            car(res)
            ; 行内报错：以等长换行前缀重跑，令错误行列指向原始行号
            _DecodeText(strcat(_Newlines(idx - 1) line) nil n_max)
        )
    )
)

unuseNamespace("ycJson")

; END
