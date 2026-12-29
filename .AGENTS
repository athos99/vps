# Consignes pour les agents IA — VPS PostgreSQL

## Périmètre et ressources

- Utiliser le français et les apostrophes droites. Ne modifier que ce qui
  est nécessaire, maintenir README.md et les consignes agents.
- Plateforme cible : VM Debian 13, 2 Go RAM et 20 Go disque. SSH : user.
  Infomaniak utilise la même pile ; le domaine public est configurable.
- Un seul SGBD PostgreSQL 16, quatre bases app1, app2, app3, symfony_ux,
  quatre rôles isolés. Ne pas introduire MySQL ou MariaDB.
- Applications locales : sites/app1..3/public. Conserver les trois
  démonstrations et leurs contrôles de santé PostgreSQL.
- Projet Symfony externe : https://github.com/athos99/symfony-ux/
  Il reste indépendant. Ne jamais copier le dépôt entier dans ce projet
  ni modifier ses workflows/Dockerfile pour l'intégration VPS.
  infra/symfony-ux.ref épingle son commit ; scripts/build-images.sh
  exporte les sources nécessaires dans un contexte BuildKit temporaire.
- Les quatre images partagent PHP 8.5/Apache ; Symfony utilise Composer
  verrouillé, Node 26, Yarn 1 et les assets Vite compilés.
  PHP 8.5 est un choix de mutualisation pour gagner de la place.
- Pas de build de production sur la VM 2 Go. Utiliser PC ou GitHub Actions.
  Conserver le budget mémoire 1 264 Mio au total (profil de démo).
- Caddy est le seul service à publier 80/443. Les réseaux SQL sont
  internes. BASE_DOMAIN=test, SITE_SCHEME=http par défaut ; passer à
  HTTPS pour un domaine public. Les consoles IA sont protégées par
  authentification HTTP Basic et le proxy relaie SSE.

## Sécurité et exploitation

- .env.example est publique. .env et secrets/ restent privés et hors Git,
  hors des images. Ne jamais afficher ou journaliser de secrets.
- Le compte SSH est user, les opérations Docker sur le serveur utilisent
  sudo. Pas de groupe Docker ni de clé CI de production par défaut.
- Garder le nom du projet Compose vps-pg et ses volumes ; une migration
  de schéma doit être explicite, précédée d'une sauvegarde.
- Ne jamais lancer down -v, volume prune, modifier une clé/permission,
  déployer, pousser ou supprimer des données sans demande explicite.
- La CI construit, teste et publie les quatre images taguées avec le SHA
  VPS sur main. Le déploiement reste manuel : scripts/deploy.sh SHA.
  Ne pas activer automatiquement une connexion SSH production.
- Ne pas contacter les fournisseurs IA réels lors des tests.
- scripts/init.sh ne doit jamais régénérer un secret existant.
  scripts/check.sh vérifie HTTP, auth, assets et isolation SQL.
- Respecter le workflow de développement du dépôt Symfony si une
  intervention sur son code est demandée ; lire son AGENTS.md.

## Recette à exécuter

- Syntaxe Bash, YAML et PHP ; contrôler Compose et l'absence de secrets
  dans les contextes de build.
- Construire les images sur PC/CI : bash scripts/build-images.sh all.
- Démarrer une pile de test, contrôler bash scripts/check.sh et les
  ressources. Vérifier manuellement le streaming SSE si une clé de test
  est autorisée. Ne pas lancer de tests IA distants sans autorisation.
- Documenter précisément les vérifications impossibles ou bloquées.
