#!/usr/bin/env bash
# Prüft sperrzeit.sh und bot-dateien.sh mit Beispiel-JSON, ohne auf die Uhr zu warten.
# Aufruf aus jedem Ordner: bash .claude/hooks/test_hooks.sh – Exit 0, wenn alle Fälle stimmen.
# In allen vier Conocto-Repos wortgleich.

set -uo pipefail

HOOKS=$(cd "$(dirname "$0")" && pwd)
fehler=0
faelle=0

json_bash() {
  python3 -c 'import json, sys; print(json.dumps({"tool_name": "Bash",
    "tool_input": {"command": sys.argv[1]}}))' "$1"
}

# erwarte <Exit-Code> <Beschreibung> <Befehl …> – Hook-JSON kommt über stdin.
erwarte() {
  local soll=$1 text=${2//$'\n'/ ⏎ }
  shift 2
  local ist
  "$@" >/dev/null 2>&1
  ist=$?
  faelle=$((faelle + 1))
  if [[ "$ist" == "$soll" ]]; then
    printf 'ok      %-8s %s\n' "$([[ $soll == 2 ]] && echo gesperrt || echo erlaubt)" "$text"
  else
    printf 'FEHLER  erwartet %s, bekommen %s: %s\n' "$soll" "$ist" "$text"
    fehler=$((fehler + 1))
  fi
}

sperr() {
  local jetzt=$1 befehl=$2
  json_bash "$befehl" | CONOCTO_JETZT="$jetzt" "$HOOKS/sperrzeit.sh" --testuhr
}

pruefe_sperr() {
  local soll=$1 jetzt=$2 befehl=$3
  erwarte "$soll" "[$jetzt] $befehl" sperr "$jetzt" "$befehl"
}

echo "== sperrzeit.sh: Uhrzeit =="
pruefe_sperr 0 "Mi 06:44" "git commit -m x"
pruefe_sperr 2 "Mi 06:45" "git commit -m x"
pruefe_sperr 2 "Mi 18:59" "git commit -m x"
pruefe_sperr 0 "Mi 19:00" "git commit -m x"
pruefe_sperr 2 "Mo 10:00" "git push"
pruefe_sperr 2 "Fr 12:00" "git push"
pruefe_sperr 0 "Sa 10:00" "git push"
pruefe_sperr 0 "So 10:00" "git push"
pruefe_sperr 0 "Do 23:30" "git push -u origin main"
pruefe_sperr 2 "Mi 8:5x" "git status"
pruefe_sperr 2 "Xy 10:00" "git status"
erwarte 2 "[Mi 10:00 ohne --testuhr] Testuhr wirkt nicht: echte Uhr zählt" \
  bash -c "[[ \$(TZ=Europe/Berlin date +%u) -le 5 && 10#\$(TZ=Europe/Berlin date +%H%M) -ge 645 \
    && 10#\$(TZ=Europe/Berlin date +%H%M) -lt 1900 ]] && exit 2
    printf '%s' '{\"tool_input\":{\"command\":\"git push\"}}' |
    CONOCTO_JETZT='Mi 10:00' '$HOOKS/sperrzeit.sh' || exit 9; exit 2"

echo "== sperrzeit.sh: gesperrte Befehle (Mi 10:00) =="
for b in "git commit -am x" "git push -u origin feat" "git pull" "git merge main" \
  "git rebase main" "git tag v1" "git cherry-pick abc" "git revert abc" "git am x.patch" \
  "git checkout -b neu" "git checkout -B neu" "git switch -c neu" "git switch -C neu" \
  "git branch neu" "git branch -D alt" "git -C /tmp/repo push" "/usr/bin/git push" \
  "gh pr create --title x" "gh pr comment 5 --body /preview" "gh issue list" \
  "gh release create v1" "gh api -X POST repos/o/r/issues" "gh api --method PATCH x" \
  "gh api -XDELETE x" "gh api --method=PUT x" "gh api repos/o/r/issues -f title=x" \
  "gh api repos/o/r/issues -F n=1" "gh api x --input body.json" "gh api x --raw-field a=b" \
  "gh api -X=POST x" "gh -R o/r pr create" "gh workflow run x.yml" "gh run rerun 1" \
  "gh repo edit --visibility public" "gh secret set X" "gh label create x" \
  "git checkout -bneu" "git switch --create=neu" "git tag -a v1 -m x" "git tag -d v1" \
  "git branch -m alt neu" "git branch --set-upstream-to=origin/x" "\\git push" \
  "git push>/dev/null" "git push 2>&1" 'git -C "/tmp/my repo" push' \
  'git -c user.name="A B" commit -m x' "sudo git push" "GIT_DIR=x git push" \
  "xargs git push" "if true; then git push; fi" 'for b in a; do git branch -D $b; done' \
  "until true; do git push; done" "{ git push; }" "! git commit -m x" 'eval "git push"' \
  "timeout 30s git push" "sudo -u nico git push" "env -u X git push" 'sh -e -c "git push"' \
  'bash -ec "git push"' "git -c alias.ci=commit ci -m x" "git worktree add -b neu ../x" \
  "git worktree add ../x" "git commit-tree abc" "git update-ref refs/heads/x abc" \
  "git notes add -m x" "git stash" "git checkout -fb neu" "git filter-branch x" \
  "bash -o pipefail -c 'git push'" "git submodule foreach 'git push'" "git branch --abbrev neu" \
  "git branch --column neu" "git fetch origin main:main" "find . -exec git push \\;" \
  "git status  # user's view
git push" "# geht's los
git push"; do
  pruefe_sperr 2 "Mi 10:00" "$b"
done

echo "== sperrzeit.sh: zusammengesetzte Befehle (Mi 10:00) =="
for b in "cd repo && git push" "ls; git commit -m x" "echo a | git am" "(cd repo; git push)" \
  'bash -c "git push"' 'x=$(git commit -m y)' "true || git push" "git status
git push" 'x="$(git push)"' 'echo "`git push`"' 'bash -c "cd x && git push"' \
  "gh api repos/o/r/issues \\
  -X POST \\
  -f title=x" "git -C /tmp \\
  push" "bash <<EOF
git push
EOF" "sh <<'EOF'
git push
EOF" 'echo "a <<EOF"
git push' 'grep -n "<<EOF" x
git push' "cat <<EOF
git push" "cat <<EOF >x
\$(git push)
EOF" "cat <<'EOF' >x
Text
EOF
git push"; do
  pruefe_sperr 2 "Mi 10:00" "$b"
done

echo "== sperrzeit.sh: erlaubte Befehle (Mi 10:00) =="
for b in "git status" "git diff main" "git log --oneline" "git show HEAD" "git fetch origin" \
  "git ls-files" "git blame x.py" "git stash list" "git branch" "git branch -a" "git branch -r" \
  "git branch --list 'claude/*'" "git branch --show-current" "git checkout main" \
  "git switch main" "gh api repos/o/r/pulls" "gh api -X GET search/code -f q=x" \
  "gh api --method GET search/issues -f q=y" "cd repo && git status" "uv run pytest" \
  "ls -la" 'grep -rn "git push" docs/' 'echo "gh pr create"' "git tag" "git tag -l" \
  "git tag --list 'v*'" "git tag --contains abc" "git branch --contains abc" \
  "git branch --merged main" "git branch --no-merged" "git branch --sort=-committerdate" \
  "git branch --format='%(refname)'" "git branch -vv" "gh auth status" "gh run view 1" \
  "gh run list" "gh repo view o/r" "gh search prs x" "gh -R o/r run list" \
  "git stash list" "git worktree list" "git add -A" "git restore x.py" "git checkout -- x.py" \
  "git checkout -p" "git rev-parse HEAD" "git remote -v" \
  "if git diff --quiet; then echo ok; fi" "timeout 30 uv run pytest" "git fetch origin main" \
  "git submodule status" "grep '\$(git push)' docs/x.md" "echo 'Run \`git push\` later'" \
  "# git push erst heute Abend" \
  "cat <<'EOF'
Text über git push
EOF" "cat > pr.md <<'EOF'
Mit \`gh pr create\` und \$(git push) als Text
EOF"; do
  pruefe_sperr 0 "Mi 10:00" "$b"
done

echo "== sperrzeit.sh: GitHub Actions (CI-Bots ausgenommen) =="
runner=$(mktemp -d)
erwarte 0 "[Mi 10:00] gh pr comment im Actions-Runner" env GITHUB_ACTIONS=true GITHUB_RUN_ID=42 \
  GITHUB_WORKSPACE=/w RUNNER_TEMP="$runner" bash -c "$(declare -f json_bash); json_bash \
  'gh pr comment 1 --body x' | CONOCTO_JETZT='Mi 10:00' '$HOOKS/sperrzeit.sh' --testuhr"
erwarte 2 "[Mi 10:00] nur GITHUB_ACTIONS=true reicht nicht" env GITHUB_ACTIONS=true \
  bash -c "$(declare -f json_bash); json_bash 'git push' |
  CONOCTO_JETZT='Mi 10:00' '$HOOKS/sperrzeit.sh' --testuhr"
rm -rf "$runner"

echo "== ohne jq (Python-Ersatz) =="
ohne_jq=$(mktemp -d)
for werkzeug in bash cat date tr python3 grep sed mktemp; do
  ziel=$(command -v "$werkzeug") && ln -s "$ziel" "$ohne_jq/$werkzeug"
done
erwarte 2 "[Mi 10:00] git push, ohne jq" \
  env PATH="$ohne_jq" CONOCTO_JETZT="Mi 10:00" bash -c \
  "printf '%s' '{\"tool_input\":{\"command\":\"git push\"}}' | '$HOOKS/sperrzeit.sh' --testuhr"
erwarte 2 "Write CHANGELOG.md, ohne jq" \
  env PATH="$ohne_jq" bash -c \
  "printf '%s' '{\"tool_input\":{\"file_path\":\"CHANGELOG.md\"}}' | '$HOOKS/bot-dateien.sh'"
rm -rf "$ohne_jq"

echo "== bot-dateien.sh =="
wurzel=$(mktemp -d)
printf '{\n  "name": "x",\n  "version": "1.2.3",\n  "private": true\n}\n' >"$wurzel/package.json"
printf '[project]\nname = "x"\nversion = "0.2.0"\n' >"$wurzel/pyproject.toml"

bot() {
  python3 -c 'import json, sys; print(json.dumps({"tool_name": sys.argv[1],
    "tool_input": json.loads(sys.argv[2])}))' "$1" "$2" |
    CLAUDE_PROJECT_DIR="$wurzel" "$HOOKS/bot-dateien.sh"
}

pruefe_bot() {
  local soll=$1 text=$2 werkzeug=$3 eingabe=$4
  erwarte "$soll" "$text" bot "$werkzeug" "$eingabe"
}

w=$wurzel
pruefe_bot 2 "Write CHANGELOG.md" Write "{\"file_path\":\"$w/CHANGELOG.md\",\"content\":\"x\"}"
pruefe_bot 2 "Edit docs/decisions/README.md" Edit \
  "{\"file_path\":\"$w/docs/decisions/README.md\",\"old_string\":\"a\",\"new_string\":\"b\"}"
pruefe_bot 2 "Edit tokens/tokens.css" Edit \
  "{\"file_path\":\"$w/tokens/tokens.css\",\"old_string\":\"a\",\"new_string\":\"b\"}"
pruefe_bot 2 "Edit CHANGELOG.md, relativer Pfad" Edit \
  "{\"file_path\":\"CHANGELOG.md\",\"old_string\":\"a\",\"new_string\":\"b\"}"
pruefe_bot 2 "Write docs/decisions/neu-x.md (Vault)" Write \
  "{\"file_path\":\"$w/docs/decisions/neu-x.md\",\"content\":\"# NEU – x\"}"
pruefe_bot 2 "Write docs/decisions/ in Unterordner" Write \
  "{\"file_path\":\"$w/docs/decisions/0007-x/bild.png\",\"content\":\"x\"}"
pruefe_bot 0 "Write docs/decisions-alt.md (anderer Name)" Write \
  "{\"file_path\":\"$w/docs/decisions-alt.md\",\"content\":\"x\"}"
pruefe_bot 0 "Write changes/x.md" Write "{\"file_path\":\"$w/changes/x.md\",\"content\":\"x\"}"
pruefe_bot 2 "Write docs/../CHANGELOG.md" Write \
  "{\"file_path\":\"$w/docs/../CHANGELOG.md\",\"content\":\"x\"}"
pruefe_bot 2 "Edit uv.lock" Edit \
  "{\"file_path\":\"$w/uv.lock\",\"old_string\":\"a\",\"new_string\":\"b\"}"
pruefe_bot 0 "Write CHANGELOG.md in Unterordner (nicht vom Bot)" Write \
  "{\"file_path\":\"$w/tests/fixtures/CHANGELOG.md\",\"content\":\"x\"}"
pruefe_bot 0 "Write tokens/tokens.json" Write \
  "{\"file_path\":\"$w/tokens/tokens.json\",\"content\":\"{}\"}"
pruefe_bot 2 "Edit package.json: Version geändert" Edit \
  "{\"file_path\":\"$w/package.json\",\"old_string\":\"\\\"version\\\": \\\"1.2.3\\\"\",
  \"new_string\":\"\\\"version\\\": \\\"1.3.0\\\"\"}"
pruefe_bot 0 "Edit package.json: Version nur als Kontext" Edit \
  "{\"file_path\":\"$w/package.json\",
  \"old_string\":\"\\\"version\\\": \\\"1.2.3\\\",\\n  \\\"private\\\": true\",
  \"new_string\":\"\\\"version\\\": \\\"1.2.3\\\",\\n  \\\"private\\\": false\"}"
pruefe_bot 2 "Edit package.json: nur Versionswert ohne Schlüssel" Edit \
  "{\"file_path\":\"$w/package.json\",\"old_string\":\"\\\"1.2.3\\\"\",
  \"new_string\":\"\\\"1.3.0\\\"\"}"
pruefe_bot 2 "Edit pyproject.toml: nur Versionswert ohne Schlüssel" Edit \
  "{\"file_path\":\"$w/pyproject.toml\",\"old_string\":\"0.2.0\",\"new_string\":\"0.3.0\"}"
pruefe_bot 0 "Edit package.json: andere Zeile" Edit \
  "{\"file_path\":\"$w/package.json\",\"old_string\":\"\\\"name\\\": \\\"x\\\"\",
  \"new_string\":\"\\\"name\\\": \\\"y\\\"\"}"
pruefe_bot 2 "Edit pyproject.toml: Version geändert" Edit \
  "{\"file_path\":\"$w/pyproject.toml\",\"old_string\":\"version = \\\"0.2.0\\\"\",
  \"new_string\":\"version = \\\"0.3.0\\\"\"}"
pruefe_bot 2 "Write pyproject.toml: neue Version" Write \
  "{\"file_path\":\"$w/pyproject.toml\",
  \"content\":\"[project]\\nname = \\\"x\\\"\\nversion = \\\"9.9.9\\\"\\n\"}"
pruefe_bot 0 "Write pyproject.toml: Version gleich" Write \
  "{\"file_path\":\"$w/pyproject.toml\",
  \"content\":\"[project]\\nname = \\\"y\\\"\\nversion = \\\"0.2.0\\\"\\n\"}"
pruefe_bot 0 "Write package.json: neue Datei" Write \
  "{\"file_path\":\"$w/sub/package.json\",\"content\":\"{\\\"version\\\": \\\"0.1.0\\\"}\"}"
pruefe_bot 2 "NotebookEdit CHANGELOG.md" NotebookEdit \
  "{\"notebook_path\":\"$w/CHANGELOG.md\",\"new_source\":\"x\"}"

mkdir -p "$wurzel/.claude/hooks"
printf '# Testdatei\nsrc/core/|in packages/core ändern, dann sync\n' \
  >"$wurzel/.claude/hooks/bot-dateien.repo"
pruefe_bot 2 "Repo-Zusatz: src/core/ (bot-dateien.repo)" Write \
  "{\"file_path\":\"$w/src/core/parser.ts\",\"content\":\"x\"}"
pruefe_bot 0 "Repo-Zusatz: src/model/ frei" Write \
  "{\"file_path\":\"$w/src/model/x.ts\",\"content\":\"x\"}"
printf '|leeres Präfix sperrt nichts\n' >>"$wurzel/.claude/hooks/bot-dateien.repo"
pruefe_bot 0 "Repo-Zusatz: leeres Präfix wird übersprungen" Write \
  "{\"file_path\":\"$w/src/model/y.ts\",\"content\":\"x\"}"
rm -rf "$wurzel"

echo
echo "$faelle Fälle, $fehler Fehler"
((fehler == 0))
