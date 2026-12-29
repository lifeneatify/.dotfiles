#!/usr/bin/env bash
# Install a pinned, checksum-verified starship release.
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./lib/download.sh
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/lib/download.sh"

VERSION="v1.28.1"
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
    asset="starship-aarch64-apple-darwin.tar.gz"
    sha256="96fa6d873e164a4a426bdf4189858c6b8ccf7d29375ca2f5b2e6f8082509c8e5"
    ;;
  Darwin:x86_64)
    asset="starship-x86_64-apple-darwin.tar.gz"
    sha256="d889ede64e6adfc030c3c096ba876f36ac2f9ccbf65e77a97541720ebb300f7e"
    ;;
  Linux:x86_64 | Linux:amd64)
    asset="starship-x86_64-unknown-linux-musl.tar.gz"
    sha256="e37c84a07c3ed34da273934c2474380ddac1f1c67a6593051e8a938b04e3e168"
    ;;
  Linux:aarch64 | Linux:arm64)
    asset="starship-aarch64-unknown-linux-musl.tar.gz"
    sha256="d75976c3c9dc52da148657e7615ac04f7aa93ae0c87e5c67cd938e252812bdb4"
    ;;
  *)
    printf 'ERROR: unsupported platform for pinned starship: %s/%s\n' "${os}" "${arch}" >&2
    exit 1
    ;;
  esac

  tmp_dir="$(mktemp -d)"
  trap 'rm -rf "${tmp_dir}"' EXIT
  url="https://github.com/starship/starship/releases/download/${VERSION}/${asset}"

  printf '==> Downloading starship %s (%s/%s)\n' "${VERSION}" "${os}" "${arch}"
  dotfiles_download_verified "${url}" "${tmp_dir}/${asset}" "${sha256}"
  dotfiles_install_tar_binary "${tmp_dir}/${asset}" starship "${destination_dir}" "${tmp_dir}"
  printf '==> Installed starship to %s\n' "${destination_dir}/starship"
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
