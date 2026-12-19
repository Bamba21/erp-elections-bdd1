-- =====================================================================
--  ERP DE GESTION DES ELECTIONS PARAMETRABLE  --  base : erp_elections
--  ENSAE Dakar | ISE 2 | Bases de donnees 1 | 2026-2027
--
--  Systeme GENERIQUE : il gere toute election dans toute organisation (ecole,
--  universite, association, entreprise, ordre professionnel, administration...).
--  Rien n'est propre a un etablissement : l'ENSAE et le club du jeu d'essai
--  (02_donnees_test.sql) ne sont que des exemples.
--  SGBD cible : MariaDB >= 10.5 / MySQL >= 8.0.16 (InnoDB, utf8mb4)
--
--  Version 2 : evolution de la base "vote_db" (dossier Implementation_BD_Elections)
--  vers le modele complet du TD/TP3 (15 entites) :
--    organisation, colleges, types de scrutin, tours, parametres,
--    liste electorale, emargement / bulletin separes (secret du vote),
--    resultats, proces-verbaux, recours, comptes, journal d'audit chaine.
--
--  Principe : un maximum de regles de gestion est garanti PAR LE SCHEMA
--  (cles composites, CHECK, UNIQUE) ; les regles qui dependent de l'etat
--  ou de la date sont garanties par des declencheurs (triggers).
--
--  Ce script est rejouable : il recree la base de zero.
--  Ordre d'execution : 01_schema -> 02_donnees_test -> 03_requetes
--                      (04_tests_contraintes et 05_securite_roles : facultatifs)
-- =====================================================================
SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci;
SET FOREIGN_KEY_CHECKS = 0;
SET FOREIGN_KEY_CHECKS = 1;

-- =====================================================================
--  1. TABLES
-- =====================================================================

-- ---------- 1.1 Organisation et parametrage -------------------------
CREATE TABLE organisation (
  id_org         INT UNSIGNED NOT NULL AUTO_INCREMENT,
  nom            VARCHAR(150) NOT NULL,
  sigle          VARCHAR(20)  NULL,
  type_org       ENUM('ECOLE','UNIVERSITE','ASSOCIATION','ENTREPRISE','ORDRE_PROFESSIONNEL','ADMINISTRATION','AUTRE')
                 NOT NULL DEFAULT 'AUTRE',
  adresse        VARCHAR(255) NULL,
  email          VARCHAR(150) NULL,
  date_creation  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_org),
  UNIQUE KEY uq_org_nom (nom),
  CONSTRAINT ck_org_email CHECK (email IS NULL OR email LIKE '%_@_%._%')
) ENGINE=InnoDB;

CREATE TABLE type_scrutin (
  id_type           INT UNSIGNED NOT NULL AUTO_INCREMENT,
  libelle           VARCHAR(100) NOT NULL,
  mode_calcul       ENUM('MAJORITE_RELATIVE','MAJORITE_ABSOLUE','PROPORTIONNELLE','APPROBATION') NOT NULL,
  nb_tours_max      TINYINT UNSIGNED NOT NULL DEFAULT 1,
  majorite_requise  DECIMAL(5,2) NOT NULL DEFAULT 0.00,   -- % de suffrages exprimes a DEPASSER (0 = majorite relative, 50 = majorite absolue)
  regle_departage   ENUM('AGE','TIRAGE_AU_SORT','TOUR_SUPPLEMENTAIRE') NOT NULL DEFAULT 'AGE',
  PRIMARY KEY (id_type),
  UNIQUE KEY uq_type_libelle (libelle),
  CONSTRAINT ck_type_tours   CHECK (nb_tours_max BETWEEN 1 AND 5),
  CONSTRAINT ck_type_maj     CHECK (majorite_requise >= 0 AND majorite_requise < 100)
) ENGINE=InnoDB;

CREATE TABLE personne (
  id_personne     INT UNSIGNED NOT NULL AUTO_INCREMENT,
  matricule       VARCHAR(30)  NOT NULL,                 -- RG6 : identifiant unique
  nom             VARCHAR(100) NOT NULL,
  prenom          VARCHAR(100) NOT NULL,
  sexe            ENUM('M','F') NULL,
  date_naissance  DATE NULL,
  email           VARCHAR(150) NULL,
  telephone       VARCHAR(20)  NULL,
  photo           VARCHAR(255) NULL,
  PRIMARY KEY (id_personne),
  UNIQUE KEY uq_personne_matricule (matricule),
  UNIQUE KEY uq_personne_email (email),
  CONSTRAINT ck_personne_email CHECK (email IS NULL OR email LIKE '%_@_%._%')
) ENGINE=InnoDB;

CREATE TABLE poste (
  id_poste        INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_org          INT UNSIGNED NOT NULL,                 -- RG2 : poste defini au niveau de l'organisation
  code            VARCHAR(10)  NOT NULL,
  libelle         VARCHAR(100) NOT NULL,
  description     VARCHAR(255) NULL,
  duree_mandat_mois SMALLINT UNSIGNED NOT NULL DEFAULT 12,
  PRIMARY KEY (id_poste),
  UNIQUE KEY uq_poste_org_code (id_org, code),
  UNIQUE KEY uq_poste_org (id_poste, id_org),            -- cle cible des cles etrangeres composites
  CONSTRAINT fk_poste_org FOREIGN KEY (id_org) REFERENCES organisation (id_org)
) ENGINE=InnoDB;

CREATE TABLE college (
  id_college        INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_org            INT UNSIGNED NOT NULL,               -- RG2
  libelle           VARCHAR(100) NOT NULL,
  critere_eligibilite VARCHAR(255) NULL,
  PRIMARY KEY (id_college),
  UNIQUE KEY uq_college_org_libelle (id_org, libelle),
  UNIQUE KEY uq_college_org (id_college, id_org),
  CONSTRAINT fk_college_org FOREIGN KEY (id_org) REFERENCES organisation (id_org)
) ENGINE=InnoDB;

CREATE TABLE appartenir (                                -- RG7 : appartenance a un college sur une periode
  id_personne  INT UNSIGNED NOT NULL,
  id_college   INT UNSIGNED NOT NULL,
  date_debut   DATE NOT NULL,
  date_fin     DATE NULL,
  PRIMARY KEY (id_personne, id_college, date_debut),
  CONSTRAINT fk_app_personne FOREIGN KEY (id_personne) REFERENCES personne (id_personne),
  CONSTRAINT fk_app_college  FOREIGN KEY (id_college)  REFERENCES college (id_college),
  CONSTRAINT ck_app_periode  CHECK (date_fin IS NULL OR date_fin >= date_debut)
) ENGINE=InnoDB;

-- ---------- 1.2 Securite : comptes -----------------------------------
CREATE TABLE compte (                                    -- RG28 : au plus un compte par personne
  id_compte       INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_personne     INT UNSIGNED NOT NULL,
  login           VARCHAR(50)  NOT NULL,
  mdp_hash        VARCHAR(255) NOT NULL,                 -- jamais le mot de passe en clair (bcrypt/argon2 cote application)
  role_systeme    ENUM('ADMIN','COMMISSION','CANDIDAT','ELECTEUR','OBSERVATEUR') NOT NULL DEFAULT 'ELECTEUR',
  actif           TINYINT(1) NOT NULL DEFAULT 1,
  date_creation   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  derniere_connexion DATETIME NULL,
  PRIMARY KEY (id_compte),
  UNIQUE KEY uq_compte_personne (id_personne),
  UNIQUE KEY uq_compte_login (login),
  CONSTRAINT fk_compte_personne FOREIGN KEY (id_personne) REFERENCES personne (id_personne)
) ENGINE=InnoDB;

-- ---------- 1.3 Geographie des lieux de vote (herite de vote_db) ----
CREATE TABLE zone_geographique (
  id_zone    INT UNSIGNED NOT NULL AUTO_INCREMENT,
  nom        VARCHAR(100) NOT NULL,
  niveau     ENUM('REGION','DEPARTEMENT','COMMUNE','QUARTIER_VILLAGE') NOT NULL,
  id_parent  INT UNSIGNED NULL,
  PRIMARY KEY (id_zone),
  UNIQUE KEY uq_zone (nom, niveau, id_parent),
  KEY idx_zone_parent (id_parent),
  CONSTRAINT fk_zone_parent FOREIGN KEY (id_parent) REFERENCES zone_geographique (id_zone),
  CONSTRAINT ck_zone_parent CHECK (
        (niveau = 'REGION' AND id_parent IS NULL)
     OR (niveau <> 'REGION' AND id_parent IS NOT NULL))
) ENGINE=InnoDB;

CREATE TABLE centre_vote (
  id_centre  INT UNSIGNED NOT NULL AUTO_INCREMENT,
  nom        VARCHAR(150) NOT NULL,
  adresse    VARCHAR(255) NULL,
  id_zone    INT UNSIGNED NOT NULL,
  PRIMARY KEY (id_centre),
  KEY idx_centre_zone (id_zone),
  CONSTRAINT fk_centre_zone FOREIGN KEY (id_zone) REFERENCES zone_geographique (id_zone)
) ENGINE=InnoDB;

CREATE TABLE bureau_vote (
  id_bureau  INT UNSIGNED NOT NULL AUTO_INCREMENT,
  numero     INT UNSIGNED NOT NULL,
  id_centre  INT UNSIGNED NOT NULL,
  PRIMARY KEY (id_bureau),
  UNIQUE KEY uq_bureau (id_centre, numero),
  CONSTRAINT fk_bureau_centre FOREIGN KEY (id_centre) REFERENCES centre_vote (id_centre)
) ENGINE=InnoDB;

-- ---------- 1.4 Election et son parametrage --------------------------
CREATE TABLE election (
  id_election       INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_org            INT UNSIGNED NOT NULL,               -- RG1
  id_type           INT UNSIGNED NOT NULL,               -- RG3
  titre             VARCHAR(200) NOT NULL,
  description       TEXT NULL,
  date_debut_cand   DATETIME NOT NULL,
  date_fin_cand     DATETIME NOT NULL,
  date_ouverture    DATETIME NOT NULL,
  date_cloture      DATETIME NOT NULL,
  quorum            DECIMAL(5,2) NOT NULL DEFAULT 0.00,  -- % minimal de participation
  statut            ENUM('BROUILLON','CANDIDATURES_OUVERTES','CANDIDATURES_CLOSES','SCRUTIN_OUVERT',
                         'SCRUTIN_CLOS','RESULTATS_PROCLAMES','ARCHIVEE','ANNULEE')
                    NOT NULL DEFAULT 'BROUILLON',        -- RG5
  date_creation     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  id_createur       INT UNSIGNED NULL,
  PRIMARY KEY (id_election),
  UNIQUE KEY uq_election_org_titre (id_org, titre),
  UNIQUE KEY uq_election_org (id_election, id_org),
  KEY idx_election_type (id_type),
  CONSTRAINT fk_election_org   FOREIGN KEY (id_org)  REFERENCES organisation (id_org),
  CONSTRAINT fk_election_type  FOREIGN KEY (id_type) REFERENCES type_scrutin (id_type),
  CONSTRAINT fk_election_createur FOREIGN KEY (id_createur) REFERENCES compte (id_compte),
  CONSTRAINT ck_election_cand   CHECK (date_fin_cand > date_debut_cand),
  CONSTRAINT ck_election_ouv    CHECK (date_ouverture >= date_fin_cand),
  CONSTRAINT ck_election_clo    CHECK (date_cloture > date_ouverture),
  CONSTRAINT ck_election_quorum CHECK (quorum >= 0 AND quorum <= 100)
) ENGINE=InnoDB;

CREATE TABLE ouvrir (                                    -- RG13 : postes ouverts dans l'election (+ nombre de sieges)
  id_election  INT UNSIGNED NOT NULL,
  id_poste     INT UNSIGNED NOT NULL,
  id_org       INT UNSIGNED NOT NULL,                    -- garantit : poste et election de la MEME organisation
  nb_sieges    TINYINT UNSIGNED NOT NULL DEFAULT 1,
  PRIMARY KEY (id_election, id_poste),
  CONSTRAINT fk_ouvrir_election FOREIGN KEY (id_election, id_org) REFERENCES election (id_election, id_org),
  CONSTRAINT fk_ouvrir_poste    FOREIGN KEY (id_poste, id_org)    REFERENCES poste (id_poste, id_org),
  CONSTRAINT ck_ouvrir_sieges   CHECK (nb_sieges >= 1)
) ENGINE=InnoDB;

CREATE TABLE concerner (                                 -- colleges d'electeurs concernes par l'election
  id_election  INT UNSIGNED NOT NULL,
  id_college   INT UNSIGNED NOT NULL,
  id_org       INT UNSIGNED NOT NULL,
  PRIMARY KEY (id_election, id_college),
  CONSTRAINT fk_conc_election FOREIGN KEY (id_election, id_org) REFERENCES election (id_election, id_org),
  CONSTRAINT fk_conc_college  FOREIGN KEY (id_college, id_org)  REFERENCES college (id_college, id_org)
) ENGINE=InnoDB;

CREATE TABLE parametre (                                 -- RG4 : reglages cle/valeur propres a chaque election
  id_param     INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_election  INT UNSIGNED NOT NULL,
  cle          VARCHAR(50)  NOT NULL,
  valeur       VARCHAR(255) NOT NULL,
  description  VARCHAR(255) NULL,
  PRIMARY KEY (id_param),
  UNIQUE KEY uq_param (id_election, cle),
  CONSTRAINT fk_param_election FOREIGN KEY (id_election) REFERENCES election (id_election)
) ENGINE=InnoDB;

CREATE TABLE tour (
  id_tour       INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_election   INT UNSIGNED NOT NULL,
  num_tour      TINYINT UNSIGNED NOT NULL,
  date_debut    DATETIME NOT NULL,
  date_fin      DATETIME NOT NULL,
  statut        ENUM('PLANIFIE','OUVERT','CLOS','VALIDE','NON_VALIDE') NOT NULL DEFAULT 'PLANIFIE',
  PRIMARY KEY (id_tour),
  UNIQUE KEY uq_tour_num (id_election, num_tour),
  UNIQUE KEY uq_tour_election (id_tour, id_election),
  CONSTRAINT fk_tour_election FOREIGN KEY (id_election) REFERENCES election (id_election),
  CONSTRAINT ck_tour_fenetre  CHECK (date_fin > date_debut),
  CONSTRAINT ck_tour_num      CHECK (num_tour >= 1)
) ENGINE=InnoDB;

-- ---------- 1.5 Liste electorale, commission, candidatures ----------
CREATE TABLE inscription (                               -- liste electorale (RG8, RG9)
  id_inscription    INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_election       INT UNSIGNED NOT NULL,
  id_personne       INT UNSIGNED NOT NULL,
  numero_electeur   VARCHAR(30)  NOT NULL,
  code_acces_hash   VARCHAR(255) NULL,                   -- code de vote en ligne, stocke hache
  date_inscription  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  statut_electeur   ENUM('EN_ATTENTE','VALIDEE','REJETEE','RADIEE') NOT NULL DEFAULT 'EN_ATTENTE',
  motif             VARCHAR(255) NULL,
  id_bureau         INT UNSIGNED NULL,                   -- bureau de vote (vote en presentiel)
  PRIMARY KEY (id_inscription),
  UNIQUE KEY uq_inscription_personne (id_election, id_personne),
  UNIQUE KEY uq_inscription_numero   (id_election, numero_electeur),
  UNIQUE KEY uq_inscription_election (id_inscription, id_election),
  KEY idx_inscription_bureau (id_bureau),
  CONSTRAINT fk_insc_election FOREIGN KEY (id_election) REFERENCES election (id_election),
  CONSTRAINT fk_insc_personne FOREIGN KEY (id_personne) REFERENCES personne (id_personne),
  CONSTRAINT fk_insc_bureau   FOREIGN KEY (id_bureau)   REFERENCES bureau_vote (id_bureau),
  CONSTRAINT ck_insc_motif    CHECK (statut_electeur NOT IN ('REJETEE','RADIEE') OR motif IS NOT NULL)
) ENGINE=InnoDB;

CREATE TABLE superviser (                                -- commission electorale (RG24, RG30)
  id_election      INT UNSIGNED NOT NULL,
  id_personne      INT UNSIGNED NOT NULL,
  role_commission  ENUM('PRESIDENT','ASSESSEUR','SCRUTATEUR','SECRETAIRE') NOT NULL,
  PRIMARY KEY (id_election, id_personne),
  CONSTRAINT fk_sup_election FOREIGN KEY (id_election) REFERENCES election (id_election),
  CONSTRAINT fk_sup_personne FOREIGN KEY (id_personne) REFERENCES personne (id_personne)
) ENGINE=InnoDB;

CREATE TABLE candidature (
  id_candidature  INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_election     INT UNSIGNED NOT NULL,
  id_poste        INT UNSIGNED NOT NULL,
  id_personne     INT UNSIGNED NOT NULL,
  date_depot      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  programme       TEXT NULL,
  slogan          VARCHAR(150) NULL,
  numero_ordre    TINYINT UNSIGNED NULL,
  statut          ENUM('DEPOSEE','VALIDEE','REJETEE','RETIREE') NOT NULL DEFAULT 'DEPOSEE',
  motif_rejet     VARCHAR(255) NULL,
  PRIMARY KEY (id_candidature),
  UNIQUE KEY uq_candidature (id_election, id_personne, id_poste),       -- RG10
  UNIQUE KEY uq_candidature_ordre (id_election, id_poste, numero_ordre),
  UNIQUE KEY uq_candidature_ctx (id_candidature, id_election, id_poste),
  KEY idx_cand_personne (id_personne),
  CONSTRAINT fk_cand_ouvrir   FOREIGN KEY (id_election, id_poste) REFERENCES ouvrir (id_election, id_poste),  -- RG13
  CONSTRAINT fk_cand_personne FOREIGN KEY (id_personne) REFERENCES personne (id_personne),
  CONSTRAINT ck_cand_motif    CHECK (statut <> 'REJETEE' OR motif_rejet IS NOT NULL)                          -- RG11
) ENGINE=InnoDB;

-- ---------- 1.6 Scrutin : emargement (qui a vote) / bulletin (pour qui) ----
CREATE TABLE emargement (                                -- RG17 : preuve de participation, SANS le choix
  id_emargement   BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_tour         INT UNSIGNED NOT NULL,
  id_election     INT UNSIGNED NOT NULL,
  id_poste        INT UNSIGNED NOT NULL,
  id_inscription  INT UNSIGNED NOT NULL,
  date_heure      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  canal           ENUM('EN_LIGNE','PRESENTIEL') NOT NULL DEFAULT 'EN_LIGNE',
  PRIMARY KEY (id_emargement),
  UNIQUE KEY uq_emargement (id_tour, id_poste, id_inscription),   -- un vote par electeur, par tour et par poste
  KEY idx_emarg_insc (id_inscription),
  KEY idx_emarg_poste (id_election, id_poste),
  CONSTRAINT fk_emarg_tour   FOREIGN KEY (id_tour, id_election)        REFERENCES tour (id_tour, id_election),
  CONSTRAINT fk_emarg_ouvrir FOREIGN KEY (id_election, id_poste)       REFERENCES ouvrir (id_election, id_poste),
  CONSTRAINT fk_emarg_insc   FOREIGN KEY (id_inscription, id_election) REFERENCES inscription (id_inscription, id_election)
) ENGINE=InnoDB;

CREATE TABLE bulletin (                                  -- RG18 : AUCUN lien avec l'electeur
  id_bulletin     BIGINT UNSIGNED NOT NULL,              -- identifiant ALEATOIRE (pose par trigger) : l'ordre d'insertion n'est pas exploitable
  id_tour         INT UNSIGNED NOT NULL,
  id_election     INT UNSIGNED NOT NULL,
  id_poste        INT UNSIGNED NOT NULL,
  type_bulletin   ENUM('VALIDE','BLANC','NUL') NOT NULL DEFAULT 'VALIDE',
  id_candidature  INT UNSIGNED NULL,
  id_bureau       INT UNSIGNED NULL,                     -- urne (presentiel) ; pas d'horodatage individuel
  PRIMARY KEY (id_bulletin),
  KEY idx_bull_depouillement (id_tour, id_poste, id_candidature),
  KEY idx_bull_cand (id_candidature, id_election, id_poste),
  KEY idx_bull_ouvrir (id_election, id_poste),
  KEY idx_bull_bureau (id_bureau),
  CONSTRAINT fk_bull_tour   FOREIGN KEY (id_tour, id_election)  REFERENCES tour (id_tour, id_election),
  CONSTRAINT fk_bull_ouvrir FOREIGN KEY (id_election, id_poste) REFERENCES ouvrir (id_election, id_poste),
  CONSTRAINT fk_bull_cand   FOREIGN KEY (id_candidature, id_election, id_poste)
                            REFERENCES candidature (id_candidature, id_election, id_poste),
  CONSTRAINT fk_bull_bureau FOREIGN KEY (id_bureau) REFERENCES bureau_vote (id_bureau),
  CONSTRAINT ck_bull_coherence CHECK (
        (type_bulletin = 'VALIDE' AND id_candidature IS NOT NULL)
     OR (type_bulletin <> 'VALIDE' AND id_candidature IS NULL))
) ENGINE=InnoDB;

-- ---------- 1.7 Resultats, proces-verbaux, recours -------------------
CREATE TABLE resultat (                                  -- RG21
  id_resultat     INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_tour         INT UNSIGNED NOT NULL,
  id_election     INT UNSIGNED NOT NULL,
  id_poste        INT UNSIGNED NOT NULL,
  id_candidature  INT UNSIGNED NOT NULL,
  nb_voix         INT UNSIGNED NOT NULL DEFAULT 0,
  pourcentage     DECIMAL(5,2) NOT NULL DEFAULT 0.00,    -- % des suffrages exprimes (bulletins valides) du poste
  rang            SMALLINT UNSIGNED NOT NULL,
  est_elu         TINYINT(1) NOT NULL DEFAULT 0,
  egalite         TINYINT(1) NOT NULL DEFAULT 0,         -- 1 si ex aequo (voir regle de departage)
  PRIMARY KEY (id_resultat),
  UNIQUE KEY uq_resultat (id_tour, id_candidature),
  KEY idx_res_cand (id_candidature, id_election, id_poste),
  CONSTRAINT fk_res_tour FOREIGN KEY (id_tour, id_election) REFERENCES tour (id_tour, id_election),
  CONSTRAINT fk_res_cand FOREIGN KEY (id_candidature, id_election, id_poste)
                         REFERENCES candidature (id_candidature, id_election, id_poste),
  CONSTRAINT ck_res_pct  CHECK (pourcentage BETWEEN 0 AND 100)
) ENGINE=InnoDB;

CREATE TABLE proces_verbal (                             -- RG24
  id_pv        INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_tour      INT UNSIGNED NOT NULL,
  id_election  INT UNSIGNED NOT NULL,
  date_pv      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  contenu      TEXT NOT NULL,
  empreinte    CHAR(64) NOT NULL,                        -- SHA-256 du contenu : detecte toute alteration du PV
  statut       ENUM('BROUILLON','SIGNE','ARCHIVE') NOT NULL DEFAULT 'BROUILLON',
  PRIMARY KEY (id_pv),
  UNIQUE KEY uq_pv_tour (id_tour),                       -- 0 ou 1 PV par tour
  CONSTRAINT fk_pv_tour FOREIGN KEY (id_tour, id_election) REFERENCES tour (id_tour, id_election)
) ENGINE=InnoDB;

CREATE TABLE signer (
  id_pv           INT UNSIGNED NOT NULL,
  id_personne     INT UNSIGNED NOT NULL,
  date_signature  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_pv, id_personne),
  CONSTRAINT fk_sign_pv       FOREIGN KEY (id_pv)       REFERENCES proces_verbal (id_pv),
  CONSTRAINT fk_sign_personne FOREIGN KEY (id_personne) REFERENCES personne (id_personne)
) ENGINE=InnoDB;

CREATE TABLE recours (                                   -- RG25
  id_recours       INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_election      INT UNSIGNED NOT NULL,
  id_personne      INT UNSIGNED NOT NULL,
  date_depot       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  objet            VARCHAR(255) NOT NULL,
  decision         ENUM('EN_ATTENTE','ACCEPTE','REJETE') NOT NULL DEFAULT 'EN_ATTENTE',
  date_decision    DATETIME NULL,
  motif_decision   VARCHAR(255) NULL,
  PRIMARY KEY (id_recours),
  KEY idx_recours_election (id_election),
  CONSTRAINT fk_rec_election FOREIGN KEY (id_election) REFERENCES election (id_election),
  CONSTRAINT fk_rec_personne FOREIGN KEY (id_personne) REFERENCES personne (id_personne),
  CONSTRAINT ck_rec_decision CHECK (
        (decision = 'EN_ATTENTE' AND date_decision IS NULL)
     OR (decision <> 'EN_ATTENTE' AND date_decision IS NOT NULL AND motif_decision IS NOT NULL))
) ENGINE=InnoDB;

-- ---------- 1.8 Tracabilite -------------------------------------------
CREATE TABLE historique_election (                       -- herite de vote_db : trace des changements de statut/dates
  id_historique          INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_election            INT UNSIGNED NOT NULL,
  ancien_statut          VARCHAR(30) NULL,
  nouveau_statut         VARCHAR(30) NULL,
  ancienne_date_ouverture DATETIME NULL,
  ancienne_date_cloture   DATETIME NULL,
  date_modification      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  motif                  VARCHAR(255) NULL,
  id_compte              INT UNSIGNED NULL,
  PRIMARY KEY (id_historique),
  KEY idx_hist_election (id_election),
  CONSTRAINT fk_hist_election FOREIGN KEY (id_election) REFERENCES election (id_election),
  CONSTRAINT fk_hist_compte   FOREIGN KEY (id_compte)   REFERENCES compte (id_compte)
) ENGINE=InnoDB;

CREATE TABLE journal_audit (                             -- RG29 : journal chaine par empreintes (infalsifiable)
  id_log            BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  horodatage        DATETIME NOT NULL,
  id_compte         INT UNSIGNED NULL,                   -- NULL = action systeme
  utilisateur_sgbd  VARCHAR(100) NULL,
  action            VARCHAR(50)  NOT NULL,
  objet             VARCHAR(50)  NOT NULL,
  id_objet          BIGINT UNSIGNED NULL,
  details           TEXT NULL,
  empreinte         CHAR(64) NOT NULL,                   -- SHA2(empreinte precedente | contenu de la ligne)
  PRIMARY KEY (id_log),
  KEY idx_audit_objet (objet, id_objet),
  CONSTRAINT fk_audit_compte FOREIGN KEY (id_compte) REFERENCES compte (id_compte)
) ENGINE=InnoDB;

-- =====================================================================
--  2. FONCTIONS UTILITAIRES
-- =====================================================================
DELIMITER $$

CREATE FUNCTION fn_age(p_naissance DATE, p_ref DATE) RETURNS INT
  DETERMINISTIC
BEGIN
  RETURN TIMESTAMPDIFF(YEAR, p_naissance, p_ref);
END$$

-- Valeur d'un parametre d'election (ou valeur par defaut) : RG4, rien n'est code en dur
CREATE FUNCTION fn_param(p_id_election INT UNSIGNED, p_cle VARCHAR(50), p_defaut VARCHAR(255))
  RETURNS VARCHAR(255)
  READS SQL DATA
BEGIN
  DECLARE v_val VARCHAR(255);
  SELECT valeur INTO v_val FROM parametre WHERE id_election = p_id_election AND cle = p_cle;
  RETURN IFNULL(v_val, p_defaut);
END$$

-- RG8 / RG11 : la personne appartient-elle, a la date donnee, a un college concerne par l'election ?
CREATE FUNCTION fn_est_eligible_college(p_id_personne INT UNSIGNED, p_id_election INT UNSIGNED, p_date DATETIME)
  RETURNS TINYINT
  READS SQL DATA
BEGIN
  RETURN EXISTS (SELECT 1
                 FROM appartenir a
                 JOIN concerner c ON c.id_college = a.id_college
                 WHERE c.id_election = p_id_election
                   AND a.id_personne = p_id_personne
                   AND a.date_debut <= DATE(p_date)
                   AND (a.date_fin IS NULL OR a.date_fin >= DATE(p_date)));
END$$

-- Un poste est "pourvu" si un elu a ete designe a un tour STRICTEMENT anterieur (RG15)
CREATE FUNCTION fn_poste_pourvu(p_id_election INT UNSIGNED, p_id_poste INT UNSIGNED, p_num_tour INT)
  RETURNS TINYINT
  READS SQL DATA
BEGIN
  RETURN EXISTS (SELECT 1
                 FROM resultat r
                 JOIN tour t ON t.id_tour = r.id_tour
                 WHERE t.id_election = p_id_election
                   AND r.id_poste = p_id_poste
                   AND r.est_elu = 1
                   AND t.num_tour < p_num_tour);
END$$

-- Un candidat est-il qualifie pour ce tour ? Tour 1 : oui. Tour n>1 : il doit figurer parmi les
-- N premiers du tour precedent (parametre nb_qualifies_tour_suivant, 2 par defaut),
-- sauf si le tour precedent a ete declare NON_VALIDE (quorum non atteint) : on le rejoue.
CREATE FUNCTION fn_candidat_qualifie(p_id_candidature INT UNSIGNED, p_id_tour INT UNSIGNED)
  RETURNS TINYINT
  READS SQL DATA
BEGIN
  DECLARE v_election INT UNSIGNED;
  DECLARE v_num INT;
  DECLARE v_prev_tour INT UNSIGNED;
  DECLARE v_prev_statut VARCHAR(20);
  DECLARE v_q INT;
  DECLARE v_rang INT;
  SELECT id_election, num_tour INTO v_election, v_num FROM tour WHERE id_tour = p_id_tour;
  IF v_num IS NULL THEN RETURN 0; END IF;
  IF v_num = 1 THEN RETURN 1; END IF;
  SELECT id_tour, statut INTO v_prev_tour, v_prev_statut
    FROM tour WHERE id_election = v_election AND num_tour = v_num - 1;
  IF v_prev_statut = 'NON_VALIDE' THEN RETURN 1; END IF;
  SET v_q = CAST(fn_param(v_election, 'nb_qualifies_tour_suivant', '2') AS UNSIGNED);
  SELECT rang INTO v_rang FROM resultat WHERE id_tour = v_prev_tour AND id_candidature = p_id_candidature;
  RETURN IF(v_rang IS NOT NULL AND v_rang <= v_q, 1, 0);
END$$

-- =====================================================================
--  3. PROCEDURES
-- =====================================================================

-- Journal d'audit chaine : chaque ligne contient l'empreinte de la precedente (RG29)
CREATE PROCEDURE sp_audit(IN p_action VARCHAR(50), IN p_objet VARCHAR(50),
                          IN p_id_objet BIGINT UNSIGNED, IN p_details TEXT)
BEGIN
  DECLARE v_prev CHAR(64);
  DECLARE v_ts DATETIME;
  SET v_ts = NOW();
  SELECT empreinte INTO v_prev FROM journal_audit ORDER BY id_log DESC LIMIT 1;
  SET v_prev = IFNULL(v_prev, REPEAT('0', 64));
  INSERT INTO journal_audit (horodatage, id_compte, utilisateur_sgbd, action, objet, id_objet, details, empreinte)
  VALUES (v_ts, @id_compte_courant, CURRENT_USER(), p_action, p_objet, p_id_objet, p_details,
          SHA2(CONCAT_WS('|', v_prev, v_ts, IFNULL(@id_compte_courant, ''), p_action, p_objet,
                         IFNULL(p_id_objet, ''), IFNULL(p_details, '')), 256));
END$$

-- Vote atomique : emargement ET bulletin dans UNE transaction, mais dans deux tables
-- sans aucun lien entre elles (RG17, RG18).
CREATE PROCEDURE sp_voter(IN p_id_tour INT UNSIGNED, IN p_id_poste INT UNSIGNED,
                          IN p_id_inscription INT UNSIGNED, IN p_canal VARCHAR(20),
                          IN p_type_bulletin VARCHAR(10), IN p_id_candidature INT UNSIGNED,
                          IN p_id_bureau INT UNSIGNED, IN p_date_heure DATETIME)
BEGIN
  DECLARE v_election INT UNSIGNED;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;
  SELECT id_election INTO v_election FROM tour WHERE id_tour = p_id_tour;
  START TRANSACTION;
    INSERT INTO emargement (id_tour, id_election, id_poste, id_inscription, date_heure, canal)
    VALUES (p_id_tour, v_election, p_id_poste, p_id_inscription, IFNULL(p_date_heure, NOW()), p_canal);
    INSERT INTO bulletin (id_tour, id_election, id_poste, type_bulletin, id_candidature, id_bureau)
    VALUES (p_id_tour, v_election, p_id_poste, p_type_bulletin, p_id_candidature, p_id_bureau);
  COMMIT;
END$$

-- Depouillement : calcule voix, %, rang, elus ; controle le quorum (RG21, RG22, RG23)
-- Prerequis : le tour est CLOS. Il passe ensuite a VALIDE ou NON_VALIDE.
CREATE PROCEDURE sp_calculer_resultats(IN p_id_tour INT UNSIGNED)
BEGIN
  DECLARE v_election INT UNSIGNED;
  DECLARE v_num INT;
  DECLARE v_statut VARCHAR(20);
  DECLARE v_quorum DECIMAL(5,2);
  DECLARE v_majorite DECIMAL(5,2);
  DECLARE v_regle VARCHAR(30);
  DECLARE v_inscrits INT;
  DECLARE v_votants INT;
  DECLARE v_taux DECIMAL(5,2);

  SELECT t.id_election, t.num_tour, t.statut, e.quorum, ts.majorite_requise, ts.regle_departage
    INTO v_election, v_num, v_statut, v_quorum, v_majorite, v_regle
    FROM tour t
    JOIN election e ON e.id_election = t.id_election
    JOIN type_scrutin ts ON ts.id_type = e.id_type
   WHERE t.id_tour = p_id_tour;

  IF v_statut IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tour inexistant';
  END IF;
  IF v_statut <> 'CLOS' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Le tour doit etre CLOS avant le depouillement (RG21)';
  END IF;

  SELECT COUNT(*) INTO v_inscrits FROM inscription
   WHERE id_election = v_election AND statut_electeur = 'VALIDEE';
  SELECT COUNT(DISTINCT id_inscription) INTO v_votants FROM emargement WHERE id_tour = p_id_tour;
  SET v_taux = IF(v_inscrits = 0, 0, ROUND(100 * v_votants / v_inscrits, 2));

  IF v_taux < v_quorum THEN                                   -- RG22 : quorum non atteint
    UPDATE tour SET statut = 'NON_VALIDE' WHERE id_tour = p_id_tour;
    CALL sp_audit('TOUR_NON_VALIDE', 'tour', p_id_tour,
                  CONCAT('Participation ', v_taux, '% < quorum ', v_quorum, '%'));
  ELSE
    DROP TEMPORARY TABLE IF EXISTS tmp_resultat_calc;
    CREATE TEMPORARY TABLE tmp_resultat_calc (
      id_poste INT UNSIGNED, id_candidature INT UNSIGNED, nb_voix INT UNSIGNED,
      pct DECIMAL(5,2), rang_final INT, est_elu TINYINT, egalite TINYINT);

    INSERT INTO tmp_resultat_calc
    SELECT z.id_poste, z.id_candidature, z.nb_voix, z.pct, z.rang_final,
           CASE WHEN z.rang_final <= z.nb_sieges
                 AND z.pct > v_majorite
                 AND ( v_regle = 'AGE'                          -- ex aequo departages par l'age
                    OR z.nb_ex_aequo = 1
                    OR z.rang_pur + z.nb_ex_aequo - 1 <= z.nb_sieges)
                THEN 1 ELSE 0 END,
           IF(z.nb_ex_aequo > 1, 1, 0)
    FROM (
      SELECT y.*,
             IF(y.total_exprimes = 0, 0, ROUND(100 * y.nb_voix / y.total_exprimes, 2)) AS pct,
             IF(v_regle = 'AGE', y.rn_age, y.rang_pur) AS rang_final
      FROM (
        SELECT x.*,
               SUM(x.nb_voix) OVER (PARTITION BY x.id_poste)                                  AS total_exprimes,
               RANK() OVER (PARTITION BY x.id_poste ORDER BY x.nb_voix DESC)                  AS rang_pur,
               COUNT(*) OVER (PARTITION BY x.id_poste, x.nb_voix)                             AS nb_ex_aequo,
               ROW_NUMBER() OVER (PARTITION BY x.id_poste
                                  ORDER BY x.nb_voix DESC, x.date_naissance ASC, x.id_candidature ASC) AS rn_age
        FROM (
          SELECT c.id_poste, c.id_candidature, o.nb_sieges,
                 COALESCE(p.date_naissance, '9999-12-31') AS date_naissance,
                 COUNT(b.id_bulletin) AS nb_voix
          FROM candidature c
          JOIN ouvrir o   ON o.id_election = c.id_election AND o.id_poste = c.id_poste
          JOIN personne p ON p.id_personne = c.id_personne
          LEFT JOIN bulletin b ON b.id_candidature = c.id_candidature
                              AND b.id_tour = p_id_tour AND b.type_bulletin = 'VALIDE'
          WHERE c.id_election = v_election
            AND c.statut = 'VALIDEE'
            AND fn_candidat_qualifie(c.id_candidature, p_id_tour) = 1
            AND fn_poste_pourvu(v_election, c.id_poste, v_num) = 0
          GROUP BY c.id_poste, c.id_candidature, o.nb_sieges, p.date_naissance
        ) x
      ) y
    ) z;

    INSERT INTO resultat (id_tour, id_election, id_poste, id_candidature, nb_voix, pourcentage, rang, est_elu, egalite)
    SELECT p_id_tour, v_election, id_poste, id_candidature, nb_voix, pct, rang_final, est_elu, egalite
      FROM tmp_resultat_calc;
    DROP TEMPORARY TABLE tmp_resultat_calc;

    UPDATE tour SET statut = 'VALIDE' WHERE id_tour = p_id_tour;
    CALL sp_audit('DEPOUILLEMENT', 'tour', p_id_tour,
                  CONCAT('Participation ', v_taux, '% (', v_votants, '/', v_inscrits, ')'));
  END IF;
END$$

-- Procès-verbal : texte de synthese + empreinte SHA-256 (RG24)
CREATE PROCEDURE sp_generer_pv(IN p_id_tour INT UNSIGNED)
BEGIN
  DECLARE v_election INT UNSIGNED;
  DECLARE v_titre VARCHAR(200);
  DECLARE v_num INT;
  DECLARE v_statut VARCHAR(20);
  DECLARE v_inscrits INT;
  DECLARE v_votants INT;
  DECLARE v_quorum DECIMAL(5,2);
  DECLARE v_contenu TEXT;
  DECLARE v_detail TEXT;
  SET SESSION group_concat_max_len = 100000;

  SELECT t.id_election, e.titre, t.num_tour, t.statut, e.quorum
    INTO v_election, v_titre, v_num, v_statut, v_quorum
    FROM tour t JOIN election e ON e.id_election = t.id_election
   WHERE t.id_tour = p_id_tour;
  IF v_statut IS NULL OR v_statut NOT IN ('VALIDE', 'NON_VALIDE') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Le PV ne peut etre genere qu''apres le depouillement du tour';
  END IF;

  SELECT COUNT(*) INTO v_inscrits FROM inscription WHERE id_election = v_election AND statut_electeur = 'VALIDEE';
  SELECT COUNT(DISTINCT id_inscription) INTO v_votants FROM emargement WHERE id_tour = p_id_tour;

  SELECT GROUP_CONCAT(
           CONCAT(po.libelle, ' - ', pe.prenom, ' ', pe.nom, ' : ', r.nb_voix, ' voix (', r.pourcentage, '%), rang ', r.rang,
                  IF(r.est_elu = 1, ' [ELU]', ''))
           ORDER BY po.libelle, r.rang SEPARATOR '\n')
    INTO v_detail
    FROM resultat r
    JOIN candidature c ON c.id_candidature = r.id_candidature
    JOIN personne pe ON pe.id_personne = c.id_personne
    JOIN poste po ON po.id_poste = r.id_poste
   WHERE r.id_tour = p_id_tour;

  SET v_contenu = CONCAT('PROCES-VERBAL - ', v_titre, ' - Tour ', v_num, '\n',
                         'Electeurs inscrits : ', v_inscrits, ' ; votants : ', v_votants,
                         ' ; participation : ', IF(v_inscrits = 0, 0, ROUND(100 * v_votants / v_inscrits, 2)),
                         '% ; quorum : ', v_quorum, '%\n',
                         'Statut du tour : ', v_statut, '\n',
                         IFNULL(v_detail, 'Aucun resultat (tour non valide).'));
  INSERT INTO proces_verbal (id_tour, id_election, contenu, empreinte)
  VALUES (p_id_tour, v_election, v_contenu, SHA2(v_contenu, 256));
  CALL sp_audit('GENERATION_PV', 'tour', p_id_tour, NULL);
END$$

-- Proclamation : RG26 (delai de recours ou decision sur les recours) + RG24 (PV signes)
CREATE PROCEDURE sp_proclamer_resultats(IN p_id_election INT UNSIGNED, IN p_date_ref DATETIME)
BEGIN
  DECLARE v_fin_dernier_tour DATETIME;
  DECLARE v_delai INT;
  DECLARE v_nb_recours INT;
  DECLARE v_nb_attente INT;
  DECLARE v_date DATETIME;
  SET v_date = IFNULL(p_date_ref, NOW());
  SELECT MAX(date_fin) INTO v_fin_dernier_tour FROM tour WHERE id_election = p_id_election;
  SET v_delai = CAST(fn_param(p_id_election, 'delai_recours_jours', '3') AS UNSIGNED);
  SELECT COUNT(*), SUM(decision = 'EN_ATTENTE') INTO v_nb_recours, v_nb_attente
    FROM recours WHERE id_election = p_id_election;
  SET v_nb_attente = IFNULL(v_nb_attente, 0);

  IF v_nb_attente > 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Des recours sont encore en attente de decision (RG26)';
  END IF;
  IF v_nb_recours = 0 AND v_date < DATE_ADD(v_fin_dernier_tour, INTERVAL v_delai DAY) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Le delai de recours n''est pas ecoule (RG26)';
  END IF;
  UPDATE election SET statut = 'RESULTATS_PROCLAMES' WHERE id_election = p_id_election;
END$$

-- =====================================================================
--  4. DECLENCHEURS (regles dependant de l'etat ou de la date)
-- =====================================================================

-- ---------- 4.1 Hierarchie geographique et centres (herites de vote_db) ----
CREATE TRIGGER trg_zone_bi BEFORE INSERT ON zone_geographique FOR EACH ROW
BEGIN
  DECLARE v_niv VARCHAR(20);
  IF NEW.id_parent IS NOT NULL THEN
    SELECT niveau INTO v_niv FROM zone_geographique WHERE id_zone = NEW.id_parent;
    IF (NEW.niveau = 'DEPARTEMENT' AND v_niv <> 'REGION')
       OR (NEW.niveau = 'COMMUNE' AND v_niv <> 'DEPARTEMENT')
       OR (NEW.niveau = 'QUARTIER_VILLAGE' AND v_niv <> 'COMMUNE') THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Niveau du parent incompatible avec le niveau de la zone';
    END IF;
  END IF;
END$$

CREATE TRIGGER trg_zone_bu BEFORE UPDATE ON zone_geographique FOR EACH ROW
BEGIN
  DECLARE v_niv VARCHAR(20);
  IF NEW.id_parent IS NOT NULL THEN
    SELECT niveau INTO v_niv FROM zone_geographique WHERE id_zone = NEW.id_parent;
    IF (NEW.niveau = 'DEPARTEMENT' AND v_niv <> 'REGION')
       OR (NEW.niveau = 'COMMUNE' AND v_niv <> 'DEPARTEMENT')
       OR (NEW.niveau = 'QUARTIER_VILLAGE' AND v_niv <> 'COMMUNE') THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Niveau du parent incompatible avec le niveau de la zone';
    END IF;
  END IF;
END$$

CREATE TRIGGER trg_centre_bi BEFORE INSERT ON centre_vote FOR EACH ROW
BEGIN
  IF (SELECT niveau FROM zone_geographique WHERE id_zone = NEW.id_zone) <> 'QUARTIER_VILLAGE' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un centre doit dependre d''une zone de niveau QUARTIER_VILLAGE';
  END IF;
END$$

CREATE TRIGGER trg_centre_bu BEFORE UPDATE ON centre_vote FOR EACH ROW
BEGIN
  IF (SELECT niveau FROM zone_geographique WHERE id_zone = NEW.id_zone) <> 'QUARTIER_VILLAGE' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un centre doit dependre d''une zone de niveau QUARTIER_VILLAGE';
  END IF;
END$$

-- ---------- 4.2 Election : cycle de vie (RG5), gel, archivage (RG27) ----
CREATE TRIGGER trg_election_bi BEFORE INSERT ON election FOR EACH ROW
BEGIN
  IF NEW.statut <> 'BROUILLON' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Une election est toujours creee au statut BROUILLON (RG5)';
  END IF;
END$$

CREATE TRIGGER trg_election_bu BEFORE UPDATE ON election FOR EACH ROW
BEGIN
  DECLARE v_old INT;
  DECLARE v_new INT;
  IF OLD.statut IN ('ARCHIVEE', 'ANNULEE') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Election archivee ou annulee : lecture seule (RG27)';
  END IF;

  SET v_old = FIELD(OLD.statut, 'BROUILLON','CANDIDATURES_OUVERTES','CANDIDATURES_CLOSES',
                    'SCRUTIN_OUVERT','SCRUTIN_CLOS','RESULTATS_PROCLAMES','ARCHIVEE');
  SET v_new = FIELD(NEW.statut, 'BROUILLON','CANDIDATURES_OUVERTES','CANDIDATURES_CLOSES',
                    'SCRUTIN_OUVERT','SCRUTIN_CLOS','RESULTATS_PROCLAMES','ARCHIVEE');

  IF NEW.statut <> OLD.statut THEN
    IF NEW.statut = 'ANNULEE' THEN
      SET @_x = 0;                                             -- annulation possible tant que non archivee
    ELSEIF v_new = v_old + 1 THEN                              -- progression d'une seule etape a la fois
      IF NEW.statut = 'CANDIDATURES_OUVERTES' THEN
        IF NOT EXISTS (SELECT 1 FROM ouvrir WHERE id_election = OLD.id_election)
           OR NOT EXISTS (SELECT 1 FROM concerner WHERE id_election = OLD.id_election) THEN
          SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Il faut au moins un poste ouvert et un college concerne';
        END IF;
      ELSEIF NEW.statut = 'SCRUTIN_OUVERT' THEN
        IF EXISTS (SELECT 1 FROM candidature WHERE id_election = OLD.id_election AND statut = 'DEPOSEE') THEN
          SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Des candidatures ne sont pas encore instruites (RG11)';
        END IF;
        IF NOT EXISTS (SELECT 1 FROM inscription WHERE id_election = OLD.id_election AND statut_electeur = 'VALIDEE') THEN
          SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Liste electorale vide : aucune inscription validee';
        END IF;
        IF NOT EXISTS (SELECT 1 FROM tour WHERE id_election = OLD.id_election) THEN
          SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Aucun tour de scrutin n''est planifie';
        END IF;
        IF EXISTS (SELECT 1 FROM ouvrir o
                   WHERE o.id_election = OLD.id_election
                     AND NOT EXISTS (SELECT 1 FROM candidature c
                                     WHERE c.id_election = o.id_election AND c.id_poste = o.id_poste
                                       AND c.statut = 'VALIDEE')) THEN
          SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un poste ouvert n''a aucune candidature validee';
        END IF;
      ELSEIF NEW.statut = 'SCRUTIN_CLOS' THEN
        IF EXISTS (SELECT 1 FROM tour WHERE id_election = OLD.id_election AND statut = 'OUVERT') THEN
          SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un tour est encore ouvert';
        END IF;
      ELSEIF NEW.statut = 'RESULTATS_PROCLAMES' THEN
        IF EXISTS (SELECT 1 FROM recours WHERE id_election = OLD.id_election AND decision = 'EN_ATTENTE') THEN
          SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Des recours sont encore en attente (RG26)';
        END IF;
        IF EXISTS (SELECT 1 FROM tour t
                   WHERE t.id_election = OLD.id_election AND t.statut IN ('VALIDE','NON_VALIDE')
                     AND NOT EXISTS (SELECT 1 FROM proces_verbal pv WHERE pv.id_tour = t.id_tour AND pv.statut = 'SIGNE')) THEN
          SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Chaque tour clos doit avoir un PV signe (RG24)';
        END IF;
      END IF;
    ELSEIF OLD.statut = 'RESULTATS_PROCLAMES' AND NEW.statut = 'SCRUTIN_CLOS' THEN
      IF NOT EXISTS (SELECT 1 FROM recours WHERE id_election = OLD.id_election AND decision = 'ACCEPTE') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Retour arriere impossible sans recours accepte (RG5)';
      END IF;
    ELSE
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Transition de statut interdite (RG5)';
    END IF;
  ELSE
    IF v_old >= 4 AND (NEW.id_type <> OLD.id_type OR NEW.quorum <> OLD.quorum OR NEW.id_org <> OLD.id_org) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Type de scrutin, quorum et organisation sont figes apres l''ouverture';
    END IF;
  END IF;
END$$

CREATE TRIGGER trg_election_au AFTER UPDATE ON election FOR EACH ROW
BEGIN
  IF NEW.statut <> OLD.statut OR NEW.date_ouverture <> OLD.date_ouverture OR NEW.date_cloture <> OLD.date_cloture THEN
    INSERT INTO historique_election (id_election, ancien_statut, nouveau_statut,
                                     ancienne_date_ouverture, ancienne_date_cloture, motif, id_compte)
    VALUES (OLD.id_election, OLD.statut, NEW.statut, OLD.date_ouverture, OLD.date_cloture,
            @motif_courant, @id_compte_courant);
  END IF;
  IF NEW.statut <> OLD.statut THEN
    CALL sp_audit('STATUT_ELECTION', 'election', NEW.id_election,
                  CONCAT(OLD.statut, ' -> ', NEW.statut));
  END IF;
END$$

CREATE TRIGGER trg_election_bd BEFORE DELETE ON election FOR EACH ROW
BEGIN
  IF OLD.statut <> 'BROUILLON' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Seule une election au statut BROUILLON peut etre supprimee';
  END IF;
END$$

-- ---------- 4.3 Tours (RG15) ----------------------------------------
CREATE TRIGGER trg_tour_bi BEFORE INSERT ON tour FOR EACH ROW
BEGIN
  DECLARE v_statut_e VARCHAR(30);
  DECLARE v_max INT;
  DECLARE v_prev_statut VARCHAR(20);
  DECLARE v_prev_fin DATETIME;
  SELECT e.statut, ts.nb_tours_max INTO v_statut_e, v_max
    FROM election e JOIN type_scrutin ts ON ts.id_type = e.id_type
   WHERE e.id_election = NEW.id_election;
  IF v_statut_e IN ('SCRUTIN_CLOS','RESULTATS_PROCLAMES','ARCHIVEE','ANNULEE') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Impossible d''ajouter un tour a cette election (statut)';
  END IF;
  IF NEW.statut <> 'PLANIFIE' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un tour est cree au statut PLANIFIE';
  END IF;
  IF NEW.num_tour > v_max THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Numero de tour superieur au maximum du type de scrutin (RG15)';
  END IF;
  IF NEW.num_tour > 1 THEN
    SELECT statut, date_fin INTO v_prev_statut, v_prev_fin
      FROM tour WHERE id_election = NEW.id_election AND num_tour = NEW.num_tour - 1;
    IF v_prev_statut IS NULL OR v_prev_statut NOT IN ('VALIDE', 'NON_VALIDE') THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Le tour precedent doit etre depouille avant d''ouvrir un nouveau tour (RG15)';
    END IF;
    IF NEW.date_debut < v_prev_fin THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Le tour doit commencer apres la fin du tour precedent';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM ouvrir o
                   WHERE o.id_election = NEW.id_election
                     AND fn_poste_pourvu(o.id_election, o.id_poste, NEW.num_tour) = 0) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tous les postes sont pourvus : pas de tour supplementaire (RG15)';
    END IF;
  END IF;
END$$

CREATE TRIGGER trg_tour_bu BEFORE UPDATE ON tour FOR EACH ROW
BEGIN
  DECLARE v_statut_e VARCHAR(30);
  IF OLD.statut IN ('VALIDE', 'NON_VALIDE') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un tour depouille ne peut plus etre modifie';
  END IF;
  IF OLD.statut <> 'PLANIFIE' AND (NEW.date_debut <> OLD.date_debut OR NEW.date_fin <> OLD.date_fin
                                   OR NEW.num_tour <> OLD.num_tour OR NEW.id_election <> OLD.id_election) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Les dates d''un tour ouvert ou clos sont figees';
  END IF;
  IF NEW.statut <> OLD.statut THEN
    IF NOT ( (OLD.statut = 'PLANIFIE' AND NEW.statut = 'OUVERT')
          OR (OLD.statut = 'OUVERT'   AND NEW.statut = 'CLOS')
          OR (OLD.statut = 'CLOS'     AND NEW.statut IN ('VALIDE', 'NON_VALIDE')) ) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Transition de statut de tour interdite';
    END IF;
    IF NEW.statut = 'OUVERT' THEN
      SELECT statut INTO v_statut_e FROM election WHERE id_election = OLD.id_election;
      IF v_statut_e <> 'SCRUTIN_OUVERT' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'L''election doit etre au statut SCRUTIN_OUVERT pour ouvrir un tour';
      END IF;
      IF EXISTS (SELECT 1 FROM tour WHERE id_election = OLD.id_election AND statut = 'OUVERT' AND id_tour <> OLD.id_tour) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un autre tour est deja ouvert';
      END IF;
    END IF;
  END IF;
END$$

CREATE TRIGGER trg_tour_au AFTER UPDATE ON tour FOR EACH ROW
BEGIN
  IF NEW.statut <> OLD.statut THEN
    CALL sp_audit('STATUT_TOUR', 'tour', NEW.id_tour, CONCAT(OLD.statut, ' -> ', NEW.statut));
  END IF;
END$$

CREATE TRIGGER trg_tour_bd BEFORE DELETE ON tour FOR EACH ROW
BEGIN
  IF OLD.statut <> 'PLANIFIE' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Seul un tour PLANIFIE peut etre supprime';
  END IF;
END$$

-- ---------- 4.4 Liste electorale (RG8, RG9) ---------------------------
CREATE TRIGGER trg_inscription_bi BEFORE INSERT ON inscription FOR EACH ROW
BEGIN
  DECLARE v_statut_e VARCHAR(30);
  SELECT statut INTO v_statut_e FROM election WHERE id_election = NEW.id_election;
  IF v_statut_e IN ('SCRUTIN_OUVERT','SCRUTIN_CLOS','RESULTATS_PROCLAMES','ARCHIVEE','ANNULEE')
     AND (@motif_commission IS NULL OR @motif_commission = '') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Liste electorale figee a l''ouverture du scrutin (RG9)';
  END IF;
  IF fn_est_eligible_college(NEW.id_personne, NEW.id_election, NEW.date_inscription) = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La personne n''appartient a aucun college concerne par l''election (RG8)';
  END IF;
END$$

CREATE TRIGGER trg_inscription_bu BEFORE UPDATE ON inscription FOR EACH ROW
BEGIN
  DECLARE v_statut_e VARCHAR(30);
  SELECT statut INTO v_statut_e FROM election WHERE id_election = OLD.id_election;
  IF v_statut_e IN ('SCRUTIN_OUVERT','SCRUTIN_CLOS','RESULTATS_PROCLAMES','ARCHIVEE','ANNULEE')
     AND (@motif_commission IS NULL OR @motif_commission = '') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Liste electorale figee a l''ouverture du scrutin (RG9)';
  END IF;
  IF NEW.id_election <> OLD.id_election OR NEW.id_personne <> OLD.id_personne THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Election et personne d''une inscription ne sont pas modifiables';
  END IF;
END$$

-- Toute derogation a la liste figee (decision motivee de la commission) est tracee dans le journal d'audit
CREATE TRIGGER trg_inscription_ai AFTER INSERT ON inscription FOR EACH ROW
BEGIN
  IF (SELECT statut FROM election WHERE id_election = NEW.id_election)
       IN ('SCRUTIN_OUVERT','SCRUTIN_CLOS','RESULTATS_PROCLAMES','ARCHIVEE','ANNULEE') THEN
    CALL sp_audit('DEROGATION_LISTE', 'inscription', NEW.id_inscription,
                  CONCAT('Inscription tardive | decision commission : ', @motif_commission));
  END IF;
END$$

CREATE TRIGGER trg_inscription_au AFTER UPDATE ON inscription FOR EACH ROW
BEGIN
  IF (SELECT statut FROM election WHERE id_election = NEW.id_election)
       IN ('SCRUTIN_OUVERT','SCRUTIN_CLOS','RESULTATS_PROCLAMES','ARCHIVEE','ANNULEE') THEN
    CALL sp_audit('DEROGATION_LISTE', 'inscription', NEW.id_inscription,
                  CONCAT(OLD.statut_electeur, ' -> ', NEW.statut_electeur, ' | decision commission : ', @motif_commission));
  END IF;
END$$

CREATE TRIGGER trg_inscription_bd BEFORE DELETE ON inscription FOR EACH ROW
BEGIN
  DECLARE v_statut_e VARCHAR(30);
  SELECT statut INTO v_statut_e FROM election WHERE id_election = OLD.id_election;
  IF v_statut_e NOT IN ('BROUILLON','CANDIDATURES_OUVERTES','CANDIDATURES_CLOSES') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Une inscription ne peut plus etre supprimee (utiliser le statut RADIEE) (RG9)';
  END IF;
END$$

-- ---------- 4.5 Commission et candidatures (RG10 a RG14, RG30) --------
CREATE TRIGGER trg_superviser_bi BEFORE INSERT ON superviser FOR EACH ROW
BEGIN
  IF EXISTS (SELECT 1 FROM candidature WHERE id_election = NEW.id_election AND id_personne = NEW.id_personne
                                         AND statut <> 'RETIREE') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un candidat ne peut pas siéger à la commission de la même élection (RG30)';
  END IF;
END$$

CREATE TRIGGER trg_candidature_bi BEFORE INSERT ON candidature FOR EACH ROW
BEGIN
  DECLARE v_e_statut VARCHAR(30);
  DECLARE v_deb DATETIME;
  DECLARE v_fin DATETIME;
  DECLARE v_naiss DATE;
  DECLARE v_age_min INT;
  SELECT statut, date_debut_cand, date_fin_cand INTO v_e_statut, v_deb, v_fin
    FROM election WHERE id_election = NEW.id_election;
  IF v_e_statut <> 'CANDIDATURES_OUVERTES' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Les candidatures ne sont pas ouvertes pour cette election (RG10)';
  END IF;
  IF NEW.date_depot < v_deb OR NEW.date_depot > v_fin THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Depot hors de la periode de depot des candidatures (RG10)';
  END IF;
  IF NEW.statut <> 'DEPOSEE' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Une candidature est deposee au statut DEPOSEE';
  END IF;
  IF fn_est_eligible_college(NEW.id_personne, NEW.id_election, NEW.date_depot) = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Candidat non eligible : aucun college concerne par l''election (RG11)';
  END IF;
  SET v_age_min = CAST(fn_param(NEW.id_election, 'age_minimal', '0') AS UNSIGNED);
  IF v_age_min > 0 THEN
    SELECT date_naissance INTO v_naiss FROM personne WHERE id_personne = NEW.id_personne;
    IF v_naiss IS NULL OR fn_age(v_naiss, DATE(NEW.date_depot)) < v_age_min THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Candidat non eligible : age minimal non atteint (RG11)';
    END IF;
  END IF;
  IF fn_param(NEW.id_election, 'cumul_autorise', 'false') <> 'true'
     AND EXISTS (SELECT 1 FROM candidature
                 WHERE id_election = NEW.id_election AND id_personne = NEW.id_personne
                   AND id_poste <> NEW.id_poste AND statut <> 'RETIREE') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cumul de candidatures interdit pour cette election (RG12)';
  END IF;
  IF EXISTS (SELECT 1 FROM superviser WHERE id_election = NEW.id_election AND id_personne = NEW.id_personne) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un membre de la commission ne peut pas etre candidat (RG30)';
  END IF;
END$$

CREATE TRIGGER trg_candidature_bu BEFORE UPDATE ON candidature FOR EACH ROW
BEGIN
  DECLARE v_e_statut VARCHAR(30);
  SELECT statut INTO v_e_statut FROM election WHERE id_election = OLD.id_election;
  IF NEW.id_election <> OLD.id_election OR NEW.id_poste <> OLD.id_poste OR NEW.id_personne <> OLD.id_personne THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Election, poste et personne d''une candidature ne sont pas modifiables';
  END IF;
  IF OLD.statut IN ('REJETEE', 'RETIREE') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Candidature rejetee ou retiree : dossier clos';
  END IF;
  IF OLD.statut = 'VALIDEE' THEN                                           -- RG14
    IF NEW.statut = 'RETIREE' THEN
      IF v_e_statut <> 'CANDIDATURES_OUVERTES' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Retrait impossible apres la cloture des candidatures (RG14)';
      END IF;
    ELSE
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Une candidature validee ne peut plus etre modifiee (RG14)';
    END IF;
  END IF;
  IF OLD.statut = 'DEPOSEE' AND NEW.statut = 'RETIREE' AND v_e_statut <> 'CANDIDATURES_OUVERTES' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Retrait impossible apres la cloture des candidatures (RG14)';
  END IF;
  IF v_e_statut NOT IN ('CANDIDATURES_OUVERTES', 'CANDIDATURES_CLOSES') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Les candidatures ne sont plus modifiables a ce stade de l''election';
  END IF;
END$$

CREATE TRIGGER trg_candidature_au AFTER UPDATE ON candidature FOR EACH ROW
BEGIN
  IF NEW.statut <> OLD.statut THEN
    CALL sp_audit('STATUT_CANDIDATURE', 'candidature', NEW.id_candidature,
                  CONCAT(OLD.statut, ' -> ', NEW.statut, IF(NEW.motif_rejet IS NULL, '', CONCAT(' : ', NEW.motif_rejet))));
  END IF;
END$$

CREATE TRIGGER trg_candidature_bd BEFORE DELETE ON candidature FOR EACH ROW
BEGIN
  DECLARE v_e_statut VARCHAR(30);
  SELECT statut INTO v_e_statut FROM election WHERE id_election = OLD.id_election;
  IF v_e_statut NOT IN ('BROUILLON', 'CANDIDATURES_OUVERTES') OR OLD.statut = 'VALIDEE' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Suppression de candidature interdite (utiliser le statut RETIREE)';
  END IF;
END$$

-- ---------- 4.6 Emargement et bulletin (RG16 a RG20) -----------------
CREATE TRIGGER trg_emargement_bi BEFORE INSERT ON emargement FOR EACH ROW
BEGIN
  DECLARE v_t_statut VARCHAR(20);
  DECLARE v_deb DATETIME;
  DECLARE v_fin DATETIME;
  DECLARE v_num INT;
  DECLARE v_e_statut VARCHAR(30);
  DECLARE v_i_statut VARCHAR(20);
  SELECT statut, date_debut, date_fin, num_tour INTO v_t_statut, v_deb, v_fin, v_num
    FROM tour WHERE id_tour = NEW.id_tour;
  SELECT statut INTO v_e_statut FROM election WHERE id_election = NEW.id_election;
  IF v_t_statut <> 'OUVERT' OR v_e_statut <> 'SCRUTIN_OUVERT' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Vote impossible : le tour n''est pas ouvert (RG16)';
  END IF;
  IF NEW.date_heure < v_deb OR NEW.date_heure > v_fin THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Vote hors de la fenetre de date du tour (RG16)';
  END IF;
  SELECT statut_electeur INTO v_i_statut FROM inscription WHERE id_inscription = NEW.id_inscription;
  IF v_i_statut <> 'VALIDEE' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Electeur non inscrit ou inscription non validee (RG8)';
  END IF;
  IF fn_poste_pourvu(NEW.id_election, NEW.id_poste, v_num) = 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ce poste est deja pourvu a un tour precedent (RG15)';
  END IF;
END$$

CREATE TRIGGER trg_emargement_bu BEFORE UPDATE ON emargement FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un emargement ne peut pas etre modifie';
END$$

CREATE TRIGGER trg_emargement_bd BEFORE DELETE ON emargement FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un emargement ne peut pas etre supprime';
END$$

CREATE TRIGGER trg_bulletin_bi BEFORE INSERT ON bulletin FOR EACH ROW
BEGIN
  DECLARE v_t_statut VARCHAR(20);
  DECLARE v_e_statut VARCHAR(30);
  DECLARE v_c_statut VARCHAR(20);
  DECLARE v_nb_bulletins INT;
  DECLARE v_nb_emargements INT;
  SELECT statut INTO v_t_statut FROM tour WHERE id_tour = NEW.id_tour;
  SELECT statut INTO v_e_statut FROM election WHERE id_election = NEW.id_election;
  IF v_t_statut <> 'OUVERT' OR v_e_statut <> 'SCRUTIN_OUVERT' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Depot de bulletin impossible : le tour n''est pas ouvert (RG16)';
  END IF;
  IF NEW.type_bulletin = 'VALIDE' THEN
    SELECT statut INTO v_c_statut FROM candidature WHERE id_candidature = NEW.id_candidature;
    IF v_c_statut <> 'VALIDEE' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Le bulletin designe une candidature non validee';
    END IF;
    IF fn_candidat_qualifie(NEW.id_candidature, NEW.id_tour) = 0 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Candidat non qualifie pour ce tour (RG15)';
    END IF;
  END IF;
  -- RG20 : jamais plus de bulletins que d'emargements pour un (tour, poste)
  SELECT COUNT(*) INTO v_nb_bulletins   FROM bulletin   WHERE id_tour = NEW.id_tour AND id_poste = NEW.id_poste;
  SELECT COUNT(*) INTO v_nb_emargements FROM emargement WHERE id_tour = NEW.id_tour AND id_poste = NEW.id_poste;
  IF v_nb_bulletins >= v_nb_emargements THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Plus de bulletins que d''emargements pour ce tour et ce poste (RG20)';
  END IF;
  -- RG18 : identifiant aleatoire, l'ordre d'insertion ne permet pas de remonter a l'electeur
  IF NEW.id_bulletin IS NULL OR NEW.id_bulletin = 0 THEN
    SET NEW.id_bulletin = FLOOR(1 + RAND() * 9007199254740990);
  END IF;
END$$

CREATE TRIGGER trg_bulletin_bu BEFORE UPDATE ON bulletin FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un bulletin ne peut pas etre modifie (RG19)';
END$$

CREATE TRIGGER trg_bulletin_bd BEFORE DELETE ON bulletin FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un bulletin ne peut pas etre supprime (RG19)';
END$$

-- ---------- 4.7 Resultats, PV, signatures, recours ---------------------
CREATE TRIGGER trg_resultat_bi BEFORE INSERT ON resultat FOR EACH ROW
BEGIN
  IF (SELECT statut FROM tour WHERE id_tour = NEW.id_tour) <> 'CLOS' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Les resultats ne se calculent que sur un tour CLOS (RG21)';
  END IF;
END$$

CREATE TRIGGER trg_resultat_bu BEFORE UPDATE ON resultat FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Les resultats sont en ecriture seule';
END$$

CREATE TRIGGER trg_resultat_bd BEFORE DELETE ON resultat FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Les resultats sont en ecriture seule';
END$$

CREATE TRIGGER trg_pv_bi BEFORE INSERT ON proces_verbal FOR EACH ROW
BEGIN
  IF (SELECT statut FROM tour WHERE id_tour = NEW.id_tour) NOT IN ('VALIDE', 'NON_VALIDE') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un PV ne se genere qu''apres depouillement (RG24)';
  END IF;
END$$

CREATE TRIGGER trg_pv_bu BEFORE UPDATE ON proces_verbal FOR EACH ROW
BEGIN
  DECLARE v_nb INT;
  DECLARE v_req INT;
  IF OLD.statut <> 'BROUILLON' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un PV signe ou archive ne peut plus etre modifie';
  END IF;
  IF NEW.contenu <> OLD.contenu OR NEW.empreinte <> OLD.empreinte THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Le contenu d''un PV genere n''est pas modifiable';
  END IF;
  IF NEW.statut = 'SIGNE' THEN
    SELECT COUNT(*) INTO v_nb FROM signer WHERE id_pv = OLD.id_pv;
    SET v_req = CAST(fn_param(OLD.id_election, 'signatures_requises', '2') AS UNSIGNED);
    IF v_nb < v_req THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Nombre de signatures insuffisant pour signer le PV (RG24)';
    END IF;
  END IF;
END$$

CREATE TRIGGER trg_pv_au AFTER UPDATE ON proces_verbal FOR EACH ROW
BEGIN
  IF NEW.statut <> OLD.statut THEN
    CALL sp_audit('STATUT_PV', 'proces_verbal', NEW.id_pv, CONCAT(OLD.statut, ' -> ', NEW.statut));
  END IF;
END$$

CREATE TRIGGER trg_signer_bi BEFORE INSERT ON signer FOR EACH ROW
BEGIN
  DECLARE v_election INT UNSIGNED;
  DECLARE v_pv_statut VARCHAR(20);
  SELECT id_election, statut INTO v_election, v_pv_statut FROM proces_verbal WHERE id_pv = NEW.id_pv;
  IF v_pv_statut <> 'BROUILLON' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ce PV n''est plus signable';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM superviser WHERE id_election = v_election AND id_personne = NEW.id_personne) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Seul un membre de la commission peut signer le PV (RG24)';
  END IF;
END$$

CREATE TRIGGER trg_recours_bi BEFORE INSERT ON recours FOR EACH ROW
BEGIN
  DECLARE v_e_statut VARCHAR(30);
  DECLARE v_fin DATETIME;
  DECLARE v_delai INT;
  SELECT statut INTO v_e_statut FROM election WHERE id_election = NEW.id_election;
  IF v_e_statut NOT IN ('SCRUTIN_CLOS', 'RESULTATS_PROCLAMES') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un recours se depose apres la cloture du scrutin (RG25)';
  END IF;
  SELECT MAX(date_fin) INTO v_fin FROM tour WHERE id_election = NEW.id_election;
  SET v_delai = CAST(fn_param(NEW.id_election, 'delai_recours_jours', '3') AS UNSIGNED);
  IF NEW.date_depot > DATE_ADD(v_fin, INTERVAL v_delai DAY) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Delai de recours depasse (RG25)';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM inscription WHERE id_election = NEW.id_election AND id_personne = NEW.id_personne
                                              AND statut_electeur = 'VALIDEE')
     AND NOT EXISTS (SELECT 1 FROM candidature WHERE id_election = NEW.id_election AND id_personne = NEW.id_personne) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Seul un electeur inscrit ou un candidat peut deposer un recours (RG25)';
  END IF;
END$$

CREATE TRIGGER trg_recours_bu BEFORE UPDATE ON recours FOR EACH ROW
BEGIN
  IF OLD.decision <> 'EN_ATTENTE' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La decision sur un recours est definitive';
  END IF;
  IF NEW.id_election <> OLD.id_election OR NEW.id_personne <> OLD.id_personne OR NEW.objet <> OLD.objet THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un recours depose n''est pas modifiable';
  END IF;
END$$

CREATE TRIGGER trg_recours_au AFTER UPDATE ON recours FOR EACH ROW
BEGIN
  IF NEW.decision <> OLD.decision THEN
    CALL sp_audit('DECISION_RECOURS', 'recours', NEW.id_recours,
                  CONCAT(NEW.decision, ' : ', NEW.motif_decision));
  END IF;
END$$

-- ---------- 4.8 Journal d'audit : ecriture seule (RG29) -----------------
CREATE TRIGGER trg_audit_bu BEFORE UPDATE ON journal_audit FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Le journal d''audit est en ecriture seule (RG29)';
END$$

CREATE TRIGGER trg_audit_bd BEFORE DELETE ON journal_audit FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Le journal d''audit est en ecriture seule (RG29)';
END$$

DELIMITER ;

-- =====================================================================
--  5. VUES (tableaux de bord et consultation controlee)
-- =====================================================================

-- Liste electorale validee
CREATE VIEW v_liste_electorale AS
SELECT i.id_election, e.titre AS election, i.numero_electeur, p.nom, p.prenom, p.sexe,
       i.id_bureau, i.date_inscription
FROM inscription i
JOIN election e ON e.id_election = i.id_election
JOIN personne p ON p.id_personne = i.id_personne
WHERE i.statut_electeur = 'VALIDEE';

-- Candidats publics (candidatures validees, une fois les candidatures closes)
CREATE VIEW v_candidats_publics AS
SELECT c.id_election, e.titre AS election, po.libelle AS poste, c.numero_ordre,
       CONCAT(pe.prenom, ' ', pe.nom) AS candidat, c.slogan, c.programme
FROM candidature c
JOIN election e  ON e.id_election = c.id_election
JOIN poste po    ON po.id_poste = c.id_poste
JOIN personne pe ON pe.id_personne = c.id_personne
WHERE c.statut = 'VALIDEE'
  AND e.statut NOT IN ('BROUILLON', 'CANDIDATURES_OUVERTES', 'ANNULEE');

-- Participation par tour : tableau de bord en direct, SANS aucun resultat (exigence 4.1)
CREATE VIEW v_participation_tour AS
SELECT t.id_election, e.titre AS election, t.id_tour, t.num_tour, t.statut AS statut_tour,
       (SELECT COUNT(*) FROM inscription i
         WHERE i.id_election = t.id_election AND i.statut_electeur = 'VALIDEE') AS inscrits,
       (SELECT COUNT(DISTINCT em.id_inscription) FROM emargement em WHERE em.id_tour = t.id_tour) AS votants,
       ROUND(100 * (SELECT COUNT(DISTINCT em.id_inscription) FROM emargement em WHERE em.id_tour = t.id_tour)
             / NULLIF((SELECT COUNT(*) FROM inscription i
                        WHERE i.id_election = t.id_election AND i.statut_electeur = 'VALIDEE'), 0), 2) AS taux_participation,
       e.quorum
FROM tour t
JOIN election e ON e.id_election = t.id_election;

-- Resultats : visibles uniquement une fois le tour depouille (RG21)
CREATE VIEW v_resultats_publics AS
SELECT e.id_election, e.titre AS election, t.num_tour, po.libelle AS poste,
       CONCAT(pe.prenom, ' ', pe.nom) AS candidat, r.nb_voix, r.pourcentage, r.rang, r.est_elu, r.egalite
FROM resultat r
JOIN tour t       ON t.id_tour = r.id_tour
JOIN election e   ON e.id_election = t.id_election
JOIN candidature c ON c.id_candidature = r.id_candidature
JOIN personne pe  ON pe.id_personne = c.id_personne
JOIN poste po     ON po.id_poste = r.id_poste
WHERE t.statut = 'VALIDE';

-- Elus proclames
CREATE VIEW v_elus AS
SELECT e.id_election, e.titre AS election, po.libelle AS poste,
       CONCAT(pe.prenom, ' ', pe.nom) AS elu, t.num_tour, r.nb_voix, r.pourcentage
FROM resultat r
JOIN tour t        ON t.id_tour = r.id_tour
JOIN election e    ON e.id_election = t.id_election
JOIN candidature c ON c.id_candidature = r.id_candidature
JOIN personne pe   ON pe.id_personne = c.id_personne
JOIN poste po      ON po.id_poste = r.id_poste
WHERE r.est_elu = 1 AND e.statut IN ('RESULTATS_PROCLAMES', 'ARCHIVEE');

-- Verification de la chaine d'empreintes du journal d'audit
CREATE VIEW v_audit_integrite AS
SELECT id_log, horodatage, action, objet, id_objet,
       (empreinte = SHA2(CONCAT_WS('|',
            IFNULL(LAG(empreinte) OVER (ORDER BY id_log), REPEAT('0', 64)),
            horodatage, IFNULL(id_compte, ''), action, objet, IFNULL(id_objet, ''), IFNULL(details, '')), 256)) AS ligne_integre
FROM journal_audit;
