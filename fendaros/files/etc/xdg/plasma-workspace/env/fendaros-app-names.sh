# FendarOS: simple app names in window titles too ("Home — Files" rather than
# "Home — Dolphin"). Apps take their name from their translation, so English
# sessions first look in a tiny FendarOS catalog (language en@fendaros, written
# by fendaros-title-names) that only renames the apps; everything else is plain
# English. Sessions in other languages are left alone.
_fd_lang="${LANGUAGE:-${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}}"
case "$_fd_lang" in
    *@fendaros*) ;;
    en|en_*|en.*|C|C.*|POSIX|"")
        _fd_first="${_fd_lang%%:*}"
        _fd_first="${_fd_first%%.*}"
        _fd_first="${_fd_first%%@*}"
        case "$_fd_first" in
            en_??) ;;
            *) _fd_first=en_US ;;
        esac
        LANGUAGE="${_fd_first}@fendaros${LANGUAGE:+:$LANGUAGE}"
        export LANGUAGE
        ;;
esac
unset _fd_lang _fd_first
