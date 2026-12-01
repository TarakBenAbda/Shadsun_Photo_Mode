# Shadsun Photo Mode

**English** · [Français](#français)

A **World of Warcraft Forever** add-on (English and French interface): one key hides everything that is not part of the 3D world, for immersive screenshots or simply to enjoy the scenery. The same key restores your exact settings.

Created by Shadsun (Tarak Ben Abda).

<p align="center"><img src="docs/logo.png" width="220" alt="Shadsun Photo Mode logo"></p>

## What it hides

- The whole UI, add-ons included.
- Your name, guilds and titles, other players' names.
- Friendly, neutral and hostile NPC names, including red mob names.
- Pets, companions, critters and summons.
- Nameplates, soft targeting (the name of the NPC in front of you), self highlight, selection and quest circles.
- Floating combat text, chat bubbles and the mouse cursor (mouselook).

Your original settings are saved and restored, even after a reload, a logout or a crash during photo mode.

## Features

- **Photo key**: hides everything, takes the screenshot with the game's own capture (no Print Screen, no Windows tool), then brings everything back.
- **Built-in profiles**: Full (the original mode), Stroll, Cinema, Landscape and two custom profiles, each with its own key.
- **Effects**: letterbox, rule-of-thirds grid (never in the photo), maximum graphics, reduced or no weather, maximum camera distance, over-the-shoulder view, auto rotation.
- **Camera**: four saved views with keys.
- **Photo journal**: date, zone and coordinates of each photo, rename, TomTom waypoint, export.
- Automatic exit when combat starts, discreet sound, minimap button, window size `-` `+` `100 %`.
- **Language**: detected from the game client (French or English), switchable in the General tab or with `/spm lang en`.

## Installation

1. Download the latest version: **[releases page](https://github.com/TarakBenAbda/Shadsun_Photo_Mode/releases/latest)** (`Shadsun_Photo_Mode_vX.Y.Z_WoW_Forever.zip`).
2. Delete any older `ShadsunPhotoMode` folder in `World of Warcraft\_forever_\Interface\AddOns\`, then unzip the new one there.
3. Start the game, then pick your keys in the add-on window (minimap button, or `/spm config`).

## Commands

`/spm` (toggle) · `/spm config` · `/spm photo` · `/spm grid` · `/spm profile <name>` · `/spm journal` · `/spm diag` · `/spm scan` · `/spm defaults` · `/spm lang auto|fr|en`

## Development

Offline tests (Lua 5.1, strict simulated client, not the game): `lua5.1 tests/run_tests.lua`, `sh tests/check_globals.sh`, `python3 tests/check_traductions.py`, layout check: `SPM_LAYOUT=1 lua5.1 tests/run_tests.lua && python3 tests/render_layout.py`.

Each version is published by GitHub Actions (tests, add-on zip, `spm-version.json` with SHA-256, release notes in French and English).

## License

GPL v3. Embedded libraries (LibStub, CallbackHandler, LibDataBroker, LibDBIcon) keep their own licenses.

---

## Français

Add-on pour **World of Warcraft Forever** (interface en français et en anglais) : une touche masque tout ce qui n'appartient pas au monde 3D, pour des captures immersives ou simplement pour profiter du paysage. La même touche restaure exactement vos réglages.

Créé par Shadsun (Tarak Ben Abda).

<p align="center"><img src="docs/logo.png" width="220" alt="Logo Shadsun Photo Mode"></p>

## Ce qui est masqué

- Toute l'interface, add-ons compris.
- Votre nom, les guildes et titres, les noms des autres joueurs.
- Les noms des PNJ amicaux, neutres et hostiles, y compris les noms rouges des mobs.
- Familiers, mascottes, bestioles et invocations.
- Barres de vie, ciblage doux (nom du PNJ en face de vous), repère du personnage, cercles de sélection et de quête.
- Texte de combat, bulles de discussion et curseur de la souris (vue à la souris).

Vos réglages d'origine sont sauvegardés et restaurés, même après un rechargement, une déconnexion ou un plantage en mode photo.

## Fonctions

- **Touche photo** : masque tout, prend la photo avec la capture du jeu (sans Impr. écran ni outil Windows), puis remet tout.
- **Profils préenregistrés** : Intégral (le mode d'origine), Balade, Cinéma, Paysage et deux profils personnels, chacun avec sa touche.
- **Effets** : bandes cinéma, grille des tiers (jamais sur la photo), graphismes au maximum, météo réduite ou coupée, recul de caméra maximal, vue par-dessus l'épaule, rotation automatique.
- **Caméra** : quatre vues enregistrables avec raccourcis.
- **Carnet de photos** : date, zone et coordonnées de chaque photo, renommage, repère TomTom, export.
- Sortie automatique au début d'un combat, son discret, bouton de minicarte, taille de fenêtre `-` `+` `100 %`.
- **Langue** : détectée selon le client du jeu (français ou anglais), modifiable dans l'onglet Général ou avec `/spm lang fr`.

## Installation

1. Télécharger la dernière version : **[page des versions](https://github.com/TarakBenAbda/Shadsun_Photo_Mode/releases/latest)** (`Shadsun_Photo_Mode_vX.Y.Z_WoW_Forever.zip`).
2. Supprimer l'ancien dossier `ShadsunPhotoMode` dans `World of Warcraft\_forever_\Interface\AddOns\`, puis y décompresser le nouveau.
3. Lancer le jeu, puis choisir vos touches dans la fenêtre de l'add-on (bouton de la minicarte, ou `/spm config`).

## Commandes

`/spm` (bascule) · `/spm config` · `/spm photo` · `/spm grille` · `/spm profil <nom>` · `/spm carnet` · `/spm diag` · `/spm scan` · `/spm defauts` · `/spm lang auto|fr|en`

## Licence

GPL v3. Les bibliothèques embarquées (LibStub, CallbackHandler, LibDataBroker, LibDBIcon) gardent leur propre licence.
