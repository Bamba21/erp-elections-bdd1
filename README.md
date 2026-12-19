# ERP de gestion des élections — ISE 2 ENSAE (Groupe 10)

Base de données MySQL/MariaDB générique pour gérer toute élection dans toute organisation
(école, université, association, entreprise, ordre professionnel, administration…).
Projet de cours **Bases de données 1**. Le rapport du projet scope initialement la couche de
données seule (l'interface n'y est pas réalisée, voir section « Perspectives ») ; une interface
web (`app/`) a été ajoutée en complément pour piloter tout le cycle électoral depuis un
navigateur, sans réimplémenter aucune règle de gestion (tout passe par les contraintes,
déclencheurs et procédures stockées du schéma).

## Application en ligne

L'application web est déployée et accessible publiquement ici :
**https://erp-elections-bdd1.onrender.com**

Hébergement gratuit (Render, plan Free) connecté à la base FreeDB en ligne (tables + données
uniquement, voir section « Mise en ligne de la base » ci-dessous). Conséquence directe de cette
limitation :
- ✅ Consultation (tableau de bord, organisations, personnes, élections, vues publiques) : fonctionne normalement
- ❌ Actions d'écriture qui appellent une procédure stockée (vote, dépouillement, génération de PV, proclamation) : échouent, la procédure n'existant pas sur la base en ligne

Pour tester le cycle électoral complet (vote inclus), lancer l'application en local connectée à
une base MySQL/MariaDB complète (voir `app/README.md`).

⚠️ Le plan gratuit de Render met le service en veille après inactivité : le premier chargement
après une pause peut prendre jusqu'à 50 secondes.

## Contenu
| Dossier/fichier | Rôle |
|---|---|
| `docs/Rapport_Projet_BDD1_Gestion_des_elections.docx` | Rapport complet du projet |
| `docs/Plan_projet_BDD1_Gestion_elections.docx` / `.pdf` | Plan du projet |
| `schemas/` | MCD par vue (`mcd_vue1`…`mcd_vue12`), contexte, MLD, cas d'usage |
| `sql/01_schema_erp_elections.sql` | Tables, fonctions, procédures, déclencheurs, vues (15 entités) — **prêt pour FreeDB** |
| `sql/02_donnees_test.sql` | Jeu d'essai fictif (3 élections, cycle complet) — **prêt pour FreeDB** |
| `sql/03_requetes_sql.sql` | 30 requêtes (S1-S10, I1-I10, A1-A10) |
| `sql/04_tests_contraintes.sql` | 70 tests de contraintes (`CALL sp_executer_tests();`, tout est annulé) |
| `sql/05_securite_roles_OPTIONNEL_non_compatible_FreeDB.sql` | Rôles/privilèges — nécessite des droits d'admin, **ne fonctionne pas sur un hébergement mutualisé comme FreeDB** ; à exécuter uniquement sur un serveur MySQL dont on est administrateur |
| `app/` | Application web Flask (CRUD + cycle électoral complet, vues publiques) — voir `app/README.md` |

Les fichiers `sql/01` à `sql/04` ont été **adaptés pour FreeDB** : les lignes
`DROP DATABASE` / `CREATE DATABASE` / `USE erp_elections` ont été retirées, car sur un
hébergement mutualisé la base existe déjà (son nom est imposé par l'hébergeur) et on ne peut
pas la recréer. Les fichiers originaux, inchangés, restent dans le dossier
`Implementation_BD_Elections/version_2_ERP/` du projet.

## Mise en ligne de la base (FreeDB + phpMyAdmin)

**⚠️ Limitation constatée (décembre 2026) : les hébergeurs MySQL gratuits (FreeDB inclus)
interdisent la création de fonctions, procédures stockées et déclencheurs pour les comptes
partagés** (erreur `#1419 - You do not have the SUPER privilege and binary logging is enabled`).
C'est une restriction systématique à tous les hébergements MySQL mutualisés gratuits testés, pas
un problème du schéma : nos 94 lignes `personne`, 12 `candidature`, 299 `bulletin`/`emargement`,
etc. s'importent sans erreur ; seules les routines (fonctions/procédures/déclencheurs) sont
refusées par le serveur.

**Décision retenue : garder uniquement les tables et les données en ligne**, sans les
fonctions/procédures/déclencheurs. Conséquences concrètes :
- La base en ligne (phpMyAdmin) est consultable et sert à montrer la structure et un jeu de
  données réaliste, mais **aucune règle de gestion n'y est plus appliquée** (plus de contrôle
  d'intégrité, de machine à états, de secret du vote, etc. côté serveur).
- L'application web (`app/`) ne doit **pas** être connectée à cette base en ligne : la plupart
  de ses actions appellent des procédures stockées (`sp_voter`, `sp_calculer_resultats`, etc.)
  qui n'y existent pas. Pour une démonstration interactive complète (dépôt de candidature, vote,
  dépouillement, PV, proclamation...), lancer l'application contre une base **locale** où le
  schéma complet (`sql/01_schema_erp_elections.sql`, non filtré) a été importé — voir
  `app/README.md`.
- `sql/02b_donnees_test_sans_routines_pour_hebergement_gratuit.sql` est un export des mêmes
  données que `02_donnees_test.sql`, mais en `INSERT` purs (générés en exécutant le jeu d'essai
  original, triggers compris, dans une base locale, puis en exportant son contenu sans les
  routines) : c'est ce fichier qui a été importé en ligne, et non `02_donnees_test.sql`
  d'origine (qui appelle des procédures stockées absentes de la base FreeDB).

Étapes suivies :
1. Compte FreeDB créé/connecté (plan « Free Sandbox », base auto-supprimée au bout de 4
   semaines — `sql.freedb.tech`).
2. Import de `sql/01_schema_erp_elections.sql` : les 18 tables se créent, l'import s'arrête sur
   la première fonction (`fn_age`) avec l'erreur `#1419` ci-dessus.
3. Import de `sql/02b_donnees_test_sans_routines_pour_hebergement_gratuit.sql` : réussi (147
   requêtes), toutes les tables contiennent le volume attendu.
4. Options envisagées si le fonctionnement complet en ligne devient nécessaire : passer sur
   l'offre payante FreeDB Pro (non garanti de lever la restriction SUPER), ou héberger le MySQL
   soi-même (VPS, conteneur) où ce privilège peut être accordé.

Si tu reprends l'import toi-même dans phpMyAdmin :
1. Se connecter à son compte FreeDB (freedb.tech) et noter les paramètres de connexion (hôte,
   port, nom de base, utilisateur, mot de passe).
2. Dans phpMyAdmin, sélectionner la base dans la colonne de gauche, puis l'onglet **Importer**.
3. Importer `sql/01_schema_erp_elections.sql` (les tables se créent, les routines échouent avec
   l'erreur `#1419` — c'est attendu), puis `sql/02b_donnees_test_sans_routines_pour_hebergement_gratuit.sql`
   (pas `02_donnees_test.sql`, qui dépend des procédures stockées).
4. Vérifier dans l'onglet **Structure** que les ~18 tables sont bien créées et peuplées.

## Mise en dépôt sur GitHub

Le dossier a déjà été initialisé en dépôt Git local (`git init`, premier commit fait).
Il ne reste qu'à créer le dépôt distant et à le relier :

```bash
cd "chemin/vers/freedb_deploiement"
git branch -M main
git remote add origin https://github.com/<votre-compte>/<nom-du-depot>.git
git push -u origin main
```

Créer d'abord un dépôt **vide** sur GitHub (sans README ni .gitignore générés automatiquement,
pour éviter un conflit avec le commit déjà fait ici).
