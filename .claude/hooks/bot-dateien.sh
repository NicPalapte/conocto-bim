#!/usr/bin/env bash
# PreToolUse-Hook (Matcher Edit|Write|NotebookEdit): schützt Dateien, die nach dem Merge der
# Bot (.github/workflows/entscheidungen.yml) oder ein Werkzeug schreibt. In allen vier
# Conocto-Repos wortgleich. Repo-eigene Zusatzpfade: .claude/hooks/bot-dateien.repo
# (Zeilen „pfad-präfix|hinweis“, # = Kommentar). Pfade, die es im Repo nicht gibt, stören nicht.
# Schreibwege über Bash fängt der Hook nicht ab; dafür gilt die Regel in CLAUDE.md.

set -uo pipefail

# Ganze Datei geschützt: „pfad|erlaubte Alternative“.
GESCHUETZT=(
  "CHANGELOG.md|Baustein changes/<titel>.md anlegen; den Changelog schreibt der Bot nach dem Merge."
  "tokens/tokens.css|tokens/tokens.json ändern, dann npm run tokens."
  "uv.lock|nur über uv lock oder uv add erzeugen; die Version setzt der Bot nach dem Merge."
  "package-lock.json|nur über npm install erzeugen; die Version setzt der Bot nach dem Merge."
)
# Ganzer Ordner geschützt: „pfad-präfix/|erlaubte Alternative“.
ORDNER=(
  "docs/decisions/|Entscheidungen liegen im Repo NicPalapte/conocto-wissen (PROJ-0001): neue \
Datei Entscheidungen/<PRÄFIX>/neu-<titel>.md dort per eigenem PR, Skill entscheidung-anlegen."
)
# Nur die Versionszeile geschützt.
VERSIONSDATEIEN=(package.json pyproject.toml)
VERSION_HINWEIS="Version setzt der Bot nach dem Merge. Stattdessen Baustein changes/<titel>.md \
mit art: funktion oder art: korrektur anlegen."

eingabe=$(cat)

if command -v jq >/dev/null 2>&1; then
  feld() { printf '%s' "$eingabe" | jq -r "$1 // empty" 2>/dev/null; }
elif command -v python3 >/dev/null 2>&1; then
  feld() {
    printf '%s' "$eingabe" | python3 -c '
import json, sys
try:
    wert = json.load(sys.stdin)
    for teil in sys.argv[1].split(" // ")[0].lstrip(".").split("."):
        wert = wert.get(teil) if isinstance(wert, dict) else None
    if wert is True:
        sys.stdout.write("true")
    elif isinstance(wert, str):
        sys.stdout.write(wert)
except Exception:
    pass
' "$1"
  }
else
  echo "bot-dateien.sh: weder jq noch python3 gefunden – Bot-Dateien werden nicht geprüft." >&2
  exit 0
fi

pfad=$(feld '.tool_input.file_path')
[[ -z "$pfad" ]] && pfad=$(feld '.tool_input.notebook_path')
[[ -z "$pfad" ]] && exit 0

wurzel=${CLAUDE_PROJECT_DIR:-$PWD}
# docs/../CHANGELOG.md und ./CHANGELOG.md auf den echten Pfad bringen.
if command -v python3 >/dev/null 2>&1; then
  [[ "$pfad" == /* ]] || pfad="$wurzel/$pfad"
  pfad=$(python3 -c 'import os, sys; print(os.path.normpath(sys.argv[1]))' "$pfad")
fi
relativ=${pfad#"$wurzel"/}

blocken() {
  echo "Geschützte Datei $relativ: $1" >&2
  exit 2
}

# Im Repo nur ab der Wurzel; ein Pfad außerhalb (absolut geblieben) über das Ende.
trifft() { [[ "$relativ" == "$1" || ("$relativ" == /* && "$relativ" == */"$1") ]]; }

for eintrag in "${GESCHUETZT[@]}"; do
  trifft "${eintrag%%|*}" && blocken "${eintrag#*|}"
done

for eintrag in "${ORDNER[@]}"; do
  ordner=${eintrag%%|*}
  [[ "$relativ" == "$ordner"* || ("$relativ" == /* && "$relativ" == */"$ordner"*) ]] &&
    blocken "${eintrag#*|}"
done

repodatei="$wurzel/.claude/hooks/bot-dateien.repo"
if [[ -f "$repodatei" ]]; then
  while IFS= read -r zeile || [[ -n "$zeile" ]]; do
    [[ -z "${zeile// /}" || "$zeile" == \#* ]] && continue
    praefix=${zeile%%|*}
    [[ -z "$praefix" ]] && continue
    [[ "$relativ" == "$praefix"* ]] && blocken "${zeile#*|}"
  done <"$repodatei"
fi

# Erste Versionszeile eines Textes: "version": "…" (package.json) oder version = "…" (pyproject).
versionszeile() {
  printf '%s\n' "$1" | grep -m1 -E '^[[:space:]]*("version"[[:space:]]*:|version[[:space:]]*=)' |
    sed -E 's/[[:space:],]+$//; s/^[[:space:]]+//'
}

name=${relativ##*/}
for datei in "${VERSIONSDATEIEN[@]}"; do
  [[ "$name" == "$datei" ]] || continue
  alt=$(feld '.tool_input.old_string')
  neu=$(feld '.tool_input.new_string')
  inhalt=$(feld '.tool_input.content')
  if [[ -n "$alt$neu" ]]; then
    # Ersetzung auf den Text der Platte anwenden: fängt auch "0.1.0" → "0.2.0" ohne Schlüssel.
    if [[ -f "$pfad" ]] && platte=$(cat "$pfad") && [[ -n "$alt" && "$platte" == *"$alt"* ]]; then
      if [[ "$(feld '.tool_input.replace_all')" == "true" ]]; then
        danach=${platte//"$alt"/"$neu"}
      else
        danach=${platte/"$alt"/"$neu"}
      fi
      v_alt=$(versionszeile "$platte")
      v_neu=$(versionszeile "$danach")
    else
      v_alt=$(versionszeile "$alt")
      v_neu=$(versionszeile "$neu")
    fi
    [[ "$v_alt" != "$v_neu" ]] && blocken "$VERSION_HINWEIS"
  elif [[ -n "$inhalt" && -f "$pfad" ]]; then
    v_platte=$(versionszeile "$(cat "$pfad")")
    v_neu=$(versionszeile "$inhalt")
    [[ "$v_platte" != "$v_neu" ]] && blocken "$VERSION_HINWEIS"
  fi
done

exit 0
