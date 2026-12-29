unless(findNamespace("ycCollection")
    makeNamespace("ycCollection")
)
addToNamespace("ycCollection"
    mapcar('symbolToString '(
        ; dict.il
        _MissingKey  ; proc
        _GetIn  ; proc
        _DictData  ; class
        Dict  ; proc, class
    ))
)
unuseNamespace("ycCollection")

; END
