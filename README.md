<div align="center">

# ⚖️ SGDJ
### Système de Gestion des Dossiers Judiciaires

**Application web sécurisée · Stage PFA · Présidence du Ministère Public (Maroc) · Juillet – août 2026**

![Java](https://img.shields.io/badge/Java_17-ED8B00?style=for-the-badge&logo=openjdk&logoColor=white)
![Spring Boot](https://img.shields.io/badge/Spring_Boot-6DB33F?style=for-the-badge&logo=springboot&logoColor=white)
![Spring Security](https://img.shields.io/badge/Spring_Security-6DB33F?style=for-the-badge&logo=springsecurity&logoColor=white)
![JWT](https://img.shields.io/badge/JWT-000000?style=for-the-badge&logo=jsonwebtokens&logoColor=white)
<br>
![React](https://img.shields.io/badge/React-20232A?style=for-the-badge&logo=react&logoColor=61DAFB)
![Vite](https://img.shields.io/badge/Vite-646CFF?style=for-the-badge&logo=vite&logoColor=white)
![MySQL](https://img.shields.io/badge/MySQL-4479A1?style=for-the-badge&logo=mysql&logoColor=white)
![OWASP](https://img.shields.io/badge/OWASP_Top_10-000000?style=for-the-badge&logo=owasp&logoColor=white)

</div>

> [!NOTE]
> **Code source privé.** Il s'agit d'un projet institutionnel : ce dépôt présente l'architecture, les fonctionnalités et les choix de sécurité. Une démonstration du code et de l'application est possible en entretien.

<br>

## ✨ En bref

<table>
<tr>
<td align="center" width="25%"><h3>🔐</h3><b>Authentification JWT</b><br><sub>Connexion, mot de passe oublié, réinitialisation par email</sub></td>
<td align="center" width="25%"><h3>🛡️</h3><b>Anti force brute</b><br><sub>Verrouillage progressif et réactivation par email</sub></td>
<td align="center" width="25%"><h3>👥</h3><b>RBAC</b><br><sub>Rôles ADMIN et UTILISATEUR contrôlés à chaque requête</sub></td>
<td align="center" width="25%"><h3>✅</h3><b>OWASP Top 10</b><br><sub>Chaque risque associé à une mesure concrète</sub></td>
</tr>
</table>

<br>

## 📸 Aperçu

<div align="center">
  <img src="images/login.png" width="49%" alt="Page de connexion">
  <img src="images/dashboard.png" width="49%" alt="Tableau de bord">
  <br><sub><b>Connexion</b> · <b>Tableau de bord</b> adapté au rôle</sub>
  <br><br>
  <img src="images/dossiers.png" width="49%" alt="Gestion des dossiers judiciaires">
  <img src="images/utilisateurs.png" width="49%" alt="Gestion des utilisateurs">
  <br><sub><b>Dossiers judiciaires</b> · <b>Gestion des utilisateurs</b> (admin)</sub>
</div>

<sub>Captures réalisées avec des données de test fictives.</sub>

<br>

## 🏗️ Architecture

```mermaid
flowchart LR
    subgraph Front["🖥️ Frontend – React + Vite"]
        UI[Pages<br/>Login, Dashboard,<br/>Utilisateurs, Profil]
        AX[Client Axios<br/>+ intercepteur JWT]
        UI --> AX
    end

    subgraph Back["⚙️ Backend – Spring Boot (API REST)"]
        F[Filtre JWT<br/>Spring Security]
        C[Controllers REST]
        S[Services métier]
        R[Repositories JPA]
        F --> C --> S --> R
    end

    AX -- "Authorization: Bearer JWT" --> F
    R --> DB[(MySQL)]
    S --> M[📧 Serveur SMTP<br/>emails de sécurité]
```

Architecture en couches **controller → service → repository**, avec des **DTO** à chaque échange : les entités JPA ne sont jamais exposées directement, et le mot de passe ne sort jamais de l'API.

<br>

## 📦 Fonctionnalités

| Module | Ce qu'il permet |
| :--- | :--- |
| 🔐 **Authentification** | Connexion par email et mot de passe (JWT, expiration 1 h) · changement de mot de passe · mot de passe oublié avec lien par email (jeton à usage unique, valable 10 min) |
| 📁 **Dossiers judiciaires** | Création, consultation, modification, clôture et archivage · recherche par numéro ou objet · filtre par statut · export PDF |
| 📎 **Documents** | Ajout, téléchargement et suppression de pièces jointes (PDF, images, Word) selon les droits |
| 👥 **Gestion des utilisateurs** <sub>(admin)</sub> | Création, modification, suppression, activation et déverrouillage des comptes · recherche, filtres, tri et pagination · nom d'utilisateur généré automatiquement |
| 👤 **Profil** | Modification des informations personnelles · changement de mot de passe · photo de profil |
| 📊 **Tableau de bord** | Statistiques (utilisateurs, dossiers, dossiers archivés) adaptées au rôle connecté |

<br>

## 🛡️ Sécurité

### Protection progressive contre la force brute

```mermaid
flowchart LR
    A[❌ Échec n°1] --> B[⏳ Attente 1 min]
    B --> C[❌ Échec n°2]
    C --> D[⏳ Attente 5 min]
    D --> E[❌ Échec n°3]
    E --> F[🔒 Compte verrouillé<br/>+ email de réactivation]
    F --> G[🔗 Lien à usage unique<br/>valable 1 h]
```

Toute tentative pendant une période d'attente est refusée, même avec le bon mot de passe. Un administrateur peut aussi déverrouiller un compte manuellement.

<div align="center">
  <img src="images/verrouillage.png" width="60%" alt="Message de blocage après échecs de connexion">
  <br><sub>Blocage temporaire après un échec de connexion</sub>
</div>

### Risques OWASP et mesures appliquées

| Risque | Mesure mise en place |
| :--- | :--- |
| 🔑 Mots de passe exposés | Hachage **BCrypt** (facteur 12), mot de passe jamais renvoyé par l'API |
| 🧱 Mots de passe faibles | 12 caractères minimum avec majuscule, minuscule, chiffre et caractère spécial, vérifiés côté serveur et côté client |
| 🚪 Contrôle d'accès défaillant | **RBAC** appliqué sur les routes et sur chaque méthode (`@PreAuthorize`) ; un admin ne peut pas se supprimer lui-même |
| 🕵️ Énumération des comptes | Messages d'erreur génériques, qui ne révèlent jamais si un compte existe |
| 🔨 Force brute | Verrouillage progressif et réactivation par email |
| 🎫 Vol de session | **JWT signé** (HMAC-SHA) dans l'en-tête `Authorization`, API sans état |
| 🌐 Requêtes inter-origines | **CORS** limité à l'origine exacte du frontend, sans joker `*` |
| 💉 Injection, données invalides | Validation serveur systématique (`@Valid`), requêtes paramétrées via JPA |
| 📁 Upload malveillant | Types autorisés (JPEG, PNG, WebP), 2 Mo maximum, nom de fichier régénéré contre le *path traversal* |
| 🧾 Fuite d'informations techniques | Gestion centralisée des erreurs (`@RestControllerAdvice`), sans trace technique renvoyée |
| ⏱️ Jetons de réinitialisation | Usage unique et durée de vie courte : 10 min (réinitialisation), 1 h (déverrouillage) |

<br>

## 🧪 Tests

### Tests fonctionnels et d'autorisation

**16 scénarios fonctionnels** (connexion, gestion des utilisateurs, dossiers, autorisations) et **7 tests de sécurité de l'API** : tous conformes.

| Test | Résultat |
| :--- | :--- |
| Accès à `/api/dossiers` sans JWT ou avec un JWT invalide | ✅ Refusé (`401 Unauthorized`) |
| Rôle UTILISATEUR → `/api/utilisateurs` ou modification d'un dossier | ✅ Refusé (rôle insuffisant) |
| Rôle ADMIN → mêmes ressources | ✅ Autorisé |

### Tests d'intrusion

| Outil | Ce qui a été testé | Résultat |
| :--- | :--- | :--- |
| **SQLMap** | Injection SQL sur le paramètre de recherche `numeroDossier` (erreurs, UNION, *blind*) | ✅ Aucune injection détectée |
| **Burp Suite** | Modification de requêtes, suppression du JWT, élévation de rôle côté client, accès direct aux URL protégées | ✅ Tout est contrôlé côté serveur |
| **OWASP ZAP** | Scan automatisé de l'application | ⚠️ Alertes sur des en-têtes HTTP de sécurité manquants (CSP…), identifiées comme axes d'amélioration |

<div align="center">
  <img src="images/sqlmap.png" width="49%" alt="Résultat SQLMap">
  <img src="images/owasp-zap.png" width="49%" alt="Scan OWASP ZAP">
  <br><sub><b>SQLMap</b> · <b>OWASP ZAP</b></sub>
</div>

<br>

## 🧰 Stack technique

| Couche | Technologies |
| :--- | :--- |
| **Backend** | Java 17 · Spring Boot · Spring Security · Spring Data JPA (Hibernate) · jjwt · BCrypt · JavaMailSender · Maven · JUnit |
| **Frontend** | React · Vite · React Router · Axios |
| **Base de données** | MySQL |
| **Tests** | JUnit · Postman · Burp Suite · OWASP ZAP · SQLMap |
| **Méthode** | Agile Scrum · Git / GitHub |

<br>

## 🎓 Ce que j'ai appris

- Concevoir une **API REST sécurisée** avec Spring Security et JWT, de l'authentification jusqu'au contrôle d'accès par rôle.
- Traduire les recommandations **OWASP** en mesures concrètes dans le code, puis les **vérifier par des tests d'intrusion**.
- Construire un frontend **React** qui gère proprement les jetons, les routes protégées et les erreurs.
- Travailler sur un projet institutionnel avec des **exigences de confidentialité**.

<br>

<div align="center">

**Aicha Chrika** · Élève ingénieure en Génie Informatique · ENSA Al Hoceima

[![GitHub](https://img.shields.io/badge/GitHub-Aicha3--08-181717?style=flat&logo=github)](https://github.com/Aicha3-08)
[![Email](https://img.shields.io/badge/Email-chrikaaicha%40gmail.com-D14836?style=flat&logo=gmail&logoColor=white)](mailto:chrikaaicha@gmail.com)

</div>
