# Compte-rendu — échange avec l'agent IA

- **Date** : 16/11/2026
- **Agent utilisé** : Claude Sonnet 5.5 (Anthropic), via l'interface claude.ai
- **Rôle de l'agent** : conception de l'architecture et génération du code Flutter
- **Prompt d'origine** : voir `prompts/01-demande-initiale.md`

## Résumé de la discussion
Le demandeur souhaite une plateforme centralisée de gestion des absences pour un établissement
scolaire (étudiant / enseignant / directeur), avec emploi du temps interactif et traçabilité,
sous forme d'**application mobile Flutter simple, unique et bien structurée**, accompagnée d'un
répertoire `ai/` contenant les comptes-rendus.

## Décisions de conception
1. **Une seule application, trois rôles** : l'interface s'adapte au profil connecté.
2. **Zéro dépendance externe** : état géré par `ChangeNotifier` + `InheritedNotifier`.
3. **Couche données isolée** (`data/store.dart`) pour brancher plus tard une API sans toucher à l'UI.
4. **Chaîne de validation** : auto-déclaration → validation enseignant → réclamation → décision
   enseignant → escalade → décision finale directeur.
5. **Auditabilité** : toute action (connexion, déclaration, correction, validation, réclamation,
   décision) est journalisée avec acteur, horodatage et détail.
6. **Emploi du temps = point de convergence** : chaque séance ouvre l'écran adapté au rôle.

## Hypothèses prises (à confirmer)
- Une seule promotion/groupe ; 4 étudiants, 2 enseignants, 1 directeur de démonstration.
- Statuts : présent / retard / absent ; une réclamation acceptée repasse l'absence en « présent ».
- Seuil d'alerte fixé à 2 absences (`AppStore.absenceAlertThreshold`).
- Appel enseignant ouvert dès le début de la séance ; défaut « présent ».
- Authentification simulée (choix de profil) ; données en mémoire.

## Questions ouvertes
- Faut-il un statut « absence justifiée » distinct, avec pièces jointes (certificat) ?
- Backend visé (Firebase, API REST, ERP existant) et authentification (SSO de l'établissement) ?
- Plusieurs groupes/classes, import de l'emploi du temps (ICS, Excel) ?
- Notifications (push/e-mail) aux étudiants, parents et direction ?
- Langues (FR/AR) et règles de seuil par cours ?

## Limites
Le code a été écrit sans exécution de `flutter analyze` ni test sur appareil dans cet environnement :
une première compilation peut révéler de petits ajustements.
