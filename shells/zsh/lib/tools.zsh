#!/usr/bin/env zsh
# lib/tools.zsh — package manager and Git proxy configuration

_proxyctl_pm_config_set() {
  local bin="$1"
  local url="$2"

  command -v "$bin" >/dev/null 2>&1 || return 0

  case "$bin" in
    yarn)
      "$bin" config set proxy "$url" >/dev/null 2>&1
      "$bin" config set https-proxy "$url" >/dev/null 2>&1
      "$bin" config set httpProxy "$url" >/dev/null 2>&1
      "$bin" config set httpsProxy "$url" >/dev/null 2>&1
      ;;
    *)
      "$bin" config set proxy "$url" >/dev/null 2>&1
      "$bin" config set https-proxy "$url" >/dev/null 2>&1
      ;;
  esac
}

_proxyctl_pm_config_delete() {
  local bin="$1"

  command -v "$bin" >/dev/null 2>&1 || return 0

  case "$bin" in
    yarn)
      "$bin" config delete proxy >/dev/null 2>&1
      "$bin" config delete https-proxy >/dev/null 2>&1
      "$bin" config unset httpProxy >/dev/null 2>&1
      "$bin" config unset httpsProxy >/dev/null 2>&1
      ;;
    *)
      "$bin" config delete proxy >/dev/null 2>&1
      "$bin" config delete https-proxy >/dev/null 2>&1
      ;;
  esac
}

_proxyctl_pm_config_get() {
  local bin="$1"
  local key="$2"
  local value

  command -v "$bin" >/dev/null 2>&1 || return 1
  value=$("$bin" config get "$key" 2>/dev/null) || return 1
  [[ "$value" == "null" || "$value" == "undefined" || -z "$value" ]] && return 1
  printf '%s' "$value"
}

_proxyctl_git_config_set() {
  local url="$1"
  command -v git >/dev/null 2>&1 || return 0
  git config --global http.proxy "$url" >/dev/null 2>&1
  git config --global https.proxy "$url" >/dev/null 2>&1
}

_proxyctl_git_config_delete() {
  command -v git >/dev/null 2>&1 || return 0
  git config --global --unset http.proxy >/dev/null 2>&1
  git config --global --unset https.proxy >/dev/null 2>&1
}

_proxyctl_git_config_get() {
  local key="$1"
  local value

  command -v git >/dev/null 2>&1 || return 1
  value=$(git config --global --get "$key" 2>/dev/null) || return 1
  [[ -z "$value" ]] && return 1
  printf '%s' "$value"
}

_proxyctl_tools_config_set() {
  local url="$1"
  _proxyctl_pm_config_set npm "$url"
  _proxyctl_pm_config_set pnpm "$url"
  _proxyctl_pm_config_set yarn "$url"
  _proxyctl_git_config_set "$url"
}

_proxyctl_tools_config_delete() {
  _proxyctl_pm_config_delete npm
  _proxyctl_pm_config_delete pnpm
  _proxyctl_pm_config_delete yarn
  _proxyctl_git_config_delete
}

_proxyctl_pm_status_keys() {
  local bin="$1"

  case "$bin" in
    yarn) printf '%s\n' proxy https-proxy httpProxy httpsProxy ;;
    *)    printf '%s\n' proxy https-proxy ;;
  esac
}

_proxyctl_tool_is_set() {
  local tool="$1"
  local key value

  case "$tool" in
    git)
      [[ -n "$(_proxyctl_git_config_get http.proxy)" || -n "$(_proxyctl_git_config_get https.proxy)" ]]
      return
      ;;
    *)
      for key in $(_proxyctl_pm_status_keys "$tool"); do
        value=$(_proxyctl_pm_config_get "$tool" "$key")
        [[ -n "$value" ]] && return 0
      done
      return 1
      ;;
  esac
}

_proxyctl_tools_status() {
  local reset="\e[0m"
  local green="\e[38;2;184;187;38m"
  local fg4="\e[38;2;168;153;132m"
  local tool installed set_tools unset_tools

  installed=0
  set_tools=()
  unset_tools=()

  for tool in npm pnpm yarn git; do
    command -v "$tool" >/dev/null 2>&1 || continue
    installed=1
    if _proxyctl_tool_is_set "$tool"; then
      set_tools+=("$tool")
    else
      unset_tools+=("$tool")
    fi
  done

  if (( ! installed )); then
    printf "  ${fg4}(supported tools not installed)${reset}\n"
    return
  fi

  if (( ${#unset_tools[@]} == 0 )); then
    printf "  ${green}${(j:/:)set_tools} set${reset}\n"
  elif (( ${#set_tools[@]} == 0 )); then
    printf "  ${fg4}${(j:/:)unset_tools} not set${reset}\n"
  else
    printf "  ${green}${(j:/:)set_tools} set${reset}; ${fg4}${(j:/:)unset_tools} not set${reset}\n"
  fi
}

_proxyctl_tools_status_verbose() {
  local reset="\e[0m"
  local fg1="\e[38;2;235;219;178m"
  local fg4="\e[38;2;168;153;132m"
  local yellow="\e[38;2;250;189;47m"
  local installed=0
  local tool key value has_value

  for tool in npm pnpm yarn; do
    command -v "$tool" >/dev/null 2>&1 || continue
    installed=1
    has_value=0
    printf "  ${fg1}%s${reset}\n" "$tool"
    for key in $(_proxyctl_pm_status_keys "$tool"); do
      value=$(_proxyctl_pm_config_get "$tool" "$key")
      if [[ -n "$value" ]]; then
        has_value=1
        printf "    ${fg4}%-11s${reset} ${yellow}%s${reset}\n" "$key" "$value"
      fi
    done
    (( ! has_value )) && printf "    ${fg4}(not set)${reset}\n"
  done

  if command -v git >/dev/null 2>&1; then
    installed=1
    has_value=0
    printf "  ${fg1}git${reset}\n"
    for key in http.proxy https.proxy; do
      value=$(_proxyctl_git_config_get "$key")
      if [[ -n "$value" ]]; then
        has_value=1
        printf "    ${fg4}%-11s${reset} ${yellow}%s${reset}\n" "$key" "$value"
      fi
    done
    (( ! has_value )) && printf "    ${fg4}(not set)${reset}\n"
  fi

  (( ! installed )) && printf "  ${fg4}(supported tools not installed)${reset}\n"
}

_proxyctl_npm_status() { _proxyctl_tools_status "$@" }
_proxyctl_npm_status_verbose() { _proxyctl_tools_status_verbose "$@" }
