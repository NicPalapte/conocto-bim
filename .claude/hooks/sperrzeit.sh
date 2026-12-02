#!/usr/bin/env bash
# PreToolUse-Hook (Matcher Bash): blockt Git- und GitHub-Schreibschritte in der Sperrzeit
# Mo–Fr 06:45–19:00 Europe/Berlin. Die Git-Historie soll belegen, dass in der Arbeitszeit
# nichts entsteht. Bewusst ohne Abschaltung. In allen vier Conocto-Repos wortgleich.
# Läuft mit bash ≥ 3.2 (macOS). Testuhr nur für test_hooks.sh: Aufruf mit Argument --testuhr,
# dann ersetzt CONOCTO_JETZT="Mi 10:00" die Uhr. Ohne das Argument zählt nur die echte Uhr.

set -uo pipefail

GRUND="Git-Sperrzeit Mo–Fr 06:45–19:00 (Europe/Berlin). Schritt notieren und ab 19:00 \
ausführen, siehe nachtschicht/nacht-regeln.md."

blocken() {
  echo "$GRUND ($1)" >&2
  exit 2
}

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

if [[ "${1:-}" == "--testuhr" && -n "${CONOCTO_JETZT:-}" ]]; then
  tag=${CONOCTO_JETZT%% *}
  uhr=${CONOCTO_JETZT##* }
else
  tage=(So Mo Di Mi Do Fr Sa)
  tag=${tage[$(TZ=Europe/Berlin date +%w)]}
  uhr=$(TZ=Europe/Berlin date +%H:%M)
fi
case "$tag" in
  Sa | So) exit 0 ;;
  Mo | Di | Mi | Do | Fr) ;;
  *) blocken "Wochentag unlesbar: $tag" ;;
esac
[[ "$uhr" =~ ^[0-9]{1,2}:[0-9]{2}$ ]] || blocken "Uhrzeit unlesbar: $uhr"
minuten=$((10#${uhr%%:*} * 60 + 10#${uhr##*:}))
if ((minuten < 6 * 60 + 45 || minuten >= 19 * 60)); then
  exit 0
fi

# Optionen von git branch/tag, deren Wert als eigenes Wort folgt.
WERT_OPTIONEN=" --contains --no-contains --merged --no-merged --points-at --sort --format \
--column --abbrev "

pruefe_git() {
  local -a t=("$@")
  local i=0 n=${#t[@]}
  # Globale Optionen vor dem Unterbefehl überspringen (git -C <pfad> push …).
  while ((i < n)) && [[ "${t[i]}" == -* ]]; do
    case "${t[i]}" in -C | -c | --git-dir | --work-tree | --namespace) i=$((i + 1)) ;; esac
    i=$((i + 1))
  done
  ((i < n)) || return 0
  local unter=${t[i]} a j
  local -a rest=()
  ((i + 1 < n)) && rest=("${t[@]:i+1}")
  case "$unter" in
    commit | push | pull | merge | rebase | cherry-pick | revert | am)
      blocken "git $unter"
      ;;
    checkout)
      for a in ${rest[@]+"${rest[@]}"}; do
        case "$a" in -b* | -B* | --orphan*) blocken "git checkout $a" ;; esac
      done
      ;;
    switch)
      for a in ${rest[@]+"${rest[@]}"}; do
        case "$a" in
          -c* | -C* | --create* | --force-create* | --orphan*) blocken "git switch $a" ;;
        esac
      done
      ;;
    branch | tag)
      # Schreibender Schalter ⇒ sperren; Listenmodus ⇒ erlauben; sonst ist ein Name = anlegen.
      for a in ${rest[@]+"${rest[@]}"}; do
        case "$unter $a" in
          "branch -d"* | "branch -D"* | "branch -m"* | "branch -M"* | "branch -c"* | \
            "branch -C"* | "branch -f"* | "branch -u"* | "branch --delete"* | "branch --move"* | \
            "branch --copy"* | "branch --force"* | "branch --track"* | \
            "branch --set-upstream-to"* | "branch --unset-upstream"* | \
            "branch --edit-description"* | "branch --create-reflog"* | \
            "tag -a"* | "tag -s"* | "tag -u"* | "tag -f"* | "tag -d"* | "tag -m"* | "tag -F"* | \
            "tag --annotate"* | "tag --sign"* | "tag --local-user"* | "tag --force"* | \
            "tag --delete"* | "tag --message"* | "tag --file"* | "tag --create-reflog"*)
            blocken "git $unter $a"
            ;;
        esac
      done
      for a in ${rest[@]+"${rest[@]}"}; do
        case "$a" in
          -l | --list | --contains* | --no-contains* | --merged* | --no-merged* | --points-at*)
            return 0
            ;;
        esac
      done
      for ((j = 0; j < ${#rest[@]}; j++)); do
        a=${rest[j]}
        if [[ "$WERT_OPTIONEN" == *" $a "* ]]; then
          j=$((j + 1))
        elif [[ "$a" != -* ]]; then
          blocken "git $unter $a"
        fi
      done
      ;;
  esac
  return 0
}

pruefe_gh() {
  local -a t=("$@")
  local i=0 n=${#t[@]}
  # Globale Optionen vor dem Unterbefehl überspringen (gh -R o/r pr create …).
  while ((i < n)) && [[ "${t[i]}" == -* ]]; do
    case "${t[i]}" in -R | --repo | --hostname) i=$((i + 1)) ;; esac
    i=$((i + 1))
  done
  ((i < n)) || return 0
  local unter=${t[i]} zweit=${t[i + 1]:-}
  # Erlaubtliste: nur lesende Unterbefehle. Alles andere (pr, issue, release, workflow run,
  # repo edit, secret set …) ist gesperrt.
  case "$unter $zweit" in
    "api "*) ;;
    "auth status"* | "status "* | "search "* | "help "* | "version "* | "--version "*) return 0 ;;
    "run list"* | "run view"* | "run watch"* | "run download"*) return 0 ;;
    "repo view"* | "repo list"* | "repo clone"* | "workflow list"* | "workflow view"*) return 0 ;;
    "label list"* | "secret list"* | "variable list"* | "cache list"* | "gist list"*) return 0 ;;
    "gist view"* | "ruleset list"* | "ruleset view"* | "extension list"*) return 0 ;;
    *) blocken "gh $unter $zweit" ;;
  esac
  local methode="" feld="" a
  for ((i = i + 1; i < n; i++)); do
    a=${t[i]}
    case "$a" in
      -X | --method) methode=${t[i + 1]:-} ;;
      --method=*) methode=${a#--method=} ;;
      -X*) methode=${a#-X} ;;
      -f | -F | --field | --raw-field | --input | --field=* | --raw-field=* | --input=*) feld=$a ;;
      -f?* | -F?*) feld=$a ;;
    esac
  done
  methode=$(printf '%s' "${methode#=}" | tr '[:lower:]' '[:upper:]')
  case "$methode" in
    GET | HEAD) return 0 ;;
    "") ;;
    *) blocken "gh api -X $methode" ;;
  esac
  # gh api sendet mit Feldern ohne Methode POST.
  [[ -n "$feld" ]] && blocken "gh api $feld"
  return 0
}

# Prüft eine Wortliste ab ihrem Befehlsanfang. Vorangestellte Variablen (A=b) und Hüllen wie
# sudo, env, xargs werden übersprungen; bash/sh/zsh -c "<befehl>" wird selbst geprüft.
# Nur der Befehlsanfang zählt, damit `grep "git push" docs/` nicht blockt.
pruefe_worte() {
  local -a w=("$@")
  local n=${#w[@]} k=0
  while ((k < n)); do
    case "${w[k]}" in
      bash | sh | zsh | */bash | */sh | */zsh)
        if [[ "${w[k + 1]:-}" == -*c* && $((k + 2)) -lt $n ]]; then
          pruefe_befehl "${w[k + 2]}"
          return 0
        fi
        k=$((k + 1))
        ;;
      [A-Za-z_]*=* | sudo | env | command | exec | time | nohup | xargs | nice | timeout | \
        -* | [0-9] | [0-9][0-9] | [0-9][0-9][0-9])
        k=$((k + 1))
        ;;
      git | */git)
        if ((k + 1 < n)); then pruefe_git "${w[@]:k+1}"; fi
        return 0
        ;;
      gh | */gh)
        if ((k + 1 < n)); then pruefe_gh "${w[@]:k+1}"; else pruefe_gh; fi
        return 0
        ;;
      *) return 0 ;;
    esac
  done
}

# Zerlegt einen Befehl wie die Shell: Wörter mit Anführungszeichen und Backslash; Teile an
# ; & | ( ) < > ` und Zeilenumbruch. Ein $(…) oder `…` in einem Wort wird zusätzlich geprüft.
pruefe_befehl() {
  local s=$1 len=${#1} p=0 c wort="" hat_wort=0 quote=""
  local -a worte=()
  s=${s//$'\\\n'/}
  len=${#s}
  while ((p < len)); do
    c=${s:p:1}
    if [[ -n "$quote" ]]; then
      if [[ "$c" == "$quote" ]]; then
        quote=""
      elif [[ "$quote" == '"' && "$c" == "\\" ]]; then
        p=$((p + 1))
        wort+=${s:p:1}
      else
        wort+=$c
      fi
    else
      case "$c" in
        "'" | '"')
          quote=$c
          hat_wort=1
          ;;
        "\\")
          p=$((p + 1))
          wort+=${s:p:1}
          hat_wort=1
          ;;
        " " | $'\t')
          if ((hat_wort)); then worte+=("$wort"); fi
          wort=""
          hat_wort=0
          ;;
        ";" | "&" | "|" | "(" | ")" | "<" | ">" | '`' | $'\n')
          if ((hat_wort)); then worte+=("$wort"); fi
          if ((${#worte[@]})); then pruefe_worte "${worte[@]}"; fi
          worte=()
          wort=""
          hat_wort=0
          ;;
        *)
          wort+=$c
          hat_wort=1
          ;;
      esac
    fi
    p=$((p + 1))
  done
  if ((hat_wort)); then worte+=("$wort"); fi
  if ((${#worte[@]})); then pruefe_worte "${worte[@]}"; fi
  pruefe_ersetzungen "$s"
  return 0
}

# Befehlsersetzung in Anführungszeichen oder Heredoc: x="$(git push)" bzw. "`git push`".
pruefe_ersetzungen() {
  local s=$1 rest=$1 innen
  while [[ "$rest" == *'$('* ]]; do
    rest=${rest#*'$('}
    innen=${rest%%')'*}
    pruefe_befehl "$innen"
  done
  rest=$s
  while [[ "$rest" == *'`'*'`'* ]]; do
    rest=${rest#*'`'}
    innen=${rest%%'`'*}
    rest=${rest#*'`'}
    pruefe_befehl "$innen"
  done
  return 0
}

# Heredoc-Inhalte sind Text, keine Befehle: herausnehmen. Ist das Ende-Wort nicht in
# Anführungszeichen, führt die Shell darin $(…) und `…` aus; die werden weiter geprüft.
HEREDOC='(^|[^<])<<-?[[:space:]]*(["'"'"']?)([A-Za-z_][A-Za-z0-9_]*)'
haupt=""
ende=""
roh=0
while IFS= read -r zeile || [[ -n "$zeile" ]]; do
  if [[ -n "$ende" ]]; then
    if [[ "${zeile#"${zeile%%[!$'\t']*}"}" == "$ende" ]]; then
      ende=""
    elif ((!roh)); then
      pruefe_ersetzungen "$zeile"
    fi
    continue
  fi
  haupt+=$zeile$'\n'
  if [[ "$zeile" =~ $HEREDOC ]]; then
    ende=${BASH_REMATCH[3]}
    roh=0
    [[ -n "${BASH_REMATCH[2]}" ]] && roh=1
  fi
done <<<"$befehl"

pruefe_befehl "$haupt"
exit 0
