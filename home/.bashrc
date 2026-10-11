#
# ~/.bashrc
#

export HISTFILESIZE=0
export LESSHISTFILE=-
export EDITOR=/usr/bin/nano
export LLVM_COV=/usr/bin/llvm-cov
export LLVM_PROFDATA=/usr/bin/llvm-profdata

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

alias ls='ls --color=auto'
alias grep='grep --color=auto'
alias pi='CONTEXT7_API_KEY=<API> pi'
PS1='[\u@\h \W]\$ '
