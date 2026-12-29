#!/usr/bin/env bash

dotfiles_sha256_file() {
  local file="$1"

  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "${file}" | awk '{print $1}'
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "${file}" | awk '{print $1}'
  else
    printf 'ERROR: neither sha256sum nor shasum is available\n' >&2
    return 1
  fi
}

dotfiles_download_verified() {
  local url="$1"
  local destination="$2"
  local expected_sha256="$3"
  local actual_sha256

  if ! command -v curl >/dev/null 2>&1; then
    printf 'ERROR: curl is required to download %s\n' "${url}" >&2
    return 1
  fi

  curl -fsSL --proto '=https' --tlsv1.2 -o "${destination}" "${url}" || return 1

  if ! actual_sha256="$(dotfiles_sha256_file "${destination}")"; then
    rm -f "${destination}"
    return 1
  fi

  if [[ "${actual_sha256}" != "${expected_sha256}" ]]; then
    printf 'ERROR: checksum mismatch for %s (expected %s, got %s)\n' \
      "${url}" "${expected_sha256}" "${actual_sha256}" >&2
    rm -f "${destination}"
    return 1
  fi
}

dotfiles_install_tar_binary() {
  local archive="$1"
  local binary="$2"
  local destination_dir="$3"
  local extract_dir="$4"

  tar -xzf "${archive}" -C "${extract_dir}"
  if [[ ! -f "${extract_dir}/${binary}" ]]; then
    printf 'ERROR: archive %s does not contain %s\n' "${archive}" "${binary}" >&2
    return 1
  fi

  mkdir -p "${destination_dir}"
  install -m 0755 "${extract_dir}/${binary}" "${destination_dir}/${binary}"
}
