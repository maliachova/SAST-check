#!/usr/bin/env bash
# Helper for System Checks (per commit) test cases C1-C18.
# Usage: sc-tests/sc.sh <command> [args]     (run from repo root, Git Bash)
#
# Env:  PROD_BRANCH (default main)  STAGING_BRANCH (default develop)
#       PUSH=1  push after each commit (default: commit only, nothing leaves your machine)
set -euo pipefail
PROD="${PROD_BRANCH:-main}"; STAGING="${STAGING_BRANCH:-develop}"
PROBE=src/sc-probe.js            # the "switch": present = N extra violations, absent = none
MULTI=src/sc-multi/probe.py      # second language -> second analysis (C15)
NOOP=sc-tests/noop.log

die(){ echo "ERROR: $*" >&2; exit 1; }
clean(){ [ -z "$(git status --porcelain)" ] || die "working tree not clean"; }
co(){ git checkout "$1" 2>/dev/null || git checkout -b "$1"; }
finish(){ [ "${PUSH:-0}" = 1 ] && git push -u origin HEAD || echo "(committed locally; push with: git push -u origin HEAD)"; }

gen_probe(){ # N distinct SAST violations (eval + md5 + hardcoded secret per block)
  local n="${1:-10}"; : > "$PROBE"; echo "const crypto = require('crypto');" >> "$PROBE"
  for i in $(seq 1 "$n"); do cat >> "$PROBE" <<JS
function probe$i(input) {
    eval(input);                                              // code injection
    const h = crypto.createHash('md5').update(input).digest('hex'); // weak hash
    const password$i = 'P@ssw0rd-$i';                         // hardcoded credential
    return h + password$i;
}
JS
  done; echo "module.exports = {};" >> "$PROBE"
}

cmd_break(){ clean; gen_probe "${1:-10}"; git add "$PROBE"; git commit -qm "${MSG:-sc-test: add probe violations}"; finish; }
cmd_fix(){   clean; [ -f "$PROBE" ] || die "no probe present"; git rm -q "$PROBE"; git commit -qm "${MSG:-sc-test: remove probe violations}"; finish; }
cmd_noop(){  clean; echo "noop $(date -u +%FT%TZ)" >> "$NOOP"; git add "$NOOP"; git commit -qm "${MSG:-sc-test: neutral commit}"; finish; }
cmd_multi(){ clean; mkdir -p src/sc-multi
  printf 'import os, hashlib\nPASSWORD = "hunter2"\ndef run(x):\n    eval(x)\n    return hashlib.md5(x.encode()).hexdigest()\n' > "$MULTI"
  git add "$MULTI"; git commit -qm "${MSG:-sc-test: add python probe (2nd analysis)}"; finish; }
cmd_branch(){ clean; co "$1"; echo "on $(git branch --show-current)"; }
cmd_special(){ # C18: hostile commit message, then a violation-bearing commit
  clean; gen_probe 10; git add "$PROBE"
  git commit -q -F - <<'MSG'
sc-test: "quotes" 'single' <b>bold</b> & <script>alert(1)</script> **md** _it_ `code` [x](http://e.com) *

second line after a blank line
third line with \n literal, emoji 🚨 and unicode ünïcödé
MSG
  finish; }
cmd_state(){ echo "branch: $(git branch --show-current)"; [ -f "$PROBE" ] && echo "probe: PRESENT ($(grep -c '^function probe' $PROBE) blocks, ~$(( $(grep -c '^function probe' $PROBE) * 3 )) violations)" || echo "probe: absent"; }

c="${1:-}"; shift || true
case "$c" in
  break|fix|noop|multi|branch|special|state) "cmd_$c" "$@";;
  *) sed -n '2,8p' "$0"; echo "commands: break [N] | fix | noop | multi | special | branch <name> | state";;
esac
