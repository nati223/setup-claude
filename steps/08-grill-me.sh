#!/usr/bin/env bash
# Step 08: ensure nvm + Node LTS, then add the grill-me and grilling skills (mattpocock/skills) with npx.
# nvm is a shell function, not a binary: it is found by sourcing $NVM_DIR/nvm.sh (the installer also adds
# that line to ~/.bashrc; a script cannot rely on ~/.bashrc, which returns early in non-interactive shells).
# nvm.sh is not safe under `set -u`, so nounset is off while it is sourced.

NVM_VERSION="${NVM_VERSION:-v0.40.3}"
NVM_INSTALL_URL="${NVM_INSTALL_URL:-https://raw.githubusercontent.com/nvm-sh/nvm/$NVM_VERSION/install.sh}"

load_nvm() {
  export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"
  [ -s "$NVM_DIR/nvm.sh" ] || return 1
  set +u
  # shellcheck disable=SC1091
  . "$NVM_DIR/nvm.sh"
  set -u
  type nvm >/dev/null 2>&1
}

ensure_nvm() {
  local tmp
  load_nvm && return 0
  tmp="$(mktemp)"
  if run curl -fsSL --max-time 120 "$NVM_INSTALL_URL" -o "$tmp" && run_net bash "$tmp"; then
    rm -f "$tmp"
    [ "${DRY_RUN:-0}" = 1 ] && return 0
    load_nvm
  else
    rm -f "$tmp"
    return 1
  fi
}

step_run() {
  local d="${CLAUDE_SKILLS_DIR:-$HOME/.claude/skills}"
  if [ -e "$d/grill-me" ] && [ -e "$d/grilling" ]; then
    log "reason: grill-me and grilling already installed"
    return 0
  fi
  ensure_nvm || { log "reason: could not install nvm"; return 1; }
  if [ "${DRY_RUN:-0}" = 1 ]; then
    run nvm install --lts
  else
    # nvm is a shell function, so it cannot go through run_net (timeout needs a binary)
    have node && have npx || { nvm install --lts || { log "reason: nvm install --lts failed"; return 1; }; }
    have npx || { log "reason: npx not found after nvm install"; return 1; }
  fi
  # -g user-level, -y no prompts, -a claude-code links the skills into ~/.claude/skills
  run_net npx -y skills@latest add mattpocock/skills --skill=grill-me --skill=grilling -g -y -a claude-code </dev/null \
    || { log "reason: skills add failed"; return 1; }
  log "reason: grill-me and grilling installed"
}
