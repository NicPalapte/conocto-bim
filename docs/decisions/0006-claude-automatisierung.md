# BIM-0006 – Claude hält Sperrzeit und Bot-Regeln technisch ein

- Status: akzeptiert
- Datum: 2026-12-02
- Anlass: Nico, 02.12.2026: Empfehlungen zur Claude-Einrichtung „gerne aufsetzen“. Gleiche
  Einrichtung in allen vier Repos (Kern, Doc, BIM, Designsystem).

## Ergebnis
- Claude kann in der Arbeitszeit (Mo–Fr 06:45–19:00 Berlin) nichts mehr auf GitHub schreiben:
  kein Commit, Push, Branch, PR. Lesen geht weiter. Am Wochenende ist alles frei.
- Claude kann Dateien nicht mehr von Hand ändern, die der Bot nach dem Merge pflegt
  (`CHANGELOG.md`, Tabelle in `docs/decisions/README.md`, Version in `package.json`,
  `package-lock.json`).
- Nur in BIM: Claude kann `src/core/` nicht direkt ändern. Das ist eine Kopie aus Conocto Doc.
  Änderung dort in `packages/core`, dann `node scripts/sync-core.mjs <Pfad>`.
- Neue Entscheidungen legt Claude über den Skill `entscheidung-anlegen` an, immer gleich.
- Claude schlägt die Doku von That Open und `web-ifc` aktuell über context7 nach, statt aus
  dem Gedächtnis zu raten. Die Bibliothek ändert sich schnell.

## Wie es gebaut ist
- Zwei Prüfskripte (Hooks), die vor jedem Befehl bzw. jeder Dateiänderung laufen:
  `.claude/hooks/sperrzeit.sh` und `.claude/hooks/bot-dateien.sh`, eingetragen in
  `.claude/settings.json`. Wortgleich in allen vier Repos.
- BIM-eigene Sperrpfade stehen getrennt vom Skript, damit das Skript überall gleich bleibt.
- `.claude/hooks/test_hooks.sh` prüft alle Fälle ohne Warten (Uhrzeit wird vorgegeben).
- context7 in `.mcp.json`, ohne Schlüssel. Es bekommt nur Bibliotheksnamen und Suchbegriffe,
  nie LV-Inhalte oder Projekttexte.

## Verworfen
- Sperrzeit nur als Text-Regel: Ein Agent kann sie übersehen. Der Hook hält sie sicher ein.
- Schalter zum Abschalten (Override): Würde den Beweis der sauberen Git-Historie schwächen.
- context7 mit eigenem Schlüssel: Ein Schlüssel gehört nicht ins Repo. Ohne Schlüssel reicht
  das Kontingent für Nachschlagen.

## Folgen
- Wer in der Arbeitszeit einen Git-Schritt braucht, notiert ihn; ausgeführt wird ab 19:00.
- Die Hooks sind eine Leitplanke, kein Schloss. Sie prüfen den Befehl, den Claude abschickt,
  aber nicht, was in einem aufgerufenen Skript steht. Bash-Befehle, die Bot-Dateien ändern,
  fängt der Hook nicht ab. Dafür gilt weiter die Regel in `CLAUDE.md`. Sehr lange Befehle
  (über 20 000 Zeichen) sperrt der Hook in der Sperrzeit vorsichtshalber ganz.
- Ausnahme: In GitHub Actions gilt die Sperrzeit nicht. Dort laufen Bots auf Ereignisse
  (z. B. ein Review-Agent), nicht Claude im Auftrag. Sonst scheitern sie tagsüber.
- Ändert sich ein gemeinsames Skript, dann in allen vier Repos gleich (wie
  `.github/conocto/entscheidungen.py`).
