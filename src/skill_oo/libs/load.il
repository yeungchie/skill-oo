;--------------------------
; Program  : skill-oo(src/skill_oo/libs/load.il)
; Language : Cadence Skill
;--------------------------

; Load the namespace registry (namespace.il) first (no dependencies), then ycException
; (it has no ycPathLib dependency, so later modules may define error classes
; at load time), then ycPathLib - the loop below needs ycPathLib::CurrentFile.
; ycIO is a regular package below; Path->open resolves ycIO:::Open at call time.
let((path dir)
    path = get_filename(piport)
    unless(pcreMatchp("/" path)
        path = strcat("./" path)
    )
    dir = pcreReplace(pcreCompile("(?<=/)[^/]+/*$") path "" 0)
    load(strcat(dir "namespace.il"))
    load(strcat(dir "exception/load.il"))
    load(strcat(dir "pathlib/load.il"))
)

; pathlib stays outside the loop because the loop itself depends on it;
; every other package goes through the list below (one dir per entry,
; each must contain a load.il). Order below is not semantically required:
; regular packages resolve cross-library calls through ::: at call time.
let((dir pkgs)
    dir = ycPathLib::CurrentFile()->parent()
    pkgs = list(
        "io"
        "lang"
        "regex"
        "subprocess"
        "collection"
        "codec"
        "utf8"
        "string"
        "units"
        "radix"
        "geom"
        "textwrap"
        "tabulate"
        "pretty"
        "datetime"
        "log"
        "queue"
        "sqlite"
    )
    foreach(pkg pkgs
        dir->join(pkg "load.il")->load()
    )
)

; Mark the full load complete so the public entry can skip repeated loads.
_ycSkillOOLoaded = t

; END
