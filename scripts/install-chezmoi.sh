#!/usr/bin/env bash
# Install a pinned, checksum-verified chezmoi release.
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./lib/download.sh
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/lib/download.sh"

VERSION="v2.75.0"
VERSION_NUMBER="${VERSION#v}"
tmp_dir=""

usage() {
  printf 'Usage: %s [destination-dir]\n' "$0" >&2
}

main() {
  local destination_dir="${1:-${HOME}/.local/bin}"
  local os arch asset sha256 url

  os="$(uname -s)"
  arch="$(uname -m)"

  case "${os}:${arch}" in
  Darwin:arm64)
    asset="chezmoi_${VERSION_NUMBER}_darwin_arm64.tar.gz"
    sha256="685845cb4018e9c99c6ab3aa8d14bef095f2d3eef74daf18bf88001bd69de013"
    ;;
  Darwin:x86_64)
    asset="chezmoi_${VERSION_NUMBER}_darwin_amd64.tar.gz"
    sha256="a18794438c8ab013783aeaab29fe88469829afbb87ac8ce83afd4bd53cfa37f1"
    ;;
  Linux:x86_64 | Linux:amd64)
    asset="chezmoi_${VERSION_NUMBER}_linux_amd64.tar.gz"
    sha256="b98d9f3b398399417924a8f999b36a3bad6f970d0758897f7299abf437e18f84"
    ;;
  Linux:aarch64 | Linux:arm64)
    asset="chezmoi_${VERSION_NUMBER}_linux_arm64.tar.gz"
    sha256="e591b245c90a553ca7c5cdf124db4f91fecce93a7e1d8ebdb7bc9cca07143133"
    ;;
  *)
    printf 'ERROR: unsupported platform for pinned chezmoi: %s/%s\n' "${os}" "${arch}" >&2
    exit 1
    ;;
  esac

  tmp_dir="$(mktemp -d)"
  trap 'rm -rf "${tmp_dir}"' EXIT
  url="https://github.com/twpayne/chezmoi/releases/download/${VERSION}/${asset}"

  printf '==> Downloading chezmoi %s (%s/%s)\n' "${VERSION}" "${os}" "${arch}"
  dotfiles_download_verified "${url}" "${tmp_dir}/${asset}" "${sha256}"
  dotfiles_install_tar_binary "${tmp_dir}/${asset}" chezmoi "${destination_dir}" "${tmp_dir}"
  printf '==> Installed chezmoi to %s\n' "${destination_dir}/chezmoi"
}

while (($# > 0)); do
  case "$1" in
  -h | --help)
    usage
    exit 0
    ;;
  --)
    shift
    break
    ;;
  -*)
    printf 'ERROR: unknown option: %s\n' "$1" >&2
    usage
    exit 1
    ;;
  *)
    break
    ;;
  esac
done

if (($# > 1)); then
  usage
  exit 1
fi

main "${1:-}"
