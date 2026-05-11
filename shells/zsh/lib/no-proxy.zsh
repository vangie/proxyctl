#!/usr/bin/env zsh
# lib/no-proxy.zsh — NO_PROXY entry management

_PROXYCTL_NO_PROXY_STATE="${HOME}/.cache/proxyctl-no-proxy"
_PROXYCTL_DEFAULT_NO_PROXY="localhost,127.0.0.1,::1"

_proxyctl_no_proxy_value() {
  local value
  if [[ -f "$_PROXYCTL_NO_PROXY_STATE" ]]; then
    read -r value < "$_PROXYCTL_NO_PROXY_STATE"
  fi
  printf '%s' "${value:-$_PROXYCTL_DEFAULT_NO_PROXY}"
}

_proxyctl_no_proxy_list() {
  printf '%s\n' "$(_proxyctl_no_proxy_value)"
}

_proxyctl_no_proxy_add() {
  local entry="$1"
  local current parts
  [[ -z "$entry" ]] && { echo "Usage: proxy no-proxy add <host>" >&2; return 1; }

  current=$(_proxyctl_no_proxy_value)
  parts=(${(s:,:)current})
  if (( ${parts[(Ie)$entry]} == 0 )); then
    parts+=("$entry")
  fi
  mkdir -p "${_PROXYCTL_NO_PROXY_STATE:h}"
  printf '%s\n' "${(j:,:)parts}" > "$_PROXYCTL_NO_PROXY_STATE"
  export NO_PROXY="${(j:,:)parts}" no_proxy="${(j:,:)parts}"
  echo "NO_PROXY=${(j:,:)parts}"
}

_proxyctl_no_proxy_remove() {
  local entry="$1"
  local current parts next item
  [[ -z "$entry" ]] && { echo "Usage: proxy no-proxy remove <host>" >&2; return 1; }

  current=$(_proxyctl_no_proxy_value)
  parts=(${(s:,:)current})
  next=()
  for item in "${parts[@]}"; do
    [[ "$item" == "$entry" ]] || next+=("$item")
  done
  mkdir -p "${_PROXYCTL_NO_PROXY_STATE:h}"
  printf '%s\n' "${(j:,:)next}" > "$_PROXYCTL_NO_PROXY_STATE"
  export NO_PROXY="${(j:,:)next}" no_proxy="${(j:,:)next}"
  echo "NO_PROXY=${(j:,:)next}"
}

_proxyctl_no_proxy_reset() {
  mkdir -p "${_PROXYCTL_NO_PROXY_STATE:h}"
  printf '%s\n' "$_PROXYCTL_DEFAULT_NO_PROXY" > "$_PROXYCTL_NO_PROXY_STATE"
  export NO_PROXY="$_PROXYCTL_DEFAULT_NO_PROXY" no_proxy="$_PROXYCTL_DEFAULT_NO_PROXY"
  echo "NO_PROXY=$_PROXYCTL_DEFAULT_NO_PROXY"
}
