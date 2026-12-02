#!/usr/bin/env bash
# PreToolUse-Hook (Matcher Bash): blockt Git- und GitHub-Schreibschritte in der Sperrzeit
# Mo–Fr 06:45–19:00 Europe/Berlin. Die Git-Historie soll belegen, dass in der Arbeitszeit
# nichts entsteht. Bewusst ohne Abschaltung. In allen vier Conocto-Repos wortgleich.
# Testhilfe: CONOCTO_JETZT="Mi 10:00" ersetzt die Uhr (Wochentag Mo…So, Uhrzeit HH:MM).

set -uo pipefail

GRUND="Git-Sperrzeit Mo–Fr 06:45–19:00 (Europe/Berlin). Schritt notieren und ab 19:00 \
ausführen, siehe nachtschicht/nacht-regeln.md."

eingabe=$(cat)

if command -v jq >/dev/null 2>&1; then
  befehl=$(printf '%s' "$eingabe" | jq -r '.tool_input.command // empty' 2>/dev/null) || befehl=""
elif command -v python3 >/dev/null 2>&1; then
  befehl=$(printf '%s' "$eingabe" | python3 -c '
import json, sys
try:
    print(json.load(sys.stdin).get("tool_input", {}).get("command", "") or "")
except Exception:
    pass
')
else
  echo "sperrzeit.sh: weder jq noch python3 gefunden – Sperrzeit wird nicht geprüft." >&2
  exit 0
fi
[[ -z "$befehl" ]] && exit 0

if [[ -n "${CONOCTO_JETZT:-}" ]]; then
  tag=${CONOCTO_JETZT%% *}
  uhr=${CONOCTO_JETZT##* }
else
  tage=(So Mo Di Mi Do Fr Sa)
  tag=${tage[$(TZ=Europe/Berlin date +%w)]}
  uhr=$(TZ=Europe/Berlin date +%H:%M)
fi
case "$tag" in Mo | Di | Mi | Do | Fr) ;; *) exit 0 ;; esac
minuten=$((10#${uhr%%:*} * 60 + 10#${uhr##*:}))
if ((minuten < 6 * 60 + 45 || minuten >= 19 * 60)); then
  exit 0
fi

blocken() {
  echo "$GRUND ($1)" >&2
  exit 2
}

pruefe_git() {
  local -a t=("$@")
  local i=0 n=${#t[@]}
  # Globale Optionen vor dem Unterbefehl überspringen (git -C <pfad> push …).
  while ((i < n)) && [[ "${t[i]}" == -* ]]; do
    case "${t[i]}" in -C | -c | --git-dir | --work-tree | --namespace) ((i++)) ;; esac
    ((i++))
  done
  ((i < n)) || return 0
  local unter=${t[i]}
  local -a rest=("${t[@]:i+1}")
  case "$unter" in
    commit | push | pull | merge | rebase | tag | cherry-pick | revert | am)
      blocken "git $unter"
      ;;
    checkout)
      for a in "${rest[@]}"; do
        case "$a" in -b | -B | --orphan) blocken "git checkout $a" ;; esac
      done
      ;;
    switch)
      for a in "${rest[@]}"; do
        case "$a" in -c | -C | --create | --force-create | --orphan) blocken "git switch $a" ;; esac
      done
      ;;
    branch)
      for a in "${rest[@]}"; do
        case "$a" in --list | -l) return 0 ;; esac
      done
      for a in "${rest[@]}"; do
        case "$a" in
          -a | -r | --all | --remotes | --show-current | -v | -vv | --verbose | --no-color) ;;
          *) blocken "git branch $a" ;;
        esac
      done
      ;;
  esac
}

pruefe_gh() {
  local -a t=("$@")
  ((${#t[@]} > 0)) || return 0
  local unter=${t[0]}
  case "$unter" in
    pr | issue | release) blocken "gh $unter" ;;
    api) ;;
    *) return 0 ;;
  esac
  local methode="" feld="" i a
  for ((i = 1; i < ${#t[@]}; i++)); do
    a=${t[i]}
    case "$a" in
      -X | --method) methode=${t[i + 1]:-} ;;
      -X*) methode=${a#-X} ;;
      --method=*) methode=${a#--method=} ;;
      -f | -F | --field | --raw-field | --input | -f=* | -F=* | --field=* | --raw-field=* | \
        --input=*) feld=$a ;;
      -f?* | -F?*) feld=$a ;;
    esac
  done
  methode=${methode^^}
  case "$methode" in
    POST | PUT | PATCH | DELETE) blocken "gh api -X $methode" ;;
    GET | HEAD) return 0 ;;
  esac
  # gh api sendet mit Feldern ohne Methode POST.
  [[ -n "$feld" ]] && blocken "gh api $feld"
  return 0
}

# Zusammengesetzte Befehle in Teile zerlegen: ; & | ( ) ` $( und Zeilenumbrüche.
teile=$(printf '%s' "$befehl" | tr ';&|()`\n' '\n\n\n\n\n\n\n')
while IFS= read -r teil; do
  read -ra worte <<<"$teil" || true
  n=${#worte[@]}
  for ((k = 0; k < n; k++)); do
    w=${worte[k]}
    w=${w#[\"\']}
    w=${w%[\"\']}
    w=${w#\$}
    worte[k]=$w
  done
  for ((k = 0; k < n; k++)); do
    case "${worte[k]}" in
      git | */git) pruefe_git "${worte[@]:k+1}" ;;
      gh | */gh) pruefe_gh "${worte[@]:k+1}" ;;
    esac
  done
done <<<"$teile"

exit 0
