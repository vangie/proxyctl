#!/usr/bin/env zsh
# proxyctl.plugin.zsh — unified HTTP + SSH proxy management for zsh
# https://github.com/vangie/proxyctl

0="${${ZERO:-${0:#$ZSH_ARGZERO}}:-${(%):-%N}}"
0="${${(M)0:#/*}:-$PWD/$0}"
_PROXYCTL_DIR="${0:h}"

source "${_PROXYCTL_DIR}/lib/detect.zsh"
source "${_PROXYCTL_DIR}/lib/no-proxy.zsh"
source "${_PROXYCTL_DIR}/lib/tools.zsh"
source "${_PROXYCTL_DIR}/lib/env.zsh"
source "${_PROXYCTL_DIR}/lib/ssh.zsh"
source "${_PROXYCTL_DIR}/lib/doctor.zsh"

_PROXYCTL_STATE="${HOME}/.cache/proxyctl-state"

# --- Takeover from shell-proxy if loaded ---
# Only clean up if it's the old shell-proxy (which sets GIT_SSH=ssh-agent.py)
if [[ -n "$GIT_SSH" && "$GIT_SSH" == *ssh-agent.py* ]]; then
  unalias ssh sftp scp slogin ssh-copy-id 2>/dev/null
  unset GIT_SSH GIT_SSH_COMMAND 2>/dev/null
  unfunction proxy 2>/dev/null
fi

# --- Auto-restore state on shell start (silent) ---
if [[ -f "$_PROXYCTL_STATE" ]]; then
  local _state_url
  read -r _state_url < "$_PROXYCTL_STATE"
  if [[ -n "$_state_url" ]]; then
    _proxyctl_env_export "$_state_url"
    _proxyctl_ssh_ensure_include
    _proxyctl_ssh_write_conf "$_state_url"
  fi
fi

# --- Main proxy command ---
proxy() {
  local cmd="$1"
  shift

  case "$cmd" in
    enable)
      local url input_url url_host url_port
      input_url="$1"
      if [[ -n "$input_url" ]]; then
        url=$(_proxyctl_normalize_url "$input_url")
        if ! _proxyctl_url_host_port "$url" url_host url_port; then
          echo "\e[38;2;251;73;52m✗\e[0m Invalid proxy URL: $input_url" >&2
          return 1
        fi
      else
        url=$(_proxyctl_detect)
        if [[ $? -ne 0 ]] || [[ -z "$url" ]]; then
          echo "\e[38;2;251;73;52m✗\e[0m No proxy found. Set SHELLPROXY_URL, configure ~/.config/proxy, or run: proxy enable <url>" >&2
          return 1
        fi
      fi
      _proxyctl_env_export "$url"
      _proxyctl_ssh_ensure_include
      _proxyctl_ssh_write_conf "$url"
      printf '%s\n' "$url" > "$_PROXYCTL_STATE"
      local _scheme="${url%%://*}"
      local _netloc="${url#*://}"
      printf "\e[1mProxy\e[0m  \e[38;2;102;92;84m%s://\e[0m\e[38;2;250;189;47m%s\e[0m  \e[38;2;184;187;38m● enabled\e[0m\n" "$_scheme" "$_netloc"
      ;;

    disable)
      _proxyctl_env_unset
      printf '' > "$_PROXYCTL_STATE"
      _proxyctl_ssh_write_conf ""
      printf "\e[1mProxy\e[0m  \e[38;2;251;73;52m○ disabled\e[0m\n"
      ;;

    status)
      local mode="$1"
      local verbose=0
      local reset="\e[0m"
      local bold="\e[1m"
      local green="\e[38;2;184;187;38m"
      local red="\e[38;2;251;73;52m"
      local yellow="\e[38;2;250;189;47m"
      local blue="\e[38;2;131;165;152m"
      local dim="\e[38;2;102;92;84m"

      case "$mode" in
        -v|--verbose|--full) verbose=1 ;;
        "") ;;
        *)
          echo "Usage: proxy status [--verbose|--full]" >&2
          return 1
          ;;
      esac

      if [[ -n "$HTTP_PROXY" ]]; then
        if (( verbose )); then
          local _scheme="${HTTP_PROXY%%://*}"
          local _netloc="${HTTP_PROXY#*://}"
          printf "${bold}Proxy${reset}  ${dim}%s://${reset}${yellow}%s${reset}  ${green}● enabled${reset}\n" "$_scheme" "$_netloc"
        else
          printf "${bold}Proxy${reset}  ${green}● enabled${reset}\n"
        fi
      else
        printf "${bold}Proxy${reset}  ${red}○ disabled${reset}\n"
      fi
      echo ""
      printf "${bold}${blue}ENV vars${reset}\n"
      if (( verbose )); then
        _proxyctl_env_status_verbose
      else
        _proxyctl_env_status
      fi
      echo ""
      printf "${bold}${blue}tools${reset}\n"
      if (( verbose )); then
        _proxyctl_tools_status_verbose
      else
        _proxyctl_tools_status
      fi
      echo ""
      printf "${bold}${blue}SSH rules${reset}  ${dim}(~/.ssh/proxyctl.conf)${reset}\n"
      _proxyctl_ssh_list
      ;;

    env)
      _proxyctl_env_export_lines
      ;;

    detect)
      echo -n "Scanning... "
      local url
      url=$(_proxyctl_detect)
      if [[ -n "$url" ]]; then
        if [[ -n "$HTTP_PROXY" ]]; then
          echo "\e[38;2;184;187;38m✓\e[0m Found: \e[38;2;250;189;47m${url}\e[0m  \e[38;2;168;153;132m(active)\e[0m"
        else
          echo "\e[38;2;184;187;38m✓\e[0m Found: \e[38;2;250;189;47m${url}\e[0m"
          echo "  \e[38;2;168;153;132m(not applied — use \`proxy enable\` to activate)\e[0m"
        fi
      else
        echo "\e[38;2;251;73;52m✗\e[0m No proxy found"
        return 1
      fi
      ;;

    url)
      if [[ -n "$HTTP_PROXY" ]]; then
        echo "$HTTP_PROXY"
      else
        echo "(proxy not enabled)" >&2
        return 1
      fi
      ;;

    no-proxy)
      local sub="$1"; shift
      case "$sub" in
        list|"") _proxyctl_no_proxy_list ;;
        add)      _proxyctl_no_proxy_add "$1" ;;
        remove)   _proxyctl_no_proxy_remove "$1" ;;
        reset)    _proxyctl_no_proxy_reset ;;
        *)
          echo "Usage: proxy no-proxy {list|add|remove|reset}" >&2
          return 1
          ;;
      esac
      ;;

    test)
      _proxyctl_test "$1"
      ;;

    doctor)
      _proxyctl_doctor
      ;;

    ssh)
      local sub="$1"; shift
      case "$sub" in
        list)   _proxyctl_ssh_list ;;
        show)   _proxyctl_ssh_show "$1" ;;
        exclude)
          [[ -z "$1" ]] && { echo "Usage: proxy ssh exclude <host>" >&2; return 1 }
          _proxyctl_ssh_add_rule "exclude" "$1" ""
          echo "✓ Rule added: $1 → ProxyCommand none  (direct connect)"
          echo "  Verify with: ssh -v $1"
          ;;
        chain)
          [[ -z "$1" || -z "$2" ]] && { echo "Usage: proxy ssh chain <host> <jump>" >&2; return 1 }
          _proxyctl_ssh_add_rule "chain" "$1" "$2"
          echo "✓ Rule added: $1 → ProxyJump $2"
          echo "  Flow: ssh $1 → jumps via $2 → $1"
          ;;
        wrap)
          [[ -z "$1" || -z "$2" ]] && { echo "Usage: proxy ssh wrap <host> <cmd>" >&2; return 1 }
          local proxy_url="${HTTP_PROXY:-http://127.0.0.1:6152}"
          _proxyctl_ssh_add_rule "wrap" "$1" "$2"
          echo "✓ Rule added: $1 → $2 (HTTPS_PROXY=${proxy_url} injected)"
          ;;
        remove) _proxyctl_ssh_remove "$1" ;;
        reset)  _proxyctl_ssh_reset ;;
        *)
          echo "Usage: proxy ssh {list|show|exclude|chain|wrap|remove|reset}" >&2
          return 1
          ;;
      esac
      ;;

    *)
      echo "Usage: proxy {enable|disable|status|env|detect|url|no-proxy|test|doctor|ssh}" >&2
      echo ""
      echo "  proxy enable [url]        detect and enable proxy, or use explicit URL"
      echo "  proxy disable             disable proxy (SSH → direct connect)"
      echo "  proxy status              show concise proxy state"
      echo "  proxy status --verbose    show full proxy details"
      echo "  proxy status --full       same as --verbose"
      echo "  proxy env                 show HTTP environment variables"
      echo "  proxy detect              scan for proxy without enabling"
      echo "  proxy url                 print current proxy URL"
      echo "  proxy test [url|host]     test proxy connectivity"
      echo "  proxy doctor              run proxy diagnostics"
      echo ""
      echo "  proxy no-proxy list       show NO_PROXY entries"
      echo "  proxy no-proxy add <host> add a NO_PROXY entry"
      echo "  proxy no-proxy remove <h> remove a NO_PROXY entry"
      echo "  proxy no-proxy reset      restore default NO_PROXY entries"
      echo ""
      echo "  proxy ssh list            list SSH rules"
      echo "  proxy ssh show <host>     show rule for a host"
      echo "  proxy ssh exclude <host>  direct connect (no proxy)"
      echo "  proxy ssh chain <h> <j>   connect via jump host"
      echo "  proxy ssh wrap <h> <cmd>  custom ProxyCommand + proxy injection"
      echo "  proxy ssh remove <host>   remove custom rule"
      echo "  proxy ssh reset           remove all custom rules"
      return 1
      ;;
  esac
}
