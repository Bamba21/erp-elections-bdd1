# ERP Elections — application web (Flask + MySQL)

Interface d'administration/commission pour le schema `erp_elections` (15 entites,
voir `freedb_deploiement/README.md` pour la base de donnees). Elle ne reimplemente
aucune regle de gestion : les formulaires envoient des INSERT/UPDATE/CALL, et le
schema (contraintes, declencheurs, procedures stockees) impose les regles RG1-RG30.
Un message d'erreur de MySQL (ex. "Depot hors de la periode de depot des
candidatures (RG10)") est affiche tel quel si une regle est violee.

## Parcours couvert par l'interface
- Organisations, postes, colleges, personnes, rattachement a un college.
- Election : creation, ouverture de postes/colleges concernes, parametres,
  commission, candidatures (depot/validation/rejet/retrait), liste electorale
  (inscription/validation/radiation), tours, recours, changement de statut.
- Tour : ouverture/cloture, vote (CALL sp_voter), depouillement
  (CALL sp_calculer_resultats), generation du PV (CALL sp_generer_pv),
  signatures, passage a SIGNE.
- Proclamation des resultats (CALL sp_proclamer_resultats) : necessite que le
  delai de recours soit ecoule et qu'aucun recours ne soit en attente — comme
  prevu par le schema (RG26).
- Vues publiques : candidats, participation, resultats, elus, et integrite du
  journal d'audit (chaine d'empreintes SHA-256, RG29).

Il n'y a pas d'authentification (pas de `compte`/role) : c'est un outil interne
pour la commission electorale, pas une application grand public — conforme au
perimetre initial du rapport (interface non prevue, ici ajoutee en plus).

## ⚠️ Ne pas connecter cette application à la base FreeDB en ligne

La base hébergée sur FreeDB (freedb.tech) ne contient que les tables et les données, sans les
fonctions/procédures/déclencheurs (voir `../README.md`, section « Mise en ligne de la base » :
restriction systématique des hébergeurs MySQL gratuits sur les routines stockées). Or presque
toutes les actions de cette application (ouvrir un poste, déposer une candidature, voter,
dépouiller...) appellent ces routines via `CALL`. Pointée sur FreeDB, l'application plantera dès
la première action d'écriture (« PROCEDURE ... does not exist »).

Pour une démonstration interactive complète, connecter l'application à une base où
`sql/01_schema_erp_elections.sql` (non filtré) a été importé en entier — typiquement une
MySQL/MariaDB locale ou un serveur où tu as les droits d'administration nécessaires pour créer
des routines stockées.

## Lancer en local
```bash
cd app   # ou directement ce dossier selon l'arborescence choisie
pip install -r requirements.txt
cp .env.example .env     # puis renseigner DB_HOST/DB_USER/DB_PASSWORD
python app.py            # http://127.0.0.1:5000
```
Prerequis : avoir deja importe `freedb_deploiement/sql/01_schema_erp_elections.sql`
(et eventuellement `02_donnees_test.sql`) dans la base cible.

## Deployer (meme principe que le TP Gestion commerciale)
1. FreeDB : importer les scripts SQL (voir `freedb_deploiement/README.md`).
2. GitHub : pousser ce dossier (deja initialise en depot Git, voir plus bas).
3. Render : New > Web Service, Build Command `pip install -r requirements.txt`,
   Start Command `gunicorn app:app`.
4. Variables d'environnement Render : `DB_HOST`, `DB_PORT` (3306), `DB_NAME`,
   `DB_USER`, `DB_PASSWORD`, `SECRET_KEY`.
