# Minimal lazy loader for standalone Bash completion scripts.
#
# This replaces only bash-completion's command-file loading behavior.
# It does not provide helpers such as _init_completion or _filedir.

__load_completion()
{
  local command_name=${1##*/}
  local directory
  local completion_file

  [[ $command_name ]] || return 1

  for directory in \
    /usr/local/share/bash-completion/completions \
    /usr/share/bash-completion/completions
  do
    [[ -d $directory ]] || continue

    for completion_file in \
      "$directory/$command_name" \
      "$directory/$command_name.bash"
    do
      [[ -r $completion_file ]] || continue

      source "$completion_file" || return 1

      complete -p "$command_name" >/dev/null 2>&1 &&
        return 0
    done
  done

  return 1
}
