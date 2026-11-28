# Assiduité — gestion centralisée des absences

Application Flutter de démonstration pour suivre l’assiduité des étudiants et gérer les appels, réclamations et décisions de l’établissement.

## Fonctionnalités

| Profil | Fonctionnalités |
|---|---|
| **Étudiant** | Consulter l’emploi du temps, se déclarer présent ou absent avant validation, consulter son historique et ses statistiques, déposer une réclamation contre une absence et l’escalader au directeur si elle est rejetée. |
| **Enseignant** | Consulter ses séances, renseigner l’appel (présent, en retard ou absent), corriger les déclarations, valider une séance complète et accepter ou rejeter les réclamations. Une séance validée est en lecture seule. |
| **Directeur** | Consulter le tableau de bord, les statistiques et le répertoire étudiant, prendre la décision finale sur les litiges, filtrer le journal d’audit, rouvrir une séance validée, régler le seuil d’alerte et réinitialiser les données de démonstration. |

### Règles métier

- Un étudiant sans statut explicite reste « Non renseigné » ; l’enseignant ne peut pas valider un appel incomplet.
- Seul l’enseignant affecté peut valider sa séance. Seul le directeur peut rouvrir une séance validée.
- Une réclamation acceptée transforme l’absence en « Absence justifiée ». Elle reste visible dans l’historique, mais n’entre ni dans le nombre d’absences non justifiées ni dans le taux d’assiduité.
- Le seuil d’alerte est modifiable par le directeur (valeur initiale : 2 absences non justifiées).
- Le journal d’audit conserve l’acteur et son rôle, l’action, l’élément concerné et les changements de statut. Il est trié du plus récent au plus ancien et filtrable par action ou utilisateur.

## Connexion de démonstration

Les comptes sont fournis dans l’application. Utiliser l’adresse dérivée du nom du compte, au format `prenom.nom@demo.assiduite.tn`, et le mot de passe `demo123`. Par exemple : `amine.gharbi@demo.assiduite.tn`.

## Lancer l’application

Depuis le dossier du projet :

```bash
flutter pub get
flutter run
```

Les tests automatisés se lancent avec `flutter test` ; l’analyse statique avec `flutter analyze`.

## Persistance locale et réinitialisation

L’application enregistre localement, avec `shared_preferences`, les séances, présences, réclamations, affectations de classes et salles, journal d’audit, seuil d’alerte et état de validation/verrouillage des séances. Les données de démonstration sont utilisées au premier lancement ; les lancements suivants restaurent les données sauvegardées. Une erreur de lecture est affichée au démarrage ; une erreur d’écriture est signalée dans l’application avec une action de nouvelle tentative.

Le directeur peut réinitialiser ces données depuis **Mon profil → Données locales**. Une confirmation est requise ; la réinitialisation restaure les données de démonstration initiales et le seuil par défaut.

## Architecture

```text
lib/
  main.dart                         Entrée Flutter
  app.dart                          Démarrage, navigation par rôle et StoreScope
  core/                             Thème et formatage
  models/models.dart                Modèles métier
  data/store.dart                   État, règles métier et sérialisation des données
  data/local_app_repository.dart    Accès local via shared_preferences
  screens/                          Écrans étudiant, enseignant et directeur
test/
  widget_test.dart                  Tests métier et tests d’interface
```

## Limites de la version actuelle

- **Authentification simulée côté client** : les comptes et le mot de passe de démonstration sont contrôlés localement ; il n’y a ni serveur d’authentification, ni chiffrement/gestion sécurisée de comptes, ni contrôle d’accès côté serveur.
- **Pas de backend ni de synchronisation** : les données sont locales à l’appareil et ne sont pas partagées entre utilisateurs ou appareils.
- **Données institutionnelles de démonstration** : étudiants, enseignants, matières et emploi du temps sont prédéfinis. Les journaux et données locales ne constituent pas une piste d’audit centralisée ou inviolable.
- **Mots de passe non persistés** : les identifiants saisis et mots de passe ne sont pas enregistrés dans la persistance locale ; seul l’état métier de démonstration est sauvegardé.

Pour un déploiement réel, remplacer l’authentification et le stockage local par un backend sécurisé, une base de données partagée et des règles d’accès côté serveur.
