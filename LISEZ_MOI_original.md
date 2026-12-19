# erp_elections – version 2 (Gestion des élections, BDD 1 – Groupe 10)

Système GÉNÉRIQUE : il gère toute élection dans toute organisation (école, université,
association, entreprise, ordre professionnel, administration…). L'ENSAE et le club du
jeu d'essai ne sont que des exemples ; données entièrement fictives.

SGBD : MariaDB >= 10.5 ou MySQL >= 8.0.16.

Ordre d'exécution :
1. 01_schema_erp_elections.sql  (recrée la base, tables, fonctions, procédures, déclencheurs, vues)
2. 02_donnees_test.sql          (jeu d'essai : 3 élections)
3. 04_tests_contraintes.sql puis `CALL sp_executer_tests();` (70 tests, tout est annulé)
4. 03_requetes_sql.sql          (30 requêtes S1-S10, I1-I10, A1-A10)
5. 05_securite_roles.sql        (facultatif : rôles et privilèges)

Si la journalisation binaire est active : SET GLOBAL log_bin_trust_function_creators = 1;
Les fichiers d'origine (vote_db.sql, etc.) n'ont pas été modifiés.
Rapport : Rapport_Projet_BDD1_Gestion_des_elections.docx ; plan : Plan_projet_BDD1_Gestion_elections (.docx / .pdf).
