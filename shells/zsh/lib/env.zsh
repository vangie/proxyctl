#!/usr/bin/env zsh
# lib/env.zsh — HTTP proxy environment variable management

_proxyctl_env_export() {
  local url="$1"
  local no_proxy_value
  no_proxy_value=$(_proxyctl_no_proxy_value)

  export HTTP_PROXY=$url  HTTPS_PROXY=$url  FTP_PROXY=$url  RSYNC_PROXY=$url  ALL_PROXY=$url
  export http_proxy=$url  https_proxy=$url  ftp_proxy=$url  rsync_proxy=$url  all_proxy=$url
  export NO_PROXY=$no_proxy_value no_proxy=$no_proxy_value
  unset GIT_SSH GIT_SSH_COMMAND
  _proxyctl_tools_config_set "$url"
}

_proxyctl_env_unset() {
  unset HTTP_PROXY HTTPS_PROXY FTP_PROXY RSYNC_PROXY ALL_PROXY
  unset http_proxy https_proxy ftp_proxy rsync_proxy all_proxy
  unset NO_PROXY no_proxy
  unset GIT_SSH GIT_SSH_COMMAND
  _proxyctl_tools_config_delete
}

_proxyctl_env_status() {
  local reset="\e[0m"
  local green="\e[38;2;184;187;38m"
  local fg4="\e[38;2;168;153;132m"

  if [[ -n "$HTTP_PROXY" ]]; then
    printf "  ${green}set${reset}       HTTP_PROXY HTTPS_PROXY FTP_PROXY RSYNC_PROXY ALL_PROXY + lower-case\n"
    printf "  ${green}no_proxy${reset}  %s\n" "${NO_PROXY:-${no_proxy:-$(_proxyctl_no_proxy_value)}}"
  else
    printf "  ${fg4}(not set)${reset}\n"
  fi
}

_proxyctl_env_status_verbose() {
  local reset="\e[0m"
  local fg1="\e[38;2;235;219;178m"
  local fg4="\e[38;2;168;153;132m"
  local yellow="\e[38;2;250;189;47m"
  local v

  if [[ -n "$HTTP_PROXY" ]]; then
    for v in HTTP_PROXY HTTPS_PROXY FTP_PROXY RSYNC_PROXY ALL_PROXY NO_PROXY; do
      [[ -n "${(P)v}" ]] && printf "  ${fg1}%-12s${reset} ${yellow}%s${reset}\n" "$v" "${(P)v}"
    done
    for v in http_proxy https_proxy ftp_proxy rsync_proxy all_proxy no_proxy; do
      [[ -n "${(P)v}" ]] && printf "  ${fg4}%-12s${reset} ${yellow}%s${reset}\n" "$v" "${(P)v}"
    done
  else
    printf "  ${fg4}(not set)${reset}\n"
  fi
}

_proxyctl_env_export_lines() {
  local reset="\e[0m"
  local fg1="\e[38;2;235;219;178m"
  local yellow="\e[38;2;250;189;47m"
  local fg4="\e[38;2;168;153;132m"
  local kw="\e[38;2;131;165;152m"
  local v

  if [[ -n "$HTTP_PROXY" ]]; then
    local url="$HTTP_PROXY"
    for v in HTTP_PROXY HTTPS_PROXY FTP_PROXY RSYNC_PROXY ALL_PROXY; do
      printf "${kw}export${reset} ${fg1}%s${reset}=${yellow}%s${reset}\n" "$v" "$url"
    done
    for v in http_proxy https_proxy ftp_proxy rsync_proxy all_proxy; do
      printf "${kw}export${reset} ${fg4}%s${reset}=${fg4}%s${reset}\n" "$v" "$url"
    done
    printf "${kw}export${reset} ${fg1}NO_PROXY${reset}=${yellow}%s${reset}\n" "${NO_PROXY:-$(_proxyctl_no_proxy_value)}"
    printf "${kw}export${reset} ${fg4}no_proxy${reset}=${fg4}%s${reset}\n" "${no_proxy:-$(_proxyctl_no_proxy_value)}"
  fi
}
