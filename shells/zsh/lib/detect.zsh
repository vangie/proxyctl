#!/usr/bin/env zsh
# lib/detect.zsh — proxy URL detection with caching

_PROXYCTL_CACHE="${HOME}/.cache/proxyctl-url"
_PROXYCTL_CACHE_TTL=3600
_PROXYCTL_PORTS=(8123 6152 41091 7890 1086 1087)

_proxyctl_url_host_port() {
  local url="$1"
  local host_var="$2"
  local port_var="$3"
  local rest parsed_host parsed_port

  [[ "$url" == *://* ]] || return 1
  rest="${url#*://}"
  rest="${rest%%/*}"
  rest="${rest##*@}"

  if [[ "$rest" == \[*\]:* ]]; then
    parsed_host="${rest%%\]*}"
    parsed_host="${parsed_host#[}"
    parsed_port="${rest##*:}"
  else
    parsed_host="${rest%:*}"
    parsed_port="${rest##*:}"
  fi

  [[ -n "$parsed_host" && -n "$parsed_port" && "$parsed_host" != "$parsed_port" ]] || return 1
  [[ "$parsed_port" == <-> ]] || return 1

  eval "$host_var=\${parsed_host:q}"
  eval "$port_var=\${parsed_port:q}"
}

_proxyctl_normalize_url() {
  local url="$1"
  [[ "$url" == *://* ]] || url="http://${url}"
  printf '%s' "$url"
}

# Test if host:port is open with a short timeout.
_proxyctl_port_open() {
  local host="$1" port="$2"

  if [[ -x /usr/bin/nc ]]; then
    /usr/bin/nc -z -G1 "$host" "$port" &>/dev/null
    return
  fi

  zmodload zsh/net/tcp 2>/dev/null
  if (( $+builtins[ztcp] )); then
    ztcp -t 1 "$host" "$port" 2>/dev/null && { ztcp -c; return 0 } || return 1
  fi

  return 1
}

# Detect proxy URL; writes result to stdout.
# Priority: SHELLPROXY_URL → cache → ~/.config/proxy script → port scan.
_proxyctl_detect() {
  if [[ -n "$SHELLPROXY_URL" ]]; then
    echo "$SHELLPROXY_URL"
    return 0
  fi

  if [[ -f "$_PROXYCTL_CACHE" ]]; then
    local age=$(( $(date +%s) - $(stat -f %m "$_PROXYCTL_CACHE") ))
    if (( age < _PROXYCTL_CACHE_TTL )); then
      local cached cached_host cached_port
      read -r cached < "$_PROXYCTL_CACHE"
      if _proxyctl_url_host_port "$cached" cached_host cached_port && _proxyctl_port_open "$cached_host" "$cached_port"; then
        echo "$cached"
        return 0
      fi
      rm -f "$_PROXYCTL_CACHE"
    fi
  fi

  local proxy_config="${SHELLPROXY_CONFIG:-${HOME}/.config/proxy}"
  if [[ -x "$proxy_config" ]]; then
    local result result_host result_port
    result="$("$proxy_config" 2>/dev/null)"
    if [[ -n "$result" ]] && _proxyctl_url_host_port "$result" result_host result_port; then
      mkdir -p "${_PROXYCTL_CACHE:h}"
      echo "$result" > "$_PROXYCTL_CACHE"
      echo "$result"
      return 0
    fi
  fi

  local host="127.0.0.1"
  local tmp_dir
  tmp_dir=$(mktemp -d)
  for port in "${_PROXYCTL_PORTS[@]}"; do
    ( _proxyctl_port_open "$host" "$port" && echo "http://${host}:${port}" > "${tmp_dir}/${port}" ) &
  done
  wait

  local result=""
  for port in "${_PROXYCTL_PORTS[@]}"; do
    if [[ -f "${tmp_dir}/${port}" ]]; then
      read -r result < "${tmp_dir}/${port}"
      break
    fi
  done
  rm -rf "$tmp_dir"

  if [[ -n "$result" ]]; then
    mkdir -p "${_PROXYCTL_CACHE:h}"
    echo "$result" > "$_PROXYCTL_CACHE"
    echo "$result"
    return 0
  fi

  return 1
}
