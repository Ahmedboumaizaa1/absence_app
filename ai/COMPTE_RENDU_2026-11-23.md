# Compte-rendu — revue et améliorations de l'application

- **Date** : 23/11/2026
- **Agent utilisé** : assistant IA utilisant Copilot SDK dans VS Code
- **Modèle** : non indiqué dans l'environnement
- **Projet** : application Flutter de gestion de l'assiduité

## Résumé des échanges

Le demandeur a demandé le lancement de l'application, une connexion plus professionnelle
et des questions d'assistance adaptées aux rôles. Une revue a ensuite comparé les
fonctionnalités existantes à l'objectif de plateforme centralisée pour étudiants,
enseignants et direction.

La suite de la discussion a demandé un jeu de démonstration plus complet, des profils
pour les trois rôles, la possibilité pour les enseignants d'ajouter leurs classes/salles
et une nouvelle palette, puis la vérification que rien d'important n'a été oublié.

## Changements réalisés

- Remplacement du sélecteur de profils par un écran de connexion avec uniquement les
  champs e-mail et mot de passe. Les comptes de démonstration sont identifiés par e-mail ;
  le mot de passe partagé est `demo123`.
- Personnalisation du message d'accueil, des suggestions et des réponses de l'assistant
  selon le rôle connecté (étudiant, enseignant, directeur) en anglais, français et tunisien.
- Vérification du routage des questions : ajout de formes plurielles françaises et d'une
  formulation tunisienne pour que les suggestions affichées déclenchent la bonne réponse.
- Ajout de tests de connexion et de suggestions/réponses spécifiques aux rôles.
- Correction du taux d'assiduité pour qu'un historique vide affiche 0 % au lieu de 100 %.
- Création de la direction visuelle « Campus Pulse » : surfaces claires, badges de rôle,
  navigation de marque et tableau de bord avec indicateur circulaire.
- Remplacement de la palette verte par une identité indigo/violet, corail et aqua, cohérente
  dans les thèmes clair/sombre et les bannières des espaces.
- Ajout de trois onglets bonus sans retirer les onglets existants :
  - **Étudiant — Bilan** : indicateurs d'assiduité et progression par cours.
  - **Enseignant — Mes cours** : séances validées, réclamations en attente et appels à vérifier.
  - **Direction — Étudiants** : recherche, filtre du seuil d'alerte et historique individuel dépliable.
- Extension du jeu de démonstration à 10 étudiants, 5 enseignants, 1 directeur et 5 matières.
  Les comptes utilisent des e-mails uniques `prenom.nom@demo.assiduite.tn` et le mot de passe
  de démonstration partagé `demo123`.
- Ajout d'une fiche profil pour chaque rôle, accessible depuis l'icône de compte. Les étudiants
  y voient leur classe et leur assiduité, les enseignants leurs matières et leurs affectations
  classe/salle (ajout possible depuis la fiche), et la direction les effectifs et le seuil d'alerte.
- L'ajout d'une affectation de classe/salle enseignant est inscrit au journal d'audit.
- Comptes de démonstration (mot de passe commun : `demo123`) :

| Profil | E-mail | Matière / classe |
|---|---|---|
| Amine Gharbi — étudiant | `amine.gharbi@demo.assiduite.tn` | L1 Informatique · Groupe A |
| Sarra Mejri — étudiante | `sarra.mejri@demo.assiduite.tn` | L1 Informatique · Groupe A |
| Yassine Hamdi — étudiant | `yassine.hamdi@demo.assiduite.tn` | L1 Informatique · Groupe A |
| Lina Chaabane — étudiante | `lina.chaabane@demo.assiduite.tn` | L1 Informatique · Groupe A |
| Nour Ben Amor — étudiante | `nour.ben.amor@demo.assiduite.tn` | L1 Informatique · Groupe A |
| Adam Gharbi — étudiant | `adam.gharbi@demo.assiduite.tn` | L1 Informatique · Groupe B |
| Mariem Kacem — étudiante | `mariem.kacem@demo.assiduite.tn` | L1 Informatique · Groupe B |
| Wassim Ben Youssef — étudiant | `wassim.ben.youssef@demo.assiduite.tn` | L1 Informatique · Groupe B |
| Yasmine Jaziri — étudiante | `yasmine.jaziri@demo.assiduite.tn` | L1 Informatique · Groupe B |
| Fares Mansour — étudiant | `fares.mansour@demo.assiduite.tn` | L1 Informatique · Groupe B |
| Mme Trabelsi — enseignante | `trabelsi@demo.assiduite.tn` | Algorithmique |
| M. Ben Salah — enseignant | `ben.salah@demo.assiduite.tn` | Bases de données |
| Mme Bouaziz — enseignante | `bouaziz@demo.assiduite.tn` | Réseaux |
| M. Khelifi — enseignant | `khelifi@demo.assiduite.tn` | Anglais |
| M. Jebali — enseignant | `jebali@demo.assiduite.tn` | Sécurité informatique |
| M. Karray — directeur | `karray@demo.assiduite.tn` | Direction |
- Validation visuelle sur l'émulateur Android pour les écrans de connexion, étudiant et
  direction.
- Génération de la plateforme Android et lancement de l'application sur l'émulateur
  Android API 36. Le premier lancement a révélé une contrainte de hauteur négative sur
  l'écran de connexion ; celle-ci a été corrigée avant de relancer l'application.

## Vérification de l'objectif

Les parcours principaux sont présents dans la démo :

- **Étudiant** : emploi du temps, auto-déclaration présent/absent, historique et taux
  d'assiduité, réclamation contre une absence validée et escalade après rejet.
- **Enseignant** : accès aux séances de ses cours, appel, correction et validation,
  traitement des réclamations.
- **Direction** : tableau de bord global, étudiants au-dessus du seuil, litiges escaladés,
  décision finale et journal d'audit.
- **Emploi du temps** : sélection d'un jour et ouverture de la séance correspondante.
- **Traçabilité** : connexion, déclarations, corrections, validations et étapes de
  réclamation sont horodatées et associées à un acteur dans le journal.
- **Répertoire AI** : ce compte-rendu complète celui du 16/11/2026.
- **Vérification logique** : un taux d'assiduité sans aucun enregistrement est maintenant
  égal à 0 % ; le comportement est couvert par un test.

## Écarts et limites à traiter avant un usage réel

1. **Authentification non sécurisée** : les identifiants sont simulés côté client et le
   mot de passe `demo123` est partagé. Il faut une authentification réelle (idéalement SSO
   de l'établissement) et des autorisations côté serveur.
2. **Données non persistées** : comptes, emplois du temps, présences, réclamations et
   journal sont en mémoire et sont réinitialisés au redémarrage. Une API/base de données
   avec sauvegarde et contrôle d'accès est nécessaire.
3. **Données pédagogiques fictives** : l'application utilise dix étudiants, cinq
   enseignants, un directeur et cinq matières avec un jeu d'horaires codé en dur. Les
   classes, inscriptions, cours et emplois du temps réels doivent être intégrés.
4. **Affectations de profil non reliées aux inscriptions** : les classes/salles ajoutées
   depuis le profil enseignant sont des données de démonstration en mémoire et ne modifient
   pas les listes d'étudiants ni les séances déjà planifiées.
5. **Règle d'alerte fixe** : le seuil est codé à deux absences ; il n'est pas configurable
   selon le règlement de l'établissement, la classe ou le cours.
6. **Appel initialisé à « présent »** : les étudiants sans déclaration sont préremplis
   comme présents dans le brouillon enseignant. Cela peut produire une présence incorrecte
   si l'appel est validé sans vérification. Il faut décider si un état « non renseigné »
   est requis et empêcher la validation tant que chaque étudiant n'a pas été vérifié.
7. **Notifications absentes** : aucune notification n'avertit les étudiants des
   validations/décisions, ni les enseignants et la direction des demandes en attente.
8. **Journal non durable** : l'audit est consultable dans l'application mais disparaît
   au redémarrage ; en production, il doit être conservé de manière persistante et protégé
   contre les modifications non autorisées.
9. **Assistant à règles, pas IA générative** : les réponses proviennent d'une liste de
   mots-clés et de textes prédéfinis ; aucun modèle d'IA ni service conversationnel n'est
   connecté. Les questions non reconnues reçoivent une réponse générale. Une intégration
   IA réelle demanderait un choix de fournisseur, une politique de confidentialité et des
   garde-fous adaptés.

## Questions ouvertes

- Quel fournisseur d'identité ou SSO et quel backend/base de données l'établissement
  souhaite-t-il utiliser ?
- Le statut « présent » par défaut est-il acceptable, ou faut-il exiger une sélection
  explicite de chaque statut avant validation ?
- Quels seuils, règles de justification et délais de réclamation s'appliquent ?
- Faut-il importer les emplois du temps et inscriptions depuis un système existant ?
- Quelles notifications sont requises et par quels canaux ?

## Validation technique

- Tests couvrant les 10 étudiants, 5 enseignants, l'unicité des e-mails et l'ajout d'une
  affectation classe/salle depuis un profil enseignant.
- `flutter analyze` : réussi, aucun problème signalé.
- `flutter test` : réussi, tous les tests passent.
- `flutter run -d emulator-5554` : version mise à jour compilée, installée et ouverte ;
  `MainActivity` est l'activité au premier plan sur l'émulateur Android API 36.
- `flutter build web --release` : réussi. Flutter a affiché un avertissement non bloquant
  concernant la police CupertinoIcons, absente des assets utilisés.
- `flutter run -d emulator-5554` : application installée et ouverte dans l'émulateur
  Android API 36 ; l'activité de l'application est au premier plan après la refonte.
- Après ajout des écrans bonus, `flutter test` passe et `flutter analyze` ne signale
  aucun problème ; la version Android a été recompilée et lancée.
- La plateforme iOS n'a pas été générée/testée : la compilation et le simulateur iOS
  nécessitent macOS et Xcode.
