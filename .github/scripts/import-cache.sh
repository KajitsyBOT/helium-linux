#!/bin/bash
set -euxo pipefail

mode="${1:-src}"
_base_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && cd ../.. && pwd)"

case "$mode" in
    src)
        _cache_tar="${_base_dir}/.github/cache/build-src-${ARCH}.tar.zst"
        zstd -d -c "${_cache_tar}" | tar -xf - -C "${_base_dir}"
        rm -f "${_cache_tar}"
        ;;
    out)
        _cache_tar="${_base_dir}/.github/cache/build-out-${ARCH}.tar.zst"
        rm -rf "${_base_dir}/build/src/out/Default"
        zstd -d -c "${_cache_tar}" | tar -xf - -C "${_base_dir}"
        rm -f "${_cache_tar}"
        ;;
    release)
        _cache_tar="${_base_dir}/.github/cache/build-release-out-${ARCH}.tar.zst"
        zstd -d -c "${_cache_tar}" | tar -xf - -C "${_base_dir}"
        rm -f "${_cache_tar}"
        ;;
    *)
        echo "Unknown import cache mode: ${mode}" >&2
        exit 1
        ;;
esac
