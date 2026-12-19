-- =====================================================================
--  SECURITE : ROLES ET PRIVILEGES  -  base erp_elections  (facultatif)
--  SGBD : MariaDB >= 10.0.5 / MySQL >= 8.0 (CREATE ROLE)
--
--  Principe du moindre privilege (exigence 4.2) :
--   - personne, hors DBA, ne lit les tables bulletin et emargement ;
--   - l'electeur ne fait que VOTER, via la procedure sp_voter qui s'execute
--     avec les droits de son createur (SQL SECURITY DEFINER) ;
--   - les resultats ne sont lisibles que par les vues (apres depouillement) ;
--   - le journal d'audit est en ecriture seule (triggers) et lisible via une vue.
-- =====================================================================
USE erp_elections;

CREATE ROLE IF NOT EXISTS r_admin;
CREATE ROLE IF NOT EXISTS r_commission;
CREATE ROLE IF NOT EXISTS r_candidat;
CREATE ROLE IF NOT EXISTS r_electeur;
CREATE ROLE IF NOT EXISTS r_observateur;

-- ---------- Observateur : consultation de vues uniquement ----------
GRANT SELECT ON erp_elections.v_candidats_publics   TO r_observateur;
GRANT SELECT ON erp_elections.v_participation_tour  TO r_observateur;
GRANT SELECT ON erp_elections.v_resultats_publics   TO r_observateur;
GRANT SELECT ON erp_elections.v_elus                TO r_observateur;
GRANT SELECT ON erp_elections.v_audit_integrite     TO r_observateur;

-- ---------- Electeur : voir les candidats et les resultats, voter ----------
GRANT SELECT ON erp_elections.v_candidats_publics   TO r_electeur;
GRANT SELECT ON erp_elections.v_resultats_publics   TO r_electeur;
GRANT SELECT ON erp_elections.v_elus                TO r_electeur;
GRANT EXECUTE ON PROCEDURE erp_elections.sp_voter   TO r_electeur;

-- ---------- Candidat : comme l'electeur + depot de candidature ----------
GRANT r_electeur TO r_candidat;
GRANT SELECT, INSERT ON erp_elections.candidature   TO r_candidat;   -- le filtrage "ses propres lignes" est fait par l'application

-- ---------- Commission : instruction, depouillement, PV, recours ----------
GRANT r_observateur TO r_commission;
GRANT SELECT ON erp_elections.election TO r_commission;
GRANT SELECT ON erp_elections.tour TO r_commission;
GRANT SELECT ON erp_elections.poste TO r_commission;
GRANT SELECT ON erp_elections.college TO r_commission;
GRANT SELECT ON erp_elections.personne TO r_commission;
GRANT SELECT ON erp_elections.ouvrir TO r_commission;
GRANT SELECT ON erp_elections.concerner TO r_commission;
GRANT SELECT ON erp_elections.parametre TO r_commission;
GRANT SELECT ON erp_elections.superviser TO r_commission;
GRANT SELECT ON erp_elections.proces_verbal TO r_commission;
GRANT SELECT ON erp_elections.signer TO r_commission;
GRANT SELECT ON erp_elections.resultat TO r_commission;
GRANT SELECT ON erp_elections.historique_election TO r_commission;
GRANT SELECT ON erp_elections.v_liste_electorale TO r_commission;
GRANT SELECT, INSERT, UPDATE ON erp_elections.inscription  TO r_commission;
GRANT SELECT, INSERT, UPDATE ON erp_elections.candidature  TO r_commission;
GRANT SELECT, INSERT, UPDATE ON erp_elections.recours      TO r_commission;
GRANT INSERT ON erp_elections.signer                       TO r_commission;
GRANT UPDATE ON erp_elections.proces_verbal                TO r_commission;
GRANT UPDATE ON erp_elections.tour                         TO r_commission;
GRANT UPDATE ON erp_elections.election                     TO r_commission;
GRANT EXECUTE ON PROCEDURE erp_elections.sp_calculer_resultats   TO r_commission;
GRANT EXECUTE ON PROCEDURE erp_elections.sp_generer_pv           TO r_commission;
GRANT EXECUTE ON PROCEDURE erp_elections.sp_proclamer_resultats  TO r_commission;
-- Volontairement ABSENT : SELECT sur bulletin et emargement (secret du vote).

-- ---------- Administrateur (DBA applicatif) ----------
GRANT ALL PRIVILEGES ON erp_elections.* TO r_admin;

-- ---------- Exemple de creation d'un compte et de son role (a adapter) ----------
-- CREATE USER 'agent_commission'@'localhost' IDENTIFIED BY 'a_changer';
-- GRANT r_commission TO 'agent_commission'@'localhost';
-- SET DEFAULT ROLE r_commission FOR 'agent_commission'@'localhost';
