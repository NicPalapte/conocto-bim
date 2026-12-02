---
name: entscheidung-anlegen
description: Neue Entscheidung (Weichenstellung) im Conocto-Repo anlegen, ohne Nummer,
  Tabellenzeile, Version oder Changelog. Nutzen bei neuer Abhängigkeit, neuem Workflow,
  geänderter Architekturregel oder verworfener Alternative.
---

# Entscheidung anlegen

Repo-Präfix: BIM

## Schritte
1. Titel kurz und deutsch wählen; Dateiname in kebab-case ohne Umlaute:
   `docs/decisions/neu-<titel>.md`.
2. Erste Zeile: `# NEU – <Titel>`.
3. Aufbau aus der jüngsten nummerierten Datei in `docs/decisions/` übernehmen (Kopfzeilen wie
   Status, Datum, Betrifft, Anlass und die `##`-Abschnitte). Nichts erfinden, was dort fehlt.
   Status `vorgeschlagen`, Datum heute.
4. Text für den Owner: einfache Sprache, kurze Sätze, Ergebnis zuerst. Verworfene Alternativen
   mit Grund nennen.
5. Verweis auf eine Entscheidung im selben PR: `neu-<titel>`. Verweis in andere Repos mit
   Präfix: `DOC-NNNN` (Conocto Doc), `CORE-NNNN` (Kern), `BIM-NNNN`, `DS-NNNN` (Designsystem).
6. Ändert der PR etwas Spürbares für Nutzer: zusätzlich Baustein `changes/<titel>.md` nach
   `changes/README.md` (`art: funktion` oder `art: korrektur`, erste Zeile = Titel).
7. Getroffene Entscheidung nicht umschreiben: neue Datei, alte bekommt Status `ersetzt durch …`.

## Verboten
- Nummer selbst vergeben (auch nicht im Dateinamen oder in der Überschrift).
- Zeile in `docs/decisions/README.md` ergänzen.
- Version in `package.json`, `pyproject.toml`, Lockdateien oder `CHANGELOG.md` von Hand ändern.
- Stattdessen: `.github/workflows/entscheidungen.yml` vergibt Nummer, Tabellenzeile, Version und
  Changelog nach dem Merge.

## Danach
- Technisches Produkthandbuch und Strategie+Roadmap (angepinnte Leitdokumente im Projekt)
  nachziehen oder im PR unter „Bitte prüfen (Nico)“ nennen, was dort zu ändern ist.
