# Resolve the embedded runtime belonging to the Vagrant on the caller's PATH.
vagrant_embedded() {
  if [ -n "${VAGRANT_EMBEDDED:-}" ]; then
    printf '%s\n' "$VAGRANT_EMBEDDED"
    return
  fi
  executable=$(command -v vagrant) || return 1
  while [ -L "$executable" ]; do
    target=$(readlink "$executable") || return 1
    case $target in
      /*) executable=$target ;;
      *) executable=$(dirname "$executable")/$target ;;
    esac
  done
  (cd -P "$(dirname "$executable")/../embedded" && pwd)
}
