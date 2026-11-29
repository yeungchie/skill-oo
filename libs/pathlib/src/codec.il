;--------------------------
; Program  : ycPathLib(src/codec.il)
; Language : Cadence Skill
;--------------------------

ycNamespace:::Require("ycJson")
ycNamespace:::Require("ycYaml")
ycNamespace:::Require("ycCsv")
ycNamespace:::Require("ycToml")
ycNamespace:::Require("ycIni")

useNamespace("ycPathLib")

inScheme(
procedure(_InstallCodec(self "g")  ; -> any
    ; 把 codec 方法安装到 Path 类（由 initializeInstance 调用）。
    ;
    ; **返回**
    ;   (any) - 返回最后一条安装赋值的结果，调用方忽略

procedure(_error(t_method t_formatString \@rest l_args "ttg")  ; -> never
    ; 按统一格式抛出依赖错误：消息形如 <类名>-><方法名>: <说明>。
    ;
    ; **参数**
    ;   t_method        (str) - 出错的方法名
    ;   t_formatString  (str) - 错误说明格式串（lsprintf 格式）
    ;   l_args          (list) - 变参：格式串实参
    ;
    ; **返回**
    ;   (never) - 总是抛出 ycException::DependencyError，不返回
    ycException:::DependencyError("%A->%s: %s" className(self) t_method
        apply('lsprintf t_formatString l_args))->raise(?context nil)
)

self->readJson = lambda((\@rest l_args "g")  ; -> any | list
    ; 读取整个文件内容并解码为 JSON 值；实参原样透传给 ycJson::Decode。
    ;
    ; **参数**
    ;   l_args  (list) - 原样透传给 ycJson::Decode 的实参（?format、?maxDepth 等；可全部省略）
    ;
    ; **返回**
    ;   (any|list) - ycJson::Decode 的返回值（jsonl 为 list）；ycJson 未加载抛出 ycException::DependencyError，
    ;                文件错误抛出 ycException::IOError 子类，解码失败抛出 ycJson::DecodeError
    unless(fboundp('ycJson:::Decode)
        _error("readJson" "ycJson is not loaded - load it first")
    )
    apply('ycJson:::Decode self->readText() l_args)
)

self->readYaml = lambda((\@rest l_args "g")  ; -> any | list
    ; 读取整个文件内容并解码为 YAML 值；实参原样透传给 ycYaml::Decode。
    ;
    ; **参数**
    ;   l_args  (list) - 原样透传给 ycYaml::Decode 的实参（?format、?maxDepth 等；可全部省略）
    ;
    ; **返回**
    ;   (any|list) - ycYaml::Decode 的返回值（yaml-stream 为 list）；ycYaml 未加载抛出 ycException::DependencyError，
    ;                文件错误抛出 ycException::IOError 子类，解码失败抛出 ycYaml::DecodeError
    unless(fboundp('ycYaml:::Decode)
        _error("readYaml" "ycYaml is not loaded - load it first")
    )
    apply('ycYaml:::Decode self->readText() l_args)
)

self->readCsv = lambda((\@rest l_args "g")  ; -> Table
    ; 读取整个文件内容并解码为 CSV/TSV Table；实参原样透传给 ycCsv::Decode。
    ;
    ; **参数**
    ;   l_args  (list) - 原样透传给 ycCsv::Decode 的实参（?format、?header、?delimiter 等；可全部省略）
    ;
    ; **返回**
    ;   (Table) - ycCsv::Table；ycCsv 未加载抛出 ycException::DependencyError，
    ;             文件错误抛出 ycException::IOError 子类，解码失败抛出 ycCsv::DecodeError
    unless(fboundp('ycCsv:::Decode)
        _error("readCsv" "ycCsv is not loaded - load it first")
    )
    apply('ycCsv:::Decode self->readText() l_args)
)

self->readToml = lambda((\@rest l_args "g")  ; -> table
    ; 读取整个文件内容并解码为 TOML 根 table；实参原样透传给 ycToml::Decode。
    ;
    ; **参数**
    ;   l_args  (list) - 原样透传给 ycToml::Decode 的实参（?maxDepth 等；可全部省略）
    ;
    ; **返回**
    ;   (table) - ycToml::Decode 的根 table；ycToml 未加载抛出 ycException::DependencyError，
    ;             文件错误抛出 ycException::IOError 子类，解码失败抛出 ycToml::DecodeError
    unless(fboundp('ycToml:::Decode)
        _error("readToml" "ycToml is not loaded - load it first")
    )
    apply('ycToml:::Decode self->readText() l_args)
)

self->readIni = lambda((\@rest l_args "g")  ; -> table
    ; 读取整个文件内容并解码为 INI 根 table；实参原样透传给 ycIni::Decode。
    ;
    ; **参数**
    ;   l_args  (list) - 原样透传给 ycIni::Decode 的实参（?delimiter、?duplicates 等；可全部省略）
    ;
    ; **返回**
    ;   (table) - ycIni::Decode 的根 table；ycIni 未加载抛出 ycException::DependencyError，
    ;             文件错误抛出 ycException::IOError 子类，解码失败抛出 ycIni::DecodeError
    unless(fboundp('ycIni:::Decode)
        _error("readIni" "ycIni is not loaded - load it first")
    )
    apply('ycIni:::Decode self->readText() l_args)
)
)
)

unuseNamespace("ycPathLib")

; END
