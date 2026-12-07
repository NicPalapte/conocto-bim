---
name: entscheidung-anlegen
description: Neue Entscheidung (Weichenstellung) für ein Conocto-Repo im Vault conocto-wissen
  anlegen, ohne Nummer, Tabellenzeile, Version oder Changelog. Nutzen bei neuer Abhängigkeit,
  neuem Workflow, geänderter Architekturregel oder verworfener Alternative.
---

# Entscheidung anlegen

Repo-Präfix: BIM

Alle Entscheidungen liegen im privaten Repo `NicPalapte/conocto-wissen` (Obsidian-Vault,
PROJ-0001), Ordner `Entscheidungen/<PRÄFIX>/`. In diesem Repo ist `docs/decisions/` nur noch ein
Verweis; dort nichts anlegen.

## Schritte
1. Vault-Repo `NicPalapte/conocto-wissen` holen (in der Sitzung freigeben, falls nötig) und dort
   `CLAUDE.md` lesen; es gilt für diesen Teil.
2. Gegen `Handbuch/` im Vault prüfen. Ergebnis kommt in den Vault-PR unter „Handbuch“.
3. Präfix wählen: Repo-Präfix oben; betrifft die Weiche mehrere Repos: `PROJ`.
4. Titel kurz und deutsch; Dateiname kebab-case ohne Umlaute, über alle Präfix-Ordner eindeutig:
   `Entscheidungen/<PRÄFIX>/neu-<titel>.md`. Erste Zeile: `# NEU – <Titel>` (keine Properties).
5. Aufbau aus der jüngsten nummerierten Datei im selben Ordner übernehmen (Kopfzeilen wie
   Status, Datum, Betrifft, Anlass und die `##`-Abschnitte). Nichts erfinden, was dort fehlt.
   Status `vorgeschlagen`, Datum heute.
6. Text für den Owner: einfache Sprache, kurze Sätze, Ergebnis zuerst. Verworfene Alternativen
   mit Grund nennen. Verweise auf andere Entscheidungen mit Präfix (`DOC-0055`, `PROJ-0001`).
7. Eigener PR im Vault-Repo. Der Code-PR in diesem Repo verlinkt diesen PR; im Code-PR und im
   Vault-PR nicht auf `neu-<titel>` verweisen. Die Nummer nennen erst Folge-PRs nach dem Merge.
8. Ändert der Code-PR etwas Spürbares für Nutzer: in diesem Repo Baustein `changes/<titel>.md`
   nach `changes/README.md` (`art: funktion` oder `art: korrektur`, erste Zeile = Titel).
9. Getroffene Entscheidung nicht umschreiben: neue Datei, alte bekommt Status `ersetzt durch …`.

## Verboten
- Datei unter `docs/decisions/` in diesem Repo anlegen oder ändern.
- Nummer selbst vergeben (auch nicht im Dateinamen oder in der Überschrift).
- Zeile in einer `README.md`-Tabelle unter `Entscheidungen/` ergänzen.
- Version in `package.json`, `pyproject.toml`, Lockdateien oder `CHANGELOG.md` von Hand ändern.
- Stattdessen: Nummer und Tabellenzeile vergibt `.github/workflows/entscheidungen.yml` im Vault
  nach dem Merge; Version und Changelog derselbe Workflow in diesem Repo.

## Danach
- `Handbuch/`, `Strategie/` und `Markt/` im Vault nachziehen (eigener PR mit Freigabe des
  Owners) oder im PR unter „Bitte prüfen (Nico)“ nennen, was dort zu ändern ist.
