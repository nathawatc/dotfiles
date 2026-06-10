#
# ~/.bashrc
#

export HISTFILESIZE=0
export EDITOR=/usr/bin/micro
export MOOR='--terminal-fg'
export PAGER='/usr/bin/moor'
export SYSTEMD_PAGER='/usr/bin/moor'
export SYSTEMD_PAGERSECURE=0
export MANPAGER='/usr/bin/moor'

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

alias ls='ls --color=auto'
PS1='[\u:\W]\$ '

if [[ -z $DISPLAY && -z $WAYLAND_DISPLAY && $(tty) == /dev/tty1 ]]; then
    exec start-hyprland
fi
