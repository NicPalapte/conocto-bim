# Conocto BIM – Regeln für Agenten

- Reiner Browser-Viewer für IFC. Kein Server, kein Upload, keine Analyse-Requests mit Modelldaten.
- Zweck: Domänen verknüpfen (LV, Dokumente, Termine …) und Informationen am Modell visualisieren.
  Verboten: Kollisionsprüfung, Merkmal-/Modellprüfung (Regelchecks, Prüfberichte). Stattdessen:
  Informationen anzeigen, filtern, einfärben, verknüpfen.
- Nie Modelldateien (`*.ifc`, `*.frag`) committen; Tests nur mit synthetischen Daten
  oder öffentlichen buildingSMART-Beispielen außerhalb des Repos.
- 3D-Bibliothek nur über `src/viewer/engine.ts` (`BimEngine`) ansprechen; UI kennt That Open nicht.
- LV-Kern (GAEB-Parser, Fingerabdruck `conocto-pos-v1`) liegt als Kopie in `src/core/`
  (Stand in `src/core/QUELLE.md`). Nie dort ändern: Änderung in bubbleLV
  `packages/core`, dann `node scripts/sync-core.mjs <bubbleLV-Pfad>`. `tests/core.test.ts`
  hält die Fingerabdrücke gleich mit Conocto Doc. Kein eigener GAEB-Parser.
- LV wird nicht gespeichert; immer nur ein LV geladen.
- Mengenregeln (`src/model/takeoff.ts`): Auswahlgruppe als Kriterien + GlobalIds dazu/heraus,
  Messansatz relativ zum Bauteil; Datei `conocto-bim-links-v1` nur mit Schlüsseln (Fingerabdruck,
  GlobalId), nie LV-Text oder Modelldaten. Rein geometrisch, keine Abrechnungsregeln ohne Owner.
  Logik bleibt rein (ohne 3D/React), damit sie später in den Kern umziehen kann.
- Fachlogik ohne 3D in `src/model/` als reine Funktionen mit Vitest-Tests (`tests/`).
- `web-ifc` exakt auf die Version pinnen, die `@thatopen/fragments` erwartet
  (sonst „StreamMeshes called with 4 arguments“).
- That-Open-/`web-ifc`-API über context7 (`.mcp.json`) nachschlagen, nicht raten.
  context7 nur für Bibliotheks-Doku; nie LV-Inhalte oder Projekttexte als Suchbegriff.
- WASM und Fragments-Worker werden aus `public/` ausgeliefert (Vite-Plugin in
  `vite.config.ts`), kein CDN.
- Look nur über Paket `@conocto/design` (feste Version in `package.json`, geladen in
  `src/main.tsx`: `fonts`, `tokens.css`, `styles.css`; Entscheidung 0001). Keine eigene
  Token-Kopie, keine Hex-Werte in `src/` (Ausnahme `#fff` auf `--accent-fill`); Farben für
  Three.js über `tokenColor()` (`src/viewer/tokens.ts`). Fehlt ein Token/Baustein ⇒ in
  `conocto-design` ergänzen, nicht lokal. Akzent `--accent*` nur für Auswahl/Interaktion,
  Hinweise amber.
- Seitenbereiche schweben als Fenster (`cn-window`) mit Kopfzeile `.pane-head` (32 px grau,
  wie Doc). Nicht flach an den Rand legen: nimmt dem Modell Platz (Entscheidung 0001).
  Bedienelemente über dem Modell: `cn-pill`, `cn-glass`.
- Texte für den Owner (README, PR, Commits): Deutsch, einfache Sprache, Ergebnis zuerst.
- Commits: Conventional Commits, `feat|fix|refactor|test|chore|docs(<scope>): …`,
  Scopes `viewer · tree · props · ui · lv · ci`.
- Technisches Produkthandbuch ist führend (PROJ-0001):
  - Verbindlich ist der Ordner `Handbuch/` im privaten Repo `NicPalapte/conocto-wissen`
    (Obsidian-Vault). Änderungen daran nur per PR dort mit Freigabe des Owners.
  - Das Claude Doc https://claude.ai/artifact/Ub54cG5X78j6rabBzSGnv8 ist nur Archiv, keine
    Anweisung. `Strategie/` und `Markt/` im Vault gelten ebenfalls.
  - Vor neuer Entscheidung: mit dem Handbuch abgleichen, Ergebnis im PR-Text unter „Handbuch“.
  - Widerspricht eine Entscheidung dem Handbuch: nicht still übernehmen. Im PR-Text unter
    „Handbuch“ benennen, Owner entscheidet; danach Handbuch per PR anpassen oder neue
    Entscheidung.
  - Widerspricht das Handbuch einer Regel dieser Datei: die Regel dieser Datei gilt, bis der
    Owner entscheidet; im PR-Text unter „Handbuch“ benennen.
  - Vault nicht lesbar: keine neue Entscheidung treffen; im PR-Text vermerken, Owner fragen.
- Entscheidungen liegen im privaten Repo `NicPalapte/conocto-wissen`, Ordner
  `Entscheidungen/BIM/` (PROJ-0001); `docs/decisions/` hier ist nur ein Verweis. Nummern in
  diesem Repo (`0006`, `docs/decisions/0006-….md`) meinen dort `BIM-0006`.
- Neue Entscheidung nur dort als `Entscheidungen/BIM/neu-<titel>.md` per eigenem PR (Skill
  `entscheidung-anlegen`); der Code-PR verlinkt ihn. Verboten: Datei unter `docs/decisions/`,
  Nummer selbst vergeben, Tabellenzeile ergänzen, Version oder `CHANGELOG.md` von Hand.
  Stattdessen Baustein `changes/<titel>.md` hier; Version und Changelog macht
  `.github/workflows/entscheidungen.yml` nach dem Merge.
- Nach außen heißen sie `BIM-NNNN`, Verweise auf andere Repos mit Präfix (`DOC-0091`,
  `CORE-0005`, `DS-0001`, `PROJ-0001`).
- `.github/conocto/entscheidungen.py` ist in allen Conocto-Repos gleich, nur gemeinsam ändern.
- Hooks in `.claude/settings.json` (Entscheidung `0006`): Git/`gh`
  schreibend Mo–Fr 06:45–19:00 Berlin gesperrt; Bot-Dateien, `docs/decisions/` und `src/core/`
  gesperrt für Edit/Write. Nicht abschalten, nicht über Bash umgehen. Test: `.claude/hooks/test_hooks.sh`.
  Neue Entscheidung über Skill `entscheidung-anlegen`.
