# Office-only shell additions. Hosts and certificates come from the environment.

if [[ -n "${DOTFILES_HTTP_PROXY:-}" ]]; then
  export HTTP_PROXY="${DOTFILES_HTTP_PROXY}"
  export http_proxy="${DOTFILES_HTTP_PROXY}"
fi

if [[ -n "${DOTFILES_HTTPS_PROXY:-}" ]]; then
  export HTTPS_PROXY="${DOTFILES_HTTPS_PROXY}"
  export https_proxy="${DOTFILES_HTTPS_PROXY}"
elif [[ -n "${DOTFILES_HTTP_PROXY:-}" ]]; then
  export HTTPS_PROXY="${DOTFILES_HTTP_PROXY}"
  export https_proxy="${DOTFILES_HTTP_PROXY}"
fi

if [[ -n "${DOTFILES_NO_PROXY:-}" ]]; then
  export NO_PROXY="${DOTFILES_NO_PROXY}"
  export no_proxy="${DOTFILES_NO_PROXY}"
fi

if [[ -n "${DOTFILES_NODE_EXTRA_CA_CERTS:-}" ]]; then
  export NODE_EXTRA_CA_CERTS="${DOTFILES_NODE_EXTRA_CA_CERTS}"
fi

cg() {
  if [[ -z "${DOTFILES_PLAYWRIGHT_PROXY:-}" ]]; then
    printf 'DOTFILES_PLAYWRIGHT_PROXY is not set\n' >&2
    return 1
  fi
  pnpm dlx playwright codegen \
    --proxy-server "${DOTFILES_PLAYWRIGHT_PROXY}" \
    --ignore-https-errors \
    --load-storage "tmp/state.json" \
    "$@"
}
