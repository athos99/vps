# VPS — quatre applications PHP, un PostgreSQL

**Nouvelle livraison : 29 décembre 2026.** Ce projet remplace l'ancienne
configuration. Il est conçu pour un compte SSH `user`, une VM Debian 13 de
2 Go de RAM et 20 Go de disque, et un futur VPS Cloud Infomaniak.

Le dépôt infrastructure est [athos99/vps](https://github.com/athos99/vps).
Il contient le code complet des trois démonstrations PHP. Le quatrième
projet, [athos99/symfony-ux](https://github.com/athos99/symfony-ux), reste un
dépôt Git indépendant. **Aucun patch ni fichier à ajouter dans Symfony.**
Le VPS contient sa recette de build et récupère un commit du dépôt externe.

## 1. Architecture

```text
PC / navigateur
       |
 HTTP 80 / HTTPS 443
       |
     Caddy
       |
       +-- app1.test -------- PHP 8.5 Apache --> PostgreSQL / app1
       +-- app2.test -------- PHP 8.5 Apache --> PostgreSQL / app2
       +-- app3.test -------- PHP 8.5 Apache --> PostgreSQL / app3
       +-- symfony-ux.test --- PHP 8.5 Apache --> PostgreSQL / symfony_ux
                               Symfony 8.1, Vite, Yarn
```

Un seul serveur de base de données, PostgreSQL 16, quatre bases et quatre
rôles distincts. Chaque application n'a accès qu'à sa propre base. Les
conteneurs web ont un réseau frontal et un réseau SQL séparés ; PostgreSQL
est uniquement sur les réseaux SQL internes. Seuls les ports 80 et 443 de
Caddy sont publiés. Aucun service MySQL ou MariaDB n'est installé.

| Site | URL locale | Sources |
|---|---|---|
| Le lac | http://app1.test/ | sites/app1/public/index.php |
| Les vignes | http://app2.test/ | sites/app2/public/index.php |
| Les sommets | http://app3.test/ | sites/app3/public/index.php |
| Symfony UX | http://symfony-ux.test/ | dépôt externe athos99/symfony-ux |

Les trois démonstrations vérifient réellement leur connexion PostgreSQL.
Symfony conserve ses routes, ses assets et son code d'origine ; son Dockerfile
historique et son environnement de développement ne sont pas modifiés.

### Budget de ressources (VM 2 Go / 20 Go)

| Conteneur | Plafond mémoire |
|---|---:|
| Caddy | 96 Mio |
| PostgreSQL | 320 Mio |
| app1 | 112 Mio |
| app2 | 112 Mio |
| app3 | 112 Mio |
| Symfony UX | 512 Mio |
| **Total des plafonds** | **1 264 Mio** |

Les services redémarrent automatiquement avec Docker après un redémarrage du
serveur, sauf s'ils ont été volontairement arrêtés.

Le serveur PostgreSQL limite notamment son cache partagé à 64 Mio et ses
connexions à 25. Les trois petites applications n'ont qu'un processus
Apache de travail chacune ; Symfony en a deux. C'est un profil de
démonstration à faible concurrence, non un dimensionnement de production
garanti. La marge restante est destinée à Debian et Docker. Un processus
IA long peut monopoliser un worker. Mesurer `docker stats` et les erreurs OOM
avant d'accroître la charge.

**Ne pas compiler les quatre images dans la VM de 2 Go.** Construire sur
le PC ou dans GitHub Actions. Les quatre images PHP partagent le même socle,
les dépendances de build et Node ne sont pas dans les images de production.
Les journaux Docker sont plafonnés (2 fichiers de 5 Mio par service).

## 2. Organisation du projet

```text
vps/
├── .AGENTS / AGENTS.md
├── .env.example
├── .github/workflows/vps.yml
├── compose.yaml
├── Dockerfile
├── infra/
│   ├── Caddyfile
│   ├── symfony-ux.ref
│   ├── apache/
│   ├── postgres/10-apps.sh
│   └── symfony/
├── scripts/
│   ├── install-debian.sh
│   ├── init.sh
│   ├── build-images.sh
│   ├── check.sh / check-db.php
│   ├── deploy.sh
│   └── backup.sh
├── sites/
│   ├── app1/public/index.php
│   ├── app2/public/index.php
│   └── app3/public/index.php
└── docs/verification.md
```

Le fichier `infra/symfony-ux.ref` contient le SHA complet du commit Symfony
à intégrer. Au build, le script récupère ce commit sur GitHub et exporte
uniquement les sources nécessaires. Il n'inclut ni les secrets, ni le
répertoire .git, ni les dépendances locales. Le Dockerfile du VPS compile
Composer et Vite, puis construit une image PHP 8.5/Apache indépendante.
Le dépôt Symfony-UX n'est jamais modifié par l'installation.

Le projet Compose porte le nom `vps-pg` et utilise ses propres volumes.
Il ne reprend pas l'ancienne pile SQL. Si elle tourne encore, l'arrêter
depuis **son** répertoire avec `sudo docker compose down` (sans -v) avant
de démarrer la nouvelle. Ne pas supprimer d'anciens volumes avant d'avoir
sauvegardé les données utiles. La nouvelle pile crée quatre bases vierges.

## 3. Installation et déploiement : choisir un parcours

| Parcours | Construction | Exécution |
|---|---|---|
| Tester sur le PC (optionnel) | WSL2 + Docker Desktop | PC |
| Simuler le VPS (recommandé) | GitHub Actions ou PC | VM Debian 13, 2 Go / 20 Go |
| VPS Infomaniak | GitHub Actions | VPS Cloud Debian 13 |

Les mêmes fichiers et images sont utilisés partout. Chaque serveur génère
ses propres secrets. Ne jamais transférer le dossier `secrets/` de test
vers la production.

## 4. Préparer le projet sur le PC

Décompresser l'archive `vps-postgresql-complet.zip` dans un dossier de
travail neuf. Exemple sous WSL2 :

```bash
mkdir -p ~/www/vps-pg
unzip /chemin/vps-postgresql-complet.zip -d ~/www/vps-pg
cd ~/www/vps-pg/vps
ls -la
```

Le fichier `compose.yaml` se trouve directement dans ce dossier. Les fichiers
cachés .github, .env.example et .AGENTS font partie de l'archive.

### 4.1 Construire et tester directement sur le PC (optionnel)

Utiliser Docker Desktop avec l'intégration WSL2 ou un daemon Linux existant.
Vérifier `docker version`, `docker compose version` et `docker buildx version`.
Dans WSL, installer les petits utilitaires si nécessaires :

```bash
sudo apt update
sudo apt install -y git curl openssl apache2-utils unzip
bash scripts/init.sh
```

Dans .env, remplacer uniquement WEB_BIND par 127.0.0.1 pour le test PC :

```dotenv
BASE_DOMAIN=test
SITE_SCHEME=http
WEB_BIND=127.0.0.1
PUBLIC_PORT_SUFFIX=
IMAGE_PREFIX=local/vps-pg
IMAGE_TAG=dev
```

```bash
bash scripts/build-images.sh all
docker compose config --quiet
docker compose up -d --pull missing --wait --wait-timeout 180
bash scripts/check.sh
```

Sur Windows, ouvrir le fichier
`C:\Windows\System32\drivers\etc\hosts` en administrateur et ajouter :

```text
127.0.0.1 app1.test app2.test app3.test symfony-ux.test
```

Ouvrir les quatre URL. Pour Symfony, le login HTTP est `user` et le mot
de passe est généré dans `secrets/symfony_http_password`. Il est distinct du
compte SSH. Le consulter en privé (ne pas le publier) :

```bash
cat secrets/symfony_http_password
```

Quand tu as terminé, `docker compose down` arrête la pile sans supprimer
les bases. Les ports 80/443 doivent être libres avant de démarrer une
autre pile sur le même hôte. Ne pas utiliser `down -v`.

### 4.2 Modifier le code sur le PC

Les fichiers PHP des trois exemples sont dans le dépôt VPS. Ils sont copiés
dans les images au build, pas montés en écriture en production.

```bash
# Modifier sites/app2/public/index.php, puis :
bash scripts/build-images.sh app2
docker compose up -d --no-deps --force-recreate --pull never app2
bash scripts/check.sh
```

Symfony reste indépendant : continuer à le développer dans son dépôt
et son environnement `php85` habituel. Pour tester un commit local non
encore publié, faire un commit dans Symfony, puis construire uniquement
son image depuis le dépôt VPS avec IMAGE_TAG=dev :

```bash
UX_SOURCE_DIR="$HOME/www/symfony-ux" bash scripts/build-images.sh symfony-ux
docker compose up -d --no-deps --force-recreate --pull never symfony-ux
bash scripts/check.sh
```

Le build utilise le commit HEAD, pas les changements non commités, ce qui
évite de copier des fichiers locaux sensibles. Sans UX_SOURCE_DIR, le build
récupère automatiquement le commit indiqué dans `infra/symfony-ux.ref`.

## 5. Préparer ta VM Debian 13

### 5.1 Réseau et résolution locale

La VM est déjà installée avec le compte `user`. Depuis son terminal,
relever l'adresse :

```bash
hostname -I
free -h
df -h /
uname -m
```

L'exemple suivant suppose une IP **illustrative** 192.168.56.101, accessible
depuis Windows par le réseau privé de la VM. Remplacer cette valeur par
l'adresse réelle. Dans le fichier hosts Windows, conserver les entrées
existantes et ajouter :

```text
192.168.56.101 test app1.test app2.test app3.test symfony-ux.test
```

Depuis PowerShell ou WSL :

```bash
ssh user@test
```

L'alias `test` désigne la VM ; les quatre sous-domaines pointent sur la
même IP. Caddy sélectionne le bon site selon le nom HTTP. Le suffixe est
toujours **.test** (y compris app2.test).

Si la VM utilise NAT uniquement, une autre possibilité consiste à rediriger
dans l'hyperviseur le port Windows 2222 vers le port 22 de Debian et le port
Windows 8080 vers le port 80. Lier les redirections à 127.0.0.1 côté Windows.
Dans ce cas, utiliser les entrées hosts avec 127.0.0.1, SSH
`ssh -p 2222 user@test` et les URL `http://app1.test:8080/`, etc.
Dans le .env de la VM, mettre PUBLIC_PORT_SUFFIX=:8080 (Caddy continue
d'écouter sur 80 dans la VM). Ne pas exposer la VM de test à Internet.

### 5.2 Transférer l'archive

Depuis le PC dans le dossier contenant l'archive téléchargée :

```bash
scp vps-postgresql-complet.zip user@test:~/
ssh user@test
```

Pour le NAT, utiliser `scp -P 2222 ...` et `ssh -p 2222 ...`.

Sur Debian, installer le projet sous /opt/vps-pg. Le compte SSH est
toujours user ; sudo exécute les opérations d'administration.

```bash
sudo apt update
sudo apt install -y unzip
tmp=$(mktemp -d)
unzip ~/vps-postgresql-complet.zip -d "$tmp"
sudo mkdir -p /opt/vps-pg
sudo cp -a "$tmp/vps/." /opt/vps-pg/
cd /opt/vps-pg
sudo chown -R root:root /opt/vps-pg
sudo chmod -R go-w /opt/vps-pg
sudo chmod 644 infra/postgres/10-apps.sh
```

Cette procédure suppose une installation **neuve** de vps-pg. Si le
répertoire existe déjà, suivre la section 8 pour une mise à jour propre
et ne pas écraser .env, secrets, ni les volumes.

### 5.3 Installer Docker et initialiser la configuration

Sur Debian 13 :

```bash
cd /opt/vps-pg
sudo bash scripts/install-debian.sh
sudo docker compose version
sudo bash scripts/init.sh
sudoedit /opt/vps-pg/.env
```

Le script d'installation utilise le dépôt Docker officiel pour Debian
Trixie. Il ne désinstalle pas un moteur existant ni des paquets concurrents
sans intervention. Il installe aussi Git, curl, OpenSSL, unzip et htpasswd.
Si une installation précédente existe, examiner les incompatibilités avec
le guide officiel avant de remplacer des paquets.

Pour un accès direct depuis le PC par IP privée, garder :

```dotenv
BASE_DOMAIN=test
SITE_SCHEME=http
WEB_BIND=0.0.0.0
PUBLIC_PORT_SUFFIX=
IMAGE_PREFIX=local/vps-pg
IMAGE_TAG=dev
```

Le port 80 de la VM est publié sur son réseau privé. Éviter une VM bridgée
accessible à tout le LAN si le site utilise HTTP et des identifiants réels.

### 5.4 Déployer dans la VM sans compiler (images construites sur le PC)

Sur le PC WSL, après la construction de la section 4.1 :

```bash
cd ~/www/vps-pg/vps
# Arrêter le test PC si tu veux utiliser les mêmes URL .test dans la VM.
docker compose down
docker save local/vps-pg-app1:dev local/vps-pg-app2:dev \
  local/vps-pg-app3:dev local/vps-pg-symfony-ux:dev | gzip -1 > vps-images.tar.gz
scp vps-images.tar.gz user@test:~/
```

Sur la VM :

```bash
ssh user@test
sudo docker load -i ~/vps-images.tar.gz
cd /opt/vps-pg
sudo docker compose config --quiet
sudo docker compose up -d --pull missing --wait --wait-timeout 180
sudo bash scripts/check.sh
sudo docker compose ps
```

Caddy et PostgreSQL sont téléchargés depuis leurs registres officiels si
absents. Les quatre images applicatives sont déjà chargées. Après contrôle,
supprimer uniquement le fichier de transfert si tu n'en as plus besoin,
pour récupérer de la place sur les 20 Go. Si Windows utilise NAT, adapter
SCP/SSH comme indiqué plus haut.

Depuis Windows, remplacer éventuellement les entrées hosts qui visaient
127.0.0.1 par l'adresse de la VM privée (section 5.1), puis ouvrir
http://app1.test/, http://app2.test/, http://app3.test/ et http://symfony-ux.test/.
Pour Symfony, consulter le mot de passe de **cette** VM avec
`sudo cat /opt/vps-pg/secrets/symfony_http_password`.

## 6. Déployer avec GitHub et GHCR (méthode recommandée)

C'est la voie normale pour la VM et le VPS Infomaniak. GitHub construit
et teste, le serveur télécharge ; aucun Composer/Node/build sur le serveur.

### 6.1 Mettre la nouvelle archive dans athos99/vps

Si tu veux remplacer le contenu actuel du dépôt GitHub par cette nouvelle
version, ne pas simplement copier par-dessus l'ancien projet : de vieux
fichiers Compose et workflows risqueraient de rester.

Depuis WSL, cloner dans un nouveau dossier propre (garder le dépôt
historique et le travail local existants). Exemple, après extraction :

```bash
cd ~/www
git clone https://github.com/athos99/vps.git vps-github
cd vps-github
git switch -c vps-postgresql
git status --short
# Uniquement dans ce clone propre : retire les anciens fichiers suivis,
# sans supprimer l'historique ni les fichiers de ton autre copie.
git rm -r -- .
tmp=$(mktemp -d)
unzip /chemin/vps-postgresql-complet.zip -d "$tmp"
cp -a "$tmp/vps/." .
git status --short
git add .
git diff --cached --check
git ls-files -- .env secrets
# La dernière commande ne doit rien afficher.
git commit -m "VPS PostgreSQL avec Symfony UX externe"
git push -u origin vps-postgresql
```

La nouvelle extraction dans un dossier temporaire garantit que les secrets
et les archives d'images issus de tes tests locaux ne sont pas recopiés.
Ne jamais committer de secrets.

Créer une pull request vers main et vérifier les contrôles. Fusionner
après réussite. La publication GHCR intervient uniquement après un build
et un test réussis sur main, avec les droits GitHub Actions nécessaires.
Le workflow est inclus dans le dépôt VPS ; aucun workflow supplémentaire
dans le dépôt Symfony n'est requis.

### 6.2 Mettre à jour Symfony depuis son dépôt externe

Après avoir poussé tes changements dans athos99/symfony-ux, relever le SHA
de main depuis ton poste :

```bash
git ls-remote https://github.com/athos99/symfony-ux.git refs/heads/main
```

Copier le SHA complet (40 caractères hexadécimaux) dans
`infra/symfony-ux.ref` du dépôt VPS, examiner les différences, committer
et publier la modification via une pull request sur VPS. Le workflow
récupère exactement cette version. Cela rend chaque livraison reproductible
quant aux sources, sans dépendre d'un déplacement ultérieur de main.
Les images de base et les outils de build sont encore référencés par
tags de version : pour une reproductibilité stricte, les figer par digest
après validation des mises à jour.

### 6.3 Récupérer la version publiée

Dans GitHub → athos99/vps → Actions → VPS PostgreSQL, attendre le succès
du workflow sur main. Son résumé fournit le SHA de la livraison. Les
quatre images sont :

```text
ghcr.io/athos99/vps-pg-app1:SHA
ghcr.io/athos99/vps-pg-app2:SHA
ghcr.io/athos99/vps-pg-app3:SHA
ghcr.io/athos99/vps-pg-symfony-ux:SHA
```

Les quatre tags sont le même SHA **du dépôt VPS**, pas le SHA du dépôt Symfony.
Celui de Symfony est épinglé dans le fichier ref et dans le label OCI
revision de son image.

Sur la VM, préparer .env :

```bash
ssh user@test
cd /opt/vps-pg
sudoedit .env
```

Remplacer IMAGE_PREFIX par `ghcr.io/athos99/vps-pg`. Au premier déploiement,
IMAGE_TAG peut rester dev : le script enregistre le SHA après la recette.
Si les paquets GHCR sont privés, utiliser un jeton GitHub classique
`read:packages` autorisé sur les quatre paquets. Ne pas l'inscrire dans Git :

```bash
sudo -v
read -rsp "Jeton GHCR : " GHCR_TOKEN
echo
printf '%s' "$GHCR_TOKEN" | sudo docker login ghcr.io -u athos99 --password-stdin
unset GHCR_TOKEN
```

Protéger la configuration Docker de root, qui peut conserver les
identifiants de façon réversible. Pour des paquets publics, pas de login.
Puis remplacer SHA ci-dessous par celui réellement publié :

```bash
sudo bash scripts/deploy.sh SHA
sudo docker compose ps
sudo bash scripts/check.sh
```

Le script télécharge les images, démarre la pile, contrôle l'accès HTTP,
les assets, l'authentification de Symfony et l'isolation des quatre bases.
Il enregistre la version seulement si tout réussit. En cas d'échec, il
tente un retour aux images précédentes encore présentes.

**Le workflow ne se connecte pas automatiquement au VPS.** Il publie les
images ; tu déclenches le déploiement en SSH avec user et sudo, après
validation. Aucun secret SSH de production n'est nécessaire dans GitHub.
Cette décision évite une activation ou un déploiement public imprévu.

## 7. Installer chez Infomaniak

### 7.1 Préparer le VPS Cloud Debian 13

Dans le [Manager Infomaniak](https://manager.infomaniak.com/), ouvrir
le VPS Cloud et choisir Debian 13 si disponible. Relever son adresse
IPv4 publique et configurer l'accès SSH par clé publique. Si le compte
initial fourni par Infomaniak est différent de user, utiliser ce compte
pour la première connexion et créer user seulement s'il n'existe pas
déjà :

```bash
sudo adduser user
sudo usermod -aG sudo user
```

Configurer ensuite sa propre clé publique SSH (jamais la clé privée sur
le VPS). Si user existe déjà, ne pas recréer son compte ou remplacer ses
clés. Tester la connexion `ssh user@IP_PUBLIQUE` depuis un second terminal
avant de fermer la session administrative. Pour une nouvelle installation,
voir le guide Infomaniak de première connexion SSH.

Vérifier `free -h`, `df -h`, `lsblk -f` et `uname -m`. Un volume de
stockage séparé peut nécessiter une configuration de montage ; ne jamais
formater un volume existant sans sauvegarde. Vérifier en particulier l'espace
réel disponible pour /var/lib/docker. Les images GitHub fournies sont
construites en linux/amd64 ; si le serveur est ARM, utiliser un build adapté.

Le pare-feu doit autoriser le port SSH d'administration (22 normalement)
et, lorsqu'un domaine public est configuré, TCP 80 et 443. Ne publier
aucun port PostgreSQL ni Apache. Attention : les ports publiés par
Docker peuvent contourner certaines règles UFW. Configurer le filtrage
réseau du fournisseur et, si nécessaire, le filtrage Docker, sans perdre SSH.

### 7.2 Déployer même si tu n'as pas encore de domaine

Depuis le PC, transférer la même archive :

```bash
scp vps-postgresql-complet.zip user@IP_PUBLIQUE:~/
ssh user@IP_PUBLIQUE
```

Reprendre les commandes d'extraction et d'installation des sections
5.2 et 5.3. Au lieu d'utiliser le réseau de la VM privée, éditer .env :

```dotenv
BASE_DOMAIN=test
SITE_SCHEME=http
WEB_BIND=127.0.0.1
PUBLIC_PORT_SUFFIX=:8080
IMAGE_PREFIX=ghcr.io/athos99/vps-pg
IMAGE_TAG=dev
```

Le frontal n'est alors accessible que sur la boucle locale du VPS.
Après l'authentification GHCR éventuelle, installer les images :

```bash
cd /opt/vps-pg
sudo bash scripts/deploy.sh SHA
sudo bash scripts/check.sh
```

Sur le **PC**, garder un terminal ouvert avec le tunnel SSH :

```bash
ssh -N -L 8080:127.0.0.1:80 user@IP_PUBLIQUE
```

Dans hosts Windows, faire pointer les quatre sous-domaines de test vers
127.0.0.1 et ouvrir les URL avec :8080. Attention, si les mêmes
app1.test, etc., désignent la VM locale, remplacer temporairement les
entrées hosts (ou utiliser un profil de navigateur/hosts distinct).
Le mot de passe HTTP Symfony ne traverse Internet qu'à l'intérieur
du tunnel SSH chiffré.

### 7.3 Activer le domaine public plus tard

Lorsque tu as choisi le nom de domaine (ici exemple.ch uniquement
à titre d'exemple), dans la zone DNS du domaine chez son fournisseur,
créer quatre enregistrements A vers l'IPv4 du VPS :

| Nom | IPv4 cible |
|---|---|
| app1.exemple.ch | IP du VPS |
| app2.exemple.ch | IP du VPS |
| app3.exemple.ch | IP du VPS |
| symfony-ux.exemple.ch | IP du VPS |

Ne pas ajouter d'AAAA si tu n'as pas configuré l'IPv6. L'exemple Compose
publie volontairement les interfaces IPv4. Laisser se propager les enregistrements
et vérifier qu'ils pointent vers le bon serveur. Ouvrir TCP 80/443 dans
le pare-feu Infomaniak. Sur le VPS :

```bash
cd /opt/vps-pg
sudoedit .env
```

Modifier seulement les paramètres de domaine, en conservant le préfixe
GHCR et le SHA déjà déployé :

```dotenv
BASE_DOMAIN=exemple.ch
SITE_SCHEME=https
WEB_BIND=0.0.0.0
PUBLIC_PORT_SUFFIX=
```

```bash
sudo docker compose config --quiet
sudo docker compose up -d --pull never --wait --wait-timeout 180
sudo bash scripts/check.sh
```

Caddy demande automatiquement les certificats TLS et redirige HTTP vers
HTTPS. Le domaine Symfony est automatiquement transmis à DEFAULT_URI.
Si le certificat n'est pas encore disponible, vérifier DNS, pare-feu et
journaux `sudo docker compose logs --tail=80 caddy` plutôt que désactiver
la validation TLS. La première émission peut prendre du temps.
Tester les quatre adresses HTTPS depuis le PC (hors entrées hosts .test).
Le volume caddy_data conserve certificats et clés. Aucun rebuild du code
ni modification dans Symfony n'est nécessaire pour ce changement.

## 8. Déploiements suivants et retour arrière

### Via GHCR (VM ou Infomaniak)

1. Modifier app1, app2 ou app3 dans le dépôt VPS, ou mettre à jour
   le SHA de Symfony dans infra/symfony-ux.ref.
2. Pousser les modifications via GitHub, vérifier la pull request et
   fusionner main ; attendre la publication de la version testée.
3. Depuis le PC, se connecter au serveur cible en SSH avec user.
4. Exécuter sur le serveur :

```bash
cd /opt/vps-pg
sudo bash scripts/backup.sh /var/backups/vps-pg
sudo bash scripts/deploy.sh NOUVEAU_SHA
sudo bash scripts/check.sh
```

Sur 20 Go, vérifier l'espace avant la sauvegarde et copier hors du VPS
les backups (voir section 10). Le script conserve l'ancien tag tant que
la nouvelle version ne passe pas la recette. Pour revenir manuellement
à un SHA précédent publié, lancer `sudo bash scripts/deploy.sh ANCIEN_SHA`.
Les tags par commit ne sont pas techniquement immuables si un mainteneur
les republie ; conserver les digests ou les images validées pour un rollback.

### Modifications d'infrastructure

Le script déploie les images applicatives. Il n'écrase jamais .env,
secrets/, Caddyfile, Compose ni scripts. Si ces fichiers changent,
récupérer une archive de la nouvelle version et examiner les différences
avant de remplacer les fichiers concernés dans /opt/vps-pg ; préserver
secrets et volumes. Pour une simple mise à jour du Caddyfile,
`sudo docker compose up -d --no-deps --force-recreate caddy` applique la
configuration (le certificat reste dans son volume). Si le changement
concerne le schéma SQL, suivre la procédure de migration explicite.

### Transfert manuel d'images dev (VM uniquement)

Reprendre la section 5.4 si tu n'utilises pas GHCR : reconstruire sur le
PC, transférer et charger les images dev, puis recréer les services
concernés :

```bash
sudo docker compose up -d --no-deps --force-recreate --pull never app2
# Ou pour Symfony :
sudo docker compose up -d --no-deps --force-recreate --pull never symfony-ux
sudo bash scripts/check.sh
```

Ceci suppose que les services de base sont déjà démarrés. Pour une
première installation, démarrer la pile complète.

## 9. Gestion des secrets, des bases et de Symfony

`scripts/init.sh` génère la configuration et les secrets aléatoires,
idempotents. Les secrets de base et clés applicatives sont des chaînes
hexadécimales de 64 caractères. À partir de la première initialisation
réussie, un fichier sentinelle empêche la régénération silencieuse d'un
secret existant manquant. Les fichiers ne sont jamais intégrés aux images,
au dépôt Git ou au workflow. Ils sont montés en lecture seule dans les
seuls conteneurs autorisés. Le dossier hôte est privé (0700), les fichiers
montés sont 0444 pour les UID internes, le mot de passe HTTP est 0600.

| Secret (sous secrets/) | Conteneur concerné |
|---|---|
| db_admin | postgres uniquement |
| db_app1, db_app2, db_app3 | postgres et le site correspondant |
| db_symfony_ux | postgres et symfony-ux |
| key_app1, key_app2, key_app3 | site correspondant |
| key_symfony_ux | Symfony APP_SECRET |
| symfony_http_password | hôte uniquement (mot de passe HTTP) |
| symfony_auth | Caddy (hash bcrypt du mot de passe) |
| openrouter_key, kilocode_key, opencode_key, qwen36_key, qwen38_key | Symfony, clés facultatives |

Le login HTTP Symfony est user. Le compte Linux user, lui, utilise sa
propre authentification SSH. Le bloc Caddy retire l'en-tête Authorization
avant d'envoyer la requête à Apache, et ne met pas en tampon les réponses
SSE. Les trois sites publics ne requièrent pas l'authentification HTTP.

Ne pas rendre publiques les consoles IA sans authentification applicative,
quotas et contrôle de l'usage des clés API. Les appels SSE ne sont pas
testés avec un fournisseur réel en CI. Les URL de certains fournisseurs
peuvent dépendre de réseaux professionnels : ne pas utiliser ni transférer
des clés professionnelles sans autorisation. Les secrets API sont vides
par défaut. Pour renseigner une clé autorisée sur le VPS :

```bash
cd /opt/vps-pg
sudoedit secrets/openrouter_key
sudo chmod 444 secrets/openrouter_key
sudo docker compose up -d --no-deps --force-recreate --pull never symfony-ux
```

Les quatre bases sont initialisées au premier démarrage, sur un volume
PostgreSQL vierge. Les rôles applicatifs ne sont pas administrateurs du
serveur ; ils sont propriétaires de leur seule base, pour permettre
les futures migrations. Le droit CONNECT public est retiré.

Une modification du fichier db_symfony_ux ou db_app1 ne modifie pas
le compte SQL déjà créé. Une rotation requiert une modification du rôle
dans PostgreSQL et une mise à jour coordonnée du secret, après sauvegarde.
Ne jamais supprimer le volume pour changer un mot de passe.

Commandes Symfony (au sein du VPS) :

```bash
sudo docker compose exec symfony-ux vps-console about
sudo docker compose exec symfony-ux vps-console doctrine:migrations:status
```

Le jour où des migrations métier existent, les examiner et sauvegarder
avant de lancer explicitement :

```bash
sudo docker compose exec symfony-ux vps-console doctrine:migrations:migrate --no-interaction
```

Les migrations ne sont pas automatiques et le rollback des images ne
restaure pas une base modifiée. Mailer est neutralisé (null://null), aucun
worker Messenger n'est démarré par cette configuration. Les données du
partage et les sessions Symfony sont conservées dans leurs volumes.
Le cache Symfony est recréé à chaque démarrage.

## 10. Exploitation sur 20 Go et sauvegardes

```bash
cd /opt/vps-pg
sudo docker compose ps
sudo docker stats --no-stream
sudo docker compose logs --tail=60 caddy postgres symfony-ux
free -h
df -h /
sudo docker system df
```

Les limites mémoire ne sont pas une mesure réelle de consommation. En
cas de blocage, vérifier les journaux et les éventuels OOM :

```bash
sudo docker inspect --format '{{.State.OOMKilled}}' "$(sudo docker compose ps -q symfony-ux)"
```

Si l'espace manque, retirer d'abord les archives d'images déjà transférées
et sauvegardes exportées. Examiner les images obsolètes puis retirer
seulement celles qui ne sont plus nécessaires au retour arrière. Éviter
`docker system prune -a`, `docker volume prune` et `docker compose down -v`
sur les serveurs contenant des données. Ne pas effacer les images
précédentes avant la recette complète. Sur le PC qui compile, le cache
BuildKit peut être nettoyé volontairement après contrôle.

Sauvegardes PostgreSQL :

```bash
cd /opt/vps-pg
sudo bash scripts/backup.sh /var/backups/vps-pg
```

Les quatre dumps sont validés au niveau de leur catalogue par pg_restore,
mais cela ne remplace pas une restauration testée. Sauvegarder également
la configuration .env, secrets/ et les volumes ux_share, ux_sessions,
caddy_data et caddy_config de manière privée et chiffrée. Les rôles PostgreSQL
peuvent être recréés par le script d'initialisation et les secrets sauvegardés.
Copier les sauvegardes hors du serveur ; ne pas saturer son disque
et ne pas stocker des secrets en clair dans Git ou un partage public.
Tester les restaurations dans un environnement isolé.

## 11. Vérifications et références

La recette exécutée avant livraison et les tests non réalisables sont
décrits dans `docs/verification.md`.

Sources officielles :

- [Docker Engine sur Debian 13](https://docs.docker.com/engine/install/debian/)
- [Docker Compose et secrets](https://docs.docker.com/compose/how-tos/use-secrets/)
- [Contextes nommés BuildKit](https://docs.docker.com/build/concepts/context/)
- [Caddy : HTTPS automatique](https://caddyserver.com/docs/automatic-https)
- [Caddy : authentification HTTP Basic](https://caddyserver.com/docs/caddyfile/directives/basic_auth)
- [GitHub Container Registry](https://docs.github.com/en/packages/working-with-a-github-packages-registry/working-with-the-container-registry)
- [Infomaniak : guide VPS Cloud/VPS Lite](https://www.infomaniak.com/fr/support/faq/2007/vps-cloud-vps-lite-guide-de-demarrage-et-prise-en-main-initiale)
- [Infomaniak : première connexion SSH](https://www.infomaniak.com/fr/support/faq/1973/vps-cloud-vps-lite-linux-effectuer-la-premiere-connexion-ssh-via-putty-ou-un-terminal-unix)
- [Infomaniak : gestion des enregistrements A et AAAA](https://www.infomaniak.com/fr/support/faq/2088/gerer-les-enregistrements-a-et-aaaa)
- [PostgreSQL : pg_dump](https://www.postgresql.org/docs/16/app-pgdump.html)
