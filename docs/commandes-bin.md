# Commandes shell du dossier bin/

Le dossier `bin/` à la racine du projet contient les quatre commandes du cycle
de développement quotidien du cadran « mamontre » :

```bash
bin/build    # compile le cadran
bin/simul    # lance le simulateur et y déploie le cadran
bin/status   # affiche l'état courant (informatif, ne touche à rien)
bin/stop     # arrête la simulation
```

À noter : `bin/` à la racine est distinct de `mamontre/bin/`, qui ne contient
que les artefacts de compilation (notamment `mamontre.prg`).

---

## bin/build

Compile le cadran avec le SDK Connect IQ actif et produit
`mamontre/bin/mamontre.prg`, signé avec la clé développeur
(`~/Garmin/keys/developer_key.der`, format **DER** — le format PEM est refusé
par `monkeyc`).

- Code de retour : `0` si la compilation réussit ; non nul en cas d'erreur
  (SDK introuvable, clé développeur absente, erreur du compilateur).

---

## bin/simul

Lance le simulateur Connect IQ puis y déploie le cadran via `monkeydo`
(appareil cible lu dans `mamontre/manifest.xml`, actuellement `fenix947mm`).

- Si `mamontre/bin/mamontre.prg` est absent, `bin/build` est exécuté
  automatiquement au préalable.
- L'affichage graphique utilise WSLg s'il est disponible
  (socket `/tmp/.X11-unix/X0`), avec repli sur VcXsrv.
- Le script rend la main immédiatement : la fenêtre du simulateur reste
  ouverte sur le bureau. Les journaux sont conservés dans
  `~/.cache/garmin-cadran-montre/` (`simulateur.log` et `deploiement.log`).
- Le simulateur est considéré « prêt » dès qu'il écoute sur le port TCP 1234.
  En cas de démarrage bloqué, le script relance l'instance jusqu'à 3 fois,
  puis arrête l'instance défectueuse et échoue.
- Code de retour : `0` si le cadran tourne dans le simulateur ; `1` en cas
  d'erreur (SDK introuvable, aucun appareil déclaré dans le manifeste,
  simulateur silencieux, échec du déploiement).

---

## bin/status

### À quoi sert bin/status

`bin/status` affiche l'état courant de la simulation Connect IQ. C'est une
commande **purement informative** : elle **n'arrête rien, ne démarre rien et
ne modifie aucun fichier** — aucun processus n'est tué, aucune connexion n'est
fermée. Elle permet de savoir d'un coup d'œil si la simulation tourne, quels
processus y sont associés et si le cadran déployé est à jour.

### Les lignes affichées

| Ligne | Contenu |
|---|---|
| `Simulateur` | `en cours (PID …, depuis …)` ou `arrêté`. Détection par `pgrep -x simulator` ; la durée d'exécution est celle du processus. |
| `Déploiements monkeydo` | PID ou PIDs des déploiements actifs (`monkeybrains.jar.*MonkeyDoDeux`), ou `aucun`. |
| `Auxiliaires shell` | PID ou PIDs des auxiliaires de communication du simulateur (`bin/shell --transport=tcp`), ou `aucun`. |
| `Port 1234` | `libre`, ou `occupé par …` avec le nom du processus détenteur et son PID (via `ss -tlnp`). Le port 1234 est celui sur lequel le simulateur écoute les déploiements d'applications. |
| `Cadran déployé` | Présence du cadran dans le système de fichiers virtuel du simulateur (`/tmp/com.garmin.connectiq/GARMIN/APPS/MEDIA/MAMONTRE.PRG`), sa taille, sa date de déploiement et le résultat de la comparaison avec la compilation locale (voir ci-dessous). |

### La comparaison des horodatages (cadran déployé)

Le simulateur remanie le fichier `.prg` lors du déploiement : le fichier déposé
dans le système de fichiers virtuel n'est pas identique octet pour octet au
`mamontre/bin/mamontre.prg` compilé localement, alors même que le programme est
le même. Une comparaison de contenu est donc sans intérêt ; `bin/status`
compare à la place les **horodatages** des deux fichiers :

- Le `.prg` local n'est **pas plus récent** que le fichier déployé →
  « à jour de la dernière compilation » ;
- Le `.prg` local est **plus récent** que le fichier déployé →
  « plus ancien que la dernière compilation : relancez bin/simul » (la
  dernière compilation n'a pas encore été déployée) ;
- Le `.prg` local est **introuvable** → « compilation locale introuvable » ;
- Aucun fichier déployé → « aucun ». Ce dernier état persiste après
  `bin/stop` : le fichier reste sur le disque virtuel du simulateur et
  redevient visible au démarrage suivant.

### Code de retour

`0` dans tous les cas normaux : la commande se contente de lire l'état du
système (processus, ports, fichiers). Un code non nul ne peut survenir qu'en
cas d'erreur interne du script.

### Exemple de sortie

```text
=== État de la simulation Connect IQ (mamontre) ===
Simulateur            : en cours (PID 315255, depuis 00:04)
Déploiements monkeydo : présent(s) (PID 315463)
Auxiliaires shell     : actif(s) (PID 315486)
Port 1234             : occupé par simulator (PID 315255)
Cadran déployé        : oui (91932 octets, 2026-12-17 16:56:12) — à jour de la dernière compilation
```

---

## bin/stop

### À quoi sert bin/stop

`bin/stop` arrête la simulation : déploiements `monkeydo`, auxiliaires de
communication du simulateur, puis le simulateur lui-même.

- Commande **idempotente** : si rien ne tourne, elle affiche simplement
  « Le simulateur n'est pas en cours d'exécution. » et se termine quand même
  avec le code de retour `0`.
- Les motifs de recherche sont précis (`monkeybrains.jar.*MonkeyDoDeux`,
  `bin/shell --transport=tcp`, `pgrep -x simulator`) : le LanguageServer
  Monkey C de VS Code — processus `java` permanent — n'est jamais ciblé.

### Ordre d'arrêt : pourquoi monkeydo est tué avant le simulateur

L'ordre d'arrêt a été **modifié** pour résoudre un blocage intermittent du
simulateur au démarrage. L'ancienne version tuait le simulateur en premier,
puis `monkeydo`.

Le problème, expliqué :

1. Le simulateur écoute sur le port TCP 1234, et chaque déploiement `monkeydo`
   établit une connexion vers ce port ;
2. Si le simulateur meurt alors que des connexions sont encore établies, Linux
   laisse ces connexions en état **TIME_WAIT côté serveur**, c'est-à-dire avec
   le **port local 1234**, pendant environ 60 secondes ;
3. Le simulateur Garmin ne parvient pas à se lier (*bind*) à un port encore
   occupé par un socket TIME_WAIT : la nouvelle instance démarre, reste
   vivante, mais **n'ouvre jamais le port 1234** — blocage indéfini (symptôme
   observé sous WSL : aucune erreur dans le journal, port 1234 fermé malgré un
   processus simulateur actif).

L'ordre actuel corrige le problème :

1. `monkeydo` et les auxiliaires `shell --transport=tcp` sont tués **en
   premier** : ce sont les clients qui referment les connexions. Le TIME_WAIT
   résiduel tombe alors sur les **ports éphémères des clients**, sans aucun
   impact sur le port 1234 ;
2. Une pause de 2 secondes laisse le temps aux connexions de se refermer ;
3. Le simulateur est arrêté ensuite ;
4. Un contrôle de sécurité (`ss -Htan state time-wait sport = :1234`) émet un
   avertissement si un TIME_WAIT côté serveur persistait malgré tout —
   `bin/simul` attend alors sa libération (au plus 65 s) avant de redémarrer
   le simulateur. Ce filet de sécurité couvre aussi les arrêts anormaux
   (kill manuel, plantage).

Le filtre `sport = :1234` de `ss` ne retient que les sockets dont le **port
local** est 1234 ; les TIME_WAIT clients (port local éphémère, port distant
1234) sont volontairement exclus.

### Validation

Trois cycles complets `bin/stop` → `bin/simul` ont été enchaînés : 3 réussites
sur 3, chaque cycle complet en 7 secondes, sans blocage ni attente — alors que
l'ancien ordre d'arrêt produisait des blocages reproductibles.

Pour diagnostiquer un blocage du port 1234 survenu malgré tout, voir la
section [« Dépannage »](#dépannage--blocage-du-port-1234) en fin de document.

---

## Dépannage : blocage du port 1234

### Symptômes

- La fenêtre du simulateur est ouverte et le processus `simulator` est vivant
  (`pgrep -x simulator` renvoie un PID), mais **le port 1234 ne s'ouvre
  jamais** ;
- `bin/simul` affiche « Attente du simulateur..... » puis l'erreur
  « ERREUR : le simulateur ne répond pas (port 1234). » ;
- Le journal `~/.cache/garmin-cadran-montre/simulateur.log` ne contient
  aucune erreur — uniquement des lignes de débogage wxWidgets ;
- Le processus simulateur consomme très peu de CPU : il est bloqué, pas en
  train de démarrer lentement.

### Cause : TIME_WAIT côté serveur

Un arrêt précédent a laissé des connexions vers le port 1234 en état
**TIME_WAIT côté serveur**, c'est-à-dire avec le **port local 1234**, pendant
environ 60 secondes. Le simulateur Garmin ne parvient pas à se lier (*bind*) à
un port dans cet état : l'instance démarre, reste vivante, mais n'écoute
jamais. C'est le mécanisme à l'origine des blocages intermittents corrigés par
le nouvel ordre d'arrêt (voir la section
[« bin/stop — Ordre d'arrêt »](#ordre-darrêt--pourquoi-monkeydo-est-tué-avant-le-simulateur)
plus haut).

### Commandes de diagnostic

Premier réflexe : `bin/status`, dont la ligne « Port 1234 » résume la situation.
Pour analyser plus en détail :

```bash
# Le processus simulateur est-il vivant ?
pgrep -x simulator

# Quelque chose écoute-t-il sur le port 1234 ?
ss -tln | grep :1234

# Le port 1234 est-il encore en TIME_WAIT côté serveur ?
ss -Htan state time-wait sport = :1234
```

Interprétation de la troisième commande :

- **Aucune sortie** → pas de TIME_WAIT côté serveur ; le blocage a une autre
  cause ;
- **Une ou plusieurs lignes** → le port 1234 est encore occupé en TIME_WAIT ;
  toute nouvelle instance de simulateur y sera bloquée tant que ces sockets
  n'auront pas expiré.

Attention au faux positif : les lignes TIME_WAIT dont le port **local** est
éphémère (par exemple `127.0.0.1:53060 → 127.0.0.1:1234`) sont **sans impact**
— ce sont des sockets côté client. Le filtre `sport = :1234` ne retient que
les sockets dont le port local est 1234, ceux qui bloquent réellement le
démarrage.

### Action corrective

1. Tout arrêter dans le bon ordre : `bin/stop` (qui tue `monkeydo` et les
   auxiliaires shell avant le simulateur) ;
2. Attendre que les TIME_WAIT expirent — **au plus 65 secondes**. Pour
   surveiller :

   ```bash
   watch -n 2 'ss -Htan state time-wait sport = :1234'
   ```

   sortie vide = port libéré (quitter avec `Ctrl-C`) ;
3. Relancer : `bin/simul`.

Dans la pratique, l'attente manuelle est rarement nécessaire : `bin/simul`
vérifie lui-même le port 1234 avant de démarrer le simulateur et **attend
jusqu'à 65 secondes** sa libération. Les étapes ci-dessus servent à
comprendre la situation ou à la forcer.

Si le blocage persiste après les 3 tentatives de `bin/simul`, l'instance
défectueuse est arrêtée automatiquement : un second `bin/simul` repart alors
d'un état propre.

### Rappel : le nouvel ordre d'arrêt

`bin/stop` tue **d'abord** `monkeydo` et les auxiliaires `shell
--transport=tcp`, laisse 2 secondes aux connexions de se refermer, puis arrête
le simulateur. Fermant les connexions côté client en premier, le TIME_WAIT
résiduel retombe sur les **ports éphémères des clients** et jamais sur le port
1234. Le détail complet figure dans la section
[« bin/stop — Ordre d'arrêt : pourquoi monkeydo est tué avant le simulateur »](#ordre-darrêt--pourquoi-monkeydo-est-tué-avant-le-simulateur).