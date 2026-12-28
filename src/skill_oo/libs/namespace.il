;--------------------------
; Program  : skill-oo(src/skill_oo/libs/namespace.il)
; Language : Cadence Skill
;--------------------------

; Known namespaces accepted by ycNamespace:::Require. This is a plain name
; list: loading order and file lists stay in src/skill_oo/libs/load.il and each package
; load.il; shells created by Require hold no code - they only make
; cross-library references (ycOther:::name) readable before that library is
; loaded. Keep this list in sync with the packages under src/skill_oo/libs/.

unless(findNamespace("ycNamespace")
    makeNamespace("ycNamespace")
)

; 所有命名空间符号都登记（2026-11-11 用户裁决）：本库内引用自身符号直接写裸名，
; 三冒号只用于跨库引用；这里补 addToNamespace，让 _ValidNames / Require 等进导出名单。
addToNamespace("ycNamespace"
    mapcar('symbolToString '(
        ; namespace.il
        _ValidNames  ; var
        Require  ; proc
        _FindSymbol  ; proc
        AssertFunction  ; proc
        AssertVariable  ; proc
    ))
)

_ValidNames = list(
    "ycPathLib"
    "ycIO"
    "ycLang"
    "ycException"
    "ycRegEx"
    "ycSubProcess"
    "ycCodec"
    "ycJson"
    "ycYaml"
    "ycCsv"
    "ycToml"
    "ycIni"
    "ycUtf8"
    "ycString"
    "ycUnits"
    "ycRadix"
    "ycGeom"
    "ycTextwrap"
    "ycTabulate"
    "ycPretty"
    "ycDateTime"
    "ycLog"
    "ycQueue"
    "ycCollection"
    "ycSQLite"
)

procedure(_FindSymbol(t_name t_ns)  ; -> sym | nil
    ; 查找符号：命名空间不存在时直接返回 nil，避免 findSymbol 的 ilLookupNs 警告。
    ;
    ; **参数**
    ;   t_name  (str) - 符号名
    ;   t_ns    (str|nil) - 命名空间名；nil 表示全局
    ;
    ; **返回**
    ;   (sym|nil) - 找到的符号；未找到或命名空间不存在时为 nil
    if(t_ns
    then
        when(findNamespace(t_ns)
            findSymbol(t_name ?namespace t_ns)
        )
    else
        findSymbol(t_name)
    )
)

procedure(Require(@rest l_names "t")  ; -> t
    ; 确保给定命名空间均可用：不存在者建立空壳命名空间，不加载任何代码；
    ; 名单外的名字报错。
    ;
    ; **参数**
    ;   l_names  (list[str]) - 命名空间名列表（@rest 收集，可多个；零参即空列表）
    ;
    ; **返回**
    ;   (t) - 全部已存在或已建立；名单外名字触发原生错误（引导层，此时 ycException 尚未可用）
    foreach(name l_names
        when(findNamespace(name) == nil
            unless(member(name _ValidNames)
                error("ycNamespace::Require: unknown namespace %A" name)
            )
            makeNamespace(name)
            unuseNamespace(name)
        )
    )
    t
)

procedure(AssertFunction(S_name t_prompt \@key (namespace nil) "Stg")  ; -> t
    ; 断言函数存在：符号可查且已绑定函数；失败时以 t_prompt 报原生错误。
    ;
    ; **参数**
    ;   S_name      (sym|str) - 函数名
    ;   t_prompt    (str) - 断言失败时的错误消息
    ;   namespace  (sym|str|nil) - 命名空间名；省略时查全局
    ;
    ; **返回**
    ;   (t) - 断言通过；失败时报原生错误（引导层，ycException 尚未保证可用）
    let((sym)
        sym = _FindSymbol(
            lsprintf("%s" S_name)
            when(namespace lsprintf("%s" namespace))
        )
        unless(sym && fboundp(sym)
            error("%s" t_prompt)
        )
        t
    )
)

procedure(AssertVariable(S_name t_prompt \@key (namespace nil) "Stg")  ; -> t
    ; 断言变量存在：符号可查且已绑定；失败时以 t_prompt 报原生错误。
    ;
    ; **参数**
    ;   S_name      (sym|str) - 变量名
    ;   t_prompt    (str) - 断言失败时的错误消息
    ;   namespace  (sym|str|nil) - 命名空间名；省略时查全局
    ;
    ; **返回**
    ;   (t) - 断言通过；失败时报原生错误（引导层，ycException 尚未保证可用）
    let((sym)
        sym = _FindSymbol(
            lsprintf("%s" S_name)
            when(namespace lsprintf("%s" namespace))
        )
        unless(sym && boundp(sym)
            error("%s" t_prompt)
        )
        t
    )
)

unuseNamespace("ycNamespace")

; END
