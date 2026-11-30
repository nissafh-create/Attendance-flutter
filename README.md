# Plateforme de Gestion des Absences Scolaires (Flutter + Firebase)

Application Flutter multi-plateforme (Android, Web, iOS, macOS, Windows) avec backend Firebase complet et assistant IA Groq (Llama 3.3 70B) pour la gestion centralisée et traçable des absences scolaires.

---

## 1. Architecture & Fonctionnalités Clés

- **Trois rôles stricts** :
  - **Élève (`student`)** : Emploi du temps interactif, auto-déclaration de présence/absence, historique filtrable, contestation d'absences (réclamations avec motif et justificatif).
  - **Enseignant (`teacher`)** : Emploi du temps de ses cours, feuille d'appel rapide avec boutons de bascule (Présent, Absent, En retard, Excusé), aperçu des déclarations élèves, raccourci "Tous présents", arbitrage des réclamations (Accepter, Refuser, Transférer).
  - **Directeur (`director`)** : Tableau de bord analytique (`fl_chart`), gestion des utilisateurs avec instance Firebase secondaire (création sans déconnexion), gestion des classes, cours et emplois du temps, arbitrage final des réclamations escaladées, consultation du journal d'audit.
- **Assistant IA Groq (Lecture Seule)** :
  - Propulsé par le modèle `llama-3.3-70b-versatile`.
  - Context Builder (`AiContextBuilder`) qui injecte dynamiquement un résumé compact adapté aux droits de l'utilisateur.
  - Journalisation de chaque question dans `auditLogs`.
- **Journal d'Audit Immuable** :
  - Chaque action sensible (création d'utilisateur, appel, auto-déclaration, réclamation, question IA) est consignée dans `auditLogs`.
  - Les règles de sécurité interdisent formellement toute modification ou suppression (`allow update, delete: if false`).

---

## 2. Configuration Firebase Pas à Pas

### Étape 1 : Créer le projet Firebase
1. Rendez-vous sur la console [Firebase](https://console.firebase.google.com/).
2. Cliquez sur **Ajouter un projet** et nommez-le (ex: `gestion-absences-ecole`).
3. Activez ou désactivez Google Analytics selon vos préférences.

### Étape 2 : Activer l'authentification Email/Mot de passe
1. Dans le menu de gauche, rendez-vous dans **Authentication** > **Commencer**.
2. Dans l'onglet **Mode de connexion**, cliquez sur **Adresse e-mail/Mot de passe**.
3. Cochez **Activer** puis cliquez sur **Enregistrer**.

### Étape 3 : Créer la base de données Cloud Firestore
1. Dans le menu de gauche, rendez-vous dans **Firestore Database** > **Créer une base de données**.
2. Choisissez un emplacement proche (ex: `europe-west1` ou `europe-west9`).
3. Sélectionnez le mode production.

### Étape 4 : Configurer FlutterFire dans le projet
À la racine du projet Flutter, exécutez les commandes suivantes :
```bash
# Activer FlutterFire CLI globalement si ce n'est pas déjà fait
dart pub global activate flutterfire_cli

# Associer l'application à votre projet Firebase
flutterfire configure
```
Sélectionnez votre projet Firebase et cochez **android**, **web** (et **ios** si souhaité). Cette commande mettra à jour automatiquement `lib/firebase_options.dart`.

### Étape 5 : Déployer les règles de sécurité
Assurez-vous que le fichier `firestore.rules` fourni est déployé :
```bash
firebase deploy --only firestore:rules
```
*(Ou copiez/collez le contenu de `firestore.rules` directement dans l'onglet "Règles" de Cloud Firestore sur la console).*

---

## 3. Création du Premier Compte Directeur

Puisqu'il n'existe aucun formulaire d'inscription public (pour des raisons de sécurité scolaire), le premier compte directeur doit être initialisé :

1. **Créer l'utilisateur dans Firebase Auth** :
   - Dans la console Firebase > **Authentication** > **Users** > **Ajouter un utilisateur**.
   - Entrez un email (ex: `directeur@ecole.com`) et un mot de passe fort.
   - Copiez l'identifiant unique **UID** généré pour cet utilisateur.

2. **Créer son profil dans Firestore** :
   - Rendez-vous dans **Firestore Database** > **Démarrer une collection**.
   - Nom de la collection : `users`.
   - **ID du document** : collez l'**UID** de l'utilisateur copié précédemment.
   - Ajoutez les champs suivants :
     - `fullName` : (string) `Directeur Principal`
     - `email` : (string) `directeur@ecole.com`
     - `role` : (string) `director`
     - `active` : (boolean) `true`
     - `createdAt` : (timestamp) date actuelle

Ce compte directeur peut désormais se connecter à l'application et créer tous les autres comptes (enseignants et élèves) depuis l'interface **Gestion des utilisateurs**.

---

## 4. Configuration de l'Assistant IA (Groq)

L'application intègre l'API Groq pour un assistant intelligent en lecture seule répondant en français.

1. Créez un compte gratuit sur [Groq Console](https://console.groq.com/).
2. Accédez à **API Keys** et cliquez sur **Create API Key**.
3. Ouvrez le fichier `.env` à la racine du projet Flutter et renseignez votre clé :
   ```env
   GROQ_API_KEY=gsk_VotreCleGroqIci
   ```
4. Le fichier `.env` est déjà listé dans `.gitignore` pour éviter toute fuite sur GitHub.

> [!NOTE] Remarque concernant le Web et CORS
> Lorsque l'application est exécutée sur le Web (Chrome), les requêtes directes vers `api.groq.com` peuvent être bloquées par les règles CORS du navigateur. 
> - **Pour le développement local / test** : Testez sur l'émulateur Android ou lancez Chrome avec les drapeaux de sécurité assouplis (`flutter run -d chrome --web-browser-flag "--disable-web-security"`).
> - **Pour la production Web sécurisée** : Il est recommandé de faire passer les appels d'inférence par une Firebase Cloud Function agissant comme proxy sécurisé, ce qui permet de masquer totalement la clé d'API côté serveur.

---

## 5. Index Composites Firestore Requis

Pour exécuter les requêtes filtrées avec tri sans erreur, créez les index composites suivants dans la console Firestore (onglet **Index**) :

1. **Collection `attendance`** :
   - Champs indexés : `studentId` (Ascendant) + `date` (Descendant)
   - Champs indexés : `sessionId` (Ascendant) + `date` (Ascendant)
   - Champs indexés : `courseId` (Ascendant) + `date` (Descendant)
2. **Collection `claims`** :
   - Champs indexés : `studentId` (Ascendant) + `createdAt` (Descendant)
   - Champs indexés : `teacherId` (Ascendant) + `createdAt` (Descendant)
   - Champs indexés : `status` (Ascendant) + `updatedAt` (Descendant)
3. **Collection `auditLogs`** :
   - Champs indexés : `action` (Ascendant) + `timestamp` (Descendant)

*(Astuce : Si une requête manque d'index lors de l'exécution, Flutter affichera dans la console un lien direct pour générer l'index en un clic).*

---

## 6. Lancement de l'Application

Le projet respecte scrupuleusement la structure Flutter standard. Il s'ouvre et s'exécute directement dans Android Studio ou VS Code :

```bash
# 1. Installer les dépendances
flutter pub get

# 2. Lancer l'analyse de code
flutter analyze

# 3. Exécuter les tests unitaires
flutter test

# 4. Lancer l'application sur émulateur Android
flutter run -d emulator

# 5. Lancer l'application sur Google Chrome (Web)
flutter run -d chrome
```

---

## 7. Données d'Exemple & Démonstration

Une classe de test `SeedService` (`lib/services/seed_service.dart`) est fournie. Elle pré-configure :
- **Classes** : Terminale S1, Terminale S2, 1ère Générale.
- **Matières** : Mathématiques, Physique-Chimie, Informatique.
- **Séances hebdomadaires** : Créneaux types du lundi au mercredi avec salles assignées.
