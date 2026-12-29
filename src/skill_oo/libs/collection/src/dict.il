ycNamespace:::Require("ycLang")
ycNamespace:::Require("ycException")

useNamespace("ycCollection")

; ---------- 共享助手 ----------
;
; 缺键契约：「未指定 ?default」与「?default 显式给 nil」必须可区分，
; 而引擎不会把未传的关键字暴露给过程体。标记沿用语言层的公共符号常量
; ycLang::NoneArg，比较用值相等 ==。

procedure(_MissingKey(g_obj t_method g_key g_default "gtgg")  ; -> any
    ; 统一缺键契约：未指定 ?default 时抛 KeyError，否则原样返回给定值。
    ;
    ; **参数**
    ;   g_obj        (any) - 调用方字典对象，用于错误消息里的类名
    ;   t_method     (str) - 错误消息里的方法名
    ;   g_key        (any) - 缺失的键
    ;   g_default    (any) - 缺键返回值；未指定时为共享标记 ycLang::NoneArg
    ;
    ; **返回**
    ;   (any) - g_default 的原值；未指定时抛出 ycException::KeyError
    when(g_default == 'ycLang:::NoneArg
        ycException:::KeyError("%A->%s: key not found: %A"
            className(g_obj) t_method g_key)->raise(?context nil)
    )
    g_default
)

procedure(_GetIn(g_root l_path g_obj l_keys g_default "glglg")  ; -> any
    ; 沿键路径逐层读取嵌套字典，缺键交给 ?default 契约，中途非 Dict 抛出 TypeError。
    ;
    ; **参数**
    ;   g_root       (Dict) - 调用方字典对象，用于错误消息里的类名
    ;   l_path       (list) - 完整键路径，用于错误消息
    ;   g_obj        (any) - 当前层的值
    ;   l_keys       (list) - 剩余键列表；空列表表示路径结束
    ;   g_default    (any) - 缺键返回值；未指定时为共享标记 ycLang::NoneArg
    ;
    ; **返回**
    ;   (any) - 路径末端的值；缺键时返回 g_default 或抛出 ycException::KeyError
    prog((cur keys key)
        cur = g_obj
        keys = l_keys
        while(keys
            key = car(keys)
            unless(classp(cur 'Dict)
                ycException:::TypeError("%A->getIn: expected Dict before key %A in path %A, got %A"
                    className(g_root) key l_path cur)->raise(?context nil)
            )
            unless(cur->has(key)
                return(_MissingKey(g_root "getIn" key g_default))
            )
            cur = cur->get(key)
            keys = cdr(keys)
        )
        return(cur)
    )
)

; ---------- Dict 数据桶 ----------

defclass(_DictData () (
    ; _DictData 数据桶：值表、存在表、键顺序链与计数，构造后禁写。
    values(
        \@initarg values
        \@initform nil
    )
    present(
        \@initarg present
        \@initform nil
    )
    order(
        \@initarg order
        \@initform nil
    )
    size(
        \@initarg size
        \@initform 0
    )
))

; ---------- Dict 类型 ----------

defclass(Dict () (
    ; Dict 实例：保持插入顺序的键值字典。
    ; 状态放在 initializeInstance 的闭包里（_DictData），不作为实例槽暴露。
    set()
    get()
    getIn()
    has()
    delete()
    keys()
    values()
    items()
    size()
    isEmpty()
    clear()
    copy()
    toTable()
))

defmethod(printself (self(Dict))  ; -> str
    ; 返回 Dict 的打印描述串，形如 <ycCollection::Dict size=3>。
    ;
    ; **返回**
    ;   (str) - lsprintf 按 <类名 size=N> 模板生成
    lsprintf("<%A size=%d>" className(self) self->size())
)


inScheme(
defmethod(initializeInstance (self(Dict) \@optional g_items)
    ; 构造 Dict 实例时校验初始值，在闭包里建三件套并安装方法集：
    ; set/get/getIn/has/delete/keys/values/items/size/isEmpty/clear/copy。
    ;
    ; **参数**
    ;   g_items  (list|table|nil) - 初始二元列表或 table；默认 nil
    ;
    ; **返回**
    ;   (t) - 安装完成后返回 t
    when(g_items && !(listp(g_items) || tablep(g_items))
        ycException:::ArgumentError("%A: initial value must be a table or a list of (key value) pairs, got %A"
            className(self) g_items)->raise(?context nil)
    )
    when(listp(g_items)
        foreach(pair g_items
            unless(listp(pair) && length(pair) == 2
                ycException:::ArgumentError("%A: initial entries must be (key value) pairs, got %A"
                    className(self) pair)->raise(?context nil)
            )
        )
    )
    let((data)
        data = makeInstance('_DictData
            ?values makeTable("ycCollectionDictValues")
            ?present makeTable("ycCollectionDictPresent" nil)
            ?order cons(nil nil)
            ?size 0
        )

        self->set = lambda((g_key g_value "gg")  ; -> self
            ; 写入键值；已有键保留原顺序，新键追加到顺序链末尾。
            ;
            ; **参数**
            ;   g_key    (any) - 键
            ;   g_value  (any) - 值
            ;
            ; **返回**
            ;   (Dict) - self，支持链式
            unless(data->present[g_key]
                progn(
                    data->order = tconc(data->order g_key)
                    data->size = data->size + 1
                )
            )
            data->values[g_key] = g_value
            data->present[g_key] = t
            self
        )

        self->get = lambda((g_key \@key (default 'ycLang:::NoneArg) "gg")  ; -> any
            ; 读取键值；缺键按 ?default 契约处理。
            ;
            ; **参数**
            ;   g_key      (any) - 键
            ;   ?default   (any) - 缺键时返回的值；默认未指定（缺键报错）
            ;
            ; **返回**
            ;   (any) - 键对应的值；缺键时为 ?default 的给定值
            if(data->present[g_key]
            then
                data->values[g_key]
            else
                _MissingKey(self "get" g_key default)
            )
        )

        self->getIn = lambda((g_keys \@key (default 'ycLang:::NoneArg) "gg")  ; -> any
            ; 按路径读取嵌套字典；缺键按 ?default 契约处理，中途值不是 Dict 时抛出 TypeError。
            ;
            ; **参数**
            ;   g_keys     (list) - 键路径列表；空列表（nil）返回 self
            ;   ?default   (any) - 缺键时返回的值；默认未指定（缺键报错）
            ;
            ; **返回**
            ;   (any) - 路径末端的值；缺键时为 ?default 的给定值；空路径为 self
            when(g_keys && !listp(g_keys)
                ycException:::ArgumentError("%A->getIn: path must be a list, got %A"
                    className(self) g_keys)->raise(?context nil)
            )
            _GetIn(self g_keys self g_keys default)
        )

        self->has = lambda((g_key "g")  ; -> t | nil
            ; 判断键是否存在；键存在且值为 nil 时仍返回 t。
            ;
            ; **参数**
            ;   g_key  (any) - 键
            ;
            ; **返回**
            ;   (t|nil) - 键存在为 t，否则为 nil
            data->present[g_key]
        )

        self->delete = lambda((g_key \@key (default 'ycLang:::NoneArg) "gg")  ; -> any
            ; 删除键并返回原值；缺键按 ?default 契约处理。
            ;
            ; **参数**
            ;   g_key      (any) - 键
            ;   ?default   (any) - 缺键时返回的值；默认未指定（缺键报错）
            ;
            ; **返回**
            ;   (any) - 被删除键的原值；缺键时为 ?default 的给定值
            if(data->present[g_key]
            then
                let((value rebuilt)
                    value = data->values[g_key]
                    data->values[g_key] = nil
                    data->present[g_key] = nil
                    data->size = data->size - 1
                    rebuilt = cons(nil nil)
                    foreach(key car(data->order)
                        when(data->present[key]
                            rebuilt = tconc(rebuilt key)
                        )
                    )
                    data->order = rebuilt
                    value
                )
            else
                _MissingKey(self "delete" g_key default)
            )
        )

        self->keys = lambda(()  ; -> list
            ; 按插入顺序返回键列表的拷贝。
            ;
            ; **返回**
            ;   (list) - 键列表；空字典为 nil
            copy(car(data->order))
        )

        self->values = lambda(()  ; -> list
            ; 按插入顺序返回值列表。
            ;
            ; **返回**
            ;   (list) - 值列表；空字典为 nil
            let((result)
                result = cons(nil nil)
                foreach(key car(data->order)
                    result = tconc(result data->values[key])
                )
                car(result)
            )
        )

        self->items = lambda(()  ; -> list
            ; 按插入顺序返回 (key value) 二元列表的列表。
            ;
            ; **返回**
            ;   (list) - 二元列表的列表；空字典为 nil
            let((result)
                result = cons(nil nil)
                foreach(key car(data->order)
                    result = tconc(result list(key data->values[key]))
                )
                car(result)
            )
        )

        self->size = lambda(()  ; -> int
            ; 返回当前键值对数量。
            ;
            ; **返回**
            ;   (int) - 键值对数量，≥ 0
            data->size
        )

        self->isEmpty = lambda(()  ; -> t | nil
            ; 判断字典是否为空。
            ;
            ; **返回**
            ;   (t|nil) - 空字典为 t，否则为 nil
            data->size == 0
        )

        self->clear = lambda(()  ; -> self
            ; 移除全部键值对，回到初始状态。
            ;
            ; **返回**
            ;   (Dict) - self，支持链式
            data->values = makeTable("ycCollectionDictValues")
            data->present = makeTable("ycCollectionDictPresent" nil)
            data->order = cons(nil nil)
            data->size = 0
            self
        )

        self->copy = lambda(()  ; -> Dict
            ; 返回浅拷贝，保持键值与插入顺序。
            ;
            ; **返回**
            ;   (Dict) - 新字典
            let((result)
                result = makeInstance('Dict)
                foreach(key car(data->order)
                    result->set(key data->values[key])
                )
                result
            )
        )

        self->toTable = lambda((\@key (default 'ycLang:::NoneArg) "g")  ; -> table
            ; 返回与当前键值相同的新 table；table 本身不保留顺序。
            ;
            ; **参数**
            ;   ?default  (any) - 缺键时 table 的默认返回值；默认未指定（按原生未绑定行为）
            ;
            ; **返回**
            ;   (table) - 新 table，键与值均为浅拷贝引用
            let((result)
                result = if(default == 'ycLang:::NoneArg
                then
                    makeTable("ycCollectionDictTable")
                else
                    makeTable("ycCollectionDictTable" default)
                )
                foreach(key car(data->order)
                    result[key] = data->values[key]
                )
                result
            )
        )

        if(tablep(g_items)
        then
            foreach(key g_items
                self->set(key g_items[key])
            )
        else
            foreach(pair g_items
                self->set(car(pair) cadr(pair))
            )
        )
        t
    )
)
)

; ---------- 构造器 ----------

procedure(Dict(\@optional g_items "g")  ; -> Dict
    ; 构造一个保持插入顺序的键值字典。
    ;
    ; **参数**
    ;   g_items  (list|table|nil) - 初始二元列表或 table；默认 nil
    ;
    ; **返回**
    ;   (Dict) - 新字典实例；初始值非法时抛出 ycException::ArgumentError
    makeInstance('Dict g_items)
)

unuseNamespace("ycCollection")

; END
