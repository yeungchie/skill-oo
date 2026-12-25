unless(findNamespace("ycException")
    makeNamespace("ycException")
)

; ycTry / ycErrorCase / ycExceptionDef 是全局宏，不登记；登记会把宏绑定
; 重绑成普通符号，宏随即失效。
addToNamespace("ycException"
    mapcar('symbolToString '(
        ; define.il
        _Fail  ; proc

        ; exception.il
        Error  ; proc, class
        IOError  ; proc, class
        PathNotFoundError  ; proc, class
        BrokenSymlinkError  ; proc, class
        NotFileError  ; proc, class
        NotDirectoryError  ; proc, class
        AlreadyExistsError  ; proc, class
        DirectoryNotEmptyError  ; proc, class
        PermissionError  ; proc, class
        NotReadableError  ; proc, class
        NotWritableError  ; proc, class
        NotExecutableError  ; proc, class
        OpenError  ; proc, class
        ReadError  ; proc, class
        WriteError  ; proc, class
        FlushError  ; proc, class
        SeekError  ; proc, class
        OperationError  ; proc, class
        ArgumentError  ; proc, class
        ValueError  ; proc, class
        TypeError  ; proc, class
        RangeError  ; proc, class
        ParseError  ; proc, class
        DecodeError  ; proc, class
        EncodeError  ; proc, class
        KeyError  ; proc, class
        StateError  ; proc, class
        DependencyError  ; proc, class
        NotSupportedError  ; proc, class
        InternalError  ; proc, class
        NativeError  ; proc, class
        ControlError  ; proc, class
        Raise  ; proc
        LastRaised  ; proc
        New  ; proc
        _ErrorData  ; class
        _InstallError  ; proc
        _ErrorFromInfo  ; proc
        _AutoContext  ; proc
        _IsInternalFrame  ; proc
        _ResolveContext  ; proc
        _WithContext  ; proc
        _Throw  ; proc
        _TopDescription  ; proc
        _PreviewText  ; proc
        _Raise  ; sym
        _Raised  ; var
        _MaxMessageBytes  ; var
        _LastRaisedError  ; var
        _Unset  ; sym

        ; try.il
        _Catch  ; proc
        _Try  ; proc

        ; case.il
        _ResolveErrorClass  ; proc
    ))
)
unuseNamespace("ycException")

; END
