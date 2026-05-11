#!/usr/bin/env zsh
# lib/doctor.zsh — proxy connectivity checks and diagnostics

_proxyctl_test() {
  local target="${1:-https://api.github.com}"
  local url="${HTTP_PROXY:-}"
  local host port
  local reset="\e[0m"
  local green="\e[38;2;184;187;38m"
  local red="\e[38;2;251;73;52m"
  local yellow="\e[38;2;250;189;47m"
  local fg4="\e[38;2;168;153;132m"

  [[ "$target" != *://* ]] && target="https://${target}"
  if [[ -z "$url" ]]; then
    printf "Proxy  ${red}disabled${reset}\n" >&2
    return 1
  fi

  if _proxyctl_url_host_port "$url" host port && _proxyctl_port_open "$host" "$port"; then
    printf "TCP   ${green}ok${reset}    ${fg4}%s:%s${reset}\n" "$host" "$port"
  else
    printf "TCP   ${red}fail${reset}  ${fg4}%s${reset}\n" "$url" >&2
    return 1
  fi

  if command -v curl >/dev/null 2>&1; then
    if curl -fsSL --max-time 8 --proxy "$url" -o /dev/null "$target"; then
      printf "HTTP  ${green}ok${reset}    ${fg4}%s${reset}\n" "$target"
    else
      printf "HTTP  ${red}fail${reset}  ${fg4}%s${reset}\n" "$target" >&2
      return 1
    fi
  else
    printf "HTTP  ${yellow}skip${reset}  ${fg4}curl not installed${reset}\n"
  fi
}

_proxyctl_doctor() {
  local ok=0 warn=0 fail=0
  local url="${HTTP_PROXY:-}"
  local host port tool

  if [[ -n "$url" ]]; then
    echo "✓ proxy enabled: $url"
    (( ok++ ))
  else
    echo "✗ proxy disabled"
    (( fail++ ))
  fi

  if [[ -n "$HTTP_PROXY" && "$HTTP_PROXY" == "$HTTPS_PROXY" && "$HTTP_PROXY" == "$http_proxy" && "$HTTP_PROXY" == "$https_proxy" ]]; then
    echo "✓ env vars are consistent"
    (( ok++ ))
  else
    echo "! env vars are not fully consistent"
    (( warn++ ))
  fi

  if [[ -n "$NO_PROXY" && "$NO_PROXY" == "$no_proxy" ]]; then
    echo "✓ NO_PROXY/no_proxy are consistent"
    (( ok++ ))
  else
    echo "! NO_PROXY/no_proxy differ or are missing"
    (( warn++ ))
  fi

  if [[ -n "$url" ]] && _proxyctl_url_host_port "$url" host port && _proxyctl_port_open "$host" "$port"; then
    echo "✓ proxy port open: ${host}:${port}"
    (( ok++ ))
  else
    echo "! proxy port is not reachable"
    (( warn++ ))
  fi

  for tool in npm pnpm yarn git; do
    command -v "$tool" >/dev/null 2>&1 || continue
    if _proxyctl_tool_is_set "$tool"; then
      echo "✓ $tool proxy configured"
      (( ok++ ))
    else
      echo "! $tool proxy not configured"
      (( warn++ ))
    fi
  done

  if [[ -f "${HOME}/.ssh/config" ]] && grep -qF "$_PROXYCTL_SSH_INCLUDE" "${HOME}/.ssh/config" 2>/dev/null; then
    echo "✓ SSH include installed"
    (( ok++ ))
  else
    echo "! SSH include missing"
    (( warn++ ))
  fi

  if [[ -f "$_PROXYCTL_SSH_CONF" ]]; then
    echo "✓ SSH proxy config exists"
    (( ok++ ))
  else
    echo "! SSH proxy config missing"
    (( warn++ ))
  fi

  if command -v nc >/dev/null 2>&1 || [[ -x /usr/bin/nc ]]; then
    echo "✓ nc available"
    (( ok++ ))
  else
    echo "✗ nc missing"
    (( fail++ ))
  fi

  echo ""
  echo "Summary: ${ok} ok, ${warn} warning, ${fail} failed"
  (( fail == 0 ))
}
