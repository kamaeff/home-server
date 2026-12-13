_prefix="$(basename "$0")($$)"
_pidcolor="$(( $$ / 5 % 2 * 60 + 32 + $$ % 5 ))"

_pad() {
    local widthfile=/tmp/backups-log-longest-prefix
    local knownwidth=$(cat $widthfile 2>/dev/null)
    local width=${#_prefix}

    if ! [ "$width" -le "$knownwidth" ] 2>/dev/null; then
        printf "$width" > "$widthfile"
    else
        printf '%*s' $(( knownwidth - width)) ''
    fi

}
einfo() {
    local c="\e[0;${_pidcolor}m"
    local nc='\e[0m'
    echo -e "${c}[I] $(_pad)${_prefix}:${nc} $*"
}
eerror() {
    local c1="\e[0;1;4;${_pidcolor}m"
    local c2="\e[0;1;${_pidcolor}m"
    local red='\e[0;1;91m'
    local nc='\e[0m'
    >&2 echo -e "${red}[E]${nc} $(_pad)${c1}${_prefix}${c2}:${nc} $*"
}
eachline() {
    local line
    while IFS= read -r line || [ -n "$line" ]; do
        "$1" "$line"
    done
}
