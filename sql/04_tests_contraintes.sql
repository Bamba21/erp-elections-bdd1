-- =====================================================================
--  TESTS DES CONTRAINTES ET DES REGLES DE GESTION  -  base erp_elections
--  Usage :   USE erp_elections;  CALL sp_executer_tests();
--  La procedure joue des scenarios NEGATIFS (la base doit refuser) et des
--  controles POSITIFS, puis fait ROLLBACK : la base retrouve son etat initial.
--  Prerequis : 01_schema_erp_elections.sql puis 02_donnees_test.sql.
-- =====================================================================
SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci;
DROP PROCEDURE IF EXISTS sp_executer_tests;
DELIMITER $$
CREATE PROCEDURE sp_executer_tests()
BEGIN
  DECLARE v_msg TEXT DEFAULT NULL;
  DECLARE v_obt TEXT DEFAULT NULL;
  DECLARE v_tmp VARCHAR(100) DEFAULT NULL;
  DECLARE v_p1, v_p2, v_p3, v_p4, v_young, v_c1, v_pv, v_ins1, v_ins2 INT UNSIGNED;
  DECLARE CONTINUE HANDLER FOR SQLEXCEPTION GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;

  DROP TEMPORARY TABLE IF EXISTS tmp_tests;
  CREATE TEMPORARY TABLE tmp_tests (
    test VARCHAR(5), regle VARCHAR(8), description VARCHAR(160), attendu VARCHAR(100),
    obtenu VARCHAR(250), statut VARCHAR(6)) ENGINE=MEMORY;
  START TRANSACTION;

  -- ================= PARTIE A : contraintes declaratives, cycle de vie, immuabilite =================
  -- A01 | RG6 | Deux personnes avec le meme matricule
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  INSERT INTO personne (matricule, nom, prenom) VALUES ('PERS-0001', 'Test', 'Doublon');
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('A01', 'RG6', 'Deux personnes avec le meme matricule', 'Duplicate entry', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%Duplicate entry%', 'OK', 'ECHEC'));

  -- A02 | RG5 | Dates de candidature incoherentes (fin avant debut)
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  INSERT INTO election (id_org, id_type, titre, date_debut_cand, date_fin_cand, date_ouverture, date_cloture, quorum) VALUES (1, 2, 'Election test', '2027-01-10', '2027-01-01', '2027-01-20', '2027-01-21', 50);
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('A02', 'RG5', 'Dates de candidature incoherentes (fin avant debut)', 'ck_election_cand', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%ck_election_cand%', 'OK', 'ECHEC'));

  -- A03 | RG4 | Quorum superieur a 100 %
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  INSERT INTO election (id_org, id_type, titre, date_debut_cand, date_fin_cand, date_ouverture, date_cloture, quorum) VALUES (1, 2, 'Election test', '2027-01-01 08:00:00', '2027-01-10 23:59:59', '2027-01-20 08:00:00', '2027-01-20 18:00:00', 150);
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('A03', 'RG4', 'Quorum superieur a 100 %', 'ck_election_quorum', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%ck_election_quorum%', 'OK', 'ECHEC'));

  -- A04 | RG5 | Election creee directement au statut SCRUTIN_OUVERT
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  INSERT INTO election (id_org, id_type, titre, date_debut_cand, date_fin_cand, date_ouverture, date_cloture, quorum, statut) VALUES (1, 2, 'Election test', '2027-01-01 08:00:00', '2027-01-10 23:59:59', '2027-01-20 08:00:00', '2027-01-20 18:00:00', 50, 'SCRUTIN_OUVERT');
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('A04', 'RG5', 'Election creee directement au statut SCRUTIN_OUVERT', 'toujours creee au statut BROUILLON', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%toujours creee au statut BROUILLON%', 'OK', 'ECHEC'));

  -- A05 | RG2 | Ouvrir un poste d'une autre organisation (cle composite)
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  INSERT INTO ouvrir (id_election, id_poste, id_org, nb_sieges) VALUES (3, 5, 1, 1);
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('A05', 'RG2', 'Ouvrir un poste d''une autre organisation (cle composite)', 'foreign key constraint fails', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%foreign key constraint fails%', 'OK', 'ECHEC'));

  -- A06 | Geo | Commune rattachee directement a une region
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  INSERT INTO zone_geographique (nom, niveau, id_parent) VALUES ('Test', 'COMMUNE', 1);
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('A06', 'Geo', 'Commune rattachee directement a une region', 'Niveau du parent incompatible', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%Niveau du parent incompatible%', 'OK', 'ECHEC'));

  -- A07 | Geo | Centre de vote rattache a un departement
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  INSERT INTO centre_vote (nom, id_zone) VALUES ('Test', 2);
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('A07', 'Geo', 'Centre de vote rattache a un departement', 'QUARTIER_VILLAGE', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%QUARTIER_VILLAGE%', 'OK', 'ECHEC'));

  -- A08 | Geo | Region avec un parent
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  INSERT INTO zone_geographique (nom, niveau, id_parent) VALUES ('Test', 'REGION', 1);
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('A08', 'Geo', 'Region avec un parent', 'ck_zone_parent', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%ck_zone_parent%', 'OK', 'ECHEC'));

  -- A09 | RG27 | Modifier une election archivee
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  UPDATE election SET titre = 'Modifie' WHERE id_election = 1;
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('A09', 'RG27', 'Modifier une election archivee', 'lecture seule', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%lecture seule%', 'OK', 'ECHEC'));

  -- A10 | RG5 | Supprimer une election deja proclamee
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  DELETE FROM election WHERE id_election = 2;
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('A10', 'RG5', 'Supprimer une election deja proclamee', 'BROUILLON peut etre supprimee', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%BROUILLON peut etre supprimee%', 'OK', 'ECHEC'));

  -- A11 | RG5 | Sauter une etape du cycle de vie (BROUILLON -> SCRUTIN_OUVERT)
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  UPDATE election SET statut = 'SCRUTIN_OUVERT' WHERE id_election = 3;
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('A11', 'RG5', 'Sauter une etape du cycle de vie (BROUILLON -> SCRUTIN_OUVERT)', 'Transition de statut interdite', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%Transition de statut interdite%', 'OK', 'ECHEC'));

  -- A12 | RG5 | Revenir en arriere sans recours accepte
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  UPDATE election SET statut = 'SCRUTIN_CLOS' WHERE id_election = 2;
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('A12', 'RG5', 'Revenir en arriere sans recours accepte', 'Retour arriere impossible sans recours accepte', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%Retour arriere impossible sans recours accepte%', 'OK', 'ECHEC'));

  -- A13 | RG13 | Ouvrir les candidatures d'une election sans poste ouvert
  SAVEPOINT sp_t;
  INSERT INTO election (id_org, id_type, titre, date_debut_cand, date_fin_cand, date_ouverture, date_cloture, quorum) VALUES (1, 2, 'Election test', '2027-01-01 08:00:00', '2027-01-10 23:59:59', '2027-01-20 08:00:00', '2027-01-20 18:00:00', 50);
  SET v_msg = NULL;
  UPDATE election SET statut = 'CANDIDATURES_OUVERTES' WHERE titre = 'Election test';
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('A13', 'RG13', 'Ouvrir les candidatures d''une election sans poste ouvert', 'au moins un poste ouvert', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%au moins un poste ouvert%', 'OK', 'ECHEC'));

  -- A14 | RG19 | Modifier un bulletin deja depose
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  UPDATE bulletin SET type_bulletin = 'NUL', id_candidature = NULL WHERE id_tour = 2 LIMIT 1;
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('A14', 'RG19', 'Modifier un bulletin deja depose', 'ne peut pas etre modifie', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%ne peut pas etre modifie%', 'OK', 'ECHEC'));

  -- A15 | RG19 | Supprimer un bulletin
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  DELETE FROM bulletin WHERE id_tour = 2 LIMIT 1;
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('A15', 'RG19', 'Supprimer un bulletin', 'ne peut pas etre supprime', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%ne peut pas etre supprime%', 'OK', 'ECHEC'));

  -- A16 | RG17 | Modifier un emargement
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  UPDATE emargement SET canal = 'PRESENTIEL' WHERE id_tour = 2 LIMIT 1;
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('A16', 'RG17', 'Modifier un emargement', 'ne peut pas etre modifie', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%ne peut pas etre modifie%', 'OK', 'ECHEC'));

  -- A17 | RG17 | Supprimer un emargement
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  DELETE FROM emargement WHERE id_tour = 2 LIMIT 1;
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('A17', 'RG17', 'Supprimer un emargement', 'ne peut pas etre supprime', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%ne peut pas etre supprime%', 'OK', 'ECHEC'));

  -- A18 | RG29 | Modifier une ligne du journal d'audit
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  UPDATE journal_audit SET action = 'FALSIFIE' WHERE id_log = 1;
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('A18', 'RG29', 'Modifier une ligne du journal d''audit', 'ecriture seule', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%ecriture seule%', 'OK', 'ECHEC'));

  -- A19 | RG29 | Supprimer une ligne du journal d'audit
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  DELETE FROM journal_audit WHERE id_log = 1;
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('A19', 'RG29', 'Supprimer une ligne du journal d''audit', 'ecriture seule', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%ecriture seule%', 'OK', 'ECHEC'));

  -- A20 | RG21 | Modifier un resultat calcule
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  UPDATE resultat SET nb_voix = nb_voix + 100 WHERE id_resultat = 1;
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('A20', 'RG21', 'Modifier un resultat calcule', 'ecriture seule', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%ecriture seule%', 'OK', 'ECHEC'));

  -- A21 | RG24 | Modifier le contenu d'un PV signe
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  UPDATE proces_verbal SET contenu = 'Texte falsifie' WHERE id_pv = 2;
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('A21', 'RG24', 'Modifier le contenu d''un PV signe', 'ne peut plus etre modifie', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%ne peut plus etre modifie%', 'OK', 'ECHEC'));

  -- A22 | RG15 | Tour 2 dans une election a un seul tour
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  INSERT INTO tour (id_election, num_tour, date_debut, date_fin) VALUES (3, 2, '2026-12-05 08:00:00', '2026-12-05 18:00:00');
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('A22', 'RG15', 'Tour 2 dans une election a un seul tour', 'superieur au maximum', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%superieur au maximum%', 'OK', 'ECHEC'));

  -- A23 | RG15 | Ajouter un tour a une election deja proclamee
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  INSERT INTO tour (id_election, num_tour, date_debut, date_fin) VALUES (2, 3, '2026-12-05 08:00:00', '2026-12-05 18:00:00');
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('A23', 'RG15', 'Ajouter un tour a une election deja proclamee', 'Impossible d''ajouter un tour', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%Impossible d''ajouter un tour%', 'OK', 'ECHEC'));

  -- A24 | RG8 | Inscrire un enseignant (college non concerne)
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  INSERT INTO inscription (id_election, id_personne, numero_electeur, date_inscription) VALUES (3, 1, 'E3-PROF', '2026-11-01 10:00:00');
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('A24', 'RG8', 'Inscrire un enseignant (college non concerne)', 'aucun college concerne', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%aucun college concerne%', 'OK', 'ECHEC'));

  -- A25 | RG25 | Recours depose avant la cloture du scrutin
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  INSERT INTO recours (id_election, id_personne, date_depot, objet) VALUES (3, 5, '2026-11-01 10:00:00', 'Test');
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('A25', 'RG25', 'Recours depose avant la cloture du scrutin', 'apres la cloture du scrutin', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%apres la cloture du scrutin%', 'OK', 'ECHEC'));

  -- A26 | RG25 | Recours depose hors delai
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  INSERT INTO recours (id_election, id_personne, date_depot, objet) VALUES (2, 5, '2026-12-15 10:00:00', 'Trop tard');
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('A26', 'RG25', 'Recours depose hors delai', 'Delai de recours depasse', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%Delai de recours depasse%', 'OK', 'ECHEC'));

  -- A27 | RG25 | Recours depose par une personne etrangere a l'election
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  INSERT INTO recours (id_election, id_personne, date_depot, objet) VALUES (2, 1, '2026-10-30 10:00:00', 'Pas concerne');
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('A27', 'RG25', 'Recours depose par une personne etrangere a l''election', 'electeur inscrit ou un candidat', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%electeur inscrit ou un candidat%', 'OK', 'ECHEC'));

  -- A28 | RG25 | Changer la decision d'un recours deja juge
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  UPDATE recours SET decision = 'ACCEPTE', date_decision = '2026-11-05 10:00:00', motif_decision = 'Revirement' WHERE id_recours = 1;
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('A28', 'RG25', 'Changer la decision d''un recours deja juge', 'definitive', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%definitive%', 'OK', 'ECHEC'));

  -- A29 | RG21 | Depouiller un tour qui n'est pas clos
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  CALL sp_calculer_resultats(3);
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('A29', 'RG21', 'Depouiller un tour qui n''est pas clos', 'doit etre CLOS', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%doit etre CLOS%', 'OK', 'ECHEC'));

  -- A30 | RG24 | Generer un PV avant le depouillement
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  CALL sp_generer_pv(3);
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('A30', 'RG24', 'Generer un PV avant le depouillement', 'apres le depouillement', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%apres le depouillement%', 'OK', 'ECHEC'));

  -- A31 | RG26 | Proclamer avant la fin du delai de recours
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  CALL sp_proclamer_resultats(3, '2026-12-01 20:00:00');
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('A31', 'RG26', 'Proclamer avant la fin du delai de recours', 'delai de recours', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%delai de recours%', 'OK', 'ECHEC'));

  -- ================= PARTIE B : scenario complet sur l'election 3 (annule a la fin) =================
  -- Etudiants ISE1 de plus de 20 ans (candidats / electeurs) et un etudiant de 19 ans
  SELECT p.id_personne INTO v_p1 FROM personne p JOIN appartenir a ON a.id_personne = p.id_personne AND a.id_college = 1 WHERE p.date_naissance <= '2006-06-30' ORDER BY p.id_personne LIMIT 1;
  SELECT p.id_personne INTO v_p2 FROM personne p JOIN appartenir a ON a.id_personne = p.id_personne AND a.id_college = 1 WHERE p.date_naissance <= '2006-06-30' AND p.id_personne <> v_p1 ORDER BY p.id_personne LIMIT 1;
  SELECT p.id_personne INTO v_p3 FROM personne p JOIN appartenir a ON a.id_personne = p.id_personne AND a.id_college = 1 WHERE p.date_naissance <= '2006-06-30' AND p.id_personne NOT IN (v_p1, v_p2) ORDER BY p.id_personne LIMIT 1;
  SELECT p.id_personne INTO v_p4 FROM personne p JOIN appartenir a ON a.id_personne = p.id_personne AND a.id_college = 1 WHERE p.id_personne NOT IN (v_p1, v_p2, v_p3) ORDER BY p.id_personne LIMIT 1;
  SELECT p.id_personne INTO v_young FROM personne p JOIN appartenir a ON a.id_personne = p.id_personne AND a.id_college = 1 WHERE p.date_naissance >= '2007-06-01' ORDER BY p.id_personne LIMIT 1;
  -- Ouverture des candidatures de l'election 3
  UPDATE election SET statut = 'CANDIDATURES_OUVERTES' WHERE id_election = 3;
  -- B01 | RG10 | Candidature deposee avant l'ouverture de la periode de depot
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  INSERT INTO candidature (id_election, id_poste, id_personne, date_depot) VALUES (3, 4, v_p1, '2026-11-10 10:00:00');
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('B01', 'RG10', 'Candidature deposee avant l''ouverture de la periode de depot', 'hors de la periode', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%hors de la periode%', 'OK', 'ECHEC'));

  -- B02 | RG11 | Candidat trop jeune (parametre age_minimal = 20)
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  INSERT INTO candidature (id_election, id_poste, id_personne, date_depot) VALUES (3, 4, v_young, '2026-11-20 10:00:00');
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('B02', 'RG11', 'Candidat trop jeune (parametre age_minimal = 20)', 'age minimal', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%age minimal%', 'OK', 'ECHEC'));

  -- B03 | RG11 | Candidat n'appartenant a aucun college concerne (enseignant)
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  INSERT INTO candidature (id_election, id_poste, id_personne, date_depot) VALUES (3, 4, 1, '2026-11-20 10:00:00');
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('B03', 'RG11', 'Candidat n''appartenant a aucun college concerne (enseignant)', 'non eligible', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%non eligible%', 'OK', 'ECHEC'));

  -- B04 | RG13 | Candidature a un poste non ouvert dans l'election
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  INSERT INTO candidature (id_election, id_poste, id_personne, date_depot) VALUES (3, 1, v_p1, '2026-11-20 10:00:00');
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('B04', 'RG13', 'Candidature a un poste non ouvert dans l''election', 'foreign key constraint fails', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%foreign key constraint fails%', 'OK', 'ECHEC'));

  -- B05 | RG30 | Un membre de la commission depose sa candidature
  SAVEPOINT sp_t;
  INSERT INTO superviser (id_election, id_personne, role_commission) VALUES (3, v_p2, 'ASSESSEUR');
  SET v_msg = NULL;
  INSERT INTO candidature (id_election, id_poste, id_personne, date_depot) VALUES (3, 4, v_p2, '2026-11-20 10:00:00');
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('B05', 'RG30', 'Un membre de la commission depose sa candidature', 'RG30', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%RG30%', 'OK', 'ECHEC'));

  -- B06 | RG30 | Un candidat est nomme a la commission
  SAVEPOINT sp_t;
  INSERT INTO candidature (id_election, id_poste, id_personne, date_depot) VALUES (3, 4, v_p1, '2026-11-20 10:00:00');
  SET v_msg = NULL;
  INSERT INTO superviser (id_election, id_personne, role_commission) VALUES (3, v_p1, 'ASSESSEUR');
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('B06', 'RG30', 'Un candidat est nomme a la commission', 'RG30', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%RG30%', 'OK', 'ECHEC'));

  -- B07 | RG12 | Cumul de deux postes (cumul_autorise = false)
  SAVEPOINT sp_t;
  INSERT INTO ouvrir (id_election, id_poste, id_org, nb_sieges) VALUES (3, 3, 1, 1);
  INSERT INTO candidature (id_election, id_poste, id_personne, date_depot) VALUES (3, 4, v_p1, '2026-11-20 10:00:00');
  SET v_msg = NULL;
  INSERT INTO candidature (id_election, id_poste, id_personne, date_depot) VALUES (3, 3, v_p1, '2026-11-21 10:00:00');
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('B07', 'RG12', 'Cumul de deux postes (cumul_autorise = false)', 'Cumul de candidatures interdit', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%Cumul de candidatures interdit%', 'OK', 'ECHEC'));

  -- B08 | RG10 | Deux candidatures de la meme personne au meme poste
  SAVEPOINT sp_t;
  INSERT INTO candidature (id_election, id_poste, id_personne, date_depot) VALUES (3, 4, v_p1, '2026-11-20 10:00:00');
  SET v_msg = NULL;
  INSERT INTO candidature (id_election, id_poste, id_personne, date_depot) VALUES (3, 4, v_p1, '2026-11-22 10:00:00');
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('B08', 'RG10', 'Deux candidatures de la meme personne au meme poste', 'Duplicate entry', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%Duplicate entry%', 'OK', 'ECHEC'));

  -- B09 | RG10 | Depot de deux candidatures conformes (succes attendu)
  SET v_msg = NULL;
  INSERT INTO candidature (id_election, id_poste, id_personne, date_depot, numero_ordre) VALUES (3, 4, v_p1, '2026-11-20 10:00:00', 1), (3, 4, v_p2, '2026-11-21 10:00:00', 2);
  INSERT INTO tmp_tests VALUES ('B09', 'RG10', 'Depot de deux candidatures conformes', '(succes attendu)', IFNULL(v_msg, 'succes'), IF(v_msg IS NULL, 'OK', 'ECHEC'));

  SELECT id_candidature INTO v_c1 FROM candidature WHERE id_election = 3 AND id_personne = v_p1;
  -- B10 | RG11 | Validation des candidatures par la commission (succes attendu)
  SET v_msg = NULL;
  UPDATE candidature SET statut = 'VALIDEE' WHERE id_election = 3;
  INSERT INTO tmp_tests VALUES ('B10', 'RG11', 'Validation des candidatures par la commission', '(succes attendu)', IFNULL(v_msg, 'succes'), IF(v_msg IS NULL, 'OK', 'ECHEC'));

  -- B11 | RG14 | Modifier le programme d'une candidature validee
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  UPDATE candidature SET programme = 'Programme modifie' WHERE id_candidature = v_c1;
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('B11', 'RG14', 'Modifier le programme d''une candidature validee', 'ne peut plus etre modifiee', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%ne peut plus etre modifiee%', 'OK', 'ECHEC'));

  -- B12 | RG11 | Passer au scrutin alors qu'une candidature n'est pas instruite
  SAVEPOINT sp_t;
  INSERT INTO candidature (id_election, id_poste, id_personne, date_depot) VALUES (3, 4, v_p3, '2026-11-22 10:00:00');
  UPDATE election SET statut = 'CANDIDATURES_CLOSES' WHERE id_election = 3;
  SET v_msg = NULL;
  UPDATE election SET statut = 'SCRUTIN_OUVERT' WHERE id_election = 3;
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('B12', 'RG11', 'Passer au scrutin alors qu''une candidature n''est pas instruite', 'pas encore instruites', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%pas encore instruites%', 'OK', 'ECHEC'));

  -- B13 | RG5 | Cloture des candidatures (succes attendu)
  SET v_msg = NULL;
  UPDATE election SET statut = 'CANDIDATURES_CLOSES' WHERE id_election = 3;
  INSERT INTO tmp_tests VALUES ('B13', 'RG5', 'Cloture des candidatures', '(succes attendu)', IFNULL(v_msg, 'succes'), IF(v_msg IS NULL, 'OK', 'ECHEC'));

  -- B14 | RG14 | Retirer une candidature apres la cloture
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  UPDATE candidature SET statut = 'RETIREE' WHERE id_candidature = v_c1;
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('B14', 'RG14', 'Retirer une candidature apres la cloture', 'Retrait impossible', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%Retrait impossible%', 'OK', 'ECHEC'));

  -- B15 | RG8 | Inscription de trois etudiants ISE1 sur la liste electorale (succes attendu)
  SET v_msg = NULL;
  INSERT INTO inscription (id_election, id_personne, numero_electeur, date_inscription, statut_electeur) VALUES (3, v_p1, 'E3-001', '2026-11-28 09:00:00', 'VALIDEE'), (3, v_p2, 'E3-002', '2026-11-28 09:05:00', 'VALIDEE'), (3, v_p3, 'E3-003', '2026-11-28 09:10:00', 'VALIDEE');
  INSERT INTO tmp_tests VALUES ('B15', 'RG8', 'Inscription de trois etudiants ISE1 sur la liste electorale', '(succes attendu)', IFNULL(v_msg, 'succes'), IF(v_msg IS NULL, 'OK', 'ECHEC'));

  -- B16 | RG8 | Inscrire deux fois la meme personne
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  INSERT INTO inscription (id_election, id_personne, numero_electeur, date_inscription) VALUES (3, v_p1, 'E3-009', '2026-11-28 10:00:00');
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('B16', 'RG8', 'Inscrire deux fois la meme personne', 'Duplicate entry', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%Duplicate entry%', 'OK', 'ECHEC'));

  -- B17 | RG5 | Ouverture du scrutin (toutes les preconditions sont remplies) (succes attendu)
  SET v_msg = NULL;
  UPDATE election SET statut = 'SCRUTIN_OUVERT' WHERE id_election = 3;
  INSERT INTO tmp_tests VALUES ('B17', 'RG5', 'Ouverture du scrutin (toutes les preconditions sont remplies)', '(succes attendu)', IFNULL(v_msg, 'succes'), IF(v_msg IS NULL, 'OK', 'ECHEC'));

  SELECT id_inscription INTO v_ins1 FROM inscription WHERE id_election = 3 AND id_personne = v_p1;
  SELECT id_inscription INTO v_ins2 FROM inscription WHERE id_election = 3 AND id_personne = v_p2;
  -- B18 | RG16 | Voter alors que le tour n'est pas encore ouvert
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  INSERT INTO emargement (id_tour, id_election, id_poste, id_inscription, date_heure) VALUES (3, 3, 4, v_ins1, '2026-12-01 09:00:00');
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('B18', 'RG16', 'Voter alors que le tour n''est pas encore ouvert', 'n''est pas ouvert', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%n''est pas ouvert%', 'OK', 'ECHEC'));

  -- B19 | RG16 | Ouverture du tour 1 (succes attendu)
  SET v_msg = NULL;
  UPDATE tour SET statut = 'OUVERT' WHERE id_tour = 3;
  INSERT INTO tmp_tests VALUES ('B19', 'RG16', 'Ouverture du tour 1', '(succes attendu)', IFNULL(v_msg, 'succes'), IF(v_msg IS NULL, 'OK', 'ECHEC'));

  -- B20 | RG16 | Voter en dehors de la fenetre de date du tour
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  INSERT INTO emargement (id_tour, id_election, id_poste, id_inscription, date_heure) VALUES (3, 3, 4, v_ins1, '2026-12-02 10:00:00');
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('B20', 'RG16', 'Voter en dehors de la fenetre de date du tour', 'hors de la fenetre', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%hors de la fenetre%', 'OK', 'ECHEC'));

  -- B21 | RG17 | Emargement valide (succes attendu)
  SET v_msg = NULL;
  INSERT INTO emargement (id_tour, id_election, id_poste, id_inscription, date_heure, canal) VALUES (3, 3, 4, v_ins1, '2026-12-01 09:00:00', 'EN_LIGNE');
  INSERT INTO tmp_tests VALUES ('B21', 'RG17', 'Emargement valide', '(succes attendu)', IFNULL(v_msg, 'succes'), IF(v_msg IS NULL, 'OK', 'ECHEC'));

  -- B22 | RG17 | Emarger deux fois pour le meme tour et le meme poste
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  INSERT INTO emargement (id_tour, id_election, id_poste, id_inscription, date_heure) VALUES (3, 3, 4, v_ins1, '2026-12-01 09:30:00');
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('B22', 'RG17', 'Emarger deux fois pour le meme tour et le meme poste', 'Duplicate entry', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%Duplicate entry%', 'OK', 'ECHEC'));

  -- B23 | RG18 | Bulletin valide sans candidature (coherence)
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  INSERT INTO bulletin (id_tour, id_election, id_poste, type_bulletin, id_candidature) VALUES (3, 3, 4, 'VALIDE', NULL);
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('B23', 'RG18', 'Bulletin valide sans candidature (coherence)', 'ck_bull_coherence', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%ck_bull_coherence%', 'OK', 'ECHEC'));

  -- B24 | RG18 | Bulletin blanc portant une candidature (coherence)
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  INSERT INTO bulletin (id_tour, id_election, id_poste, type_bulletin, id_candidature) VALUES (3, 3, 4, 'BLANC', v_c1);
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('B24', 'RG18', 'Bulletin blanc portant une candidature (coherence)', 'ck_bull_coherence', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%ck_bull_coherence%', 'OK', 'ECHEC'));

  -- B25 | RG18 | Bulletin valide, depose sans identifiant d'electeur (succes attendu)
  SET v_msg = NULL;
  INSERT INTO bulletin (id_tour, id_election, id_poste, type_bulletin, id_candidature) VALUES (3, 3, 4, 'VALIDE', v_c1);
  INSERT INTO tmp_tests VALUES ('B25', 'RG18', 'Bulletin valide, depose sans identifiant d''electeur', '(succes attendu)', IFNULL(v_msg, 'succes'), IF(v_msg IS NULL, 'OK', 'ECHEC'));

  -- B26 | RG20 | Plus de bulletins que d'emargements pour le tour et le poste
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  INSERT INTO bulletin (id_tour, id_election, id_poste, type_bulletin) VALUES (3, 3, 4, 'BLANC');
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('B26', 'RG20', 'Plus de bulletins que d''emargements pour le tour et le poste', 'Plus de bulletins que d''emargements', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%Plus de bulletins que d''emargements%', 'OK', 'ECHEC'));

  -- B27 | RG9 | Inscription apres l'ouverture du scrutin (liste figee)
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  INSERT INTO inscription (id_election, id_personne, numero_electeur, date_inscription, statut_electeur) VALUES (3, v_p4, 'E3-004', '2026-11-29 10:00:00', 'VALIDEE');
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('B27', 'RG9', 'Inscription apres l''ouverture du scrutin (liste figee)', 'figee', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%figee%', 'OK', 'ECHEC'));

  SET @motif_commission = 'Decision n 3 de la commission : inscription tardive justifiee';
  -- B28 | RG9 | Meme inscription avec une decision motivee de la commission (derogation) (succes attendu)
  SET v_msg = NULL;
  INSERT INTO inscription (id_election, id_personne, numero_electeur, date_inscription, statut_electeur) VALUES (3, v_p4, 'E3-004', '2026-11-29 10:00:00', 'VALIDEE');
  INSERT INTO tmp_tests VALUES ('B28', 'RG9', 'Meme inscription avec une decision motivee de la commission (derogation)', '(succes attendu)', IFNULL(v_msg, 'succes'), IF(v_msg IS NULL, 'OK', 'ECHEC'));

  -- B29 | RG29 | La derogation est tracee dans le journal d'audit
  SELECT COUNT(*) INTO v_tmp FROM journal_audit WHERE action = 'DEROGATION_LISTE';
  INSERT INTO tmp_tests VALUES ('B29', 'RG29', 'La derogation est tracee dans le journal d''audit', '1', IFNULL(v_tmp, 'NULL'), IF(v_tmp = '1', 'OK', 'ECHEC'));

  SET @motif_commission = NULL;
  -- B30 | RG5 | Cloturer le scrutin alors qu'un tour est encore ouvert
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  UPDATE election SET statut = 'SCRUTIN_CLOS' WHERE id_election = 3;
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('B30', 'RG5', 'Cloturer le scrutin alors qu''un tour est encore ouvert', 'encore ouvert', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%encore ouvert%', 'OK', 'ECHEC'));

  -- B31 | RG16 | Cloture du tour 1 (succes attendu)
  SET v_msg = NULL;
  UPDATE tour SET statut = 'CLOS' WHERE id_tour = 3;
  INSERT INTO tmp_tests VALUES ('B31', 'RG16', 'Cloture du tour 1', '(succes attendu)', IFNULL(v_msg, 'succes'), IF(v_msg IS NULL, 'OK', 'ECHEC'));

  -- B32 | RG16 | Voter apres la cloture du tour
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  INSERT INTO emargement (id_tour, id_election, id_poste, id_inscription, date_heure) VALUES (3, 3, 4, v_ins2, '2026-12-01 17:00:00');
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('B32', 'RG16', 'Voter apres la cloture du tour', 'n''est pas ouvert', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%n''est pas ouvert%', 'OK', 'ECHEC'));

  -- B33 | RG22 | Depouillement : 1 votant sur 4 inscrits (25 %) pour un quorum de 30 % (succes attendu)
  SET v_msg = NULL;
  CALL sp_calculer_resultats(3);
  INSERT INTO tmp_tests VALUES ('B33', 'RG22', 'Depouillement : 1 votant sur 4 inscrits (25 %) pour un quorum de 30 %', '(succes attendu)', IFNULL(v_msg, 'succes'), IF(v_msg IS NULL, 'OK', 'ECHEC'));

  -- B34 | RG22 | Le tour est declare NON_VALIDE (quorum non atteint)
  SELECT statut INTO v_tmp FROM tour WHERE id_tour = 3;
  INSERT INTO tmp_tests VALUES ('B34', 'RG22', 'Le tour est declare NON_VALIDE (quorum non atteint)', 'NON_VALIDE', IFNULL(v_tmp, 'NULL'), IF(v_tmp = 'NON_VALIDE', 'OK', 'ECHEC'));

  -- B35 | RG22 | Aucun resultat n'est publie pour un tour non valide
  SELECT COUNT(*) INTO v_tmp FROM resultat WHERE id_tour = 3;
  INSERT INTO tmp_tests VALUES ('B35', 'RG22', 'Aucun resultat n''est publie pour un tour non valide', '0', IFNULL(v_tmp, 'NULL'), IF(v_tmp = '0', 'OK', 'ECHEC'));

  -- B36 | RG16 | Modifier les dates d'un tour depouille
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  UPDATE tour SET date_fin = '2026-12-02 18:00:00' WHERE id_tour = 3;
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('B36', 'RG16', 'Modifier les dates d''un tour depouille', 'ne peut plus etre modifie', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%ne peut plus etre modifie%', 'OK', 'ECHEC'));

  -- B37 | RG24 | Generation du PV du tour non valide (succes attendu)
  SET v_msg = NULL;
  CALL sp_generer_pv(3);
  INSERT INTO tmp_tests VALUES ('B37', 'RG24', 'Generation du PV du tour non valide', '(succes attendu)', IFNULL(v_msg, 'succes'), IF(v_msg IS NULL, 'OK', 'ECHEC'));

  SELECT id_pv INTO v_pv FROM proces_verbal WHERE id_tour = 3;
  -- B38 | RG24 | Signer le PV sans appartenir a la commission
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  INSERT INTO signer (id_pv, id_personne) VALUES (v_pv, v_p1);
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('B38', 'RG24', 'Signer le PV sans appartenir a la commission', 'membre de la commission', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%membre de la commission%', 'OK', 'ECHEC'));

  -- B39 | RG24 | Passer le PV a SIGNE sans le nombre de signatures requis
  SAVEPOINT sp_t;
  SET v_msg = NULL;
  UPDATE proces_verbal SET statut = 'SIGNE' WHERE id_pv = v_pv;
  SET v_obt = v_msg;
  ROLLBACK TO SAVEPOINT sp_t;
  INSERT INTO tmp_tests VALUES ('B39', 'RG24', 'Passer le PV a SIGNE sans le nombre de signatures requis', 'signatures insuffisant', LEFT(IFNULL(v_obt, '(aucune erreur)'), 250), IF(v_obt LIKE '%signatures insuffisant%', 'OK', 'ECHEC'));

  ROLLBACK;
  SELECT test, regle, description, obtenu, statut FROM tmp_tests ORDER BY test;
  SELECT statut, COUNT(*) AS nb FROM tmp_tests GROUP BY statut;
  DROP TEMPORARY TABLE tmp_tests;
END$$
DELIMITER ;
