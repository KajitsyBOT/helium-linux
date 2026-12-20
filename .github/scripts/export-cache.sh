#!/bin/bash
set -euxo pipefail

mode="${1:-src}"
_base_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && cd ../.. && pwd)"
_cache_dir="${_base_dir}/.github/cache"

cd "$_base_dir"
mkdir -p "$_cache_dir"

case "$mode" in
    src)
        [ -d "build" ] || exit 1
        _cache_tar="${_cache_dir}/build-src-${ARCH}.tar.zst"
        rm -rf "build/download_cache"
        tar -cf - "build" | zstd -f -T0 -5 -o "${_cache_tar}"
        ;;
    out)
        [ -d "build/src/out/Default" ] || exit 1
        _cache_tar="${_cache_dir}/build-out-${ARCH}.tar.zst"
        find "build/src" -mindepth 1 -maxdepth 1 ! -name out -exec rm -rf {} +
        tar -cf - "build/src/out/Default" | zstd -f -T0 -5 -o "${_cache_tar}"
        ;;
    release)
        [ -d "build/src/out/Default" ] || exit 1
        _cache_tar="${_cache_dir}/build-release-out-${ARCH}.tar.zst"
        _paths=(
            "build/src/out/Default/args.gn"
            "build/src/out/Default/locales"
        )
        while IFS= read -r entry; do
            [ -n "$entry" ] || continue
            _paths+=("build/src/out/Default/${entry}")
        done < "package/runtime-files.txt"
        tar -cf - "${_paths[@]}" | zstd -f -T0 -5 -o "${_cache_tar}"
        ;;
    *)
        echo "Unknown export cache mode: ${mode}" >&2
        exit 1
        ;;
esac
