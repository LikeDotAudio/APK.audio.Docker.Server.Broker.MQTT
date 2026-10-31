# Part of the APK.audio project — http://APK.audio — made by Anthony Kuzub
# MIT Licence. Full text in LICENSE at the root.
# Sourced by mint_operator_credentials.sh and mint_broker_credentials.sh, never run.
#
# own_by_broker <dir> <file>…  — hand minted broker files to the broker's own
# user: owner and group 1883 (`mosquitto` in eclipse-mosquitto), mode 0600.
# mosquitto 2.0.22 and 2.1.2 load a passwd/acl that is world readable or not
# theirs and warn, three lines per file, that "Future versions will refuse to
# load this file" (LOOSE-mosquitto21-perms). These files are the broker's, so
# they are made the broker's now, not when a version bump turns a warning into
# a bus that will not start.
#
# Without root the host cannot chown to another uid, so the chown runs in a
# throwaway container of the broker image (root inside, the same docker the
# mint already needs). When that fails too, it prints the two commands to run
# and returns 3; the files are minted either way.
own_by_broker() {
    local dir="$1"; shift
    local f names=()
    for f in "$@"; do names+=("$(basename "$f")"); done
    if [ "$(id -u)" = 0 ]; then
        (cd "$dir" && chown 1883:1883 "${names[@]}" && chmod 0600 "${names[@]}") || true
    else
        docker run --rm --user 0:0 --entrypoint /bin/sh -v "$dir:/own" "${IMAGE:-eclipse-mosquitto:2.0.22}" \
            -c 'cd /own && chown 1883:1883 "$@" && chmod 0600 "$@"' sh "${names[@]}" >/dev/null 2>&1 || true
    fi
    local wrong=()
    for f in "${names[@]}"; do
        [ "$(stat -c '%u:%g %a' "$dir/$f" 2>/dev/null)" = "1883:1883 600" ] || wrong+=("$dir/$f")
    done
    if [ "${#wrong[@]}" -gt 0 ]; then
        {
            echo "⚠️  Not yet the broker's own (mosquitto wants owner 1883, mode 0600). Run:"
            printf '      sudo chown 1883:1883'; printf " '%s'" "${wrong[@]}"; printf '\n'
            printf '      sudo chmod 0600';      printf " '%s'" "${wrong[@]}"; printf '\n'
        } >&2
        return 3
    fi
    echo "🔒 owner 1883:1883, mode 0600: ${names[*]}"
}
