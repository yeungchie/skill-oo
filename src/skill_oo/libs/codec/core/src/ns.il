unless(findNamespace("ycCodec")
    makeNamespace("ycCodec")
)
addToNamespace("ycCodec"
    mapcar('symbolToString '(
        ; sentinel.il
        Type  ; proc, class
        _TypeData  ; class
        True  ; var
        False  ; var
        Null  ; var
        Missing  ; var
        _TypeCache  ; var
        _TypeCanon  ; proc
        _TypeClaim  ; proc

        ; map.il
        _MapP  ; proc
        _MapNew  ; proc
        _MapKeys  ; proc
        _MapSize  ; proc
        _MapGet  ; proc
        _MapHas  ; proc
        _MapSet  ; proc
    ))
)
unuseNamespace("ycCodec")

; END
