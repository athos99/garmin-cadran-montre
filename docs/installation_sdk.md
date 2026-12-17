# Installation du SDK Garmin Connect IQ sur Ubuntu WSL

Ce document décrit la procédure complète pour installer le **Connect IQ SDK 9.3.1** sur Ubuntu 24.04 sous WSL, et développer un watchface pour **Garmin fēnix 9 (51 mm)**.

> **Langue : français**
> **Cible : fēnix 9 (51 mm)**
> **SDK : Connect IQ 9.3.1**
> **Environnement : Ubuntu 24.04 LTS sous WSL (Windows)**

---

## Sommaire

- [Installation du SDK Garmin Connect IQ sur Ubuntu WSL](#installation-du-sdk-garmin-connect-iq-sur-ubuntu-wsl)
  - [Sommaire](#sommaire)
  - [Prérequis](#prérequis)
  - [Étape 1 — Mettre à niveau Ubuntu 22.04 vers 24.04](#étape-1--mettre-à-niveau-ubuntu-2204-vers-2404)
    - [Vérifier votre version actuelle](#vérifier-votre-version-actuelle)
    - [Mettre à niveau](#mettre-à-niveau)
    - [Vérifier la nouvelle version](#vérifier-la-nouvelle-version)
  - [Étape 2 — Installer les dépendances système](#étape-2--installer-les-dépendances-système)
  - [Étape 3 — Configurer l'affichage graphique WSL (VcXsrv)](#étape-3--configurer-laffichage-graphique-wsl-vcxsrv)
    - [Côté Windows](#côté-windows)
    - [Côté Ubuntu (WSL)](#côté-ubuntu-wsl)
  - [Étape 4 — Télécharger le SDK Manager Garmin](#étape-4--télécharger-le-sdk-manager-garmin)
  - [Étape 5 — Installer le Connect IQ SDK 9.3.1](#étape-5--installer-le-connect-iq-sdk-931)
  - [Étape 6 — Configurer le PATH](#étape-6--configurer-le-path)
  - [Étape 7 — Vérifier l'installation](#étape-7--vérifier-linstallation)
  - [Étape 8 — Installer l'extension VS Code Monkey C](#étape-8--installer-lextension-vs-code-monkey-c)
    - [Configuration recommandée dans VS Code](#configuration-recommandée-dans-vs-code)
    - [Format de la clé développeur : DER, pas PEM](#format-de-la-clé-développeur--der-pas-pem)
  - [Étape 9 — Compiler un premier watchface fēnix 9](#étape-9--compiler-un-premier-watchface-fēnix-9)
    - [Dans VS Code](#dans-vs-code)
  - [Structure du projet](#structure-du-projet)
    - [Extrait de `manifest.xml`](#extrait-de-manifestxml)
  - [Dépannage](#dépannage)
  - [Liens utiles](#liens-utiles)

---

## Prérequis

- Windows 10 ou 11 avec **WSL 2** activé ;
- Une distribution Ubuntu installée dans WSL (22.04 ou 24.04) ;
- Accès administrateur (`sudo`) sur Ubuntu ;
- Un compte développeur Garmin (créé sur https://developer.garmin.com/).

---

## Étape 1 — Mettre à niveau Ubuntu 22.04 vers 24.04

Le SDK Manager Garmin 9.3.1 requiert **glibc 2.38+**, disponible uniquement à partir d'**Ubuntu 24.04 LTS**. Ubuntu 22.04 (glibc 2.35) est incompatible.

### Vérifier votre version actuelle

```bash
cat /etc/os-release
ldd --version
```

Si vous voyez `VERSION_ID="22.04"` et `GLIBC 2.35`, procédez à la mise à niveau.

### Mettre à niveau

```bash
# 1. Mettre à jour les paquets existants
sudo apt update
sudo apt upgrade -y
sudo apt autoremove -y

# 2. Installer l'outil de mise à niveau
sudo apt install -y update-manager-core

# 3. Lancer la mise à niveau vers Ubuntu 24.04 LTS
sudo do-release-upgrade
```

Pendant le processus :
- Répondez **`y`** pour confirmer le démarrage ;
- Acceptez les valeurs par défaut pour les fichiers de configuration (Entrée) ;
- À la fin, acceptez le redémarrage (`sudo reboot` ou rouvrez votre terminal WSL).

### Vérifier la nouvelle version

```bash
cat /etc/os-release
# Doit afficher : VERSION_ID="24.04", VERSION_CODENAME=noble

ldd --version
# Doit afficher : GLIBC 2.39 ou supérieur
```

---

## Étape 2 — Installer les dépendances système

```bash
sudo apt update
sudo apt install -y \
    openjdk-17-jre-headless \
    wget \
    curl \
    nano \
    unzip \
    ca-certificates \
    libsecret-1-0 \
    libwebkit2gtk-4.1-0
```

Vérifiez Java :

```bash
java -version
```

---

## Étape 3 — Configurer l'affichage graphique WSL (VcXsrv)

Le SDK Manager est une application **Java graphique**. Dans WSL, il a besoin d'un serveur X11 sur Windows pour s'afficher.

### Côté Windows

1. Téléchargez et installez **VcXsrv** :
   https://sourceforge.net/projects/vcxsrv/

2. Lancez **XLaunch** depuis le menu Démarrer :
   - Sélectionnez **Multiple windows** ;
   - Cochez **Start no client** ;
   - **Décochez** "Native opengl" ;
   - **Cochez** "Disable access control" (indispensable) ;
   - Cliquez sur **Finish**.

Une icône VcXsrv apparaît dans la barre des tâches Windows.

### Côté Ubuntu (WSL)

Dans votre terminal WSL, exécutez :

```bash
export DISPLAY=$(ip route | awk '/default/ {print $3; exit}'):0
export LIBGL_ALWAYS_INDIRECT=1
```

Pour rendre cela permanent, ajoutez à votre `~/.bash_profile` :

```bash
echo 'export DISPLAY=$(ip route | awk "/default/ {print \$3; exit}"):0' >> ~/.bash_profile
echo 'export LIBGL_ALWAYS_INDIRECT=1' >> ~/.bash_profile
source ~/.bash_profile
```

---

## Étape 4 — Télécharger le SDK Manager Garmin

Le SDK Manager n'est pas disponible via `apt`. Téléchargez-le depuis le site officiel.

```bash
# Se placer dans un dossier de travail
cd /home/user/garmin  # ou ~/Téléchargements

# Télécharger le SDK Manager pour Linux (SDK 9.3.1)
wget https://developer.garmin.com/downloads/connect-iq/sdk-manager/connectiq-sdk-manager-linux.zip

# Décompresser
unzip connectiq-sdk-manager-linux.zip
```

> **Note :** Cette page nécessite l'acceptation du contrat de licence Garmin avant le téléchargement. Si le lien direct ne fonctionne pas, allez sur https://developer.garmin.com/connect-iq/sdk/ depuis un navigateur et cliquez sur "Accept & Download for Linux".

---

## Étape 5 — Installer le Connect IQ SDK 9.3.1

Lancez le SDK Manager :

```bash
cd /home/garmin
bin/sdkmanager
```

Une fenêtre graphique doit s'afficher sur votre bureau Windows (via VcXsrv).

Dans l'assistant du SDK Manager :

1. Terminez la **première installation** (acceptez les conditions d'utilisation Garmin)
2. Connectez-vous avec votre **compte développeur Garmin**
3. Téléchargez le **Connect IQ SDK 9.3.1**
4. Téléchargez les **définitions d'appareils** (incluant votre fēnix 9)
5. Lorsque demandé : **"Use this new SDK version as your active SDK?"** → répondez **Oui**
6. Fermez le SDK Manager

---

## Étape 6 — Configurer le PATH

Ajoutez le dossier `bin` du SDK actif à votre PATH de façon permanente :

```bash
echo 'export PATH=$PATH:`cat $HOME/.Garmin/ConnectIQ/current-sdk.cfg`/bin' >> ~/.bash_profile
source ~/.bash_profile
```

---

## Étape 7 — Vérifier l'installation

```bash
monkeyc --version
```

Vous devez voir : `Connect IQ SDK 9.3.1` (ou version similaire).

Vérifiez aussi les autres outils :

```bash
monkeydo --version
monkeysc --version
```

---

## Étape 8 — Installer l'extension VS Code Monkey C

1. Ouvrez **Visual Studio Code**
2. `Ctrl + Shift + X` → recherchez **"Monkey C"** (éditeur : **Garmin**)
3. Cliquez sur **Installer**, puis redémarrez VS Code
4. `Ctrl + Shift + P` → tapez **"Verify Installation"** → sélectionnez **Monkey C: Verify Installation**
   - Cette commande crée votre clé de développeur si nécessaire et confirme que le SDK est détecté.

### Configuration recommandée dans VS Code

- `File > Preferences > Settings > Monkey C` ;
- Définissez **Monkey C: Developer Key Path** si vous avez une clé personnalisée.

### Format de la clé développeur : DER, pas PEM

> **⚠️ Important :** c'est une source d'erreur fréquente à la compilation (voir [Dépannage](#dépannage)).

Garmin génère la clé de développeur sous **deux formats** au même emplacement (par défaut `~/Garmin/keys/`) :

| Fichier | Format | Utilisé par |
|---------|--------|-------------|
| `developer_key.der` | DER binaire (PKCS#8) | ✅ Le compilateur `monkeyc` (option `-y`) |
| `developer_key.pem` | PEM texte (`-----BEGIN PRIVATE KEY-----`) | ❌ Refusé par `monkeyc` |

Le compilateur lit les octets bruts du fichier sans interpréter l'en-tête PEM : passer le fichier `.pem` provoque l'erreur :

```
ERROR: Unable to load private key: java.security.InvalidKeyException: invalid key format
```

Le paramètre `monkeyC.developerKeyPath` de l'extension VS Code doit donc pointer vers le fichier **`.der`**. Dans ce projet, la configuration est fixée dans `.vscode/settings.json` (elle prime sur le paramètre utilisateur de VS Code) :

```json
{
    "monkeyC.developerKeyPath": "/home/user/Garmin/keys/developer_key.der"
}
```

Pour vérifier en ligne de commande que la clé est valide :

```bash
openssl asn1parse -inform DER -in ~/Garmin/keys/developer_key.der | head -4
# Doit afficher rsaEncryption (clé RSA PKCS#8)
```

#### Convertir un `developer_key.pem` existant en `developer_key.der`

Si vous ne disposez que du fichier PEM, générez le DER avec OpenSSL :

```bash
openssl pkcs8 -topk8 -nocrypt \
    -in developer_key.pem \
    -outform DER \
    -out developer_key.der
```

> **⚠️** L'option `-outform DER` est indispensable : sans elle, `openssl pkcs8` écrit du texte **PEM** par défaut, et le fichier `.der` produit resterait illisible pour `monkeyc` (même erreur `invalid key format`).

Vérification que le fichier converti est bien la même clé que le PEM d'origine — les deux empreintes SHA-256 doivent être identiques :

```bash
# 1. Structure du DER : doit afficher rsaEncryption
openssl asn1parse -inform DER -in developer_key.der | head -4

# 2. Empreinte de la clé publique du PEM
openssl pkey -in developer_key.pem -pubout | openssl dgst -sha256

# 3. Empreinte de la clé publique du DER (doit correspondre à la précédente)
openssl pkey -inform DER -in developer_key.der -pubout | openssl dgst -sha256
```

---

## Étape 9 — Compiler un premier watchface fēnix 9

Placez-vous dans votre projet :

```bash
cd /home/user/www/garmin-cadran-montre/mon-cadran-fenix9
```

Compilez :

```bash
monkeyc --output=bin/monCadran.prg \
        --manifest=manifest.xml \
        --source=source/monCadran.mc \
        --resources=resources
```

Le fichier `bin/monCadran.prg` est généré. Il peut être chargé dans le simulateur Connect IQ ou transféré sur la montre.

### Dans VS Code

1. Ouvrez le dossier `mon-cadran-fenix9/`
2. `Ctrl + Shift + P` → **"Monkey C: Build"**
3. `Ctrl + Shift + P` → **"Monkey C: Edit Products"** → sélectionnez **fēnix 9**
4. `Ctrl + Shift + P` → **"Monkey C: Verify Installation"**

---

## Structure du projet

```
mon-cadran-fenix9/
├── manifest.xml           # Déclaration de l'application, ID, version, produits supportés
├── resources/
│   └── strings.xml        # Chaînes de caractères (nom de l'app)
├── source/
│   └── monCadran.mc       # Code Monkey C du watchface
├── bin/                   # Dossier de sortie (généré à la compilation)
└── README.md
```

### Extrait de `manifest.xml`

```xml
<?xml version="1.0" encoding="UTF-8" ?>
<iq:manifest xmlns:iq="http://www.garmin.com/xml/connectiq">
    <iq:application
        id="VOTRE_APPLICATION_ID"
        name="Mon Cadran Fenix 9"
        version="1.0.0"
        launchonly="false">
        <iq:permissions>
        </iq:permissions>
    </iq:application>
    <iq:products>
        <!-- Remplacez par le product ID exact de la fēnix 9 -->
        <iq:product id="fenix9"/>
    </iq:products>
</iq:manifest>
```

> **Important :** Remplacez `VOTRE_APPLICATION_ID` par un identifiant unique. Le product ID exact de la fēnix 9 doit être sélectionné via **Monkey C: Edit Products** dans VS Code.

---

## Dépannage

| Problème | Cause probable | Solution |
|----------|---------------|----------|
| `monkeyc: command not found` | PATH non configuré | `source ~/.bash_profile` ou relancer le terminal |
| `GLIBC_2.38' not found` | Ubuntu trop ancien | Mettre à niveau vers Ubuntu 24.04 (Étape 1) |
| `libsecret-1.so.0: cannot open shared object file` | Bibliothèque manquante | `sudo apt install libsecret-1-0` |
| `libwebkit2gtk-4.1.so.0: cannot open shared object file` | Bibliothèque manquante | `sudo apt install libwebkit2gtk-4.1-0` |
| Fenêtre SDK Manager ne s'affiche pas | Pas de serveur X11 dans WSL | Installer et configurer VcXsrv (Étape 3) |
| Téléchargement bloqué dans l'assistant | Réseau/proxy | Réessayer, vérifier la connexion, ou télécharger manuellement depuis Windows |
| `current-sdk.cfg not found` | SDK Manager pas terminé | Relancer le SDK Manager et terminer l'installation |
| `Unable to load private key: ... InvalidKeyException: invalid key format` | Clé développeur au format PEM passée au compilateur | Pointer `monkeyC.developerKeyPath` (ou l'option `-y`) vers `developer_key.der` et non `developer_key.pem` (voir Étape 8) |

---

## Liens utiles

- [Téléchargement SDK Garmin](https://developer.garmin.com/connect-iq/sdk/)
- [Documentation Connect IQ](https://developer.garmin.com/connect-iq/)
- [Référence API Monkey C](https://developer.garmin.com/connect-iq/api-docs/)
- [VcXsrv (serveur X11 Windows)](https://sourceforge.net/projects/vcxsrv/)

---

*Document généré pour le projet Garmin Cadran Montre — fēnix 9 (51 mm)*
