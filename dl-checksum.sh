#!/usr/bin/env sh
set -e
# current releases live on downloads.apache.org, superseded ones only on archive.apache.org
MIRRORS="https://downloads.apache.org/cassandra https://archive.apache.org/dist/cassandra"

TMPDIR_DL=$(mktemp -d)
trap 'rm -rf "$TMPDIR_DL"' EXIT INT TERM

fetch() {
    curl -fsSL --proto '=https' --tlsv1.2 -o "$2" "$1"
}

# https://downloads.apache.org/cassandra/4.0.3/apache-cassandra-4.0.3-bin.tar.gz.sha512
dl_ver() {
    ver=$1
    shatype=${2:-sha512}
    case "$shatype" in
        sha512) hexlen=128 ;;
        sha256) hexlen=64 ;;
        *) echo "unsupported checksum type: $shatype" >&2; exit 1 ;;
    esac
    file="apache-cassandra-${ver}-bin.tar.gz.${shatype}"
    lsum="${TMPDIR_DL}/${file}"
    url=
    for mirror in $MIRRORS; do
        candidate="${mirror}/${ver}/${file}"
        if fetch "$candidate" "$lsum" 2>/dev/null; then
            url=$candidate
            break
        fi
    done
    if [ -z "$url" ]; then
        echo "no checksum file found for cassandra ${ver} (${file})" >&2
        exit 1
    fi
    sum=$(awk 'NR==1 {print $1}' "$lsum")
    if ! printf '%s' "$sum" | grep -Eq "^[0-9a-f]{${hexlen}}\$"; then
        echo "invalid ${shatype} for cassandra ${ver} from ${url}: '${sum}'" >&2
        exit 1
    fi
    printf "  # %s\n" "$url"
    printf "  '%s': %s:%s\n" "$ver" "$shatype" "$sum"
}

for v in "${@:-5.0.9}"; do
    dl_ver "$v"
done
