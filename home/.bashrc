#
# ~/.bashrc
#

export HISTFILESIZE=0
export LESSHISTFILE=-
export EDITOR='nano --modernbindings'
export LLVM_COV=/usr/bin/llvm-cov
export LLVM_PROFDATA=/usr/bin/llvm-profdata

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

alias ls='ls --color=auto'
alias grep='grep --color=auto'
alias nano='nano --modernbindings'
alias top='LIBPROC_HIDE_KERNEL=1 top'
PS1='[\u@\h \W]\$ '

wl-copy() { printf '\e]52;c;%s\a' "$(base64 | tr -d '\n')" > /dev/tty; }
