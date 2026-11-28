#!/usr/bin/env bash
# Runs at the start of every Renku session and job built from this repository
# (Renku init-scripts buildpack -> CNB exec.d). It must never block start-up:
# every step is best-effort.
#
# - exports BEAST2_TOOLS (this repository inside the image) and puts its scripts on PATH
# - stores BEAST 2 packages in persistent storage (BEAST2_PACKAGE_DIR)
# - installs the packages listed in beast-packages.txt in the background
set -u

# Where the repository source lives inside the built image.
TOOLS=""
for d in "${CNB_APP_DIR:-}" /workspace/source /workspace; do
  if [ -n "$d" ] && [ -x "$d/scripts/run_beast.sh" ]; then TOOLS="$d"; break; fi
done

MOUNT="${RENKU_MOUNT_DIR:-$HOME}"
PKG_DIR="$MOUNT/.beast/2.7"
mkdir -p "$PKG_DIR" 2>/dev/null || PKG_DIR="$HOME/.beast/2.7"

# CNB exec.d: environment variables are returned as TOML on file descriptor 3.
emit() {
  if { true >&3; } 2>/dev/null; then printf '%s = "%s"\n' "$1" "$2" >&3; fi
}
emit BEAST2_PACKAGE_DIR "$PKG_DIR"
emit JAVA_TOOL_OPTIONS "-Dbeast.user.package.dir=$PKG_DIR ${JAVA_TOOL_OPTIONS:-}"
if [ -n "$TOOLS" ]; then
  emit BEAST2_TOOLS "$TOOLS"
  emit PATH "$TOOLS/scripts:$PATH"
  # Background install so that a slow or offline package server never delays the session.
  # fd 3 is closed in the child so the launcher does not wait for it to finish.
  (
    exec 3>&-
    export BEAST2_TOOLS="$TOOLS" BEAST2_PACKAGE_DIR="$PKG_DIR"
    export JAVA_TOOL_OPTIONS="-Dbeast.user.package.dir=$PKG_DIR ${JAVA_TOOL_OPTIONS:-}"
    nohup "$TOOLS/scripts/install-beast-packages" >>"$PKG_DIR/install.log" 2>&1 &
  ) >/dev/null 2>&1
fi
exit 0
