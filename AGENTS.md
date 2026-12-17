# AGENTS.md — Garmin Connect IQ Watchface

## Important
- Le projet fonctionne sous Windows (WSL) avec une image Ubuntu.
- Je veux pouvoir utiliser une interface graphique (WSLg en priorité, VcXsrv en repli).
- La langue française est utilisée pour ce projet. Tu écris et réponds toujours en français.
- Relis toujours les documents que tu produis, vérifie la grammaire et l'orthographe.
- Remplace les codes caractères HTML par les vrais caractères, par exemple `&#233;` par `é`.
- Pour le modèle, utilise une température de `0,1`.
- N'invente rien et teste toujours le code que tu proposes.
- Le modèle de montre est prévu pour une `fēnix` 9 (51 mm) ; le manifeste déclare l'appareil `fenix947mm`.
- Toute la documentation se trouve dans le répertoire `docs/`.

## Commandes shell (dossier `bin/`)
- `bin/build` compile le cadran ; `bin/simul` lance le simulateur et y déploie le cadran ; `bin/status` affiche l'état courant sans rien arrêter ; `bin/stop` arrête la simulation.
- Documentation complète : `docs/commandes-bin.md` (dont la section « Dépannage » sur le blocage du port 1234).
- `bin/stop` tue `monkeydo` et les auxiliaires shell avant le simulateur (TIME_WAIT du port 1234) et ne cible jamais le LanguageServer Monkey C de VS Code.

## Environnement
- SDK Connect IQ actif : lu dans `~/.Garmin/ConnectIQ/current-sdk.cfg`.
- Clé développeur : `~/Garmin/keys/developer_key.der` — format DER obligatoire (le PEM est refusé par `monkeyc`).
- Le simulateur écoute sur le port TCP 1234 ; journaux dans `~/.cache/garmin-cadran-montre/`.