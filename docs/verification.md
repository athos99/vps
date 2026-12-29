# Vérification de la livraison — 29 décembre 2026

## Sources

- Les trois pages d'origine du dépôt VPS ont été reprises depuis les sources
  du projet consulté lors de la livraison précédente (commit
  afdb17f4d1b9c53835650f8e0819f29b227e3729). Leur présentation est conservée ;
  seule la connexion SQL et le texte de confirmation sont adaptés à PostgreSQL.
- La branche main du dépôt GitHub athos99/symfony-ux a été vérifiée le
  29 décembre 2026 : 73bec8d511b6a82ed42ae134240eada17b858665.
  Son Dockerfile, composer.json, configuration Doctrine/PostgreSQL,
  package.json, Vite, .env.dist, .dockerignore et configuration Symfony
  ont été consultés. Le commit est épinglé dans infra/symfony-ux.ref.
- La recette de build du projet VPS est autonome ; le dépôt Symfony
  n'a pas été modifié et aucune modification n'a été publiée sur GitHub.

## Contrôles effectués

- Syntaxe Bash et sh de tous les scripts.
- Lecture YAML du Compose, du workflow et de la configuration Symfony ;
  syntaxe Bash des étapes run du workflow.
- Contrôle statique : un serveur PostgreSQL, quatre bases/rôles attendus,
  un seul service avec ports hôtes, réseaux SQL internes, références aux
  secrets et aux réseaux présentes, plafond mémoire de 1 264 Mio.
- Vérification statique des DSN PostgreSQL et du contrôle current_database()
  des trois applications, et vérification du mode non exécutable du
  script de création des bases (sourcé par l'image PostgreSQL officielle).
- Exécution isolée de scripts/init.sh avec un substitut htpasswd :
  validation du format, conservation des secrets à la seconde exécution,
  refus de régénérer un secret manquant après initialisation.
  Le hash de test n'est pas valide et n'est pas livré.
- Test du lecteur de .env : rejet d'une variable dupliquée et d'une valeur
  de domaine invalide. Aucun code shell provenant de .env n'est évalué.
- Exécution de scripts/build-images.sh contre un dépôt Git de test local et
  un moteur Docker simulé : contrôle des tags et des contextes nommés,
  de la liste blanche des fichiers, de l'exclusion de secrets, de fichiers
  hors Git et d'anciens assets compilés.
- Simulation de scripts/deploy.sh : succès, enregistrement du SHA,
  échec du démarrage, retour au tag précédent.
- Test d'intégrité de l'archive ZIP et des chemins de livraison ; présence
  des deux fichiers agents et de la documentation ; aucun secret ou
  fichier .env réel intégré.

## Contrôles restant à réaliser

Docker Engine/Compose, PHP, Caddy, htpasswd et PostgreSQL ne sont pas
disponibles dans l'environnement de préparation. Il n'a pas été possible
d'exécuter :

- docker compose config avec le moteur Compose lui-même ;
- la construction et le démarrage réels des images, Composer install,
  Yarn build, la compilation du cache Symfony ;
- la validation réelle du Caddyfile et l'authentification bcrypt ;
- le contrôle HTTP, PostgreSQL et la validation de l'isolation des rôles ;
- les tests PHP et bin/verify du dépôt Symfony dans son conteneur php85 ;
- les mesures réelles de RAM et d'espace disque ;
- l'émission de certificats, la connexion aux fournisseurs IA ou le SSE réel.

Le workflow inclus dans l'archive exécute les contrôles de démarrage, PHP,
HTTP, assets et isolation SQL avec des secrets éphémères, avant de publier
les images sur main. Les tests fonctionnels de la console IA nécessitant des
clés autorisées restent manuels. Les plafonds mémoire sont un
dimensionnement initial, pas une mesure ; valider la pile localement
avant de la déployer chez Infomaniak.
