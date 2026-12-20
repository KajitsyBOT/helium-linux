#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -ne 3 ]; then
    echo "Usage: $0 <version> <tarball_dir> <output_dir>" >&2
    exit 1
fi

_version="$1"
_tarball_dir="$(cd "$2" && pwd)"
_output_dir="$3"

_script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"
_root_dir="$(cd "${_script_dir}/../.." && pwd)"
_tarball_name="helium-${_version}-x86_64_linux.tar.xz"
_tarball_path="${_tarball_dir}/${_tarball_name}"

if [ ! -f "${_tarball_path}" ]; then
    echo "Missing tarball: ${_tarball_path}" >&2
    exit 1
fi

mkdir -p "${_output_dir}"
_abs_output_dir="$(cd "${_output_dir}" && pwd)"

_stage_dir="$(mktemp -d)"
cleanup() {
    rm -rf "${_stage_dir}"
}
trap cleanup EXIT

sed "s|__PKGVER__|${_version}|g" "${_script_dir}/PKGBUILD" > "${_stage_dir}/PKGBUILD"
cp "${_script_dir}/0001-update-wrapper-arch.patch" "${_stage_dir}/"
cp "${_script_dir}/0002-align-desktop-entry.patch" "${_stage_dir}/"
cp "${_root_dir}/LICENSE.ungoogled_chromium" "${_stage_dir}/"
cp "${_tarball_path}" "${_stage_dir}/${_tarball_name}"

_host_uid="$(id -u)"
_host_gid="$(id -g)"

docker run --rm \
    -v "${_stage_dir}:/src:ro" \
    -v "${_abs_output_dir}:/out" \
    -e "HOST_UID=${_host_uid}" \
    -e "HOST_GID=${_host_gid}" \
    archlinux:base-devel \
    bash -euo pipefail -c '
        useradd -m builder
        mkdir -p /tmp/pkgbuild
        cp -a /src/. /tmp/pkgbuild/
        chown -R builder:builder /tmp/pkgbuild
        cat >/home/builder/.makepkg.conf <<EOF
PKGEXT=".pkg.tar.zst"
COMPRESSZST=(zstd -c -T0 -9 -)
EOF
        chown builder:builder /home/builder/.makepkg.conf
        su - builder -c "cd /tmp/pkgbuild && PKGEXT=.pkg.tar.zst makepkg -d --noconfirm"
        cp -v /tmp/pkgbuild/*.pkg.tar.zst /out/
        chown "${HOST_UID}:${HOST_GID}" /out/*.pkg.tar.zst
    '
