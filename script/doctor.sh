#!/bin/sh
# Inspect the path inherited by mise before its task environment was added.
PATH=${CINC_CALLER_PATH:-$PATH}
export PATH
errors=0
check() {
  if command -v "$1" >/dev/null && "$1" --version >/dev/null 2>&1; then
    printf '[OK] %s  %s\n' "$1" "$(command -v "$1")"
  else
    printf '[%s] %s. %s\n' "$2" "$1" "$3"
    if [ "$2" = FAIL ]; then errors=1; fi
  fi
}
check mise FAIL 'Install mise and add it to PATH.'
check vagrant FAIL 'Install Vagrant and add its bin directory to PATH.'
check make FAIL 'Install GNU Make.'
check gem FAIL 'Install Ruby with RubyGems for packaging.'
check git FAIL 'Install Git.'
check gh WARN 'Install the GitHub CLI for releases.'
if [ "${PROVIDER:-virtualbox}" = virtualbox ]; then
  check VBoxManage FAIL 'Install VirtualBox and add VBoxManage to PATH.'
fi
. "$(dirname "$0")/vagrant-runtime.sh"
if embedded=$(vagrant_embedded 2>/dev/null) && [ -x "$embedded/bin/ruby" ] && [ -x "$embedded/bin/gem" ]; then
  printf '[OK] Vagrant test runtime  %s\n' "$embedded/bin/ruby"
else
  echo '[FAIL] Set VAGRANT_EMBEDDED to the embedded directory of your Vagrant installation.'
  errors=1
fi
if command -v mise >/dev/null; then
  if mise doctor --json 2>/dev/null | grep -Eq '"shims_on_path"[[:space:]]*:[[:space:]]*true'; then
    echo '[OK] mise shims on PATH'
  else
    echo '[WARN] Add eval "$(mise activate bash --shims)" to ~/.bashrc (use zsh and ~/.zshrc for Zsh), then reopen your shell.'
  fi
fi
exit "$errors"
