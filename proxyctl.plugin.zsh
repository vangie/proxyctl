#!/usr/bin/env zsh
# proxyctl.plugin.zsh — Oh My Zsh compatibility loader
# https://github.com/vangie/proxyctl

0="${${ZERO:-${0:#$ZSH_ARGZERO}}:-${(%):-%N}}"
0="${${(M)0:#/*}:-$PWD/$0}"
_PROXYCTL_ROOT="${0:h}"

source "${_PROXYCTL_ROOT}/shells/zsh/proxyctl.plugin.zsh"
