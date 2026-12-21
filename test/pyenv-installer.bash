#!/usr/bin/env bash
# Run with bash test/pyenv-installer.bash. No network or real checkout needed.
set -eu
unset USE_SSH
export GIT_ALLOW_PROTOCOL=file
installer="$(dirname "$0")/../bin/pyenv-installer"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
export PYENV_ROOT="$tmp/install here/.pyenv"

git() {
  if [ "$1" = -C ]; then return 0; fi
  local dest="${!#}"
  mkdir -p "$dest"
  if [[ "$dest" == */plugins/pyenv-doctor ]]; then
    case "$scenario" in
      fail) return 128 ;;
      concurrent) mkdir -p "$OTHER_INSTALL"; touch "$OTHER_INSTALL/keep" ;;
    esac
  fi
}
pyenv() { :; }
export -f git pyenv

# A failed second clone should not block a subsequent installation.
status=0
scenario=fail bash "$installer" || status=$?
[ "$status" = 255 ]
[ ! -e "$PYENV_ROOT" ]
shopt -s nullglob dotglob
leftovers=("$tmp/install here/"*)
[ "${#leftovers[@]}" = 0 ]
scenario=success bash "$installer"
for plugin in pyenv-doctor pyenv-update pyenv-virtualenv; do
  [ -d "$PYENV_ROOT/plugins/$plugin" ]
done

# A directory created by someone else during checkout must be left alone.
export PYENV_ROOT="$tmp/other"
export OTHER_INSTALL="$PYENV_ROOT"
status=0
scenario=concurrent bash "$installer" || status=$?
[ "$status" = 1 ]
[ -f "$PYENV_ROOT/keep" ]
contents=("$PYENV_ROOT/"*)
[ "${#contents[@]}" = 1 ]
leftovers=("$tmp/".pyenv-installer.*)
[ "${#leftovers[@]}" = 0 ]
