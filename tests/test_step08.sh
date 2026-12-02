#!/usr/bin/env bash
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
source "$REPO_DIR/lib/common.sh"
# shellcheck disable=SC1090
step() { ( source "$REPO_DIR/steps/$1.sh"; step_run ) 2>&1; }
setup() { make_sandbox; make_min_path; unset NVM_DIR; export CLAUDE_SKILLS_DIR="$HOME/.claude/skills"; }

# skills already there: nothing runs
setup; mkdir -p "$CLAUDE_SKILLS_DIR/grill-me" "$CLAUDE_SKILLS_DIR/grilling"
out=$(step 08-grill-me); rc=$?
assert_eq 0 "$rc" "08: already installed: ok"
assert_contains "$out" "already installed" "08: already installed: logged"

# nvm present, node+npx present: only npx runs
setup; mkdir -p "$HOME/.nvm"; printf 'nvm() { echo "nvm $*" >> "$FAKE_LOG"; }\n' > "$HOME/.nvm/nvm.sh"
fake_cmd node; fake_cmd npx
out=$(step 08-grill-me); rc=$?
assert_eq 0 "$rc" "08: nvm present: ok"
assert_contains "$(cat "$FAKE_LOG")" "npx -y skills@latest add mattpocock/skills --skill=grill-me --skill=grilling" "08: runs npx skills add"
assert_eq 0 "$(grep -c '^nvm' "$FAKE_LOG")" "08: node present: no nvm install"

# nvm present, no node: nvm install --lts runs, then npx
setup; mkdir -p "$HOME/.nvm"
printf 'nvm() { echo "nvm $*" >> "$FAKE_LOG"; printf "#!/bin/bash\\necho \\"npx \\$*\\" >> \\"\\$FAKE_LOG\\"\\n" > "$SANDBOX/fake/npx"; printf "#!/bin/bash\\n" > "$SANDBOX/fake/node"; chmod +x "$SANDBOX/fake/npx" "$SANDBOX/fake/node"; }\n' > "$HOME/.nvm/nvm.sh"
out=$(step 08-grill-me); rc=$?
assert_eq 0 "$rc" "08: no node: ok"
assert_contains "$(cat "$FAKE_LOG")" "nvm install --lts" "08: nvm install --lts"
assert_contains "$(cat "$FAKE_LOG")" "npx -y skills@latest add" "08: npx runs after node install"

# nvm missing: installer downloaded and run
setup
cat > "$SANDBOX/nvminst.sh" <<'INST'
mkdir -p "$HOME/.nvm"
printf 'nvm() { echo "nvm $*" >> "$FAKE_LOG"; printf "#!/bin/bash\\n" > "$SANDBOX/fake/node"; printf "#!/bin/bash\\necho \\"npx \\$*\\" >> \\"\\$FAKE_LOG\\"\\n" > "$SANDBOX/fake/npx"; chmod +x "$SANDBOX/fake/node" "$SANDBOX/fake/npx"; }\n' > "$HOME/.nvm/nvm.sh"
INST
export NVM_INSTALL_URL="file://$SANDBOX/nvminst.sh"
out=$(step 08-grill-me); rc=$?
assert_eq 0 "$rc" "08: nvm missing: installer used"
assert_contains "$(cat "$FAKE_LOG")" "nvm install --lts" "08: nvm missing: node installed"
unset NVM_INSTALL_URL

# nvm installer fails
setup; export NVM_INSTALL_URL="file:///nonexistent"
out=$(step 08-grill-me); rc=$?
assert_eq 1 "$rc" "08: nvm installer fails: FAILED"
assert_contains "$out" "could not install nvm" "08: reason names nvm"
unset NVM_INSTALL_URL

setup; out=$(DRY_RUN=1 step 08-grill-me); rc=$?
assert_eq 0 "$rc" "08: dry-run ok"
finish
