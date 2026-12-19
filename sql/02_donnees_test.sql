-- =====================================================================
--  JEU D'ESSAI (donnees FICTIVES) - base erp_elections
--  Rejoue tout le cycle electoral a travers les declencheurs et procedures :
--    E2 : Club de lecture (1 tour, egalite departagee par l'age)  -> ARCHIVEE
--    E1 : Bureau des etudiants ENSAE (2 tours, 3 postes, recours)  -> RESULTATS_PROCLAMES
--    E3 : Delegues de classe ISE1                                  -> BROUILLON
--  SET TIMESTAMP simule l'horloge du SGBD pour que NOW() suive le scenario.
-- =====================================================================
SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci;
SET @id_compte_courant = NULL; SET @motif_courant = NULL; SET @motif_commission = NULL;
SET TIMESTAMP = UNIX_TIMESTAMP('2026-08-20 09:00:00');
INSERT INTO organisation (nom, sigle, type_org, adresse, email) VALUES
  ('Ecole Nationale de la Statistique et de l''Analyse Economique (scenario)', 'ENSAE', 'ECOLE', 'Dakar, Senegal', 'contact@demo.example'),
  ('Club de lecture Baobab (association fictive)', 'CLB', 'ASSOCIATION', 'Dakar, Senegal', NULL);
INSERT INTO type_scrutin (libelle, mode_calcul, nb_tours_max, majorite_requise, regle_departage) VALUES
  ('Uninominal a deux tours (majorite absolue)', 'MAJORITE_ABSOLUE', 2, 50.00, 'AGE'),
  ('Uninominal a un tour (majorite relative)',   'MAJORITE_RELATIVE', 1, 0.00, 'AGE');
INSERT INTO poste (id_org, code, libelle, description, duree_mandat_mois) VALUES
  (1, 'PRES', 'President(e) du bureau des etudiants', 'Represente les etudiants', 12),
  (1, 'SG',   'Secretaire general(e)', 'Coordonne le bureau', 12),
  (1, 'TRES', 'Tresorier(e)', 'Gere le budget du bureau', 12),
  (1, 'DEL',  'Delegue(e) de classe', 'Porte-parole de la classe', 12),
  (2, 'PRES', 'President(e) du club', 'Anime le club', 12);
INSERT INTO college (id_org, libelle, critere_eligibilite) VALUES
  (1, 'ISE1 cycle long', 'Etudiant(e) inscrit(e) en ISE1'),
  (1, 'ISE2 cycle long', 'Etudiant(e) inscrit(e) en ISE2'),
  (1, 'ISE3 cycle long', 'Etudiant(e) inscrit(e) en ISE3'),
  (1, 'ITS', 'Etudiant(e) inscrit(e) en ITS'),
  (1, 'Enseignants', 'Personnel enseignant'),
  (1, 'Personnel administratif', 'Personnel administratif et technique'),
  (2, 'Membres du club', 'Membre a jour de cotisation');
INSERT INTO zone_geographique (nom, niveau, id_parent) VALUES
  ('Dakar', 'REGION', NULL), ('Dakar', 'DEPARTEMENT', 1), ('Dakar-Plateau', 'COMMUNE', 2), ('Plateau (demo)', 'QUARTIER_VILLAGE', 3);
INSERT INTO centre_vote (nom, adresse, id_zone) VALUES
  ('Campus - Amphitheatre A (demo)', 'Campus (scenario)', 4), ('Campus - Hall B (demo)', 'Campus (scenario)', 4);
INSERT INTO bureau_vote (numero, id_centre) VALUES (1, 1), (2, 1), (1, 2);
INSERT INTO personne (matricule, nom, prenom, sexe, date_naissance, email) VALUES
  ('PERS-0001', 'Kebe', 'Ousseynou', 'M', '1969-05-02', 'ousseynou.kebe.1@demo.example'),
  ('PERS-0002', 'Bousso', 'Ndeye Coumba', 'F', '1975-08-01', 'ndeyecoumba.bousso.2@demo.example'),
  ('PERS-0003', 'Thioune', 'Mansour', 'M', '1980-08-20', 'mansour.thioune.3@demo.example'),
  ('PERS-0004', 'Lissa', 'Fama', 'F', '1990-09-01', 'fama.lissa.4@demo.example'),
  ('ENS26-0005', 'Beye', 'Modou', 'M', '2008-05-15', 'modou.beye.5@demo.example'),
  ('ENS26-0006', 'Niang', 'Fatima', 'F', '2007-10-03', 'fatima.niang.6@demo.example'),
  ('ENS26-0007', 'Diop', 'Rokhaya', 'F', '2008-06-11', 'rokhaya.diop.7@demo.example'),
  ('ENS26-0008', 'Mbaye', 'Abdoulaye', 'M', '2005-07-20', 'abdoulaye.mbaye.8@demo.example'),
  ('ENS26-0009', 'Wade', 'Awa', 'F', '2008-11-04', 'awa.wade.9@demo.example'),
  ('ENS26-0010', 'Sy', 'Oumou', 'F', '2006-03-07', 'oumou.sy.10@demo.example'),
  ('ENS26-0011', 'Cisse', 'Astou', 'F', '2007-01-01', 'astou.cisse.11@demo.example'),
  ('ENS26-0012', 'Sene', 'Adja', 'F', '2005-06-06', 'adja.sene.12@demo.example'),
  ('ENS26-0013', 'Niang', 'Aminata', 'F', '2008-01-07', 'aminata.niang.13@demo.example'),
  ('ENS26-0014', 'Ndao', 'Coumba', 'F', '2005-10-16', 'coumba.ndao.14@demo.example'),
  ('ENS26-0015', 'Diagne', 'Awa', 'F', '2008-12-26', 'awa.diagne.15@demo.example'),
  ('ENS26-0016', 'Ndao', 'Bineta', 'F', '2007-05-15', 'bineta.ndao.16@demo.example'),
  ('ENS26-0017', 'Beye', 'Samba', 'M', '2008-04-14', 'samba.beye.17@demo.example'),
  ('ENS26-0018', 'Seck', 'Khady', 'F', '2007-11-04', 'khady.seck.18@demo.example'),
  ('ENS26-0019', 'Gning', 'Maimouna', 'F', '2007-12-11', 'maimouna.gning.19@demo.example'),
  ('ENS26-0020', 'Samb', 'Seynabou', 'F', '2007-09-09', 'seynabou.samb.20@demo.example'),
  ('ENS26-0021', 'Faye', 'Malick', 'M', '2005-09-22', 'malick.faye.21@demo.example'),
  ('ENS26-0022', 'Beye', 'Lamine', 'M', '2008-10-05', 'lamine.beye.22@demo.example'),
  ('ENS26-0023', 'Seck', 'Assane', 'M', '2007-08-21', 'assane.seck.23@demo.example'),
  ('ENS26-0024', 'Beye', 'Boubacar', 'M', '2006-04-14', 'boubacar.beye.24@demo.example'),
  ('ENS26-0025', 'Mendy', 'Ismaila', 'M', '2007-07-25', 'ismaila.mendy.25@demo.example'),
  ('ENS26-0026', 'Diallo', 'Yacine', 'F', '2008-02-21', 'yacine.diallo.26@demo.example'),
  ('ENS26-0027', 'Mbaye', 'Oumou', 'F', '2008-01-28', 'oumou.mbaye.27@demo.example'),
  ('ENS26-0028', 'Seck', 'Maimouna', 'F', '2006-02-19', 'maimouna.seck.28@demo.example'),
  ('ENS26-0029', 'Diop', 'Astou', 'F', '2005-03-09', 'astou.diop.29@demo.example'),
  ('ENS26-0030', 'Beye', 'Ismaila', 'M', '2008-05-08', 'ismaila.beye.30@demo.example'),
  ('ENS26-0031', 'Gning', 'Adja', 'F', '2007-09-30', 'adja.gning.31@demo.example'),
  ('ENS26-0032', 'Diallo', 'Sokhna', 'F', '2008-11-19', 'sokhna.diallo.32@demo.example'),
  ('ENS26-0033', 'Diouf', 'Aissatou', 'F', '2007-10-16', 'aissatou.diouf.33@demo.example'),
  ('ENS26-0034', 'Camara', 'Yacine', 'F', '2005-03-10', 'yacine.camara.34@demo.example'),
  ('ENS26-0035', 'Ndao', 'Dieynaba', 'F', '2003-07-21', 'dieynaba.ndao.35@demo.example'),
  ('ENS26-0036', 'Diallo', 'Adja', 'F', '2005-07-16', 'adja.diallo.36@demo.example'),
  ('ENS26-0037', 'Wade', 'Alioune', 'M', '2005-09-08', 'alioune.wade.37@demo.example'),
  ('ENS26-0038', 'Diallo', 'Ismaila', 'M', '2005-10-17', 'ismaila.diallo.38@demo.example'),
  ('ENS26-0039', 'Sarr', 'Khady', 'F', '2005-04-22', 'khady.sarr.39@demo.example'),
  ('ENS26-0040', 'Gning', 'Serigne', 'M', '2003-01-29', 'serigne.gning.40@demo.example'),
  ('ENS26-0041', 'Ndao', 'Mamadou', 'M', '2006-04-04', 'mamadou.ndao.41@demo.example'),
  ('ENS26-0042', 'Lo', 'Assane', 'M', '2004-02-12', 'assane.lo.42@demo.example'),
  ('ENS26-0043', 'Toure', 'Abdoulaye', 'M', '2003-04-02', 'abdoulaye.toure.43@demo.example'),
  ('ENS26-0044', 'Dione', 'Oumou', 'F', '2002-03-11', 'oumou.dione.44@demo.example'),
  ('ENS26-0045', 'Diop', 'Mariama', 'F', '2004-10-03', 'mariama.diop.45@demo.example'),
  ('ENS26-0046', 'Niang', 'Mariama', 'F', '2004-04-01', 'mariama.niang.46@demo.example'),
  ('ENS26-0047', 'Ba', 'Fatima', 'F', '2003-01-25', 'fatima.ba.47@demo.example'),
  ('ENS26-0048', 'Seck', 'Aminata', 'F', '2006-10-01', 'aminata.seck.48@demo.example'),
  ('ENS26-0049', 'Lo', 'Moussa', 'M', '2006-04-15', 'moussa.lo.49@demo.example'),
  ('ENS26-0050', 'Seck', 'Adja', 'F', '2005-03-10', 'adja.seck.50@demo.example'),
  ('ENS26-0051', 'Lo', 'Lamine', 'M', '2004-02-07', 'lamine.lo.51@demo.example'),
  ('ENS26-0052', 'Sow', 'Awa', 'F', '2005-03-08', 'awa.sow.52@demo.example'),
  ('ENS26-0053', 'Wade', 'Ibrahima', 'M', '2004-12-11', 'ibrahima.wade.53@demo.example'),
  ('ENS26-0054', 'Diop', 'Awa', 'F', '2005-11-11', 'awa.diop.54@demo.example'),
  ('ENS26-0055', 'Camara', 'Dieynaba', 'F', '2004-09-13', 'dieynaba.camara.55@demo.example'),
  ('ENS26-0056', 'Gning', 'Dieynaba', 'F', '2003-09-06', 'dieynaba.gning.56@demo.example'),
  ('ENS26-0057', 'Samb', 'Aissatou', 'F', '2006-06-20', 'aissatou.samb.57@demo.example'),
  ('ENS26-0058', 'Samb', 'Moussa', 'M', '2005-11-30', 'moussa.samb.58@demo.example'),
  ('ENS26-0059', 'Toure', 'Alioune', 'M', '2004-11-19', 'alioune.toure.59@demo.example'),
  ('ENS26-0060', 'Faye', 'Ramatoulaye', 'F', '2006-10-21', 'ramatoulaye.faye.60@demo.example'),
  ('ENS26-0061', 'Thiam', 'Demba', 'M', '2003-03-11', 'demba.thiam.61@demo.example'),
  ('ENS26-0062', 'Gning', 'Ismaila', 'M', '2003-12-22', 'ismaila.gning.62@demo.example'),
  ('ENS26-0063', 'Niang', 'Ismaila', 'M', '2005-09-15', 'ismaila.niang.63@demo.example'),
  ('ENS26-0064', 'Diagne', 'Serigne', 'M', '2004-07-02', 'serigne.diagne.64@demo.example'),
  ('ENS26-0065', 'Mendy', 'Boubacar', 'M', '2004-10-21', 'boubacar.mendy.65@demo.example'),
  ('ENS26-0066', 'Sene', 'Moussa', 'M', '2003-12-22', 'moussa.sene.66@demo.example'),
  ('ENS26-0067', 'Gueye', 'Moussa', 'M', '2004-09-16', 'moussa.gueye.67@demo.example'),
  ('ENS26-0068', 'Diallo', 'Samba', 'M', '2003-05-22', 'samba.diallo.68@demo.example'),
  ('ENS26-0069', 'Thiam', 'Aminata', 'F', '2002-09-17', 'aminata.thiam.69@demo.example'),
  ('ENS26-0070', 'Gueye', 'Mouhamed', 'M', '2002-06-24', 'mouhamed.gueye.70@demo.example'),
  ('ENS26-0071', 'Dione', 'Marieme', 'F', '2005-07-28', 'marieme.dione.71@demo.example'),
  ('ENS26-0072', 'Sy', 'Ndeye', 'F', '2003-11-30', 'ndeye.sy.72@demo.example'),
  ('ENS26-0073', 'Sow', 'Aissatou', 'F', '2003-12-16', 'aissatou.sow.73@demo.example'),
  ('ENS26-0074', 'Diagne', 'Khady', 'F', '2002-03-15', 'khady.diagne.74@demo.example'),
  ('ENS26-0075', 'Fall', 'Mamadou', 'M', '2005-12-05', 'mamadou.fall.75@demo.example'),
  ('ENS26-0076', 'Sy', 'Safiétou', 'F', '2003-04-16', 'safiétou.sy.76@demo.example'),
  ('ENS26-0077', 'Cisse', 'Mamadou', 'M', '2005-09-30', 'mamadou.cisse.77@demo.example'),
  ('ENS26-0078', 'Niang', 'Mouhamed', 'M', '2004-11-08', 'mouhamed.niang.78@demo.example'),
  ('ENS26-0079', 'Niang', 'Babacar', 'M', '2005-03-19', 'babacar.niang.79@demo.example'),
  ('ENS26-0080', 'Mbaye', 'Malick', 'M', '2004-02-27', 'malick.mbaye.80@demo.example'),
  ('ENS26-0081', 'Niang', 'Oumou', 'F', '2001-09-29', 'oumou.niang.81@demo.example'),
  ('ENS26-0082', 'Sow', 'Babacar', 'M', '2003-06-13', 'babacar.sow.82@demo.example'),
  ('ENS26-0083', 'Camara', 'Abdoulaye', 'M', '2002-05-04', 'abdoulaye.camara.83@demo.example'),
  ('ENS26-0084', 'Sene', 'Ndeye', 'F', '2005-07-14', 'ndeye.sene.84@demo.example'),
  ('ENS26-0085', 'Sy', 'Lamine', 'M', '2003-07-21', 'lamine.sy.85@demo.example'),
  ('ENS26-0086', 'Gning', 'Saliou', 'M', '2003-10-07', 'saliou.gning.86@demo.example'),
  ('ENS26-0087', 'Diallo', 'Babacar', 'M', '2002-05-09', 'babacar.diallo.87@demo.example'),
  ('ENS26-0088', 'Diagne', 'Alioune', 'M', '2006-05-10', 'alioune.diagne.88@demo.example'),
  ('ENS26-0089', 'Diop', 'Seynabou', 'F', '2002-04-28', 'seynabou.diop.89@demo.example'),
  ('ENS26-0090', 'Diop', 'Modou', 'M', '2003-09-27', 'modou.diop.90@demo.example'),
  ('ENS26-0091', 'Samb', 'Demba', 'M', '2006-10-23', 'demba.samb.91@demo.example'),
  ('ENS26-0092', 'Dione', 'Dieynaba', 'F', '2004-07-22', 'dieynaba.dione.92@demo.example'),
  ('ENS26-0093', 'Sy', 'Samba', 'M', '2005-05-29', 'samba.sy.93@demo.example'),
  ('ENS26-0094', 'Ndao', 'Assane', 'M', '2004-05-22', 'assane.ndao.94@demo.example');
INSERT INTO appartenir (id_personne, id_college, date_debut, date_fin) VALUES
  (1, 5, '2026-09-01', NULL),
  (2, 5, '2026-09-01', NULL),
  (3, 6, '2026-09-01', NULL),
  (4, 6, '2026-09-01', NULL),
  (5, 1, '2026-09-01', NULL),
  (6, 1, '2026-09-01', NULL),
  (7, 1, '2026-09-01', NULL),
  (8, 1, '2026-09-01', NULL),
  (9, 1, '2026-09-01', NULL),
  (10, 1, '2026-09-01', NULL),
  (11, 1, '2026-09-01', NULL),
  (12, 1, '2026-09-01', NULL),
  (13, 1, '2026-09-01', NULL),
  (14, 1, '2026-09-01', NULL),
  (15, 1, '2026-09-01', NULL),
  (16, 1, '2026-09-01', NULL),
  (17, 1, '2026-09-01', NULL),
  (18, 1, '2026-09-01', NULL),
  (19, 1, '2026-09-01', NULL),
  (20, 1, '2026-09-01', NULL),
  (21, 1, '2026-09-01', NULL),
  (22, 1, '2026-09-01', NULL),
  (23, 1, '2026-09-01', NULL),
  (24, 1, '2026-09-01', NULL),
  (25, 1, '2026-09-01', NULL),
  (26, 1, '2026-09-01', NULL),
  (27, 1, '2026-09-01', NULL),
  (28, 1, '2026-09-01', NULL),
  (29, 1, '2026-09-01', NULL),
  (30, 1, '2026-09-01', NULL),
  (31, 1, '2026-09-01', NULL),
  (32, 1, '2026-09-01', NULL),
  (33, 1, '2026-09-01', NULL),
  (34, 1, '2026-09-01', NULL),
  (35, 2, '2026-09-01', NULL),
  (36, 2, '2026-09-01', NULL),
  (37, 2, '2026-09-01', NULL),
  (38, 2, '2026-09-01', NULL),
  (39, 2, '2026-09-01', NULL),
  (40, 2, '2026-09-01', NULL),
  (41, 2, '2026-09-01', NULL),
  (42, 2, '2026-09-01', NULL),
  (43, 2, '2026-09-01', NULL),
  (44, 2, '2026-09-01', NULL),
  (45, 2, '2026-09-01', NULL),
  (46, 2, '2026-09-01', NULL),
  (47, 2, '2026-09-01', NULL),
  (48, 2, '2026-09-01', NULL),
  (49, 2, '2026-09-01', NULL),
  (50, 2, '2026-09-01', NULL),
  (51, 2, '2026-09-01', NULL),
  (52, 2, '2026-09-01', NULL),
  (53, 2, '2026-09-01', NULL),
  (54, 2, '2026-09-01', NULL),
  (55, 2, '2026-09-01', NULL),
  (56, 2, '2026-09-01', NULL),
  (57, 2, '2026-09-01', NULL),
  (58, 2, '2026-09-01', NULL),
  (59, 2, '2026-09-01', NULL),
  (60, 2, '2026-09-01', NULL),
  (61, 2, '2026-09-01', NULL),
  (62, 2, '2026-09-01', NULL),
  (63, 3, '2026-09-01', NULL),
  (64, 3, '2026-09-01', NULL),
  (65, 3, '2026-09-01', NULL),
  (66, 3, '2026-09-01', NULL),
  (67, 3, '2026-09-01', NULL),
  (68, 3, '2026-09-01', NULL),
  (69, 3, '2026-09-01', NULL),
  (70, 3, '2026-09-01', NULL),
  (71, 3, '2026-09-01', NULL),
  (72, 3, '2026-09-01', NULL),
  (73, 3, '2026-09-01', NULL),
  (74, 3, '2026-09-01', NULL),
  (75, 3, '2026-09-01', NULL),
  (76, 3, '2026-09-01', NULL),
  (77, 3, '2026-09-01', NULL),
  (78, 3, '2026-09-01', NULL),
  (79, 3, '2026-09-01', NULL),
  (80, 3, '2026-09-01', NULL),
  (81, 3, '2026-09-01', NULL),
  (82, 3, '2026-09-01', NULL),
  (83, 4, '2026-09-01', NULL),
  (84, 4, '2026-09-01', NULL),
  (85, 4, '2026-09-01', NULL),
  (86, 4, '2026-09-01', NULL),
  (87, 4, '2026-09-01', NULL),
  (88, 4, '2026-09-01', NULL),
  (89, 4, '2026-09-01', NULL),
  (90, 4, '2026-09-01', NULL),
  (91, 4, '2026-09-01', NULL),
  (92, 4, '2026-09-01', NULL),
  (93, 4, '2026-09-01', NULL),
  (94, 4, '2026-09-01', NULL),
  (44, 7, '2026-01-01', NULL),
  (64, 7, '2026-01-01', NULL),
  (47, 7, '2026-01-01', NULL),
  (89, 7, '2026-01-01', NULL),
  (7, 7, '2026-01-01', NULL),
  (84, 7, '2026-01-01', NULL),
  (50, 7, '2026-01-01', NULL),
  (30, 7, '2026-01-01', NULL),
  (86, 7, '2026-01-01', NULL),
  (12, 7, '2026-01-01', NULL),
  (19, 7, '2026-01-01', NULL),
  (25, 7, '2026-01-01', NULL),
  (20, 7, '2026-01-01', NULL),
  (82, 7, '2026-01-01', NULL),
  (9, 7, '2026-01-01', NULL),
  (21, 7, '2026-01-01', NULL),
  (53, 7, '2026-01-01', NULL),
  (94, 7, '2026-01-01', NULL),
  (48, 7, '2026-01-01', NULL),
  (76, 7, '2026-01-01', NULL);
-- Les mots de passe ci-dessous sont des empreintes de DEMO ; l'application utilise bcrypt/argon2.
INSERT INTO compte (id_personne, login, mdp_hash, role_systeme) VALUES
  (4, 'admin.si', SHA2('demo-admin.si', 256), 'ADMIN'),
  (1, 'comm.president', SHA2('demo-comm.president', 256), 'COMMISSION'),
  (3, 'comm.assesseur', SHA2('demo-comm.assesseur', 256), 'COMMISSION'),
  (63, 'comm.scrutateur', SHA2('demo-comm.scrutateur', 256), 'COMMISSION'),
  (2, 'observateur', SHA2('demo-observateur', 256), 'OBSERVATEUR'),
  (38, 'cand.38', SHA2('demo-cand.38', 256), 'CANDIDAT'),
  (72, 'cand.72', SHA2('demo-cand.72', 256), 'CANDIDAT'),
  (62, 'cand.62', SHA2('demo-cand.62', 256), 'CANDIDAT'),
  (5, 'elec.5', SHA2('demo-elec.5', 256), 'ELECTEUR'),
  (6, 'elec.6', SHA2('demo-elec.6', 256), 'ELECTEUR'),
  (7, 'elec.7', SHA2('demo-elec.7', 256), 'ELECTEUR'),
  (8, 'elec.8', SHA2('demo-elec.8', 256), 'ELECTEUR'),
  (9, 'elec.9', SHA2('demo-elec.9', 256), 'ELECTEUR'),
  (10, 'elec.10', SHA2('demo-elec.10', 256), 'ELECTEUR');
SET @id_compte_courant = 1;
INSERT INTO election (id_org, id_type, titre, description, date_debut_cand, date_fin_cand, date_ouverture, date_cloture, quorum, id_createur) VALUES
  (2, 2, 'Election du president du club 2026', 'Election du president du Club de lecture Baobab', '2026-09-02 08:00:00', '2026-09-13 23:59:59', '2026-09-24 10:00:00', '2026-09-24 16:00:00', 40.00, 1),
  (1, 1, 'Election du bureau des etudiants 2026-2027', 'Election du president, du secretaire general et du tresorier', '2026-10-05 08:00:00', '2026-10-16 23:59:59', '2026-10-26 08:00:00', '2026-10-28 18:00:00', 50.00, 1),
  (1, 2, 'Election des delegues de classe ISE1 2026-2027', 'Delegues des classes de premiere annee', '2026-11-16 08:00:00', '2026-11-27 23:59:59', '2026-12-01 08:00:00', '2026-12-01 18:00:00', 30.00, 1);
INSERT INTO ouvrir (id_election, id_poste, id_org, nb_sieges) VALUES (1, 5, 2, 1), (2, 1, 1, 1), (2, 2, 1, 1), (2, 3, 1, 1), (3, 4, 1, 1);
INSERT INTO concerner (id_election, id_college, id_org) VALUES (1, 7, 2), (2, 1, 1), (2, 2, 1), (2, 3, 1), (2, 4, 1), (3, 1, 1);
INSERT INTO parametre (id_election, cle, valeur, description) VALUES
  (1, 'age_minimal', '16', 'Age minimal pour candidater'),
  (1, 'cumul_autorise', 'false', 'Candidature a plusieurs postes'),
  (1, 'delai_recours_jours', '3', 'Delai de recours apres la cloture du dernier tour'),
  (1, 'signatures_requises', '2', 'Signatures de la commission pour valider un PV'),
  (2, 'age_minimal', '18', 'Age minimal pour candidater'),
  (2, 'cumul_autorise', 'false', 'Candidature a plusieurs postes'),
  (2, 'delai_recours_jours', '3', 'Delai de recours apres la cloture du dernier tour'),
  (2, 'signatures_requises', '3', 'Signatures de la commission pour valider un PV'),
  (2, 'nb_qualifies_tour_suivant', '2', 'Candidats qualifies pour le tour suivant'),
  (3, 'age_minimal', '20', 'Age minimal pour candidater'),
  (3, 'cumul_autorise', 'false', 'Candidature a plusieurs postes'),
  (3, 'signatures_requises', '2', 'Signatures de la commission pour valider un PV');
INSERT INTO tour (id_election, num_tour, date_debut, date_fin) VALUES
  (1, 1, '2026-09-24 10:00:00', '2026-09-24 16:00:00'),
  (2, 1, '2026-10-26 08:00:00', '2026-10-26 18:00:00'),
  (3, 1, '2026-12-01 08:00:00', '2026-12-01 18:00:00');
INSERT INTO superviser (id_election, id_personne, role_commission) VALUES
  (1, 2, 'PRESIDENT'), (1, 3, 'ASSESSEUR'),
  (2, 1, 'PRESIDENT'), (2, 2, 'SECRETAIRE'), (2, 3, 'ASSESSEUR'), (2, 63, 'SCRUTATEUR');

-- ====== E2 : Club de lecture Baobab (1 tour, egalite departagee par l'age) ======
SET TIMESTAMP = UNIX_TIMESTAMP('2026-09-02 08:00:00');
SET @id_compte_courant = 1; SET @motif_courant = 'Ouverture des candidatures';
UPDATE election SET statut = 'CANDIDATURES_OUVERTES' WHERE id_election = 1;
INSERT INTO candidature (id_election, id_poste, id_personne, date_depot, programme, slogan, numero_ordre) VALUES
  (1, 5, 44, '2026-09-04 10:00:00', 'Cercles de lecture hebdomadaires', 'Lire ensemble', 1),
  (1, 5, 64, '2026-09-05 10:00:00', 'Echanges de livres entre classes', 'Un livre, un ami', 2),
  (1, 5, 47, '2026-09-06 10:00:00', 'Ateliers d''ecriture', 'Ecrire pour partager', 3);
SET TIMESTAMP = UNIX_TIMESTAMP('2026-09-12 09:00:00');
SET @id_compte_courant = 3;
UPDATE candidature SET statut = 'VALIDEE' WHERE id_election = 1;
SET TIMESTAMP = UNIX_TIMESTAMP('2026-09-14 00:10:00');
SET @id_compte_courant = 1; SET @motif_courant = 'Cloture des candidatures';
UPDATE election SET statut = 'CANDIDATURES_CLOSES' WHERE id_election = 1;
INSERT INTO inscription (id_election, id_personne, numero_electeur, code_acces_hash, date_inscription, statut_electeur) VALUES
  (1, 44, 'CLB-001', SHA2('code-clb-1', 256), '2026-09-01 12:00:00', 'VALIDEE'),
  (1, 64, 'CLB-002', SHA2('code-clb-2', 256), '2026-09-02 12:00:00', 'VALIDEE'),
  (1, 47, 'CLB-003', SHA2('code-clb-3', 256), '2026-09-03 12:00:00', 'VALIDEE'),
  (1, 89, 'CLB-004', SHA2('code-clb-4', 256), '2026-09-04 12:00:00', 'VALIDEE'),
  (1, 7, 'CLB-005', SHA2('code-clb-5', 256), '2026-09-05 12:00:00', 'VALIDEE'),
  (1, 84, 'CLB-006', SHA2('code-clb-6', 256), '2026-09-06 12:00:00', 'VALIDEE'),
  (1, 50, 'CLB-007', SHA2('code-clb-7', 256), '2026-09-07 12:00:00', 'VALIDEE'),
  (1, 30, 'CLB-008', SHA2('code-clb-8', 256), '2026-09-08 12:00:00', 'VALIDEE'),
  (1, 86, 'CLB-009', SHA2('code-clb-9', 256), '2026-09-01 12:00:00', 'VALIDEE'),
  (1, 12, 'CLB-010', SHA2('code-clb-10', 256), '2026-09-02 12:00:00', 'VALIDEE'),
  (1, 19, 'CLB-011', SHA2('code-clb-11', 256), '2026-09-03 12:00:00', 'VALIDEE'),
  (1, 25, 'CLB-012', SHA2('code-clb-12', 256), '2026-09-04 12:00:00', 'VALIDEE'),
  (1, 20, 'CLB-013', SHA2('code-clb-13', 256), '2026-09-05 12:00:00', 'VALIDEE'),
  (1, 82, 'CLB-014', SHA2('code-clb-14', 256), '2026-09-06 12:00:00', 'VALIDEE'),
  (1, 9, 'CLB-015', SHA2('code-clb-15', 256), '2026-09-07 12:00:00', 'VALIDEE'),
  (1, 21, 'CLB-016', SHA2('code-clb-16', 256), '2026-09-08 12:00:00', 'VALIDEE'),
  (1, 53, 'CLB-017', SHA2('code-clb-17', 256), '2026-09-01 12:00:00', 'VALIDEE'),
  (1, 94, 'CLB-018', SHA2('code-clb-18', 256), '2026-09-02 12:00:00', 'VALIDEE'),
  (1, 48, 'CLB-019', SHA2('code-clb-19', 256), '2026-09-03 12:00:00', 'VALIDEE'),
  (1, 76, 'CLB-020', SHA2('code-clb-20', 256), '2026-09-04 12:00:00', 'VALIDEE');
SET TIMESTAMP = UNIX_TIMESTAMP('2026-09-23 17:00:00');
SET @motif_courant = 'Ouverture du scrutin';
UPDATE election SET statut = 'SCRUTIN_OUVERT' WHERE id_election = 1;
SET TIMESTAMP = UNIX_TIMESTAMP('2026-09-24 10:00:00');
UPDATE tour SET statut = 'OUVERT' WHERE id_tour = 1;
CALL sp_voter(1, 5, 10, 'EN_LIGNE', 'VALIDE', 2, NULL, '2026-09-24 15:21:00');
CALL sp_voter(1, 5, 1, 'EN_LIGNE', 'VALIDE', 2, NULL, '2026-09-24 15:04:00');
CALL sp_voter(1, 5, 14, 'EN_LIGNE', 'VALIDE', 1, NULL, '2026-09-24 10:46:00');
CALL sp_voter(1, 5, 5, 'EN_LIGNE', 'VALIDE', 2, NULL, '2026-09-24 11:32:00');
CALL sp_voter(1, 5, 12, 'EN_LIGNE', 'VALIDE', 1, NULL, '2026-09-24 14:44:00');
CALL sp_voter(1, 5, 7, 'EN_LIGNE', 'VALIDE', 2, NULL, '2026-09-24 10:20:00');
CALL sp_voter(1, 5, 15, 'EN_LIGNE', 'VALIDE', 2, NULL, '2026-09-24 15:33:00');
CALL sp_voter(1, 5, 18, 'EN_LIGNE', 'VALIDE', 3, NULL, '2026-09-24 14:24:00');
CALL sp_voter(1, 5, 4, 'EN_LIGNE', 'VALIDE', 2, NULL, '2026-09-24 12:16:00');
CALL sp_voter(1, 5, 13, 'EN_LIGNE', 'VALIDE', 1, NULL, '2026-09-24 12:55:00');
CALL sp_voter(1, 5, 16, 'EN_LIGNE', 'VALIDE', 1, NULL, '2026-09-24 15:25:00');
CALL sp_voter(1, 5, 3, 'EN_LIGNE', 'VALIDE', 1, NULL, '2026-09-24 14:27:00');
CALL sp_voter(1, 5, 9, 'EN_LIGNE', 'BLANC', NULL, NULL, '2026-09-24 12:43:00');
CALL sp_voter(1, 5, 17, 'EN_LIGNE', 'VALIDE', 1, NULL, '2026-09-24 10:29:00');
CALL sp_voter(1, 5, 19, 'EN_LIGNE', 'VALIDE', 3, NULL, '2026-09-24 15:37:00');
CALL sp_voter(1, 5, 11, 'EN_LIGNE', 'VALIDE', 3, NULL, '2026-09-24 10:06:00');
SET TIMESTAMP = UNIX_TIMESTAMP('2026-09-24 16:05:00');
UPDATE tour SET statut = 'CLOS' WHERE id_tour = 1;
SET TIMESTAMP = UNIX_TIMESTAMP('2026-09-24 16:30:00');
SET @id_compte_courant = 3;
CALL sp_calculer_resultats(1);
SET TIMESTAMP = UNIX_TIMESTAMP('2026-09-24 17:00:00');
CALL sp_generer_pv(1);
SET TIMESTAMP = UNIX_TIMESTAMP('2026-09-24 17:30:00');
INSERT INTO signer (id_pv, id_personne, date_signature) VALUES (1, 2, '2026-09-24 17:20:00'), (1, 3, '2026-09-24 17:30:00');
UPDATE proces_verbal SET statut = 'SIGNE' WHERE id_pv = 1;
SET TIMESTAMP = UNIX_TIMESTAMP('2026-09-24 18:00:00');
SET @id_compte_courant = 1; SET @motif_courant = 'Cloture du scrutin';
UPDATE election SET statut = 'SCRUTIN_CLOS' WHERE id_election = 1;
SET TIMESTAMP = UNIX_TIMESTAMP('2026-09-29 12:00:00');
SET @motif_courant = 'Proclamation apres delai de recours';
CALL sp_proclamer_resultats(1, '2026-09-29 12:00:00');
SET TIMESTAMP = UNIX_TIMESTAMP('2026-09-29 12:30:00');
SET @motif_courant = 'Archivage';
UPDATE election SET statut = 'ARCHIVEE' WHERE id_election = 1;

-- ====== E1 : Bureau des etudiants ENSAE (2 tours, 3 postes, recours) ======
SET TIMESTAMP = UNIX_TIMESTAMP('2026-10-05 08:30:00');
SET @id_compte_courant = 1; SET @motif_courant = 'Ouverture des candidatures';
UPDATE election SET statut = 'CANDIDATURES_OUVERTES' WHERE id_election = 2;
INSERT INTO candidature (id_election, id_poste, id_personne, date_depot, programme, slogan, numero_ordre) VALUES
  (2, 1, 38, '2026-10-06 09:15:00', 'Tutorat entre promotions et plateforme d''annales', 'Ensemble, plus loin', 1),
  (2, 1, 72, '2026-10-06 14:40:00', 'Salle de travail ouverte le soir et mutuelle etudiante', 'Une voix pour tous', 2),
  (2, 1, 62, '2026-10-08 11:05:00', 'Partenariats avec des entreprises pour les stages', 'Agir maintenant', 3),
  (2, 2, 51, '2026-10-07 10:30:00', 'Comptes rendus publics de chaque reunion du bureau', 'Rigueur et transparence', 1),
  (2, 2, 71, '2026-10-07 16:20:00', 'Calendrier partage des evenements', 'Organiser pour reussir', 2),
  (2, 2, 46, '2026-10-09 09:00:00', 'Dossier incomplet au depot', 'Pour une ecole ouverte', 3),
  (2, 3, 74, '2026-10-08 15:45:00', 'Budget participatif trimestriel', 'Chaque franc compte', 1),
  (2, 3, 75, '2026-10-09 12:10:00', 'Suivi mensuel des depenses du bureau', 'Gerer avec sens', 2),
  (2, 3, 56, '2026-10-10 17:30:00', 'Tableau de bord des recettes', 'Une caisse claire', 3);
SET TIMESTAMP = UNIX_TIMESTAMP('2026-10-12 14:00:00');
SET @id_compte_courant = 2;
UPDATE candidature SET statut = 'REJETEE', motif_rejet = 'Dossier incomplet : programme et pieces justificatives manquants' WHERE id_candidature = 9;
SET TIMESTAMP = UNIX_TIMESTAMP('2026-10-15 11:00:00');
SET @id_compte_courant = 1;
UPDATE candidature SET statut = 'RETIREE' WHERE id_candidature = 12;
SET TIMESTAMP = UNIX_TIMESTAMP('2026-10-16 09:00:00');
SET @id_compte_courant = 2;
UPDATE candidature SET statut = 'VALIDEE' WHERE id_election = 2 AND statut = 'DEPOSEE';
SET TIMESTAMP = UNIX_TIMESTAMP('2026-10-17 00:10:00');
SET @id_compte_courant = 1; SET @motif_courant = 'Cloture des candidatures';
UPDATE election SET statut = 'CANDIDATURES_CLOSES' WHERE id_election = 2;
INSERT INTO inscription (id_election, id_personne, numero_electeur, code_acces_hash, date_inscription, statut_electeur, motif, id_bureau) VALUES
  (2, 5, 'ENS-0001', SHA2('code-ens-1', 256), '2026-10-01 10:00:00', 'VALIDEE', NULL, 1),
  (2, 6, 'ENS-0002', SHA2('code-ens-2', 256), '2026-10-02 11:07:00', 'VALIDEE', NULL, 2),
  (2, 7, 'ENS-0003', SHA2('code-ens-3', 256), '2026-10-03 12:14:00', 'VALIDEE', NULL, 3),
  (2, 8, 'ENS-0004', SHA2('code-ens-4', 256), '2026-10-04 13:21:00', 'VALIDEE', NULL, 1),
  (2, 9, 'ENS-0005', SHA2('code-ens-5', 256), '2026-10-05 14:28:00', 'VALIDEE', NULL, 2),
  (2, 10, 'ENS-0006', SHA2('code-ens-6', 256), '2026-10-06 15:35:00', 'VALIDEE', NULL, 3),
  (2, 11, 'ENS-0007', SHA2('code-ens-7', 256), '2026-10-07 16:42:00', 'VALIDEE', NULL, 1),
  (2, 12, 'ENS-0008', SHA2('code-ens-8', 256), '2026-10-08 17:49:00', 'RADIEE', 'A quitte l''etablissement', 2),
  (2, 13, 'ENS-0009', SHA2('code-ens-9', 256), '2026-10-09 10:56:00', 'VALIDEE', NULL, 3),
  (2, 14, 'ENS-0010', SHA2('code-ens-10', 256), '2026-10-10 11:03:00', 'VALIDEE', NULL, 1),
  (2, 15, 'ENS-0011', SHA2('code-ens-11', 256), '2026-10-11 12:10:00', 'VALIDEE', NULL, 2),
  (2, 16, 'ENS-0012', SHA2('code-ens-12', 256), '2026-10-12 13:17:00', 'VALIDEE', NULL, 3),
  (2, 17, 'ENS-0013', SHA2('code-ens-13', 256), '2026-10-13 14:24:00', 'VALIDEE', NULL, 1),
  (2, 18, 'ENS-0014', SHA2('code-ens-14', 256), '2026-10-14 15:31:00', 'VALIDEE', NULL, 2),
  (2, 19, 'ENS-0015', SHA2('code-ens-15', 256), '2026-10-15 16:38:00', 'VALIDEE', NULL, 3),
  (2, 20, 'ENS-0016', SHA2('code-ens-16', 256), '2026-10-16 17:45:00', 'VALIDEE', NULL, 1),
  (2, 21, 'ENS-0017', SHA2('code-ens-17', 256), '2026-10-17 10:52:00', 'VALIDEE', NULL, 2),
  (2, 22, 'ENS-0018', SHA2('code-ens-18', 256), '2026-10-18 11:59:00', 'VALIDEE', NULL, 3),
  (2, 23, 'ENS-0019', SHA2('code-ens-19', 256), '2026-10-19 12:06:00', 'VALIDEE', NULL, 1),
  (2, 24, 'ENS-0020', SHA2('code-ens-20', 256), '2026-10-01 13:13:00', 'VALIDEE', NULL, 2),
  (2, 25, 'ENS-0021', SHA2('code-ens-21', 256), '2026-10-02 14:20:00', 'VALIDEE', NULL, 3),
  (2, 26, 'ENS-0022', SHA2('code-ens-22', 256), '2026-10-03 15:27:00', 'VALIDEE', NULL, 1),
  (2, 27, 'ENS-0023', SHA2('code-ens-23', 256), '2026-10-04 16:34:00', 'VALIDEE', NULL, 2),
  (2, 28, 'ENS-0024', SHA2('code-ens-24', 256), '2026-10-05 17:41:00', 'VALIDEE', NULL, 3),
  (2, 29, 'ENS-0025', SHA2('code-ens-25', 256), '2026-10-06 10:48:00', 'VALIDEE', NULL, 1),
  (2, 30, 'ENS-0026', SHA2('code-ens-26', 256), '2026-10-07 11:55:00', 'VALIDEE', NULL, 2),
  (2, 31, 'ENS-0027', SHA2('code-ens-27', 256), '2026-10-08 12:02:00', 'VALIDEE', NULL, 3),
  (2, 32, 'ENS-0028', SHA2('code-ens-28', 256), '2026-10-09 13:09:00', 'VALIDEE', NULL, 1),
  (2, 33, 'ENS-0029', SHA2('code-ens-29', 256), '2026-10-10 14:16:00', 'VALIDEE', NULL, 2),
  (2, 34, 'ENS-0030', SHA2('code-ens-30', 256), '2026-10-11 15:23:00', 'VALIDEE', NULL, 3),
  (2, 35, 'ENS-0031', SHA2('code-ens-31', 256), '2026-10-12 16:30:00', 'VALIDEE', NULL, 1),
  (2, 36, 'ENS-0032', SHA2('code-ens-32', 256), '2026-10-13 17:37:00', 'EN_ATTENTE', NULL, 2),
  (2, 37, 'ENS-0033', SHA2('code-ens-33', 256), '2026-10-14 10:44:00', 'VALIDEE', NULL, 3),
  (2, 38, 'ENS-0034', SHA2('code-ens-34', 256), '2026-10-15 11:51:00', 'VALIDEE', NULL, 1),
  (2, 39, 'ENS-0035', SHA2('code-ens-35', 256), '2026-10-16 12:58:00', 'VALIDEE', NULL, 2),
  (2, 40, 'ENS-0036', SHA2('code-ens-36', 256), '2026-10-17 13:05:00', 'VALIDEE', NULL, 3),
  (2, 41, 'ENS-0037', SHA2('code-ens-37', 256), '2026-10-18 14:12:00', 'VALIDEE', NULL, 1),
  (2, 42, 'ENS-0038', SHA2('code-ens-38', 256), '2026-10-19 15:19:00', 'VALIDEE', NULL, 2),
  (2, 43, 'ENS-0039', SHA2('code-ens-39', 256), '2026-10-01 16:26:00', 'VALIDEE', NULL, 3),
  (2, 44, 'ENS-0040', SHA2('code-ens-40', 256), '2026-10-02 17:33:00', 'VALIDEE', NULL, 1),
  (2, 45, 'ENS-0041', SHA2('code-ens-41', 256), '2026-10-03 10:40:00', 'VALIDEE', NULL, 2),
  (2, 46, 'ENS-0042', SHA2('code-ens-42', 256), '2026-10-04 11:47:00', 'VALIDEE', NULL, 3),
  (2, 47, 'ENS-0043', SHA2('code-ens-43', 256), '2026-10-05 12:54:00', 'VALIDEE', NULL, 1),
  (2, 48, 'ENS-0044', SHA2('code-ens-44', 256), '2026-10-06 13:01:00', 'VALIDEE', NULL, 2),
  (2, 49, 'ENS-0045', SHA2('code-ens-45', 256), '2026-10-07 14:08:00', 'VALIDEE', NULL, 3),
  (2, 50, 'ENS-0046', SHA2('code-ens-46', 256), '2026-10-08 15:15:00', 'VALIDEE', NULL, 1),
  (2, 51, 'ENS-0047', SHA2('code-ens-47', 256), '2026-10-09 16:22:00', 'VALIDEE', NULL, 2),
  (2, 52, 'ENS-0048', SHA2('code-ens-48', 256), '2026-10-10 17:29:00', 'VALIDEE', NULL, 3),
  (2, 53, 'ENS-0049', SHA2('code-ens-49', 256), '2026-10-11 10:36:00', 'VALIDEE', NULL, 1),
  (2, 54, 'ENS-0050', SHA2('code-ens-50', 256), '2026-10-12 11:43:00', 'VALIDEE', NULL, 2),
  (2, 55, 'ENS-0051', SHA2('code-ens-51', 256), '2026-10-13 12:50:00', 'VALIDEE', NULL, 3),
  (2, 56, 'ENS-0052', SHA2('code-ens-52', 256), '2026-10-14 13:57:00', 'VALIDEE', NULL, 1),
  (2, 57, 'ENS-0053', SHA2('code-ens-53', 256), '2026-10-15 14:04:00', 'VALIDEE', NULL, 2),
  (2, 58, 'ENS-0054', SHA2('code-ens-54', 256), '2026-10-16 15:11:00', 'VALIDEE', NULL, 3),
  (2, 59, 'ENS-0055', SHA2('code-ens-55', 256), '2026-10-17 16:18:00', 'VALIDEE', NULL, 1),
  (2, 60, 'ENS-0056', SHA2('code-ens-56', 256), '2026-10-18 17:25:00', 'VALIDEE', NULL, 2),
  (2, 61, 'ENS-0057', SHA2('code-ens-57', 256), '2026-10-19 10:32:00', 'VALIDEE', NULL, 3),
  (2, 62, 'ENS-0058', SHA2('code-ens-58', 256), '2026-10-01 11:39:00', 'VALIDEE', NULL, 1),
  (2, 63, 'ENS-0059', SHA2('code-ens-59', 256), '2026-10-02 12:46:00', 'VALIDEE', NULL, 2),
  (2, 64, 'ENS-0060', SHA2('code-ens-60', 256), '2026-10-03 13:53:00', 'VALIDEE', NULL, 3),
  (2, 65, 'ENS-0061', SHA2('code-ens-61', 256), '2026-10-04 14:00:00', 'VALIDEE', NULL, 1),
  (2, 66, 'ENS-0062', SHA2('code-ens-62', 256), '2026-10-05 15:07:00', 'VALIDEE', NULL, 2),
  (2, 67, 'ENS-0063', SHA2('code-ens-63', 256), '2026-10-06 16:14:00', 'VALIDEE', NULL, 3),
  (2, 68, 'ENS-0064', SHA2('code-ens-64', 256), '2026-10-07 17:21:00', 'VALIDEE', NULL, 1),
  (2, 69, 'ENS-0065', SHA2('code-ens-65', 256), '2026-10-08 10:28:00', 'VALIDEE', NULL, 2),
  (2, 70, 'ENS-0066', SHA2('code-ens-66', 256), '2026-10-09 11:35:00', 'VALIDEE', NULL, 3),
  (2, 71, 'ENS-0067', SHA2('code-ens-67', 256), '2026-10-10 12:42:00', 'VALIDEE', NULL, 1),
  (2, 72, 'ENS-0068', SHA2('code-ens-68', 256), '2026-10-11 13:49:00', 'VALIDEE', NULL, 2),
  (2, 73, 'ENS-0069', SHA2('code-ens-69', 256), '2026-10-12 14:56:00', 'REJETEE', 'Piece justificative illisible', 3),
  (2, 74, 'ENS-0070', SHA2('code-ens-70', 256), '2026-10-13 15:03:00', 'VALIDEE', NULL, 1),
  (2, 75, 'ENS-0071', SHA2('code-ens-71', 256), '2026-10-14 16:10:00', 'VALIDEE', NULL, 2),
  (2, 76, 'ENS-0072', SHA2('code-ens-72', 256), '2026-10-15 17:17:00', 'VALIDEE', NULL, 3),
  (2, 77, 'ENS-0073', SHA2('code-ens-73', 256), '2026-10-16 10:24:00', 'VALIDEE', NULL, 1),
  (2, 78, 'ENS-0074', SHA2('code-ens-74', 256), '2026-10-17 11:31:00', 'VALIDEE', NULL, 2),
  (2, 79, 'ENS-0075', SHA2('code-ens-75', 256), '2026-10-18 12:38:00', 'VALIDEE', NULL, 3),
  (2, 80, 'ENS-0076', SHA2('code-ens-76', 256), '2026-10-19 13:45:00', 'VALIDEE', NULL, 1),
  (2, 81, 'ENS-0077', SHA2('code-ens-77', 256), '2026-10-01 14:52:00', 'VALIDEE', NULL, 2),
  (2, 82, 'ENS-0078', SHA2('code-ens-78', 256), '2026-10-02 15:59:00', 'VALIDEE', NULL, 3),
  (2, 83, 'ENS-0079', SHA2('code-ens-79', 256), '2026-10-03 16:06:00', 'VALIDEE', NULL, 1),
  (2, 84, 'ENS-0080', SHA2('code-ens-80', 256), '2026-10-04 17:13:00', 'VALIDEE', NULL, 2),
  (2, 85, 'ENS-0081', SHA2('code-ens-81', 256), '2026-10-05 10:20:00', 'VALIDEE', NULL, 3),
  (2, 86, 'ENS-0082', SHA2('code-ens-82', 256), '2026-10-06 11:27:00', 'VALIDEE', NULL, 1),
  (2, 87, 'ENS-0083', SHA2('code-ens-83', 256), '2026-10-07 12:34:00', 'VALIDEE', NULL, 2),
  (2, 88, 'ENS-0084', SHA2('code-ens-84', 256), '2026-10-08 13:41:00', 'VALIDEE', NULL, 3),
  (2, 89, 'ENS-0085', SHA2('code-ens-85', 256), '2026-10-09 14:48:00', 'VALIDEE', NULL, 1),
  (2, 90, 'ENS-0086', SHA2('code-ens-86', 256), '2026-10-10 15:55:00', 'VALIDEE', NULL, 2),
  (2, 91, 'ENS-0087', SHA2('code-ens-87', 256), '2026-10-11 16:02:00', 'VALIDEE', NULL, 3),
  (2, 92, 'ENS-0088', SHA2('code-ens-88', 256), '2026-10-12 17:09:00', 'VALIDEE', NULL, 1),
  (2, 93, 'ENS-0089', SHA2('code-ens-89', 256), '2026-10-13 10:16:00', 'VALIDEE', NULL, 2),
  (2, 94, 'ENS-0090', SHA2('code-ens-90', 256), '2026-10-14 11:23:00', 'VALIDEE', NULL, 3);
SET TIMESTAMP = UNIX_TIMESTAMP('2026-10-25 17:00:00');
SET @motif_courant = 'Ouverture du scrutin';
UPDATE election SET statut = 'SCRUTIN_OUVERT' WHERE id_election = 2;
SET TIMESTAMP = UNIX_TIMESTAMP('2026-10-26 08:00:00');
UPDATE tour SET statut = 'OUVERT' WHERE id_tour = 2;
-- Tour 1 - President : A 28, B 23, C 17, blancs 4, nuls 2 (aucune majorite absolue)
CALL sp_voter(2, 1, 50, 'PRESENTIEL', 'VALIDE', 6, 3, '2026-10-26 14:53:00');
CALL sp_voter(2, 1, 88, 'EN_LIGNE', 'VALIDE', 6, NULL, '2026-10-26 11:22:00');
CALL sp_voter(2, 1, 41, 'EN_LIGNE', 'VALIDE', 6, NULL, '2026-10-26 11:46:00');
CALL sp_voter(2, 1, 74, 'EN_LIGNE', 'VALIDE', 6, NULL, '2026-10-26 13:57:00');
CALL sp_voter(2, 1, 69, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-26 13:59:00');
CALL sp_voter(2, 1, 51, 'PRESENTIEL', 'BLANC', NULL, 1, '2026-10-26 14:31:00');
CALL sp_voter(2, 1, 95, 'EN_LIGNE', 'VALIDE', 6, NULL, '2026-10-26 15:33:00');
CALL sp_voter(2, 1, 58, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-26 10:11:00');
CALL sp_voter(2, 1, 66, 'EN_LIGNE', 'VALIDE', 4, NULL, '2026-10-26 13:37:00');
CALL sp_voter(2, 1, 47, 'PRESENTIEL', 'VALIDE', 4, 3, '2026-10-26 13:28:00');
CALL sp_voter(2, 1, 70, 'PRESENTIEL', 'VALIDE', 4, 2, '2026-10-26 15:36:00');
CALL sp_voter(2, 1, 68, 'EN_LIGNE', 'VALIDE', 6, NULL, '2026-10-26 17:19:00');
CALL sp_voter(2, 1, 81, 'PRESENTIEL', 'VALIDE', 5, 1, '2026-10-26 12:00:00');
CALL sp_voter(2, 1, 98, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-26 10:27:00');
CALL sp_voter(2, 1, 94, 'PRESENTIEL', 'VALIDE', 4, 2, '2026-10-26 10:07:00');
CALL sp_voter(2, 1, 83, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-26 17:49:00');
CALL sp_voter(2, 1, 62, 'EN_LIGNE', 'VALIDE', 4, NULL, '2026-10-26 14:51:00');
CALL sp_voter(2, 1, 46, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-26 17:23:00');
CALL sp_voter(2, 1, 42, 'PRESENTIEL', 'VALIDE', 4, 1, '2026-10-26 15:00:00');
CALL sp_voter(2, 1, 75, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-26 16:27:00');
CALL sp_voter(2, 1, 108, 'EN_LIGNE', 'VALIDE', 4, NULL, '2026-10-26 17:20:00');
CALL sp_voter(2, 1, 85, 'EN_LIGNE', 'VALIDE', 4, NULL, '2026-10-26 15:15:00');
CALL sp_voter(2, 1, 21, 'PRESENTIEL', 'VALIDE', 6, 1, '2026-10-26 13:39:00');
CALL sp_voter(2, 1, 99, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-26 14:50:00');
CALL sp_voter(2, 1, 91, 'PRESENTIEL', 'VALIDE', 5, 2, '2026-10-26 08:11:00');
CALL sp_voter(2, 1, 84, 'PRESENTIEL', 'VALIDE', 5, 1, '2026-10-26 12:19:00');
CALL sp_voter(2, 1, 76, 'EN_LIGNE', 'VALIDE', 4, NULL, '2026-10-26 17:53:00');
CALL sp_voter(2, 1, 56, 'EN_LIGNE', 'VALIDE', 6, NULL, '2026-10-26 15:05:00');
CALL sp_voter(2, 1, 67, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-26 16:08:00');
CALL sp_voter(2, 1, 48, 'PRESENTIEL', 'VALIDE', 6, 1, '2026-10-26 16:15:00');
CALL sp_voter(2, 1, 73, 'EN_LIGNE', 'VALIDE', 4, NULL, '2026-10-26 08:39:00');
CALL sp_voter(2, 1, 23, 'EN_LIGNE', 'VALIDE', 6, NULL, '2026-10-26 10:04:00');
CALL sp_voter(2, 1, 63, 'PRESENTIEL', 'VALIDE', 5, 1, '2026-10-26 12:36:00');
CALL sp_voter(2, 1, 33, 'EN_LIGNE', 'VALIDE', 4, NULL, '2026-10-26 11:35:00');
CALL sp_voter(2, 1, 26, 'PRESENTIEL', 'NUL', NULL, 3, '2026-10-26 16:48:00');
CALL sp_voter(2, 1, 90, 'PRESENTIEL', 'VALIDE', 6, 1, '2026-10-26 14:19:00');
CALL sp_voter(2, 1, 45, 'EN_LIGNE', 'VALIDE', 6, NULL, '2026-10-26 11:13:00');
CALL sp_voter(2, 1, 57, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-26 08:12:00');
CALL sp_voter(2, 1, 106, 'PRESENTIEL', 'VALIDE', 4, 2, '2026-10-26 10:40:00');
CALL sp_voter(2, 1, 38, 'EN_LIGNE', 'VALIDE', 4, NULL, '2026-10-26 11:45:00');
CALL sp_voter(2, 1, 30, 'EN_LIGNE', 'VALIDE', 4, NULL, '2026-10-26 11:32:00');
CALL sp_voter(2, 1, 86, 'EN_LIGNE', 'VALIDE', 4, NULL, '2026-10-26 10:55:00');
CALL sp_voter(2, 1, 27, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-26 09:27:00');
CALL sp_voter(2, 1, 22, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-26 16:55:00');
CALL sp_voter(2, 1, 72, 'PRESENTIEL', 'BLANC', NULL, 1, '2026-10-26 17:33:00');
CALL sp_voter(2, 1, 35, 'PRESENTIEL', 'VALIDE', 6, 3, '2026-10-26 08:29:00');
CALL sp_voter(2, 1, 60, 'PRESENTIEL', 'VALIDE', 4, 1, '2026-10-26 15:10:00');
CALL sp_voter(2, 1, 107, 'EN_LIGNE', 'VALIDE', 4, NULL, '2026-10-26 17:24:00');
CALL sp_voter(2, 1, 59, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-26 11:57:00');
CALL sp_voter(2, 1, 78, 'EN_LIGNE', 'VALIDE', 4, NULL, '2026-10-26 16:03:00');
CALL sp_voter(2, 1, 101, 'PRESENTIEL', 'VALIDE', 4, 3, '2026-10-26 13:50:00');
CALL sp_voter(2, 1, 93, 'EN_LIGNE', 'VALIDE', 4, NULL, '2026-10-26 13:26:00');
CALL sp_voter(2, 1, 65, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-26 12:22:00');
CALL sp_voter(2, 1, 82, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-26 13:35:00');
CALL sp_voter(2, 1, 32, 'EN_LIGNE', 'BLANC', NULL, NULL, '2026-10-26 08:38:00');
CALL sp_voter(2, 1, 97, 'PRESENTIEL', 'VALIDE', 5, 2, '2026-10-26 10:17:00');
CALL sp_voter(2, 1, 77, 'PRESENTIEL', 'VALIDE', 5, 3, '2026-10-26 14:15:00');
CALL sp_voter(2, 1, 25, 'PRESENTIEL', 'VALIDE', 4, 2, '2026-10-26 15:58:00');
CALL sp_voter(2, 1, 79, 'EN_LIGNE', 'VALIDE', 6, NULL, '2026-10-26 12:41:00');
CALL sp_voter(2, 1, 34, 'PRESENTIEL', 'NUL', NULL, 2, '2026-10-26 14:50:00');
CALL sp_voter(2, 1, 55, 'PRESENTIEL', 'VALIDE', 4, 2, '2026-10-26 17:56:00');
CALL sp_voter(2, 1, 39, 'EN_LIGNE', 'VALIDE', 4, NULL, '2026-10-26 15:01:00');
CALL sp_voter(2, 1, 71, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-26 16:42:00');
CALL sp_voter(2, 1, 31, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-26 13:06:00');
CALL sp_voter(2, 1, 102, 'EN_LIGNE', 'VALIDE', 4, NULL, '2026-10-26 09:33:00');
CALL sp_voter(2, 1, 40, 'EN_LIGNE', 'VALIDE', 4, NULL, '2026-10-26 16:55:00');
CALL sp_voter(2, 1, 54, 'PRESENTIEL', 'VALIDE', 6, 1, '2026-10-26 16:21:00');
CALL sp_voter(2, 1, 109, 'EN_LIGNE', 'VALIDE', 4, NULL, '2026-10-26 13:48:00');
CALL sp_voter(2, 1, 110, 'EN_LIGNE', 'BLANC', NULL, NULL, '2026-10-26 09:20:00');
CALL sp_voter(2, 1, 43, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-26 10:59:00');
CALL sp_voter(2, 1, 61, 'EN_LIGNE', 'VALIDE', 6, NULL, '2026-10-26 17:01:00');
CALL sp_voter(2, 1, 104, 'EN_LIGNE', 'VALIDE', 6, NULL, '2026-10-26 14:33:00');
CALL sp_voter(2, 1, 53, 'PRESENTIEL', 'VALIDE', 4, 3, '2026-10-26 11:40:00');
CALL sp_voter(2, 1, 92, 'PRESENTIEL', 'VALIDE', 4, 3, '2026-10-26 12:07:00');
-- Tour 1 - Secretaire general : D 38, E 25, blancs 5, nuls 2 (D elu au 1er tour)
CALL sp_voter(2, 2, 40, 'PRESENTIEL', 'VALIDE', 8, 2, '2026-10-26 17:34:00');
CALL sp_voter(2, 2, 109, 'EN_LIGNE', 'VALIDE', 8, NULL, '2026-10-26 14:08:00');
CALL sp_voter(2, 2, 62, 'EN_LIGNE', 'VALIDE', 8, NULL, '2026-10-26 08:50:00');
CALL sp_voter(2, 2, 92, 'PRESENTIEL', 'VALIDE', 7, 3, '2026-10-26 17:34:00');
CALL sp_voter(2, 2, 56, 'EN_LIGNE', 'VALIDE', 7, NULL, '2026-10-26 12:21:00');
CALL sp_voter(2, 2, 26, 'EN_LIGNE', 'VALIDE', 8, NULL, '2026-10-26 09:21:00');
CALL sp_voter(2, 2, 71, 'EN_LIGNE', 'VALIDE', 7, NULL, '2026-10-26 13:55:00');
CALL sp_voter(2, 2, 46, 'EN_LIGNE', 'VALIDE', 7, NULL, '2026-10-26 16:59:00');
CALL sp_voter(2, 2, 86, 'EN_LIGNE', 'VALIDE', 8, NULL, '2026-10-26 09:41:00');
CALL sp_voter(2, 2, 60, 'PRESENTIEL', 'VALIDE', 7, 1, '2026-10-26 13:04:00');
CALL sp_voter(2, 2, 101, 'PRESENTIEL', 'VALIDE', 7, 3, '2026-10-26 08:43:00');
CALL sp_voter(2, 2, 110, 'EN_LIGNE', 'VALIDE', 8, NULL, '2026-10-26 15:44:00');
CALL sp_voter(2, 2, 38, 'EN_LIGNE', 'BLANC', NULL, NULL, '2026-10-26 14:36:00');
CALL sp_voter(2, 2, 102, 'EN_LIGNE', 'BLANC', NULL, NULL, '2026-10-26 17:49:00');
CALL sp_voter(2, 2, 53, 'EN_LIGNE', 'VALIDE', 7, NULL, '2026-10-26 16:11:00');
CALL sp_voter(2, 2, 81, 'EN_LIGNE', 'VALIDE', 7, NULL, '2026-10-26 10:37:00');
CALL sp_voter(2, 2, 47, 'PRESENTIEL', 'VALIDE', 7, 3, '2026-10-26 10:18:00');
CALL sp_voter(2, 2, 106, 'PRESENTIEL', 'VALIDE', 7, 2, '2026-10-26 14:42:00');
CALL sp_voter(2, 2, 90, 'EN_LIGNE', 'VALIDE', 7, NULL, '2026-10-26 17:08:00');
CALL sp_voter(2, 2, 35, 'EN_LIGNE', 'VALIDE', 8, NULL, '2026-10-26 08:19:00');
CALL sp_voter(2, 2, 25, 'EN_LIGNE', 'VALIDE', 8, NULL, '2026-10-26 09:13:00');
CALL sp_voter(2, 2, 55, 'PRESENTIEL', 'VALIDE', 8, 2, '2026-10-26 16:54:00');
CALL sp_voter(2, 2, 82, 'EN_LIGNE', 'BLANC', NULL, NULL, '2026-10-26 13:43:00');
CALL sp_voter(2, 2, 66, 'EN_LIGNE', 'VALIDE', 7, NULL, '2026-10-26 13:15:00');
CALL sp_voter(2, 2, 27, 'PRESENTIEL', 'VALIDE', 7, 1, '2026-10-26 12:08:00');
CALL sp_voter(2, 2, 45, 'EN_LIGNE', 'NUL', NULL, NULL, '2026-10-26 16:00:00');
CALL sp_voter(2, 2, 74, 'PRESENTIEL', 'VALIDE', 7, 3, '2026-10-26 14:50:00');
CALL sp_voter(2, 2, 78, 'EN_LIGNE', 'VALIDE', 7, NULL, '2026-10-26 13:21:00');
CALL sp_voter(2, 2, 41, 'PRESENTIEL', 'BLANC', NULL, 3, '2026-10-26 16:21:00');
CALL sp_voter(2, 2, 54, 'EN_LIGNE', 'VALIDE', 7, NULL, '2026-10-26 11:09:00');
CALL sp_voter(2, 2, 75, 'EN_LIGNE', 'VALIDE', 8, NULL, '2026-10-26 09:57:00');
CALL sp_voter(2, 2, 68, 'EN_LIGNE', 'VALIDE', 7, NULL, '2026-10-26 14:31:00');
CALL sp_voter(2, 2, 31, 'EN_LIGNE', 'VALIDE', 7, NULL, '2026-10-26 08:17:00');
CALL sp_voter(2, 2, 72, 'EN_LIGNE', 'VALIDE', 7, NULL, '2026-10-26 11:44:00');
CALL sp_voter(2, 2, 34, 'EN_LIGNE', 'VALIDE', 8, NULL, '2026-10-26 08:35:00');
CALL sp_voter(2, 2, 21, 'PRESENTIEL', 'VALIDE', 8, 1, '2026-10-26 10:24:00');
CALL sp_voter(2, 2, 61, 'PRESENTIEL', 'VALIDE', 7, 2, '2026-10-26 16:54:00');
CALL sp_voter(2, 2, 48, 'EN_LIGNE', 'VALIDE', 7, NULL, '2026-10-26 15:23:00');
CALL sp_voter(2, 2, 70, 'PRESENTIEL', 'VALIDE', 8, 2, '2026-10-26 17:55:00');
CALL sp_voter(2, 2, 65, 'PRESENTIEL', 'VALIDE', 7, 3, '2026-10-26 16:53:00');
CALL sp_voter(2, 2, 107, 'PRESENTIEL', 'VALIDE', 7, 3, '2026-10-26 17:04:00');
CALL sp_voter(2, 2, 39, 'EN_LIGNE', 'VALIDE', 8, NULL, '2026-10-26 14:18:00');
CALL sp_voter(2, 2, 93, 'EN_LIGNE', 'VALIDE', 7, NULL, '2026-10-26 09:18:00');
CALL sp_voter(2, 2, 98, 'EN_LIGNE', 'VALIDE', 8, NULL, '2026-10-26 15:49:00');
CALL sp_voter(2, 2, 108, 'EN_LIGNE', 'VALIDE', 8, NULL, '2026-10-26 09:54:00');
CALL sp_voter(2, 2, 22, 'EN_LIGNE', 'VALIDE', 7, NULL, '2026-10-26 15:06:00');
CALL sp_voter(2, 2, 83, 'PRESENTIEL', 'VALIDE', 8, 3, '2026-10-26 08:06:00');
CALL sp_voter(2, 2, 30, 'PRESENTIEL', 'VALIDE', 8, 1, '2026-10-26 08:53:00');
CALL sp_voter(2, 2, 50, 'EN_LIGNE', 'VALIDE', 8, NULL, '2026-10-26 10:54:00');
CALL sp_voter(2, 2, 23, 'PRESENTIEL', 'VALIDE', 7, 3, '2026-10-26 14:24:00');
CALL sp_voter(2, 2, 58, 'EN_LIGNE', 'VALIDE', 8, NULL, '2026-10-26 10:52:00');
CALL sp_voter(2, 2, 104, 'PRESENTIEL', 'VALIDE', 7, 3, '2026-10-26 08:38:00');
CALL sp_voter(2, 2, 63, 'PRESENTIEL', 'VALIDE', 7, 1, '2026-10-26 17:36:00');
CALL sp_voter(2, 2, 76, 'EN_LIGNE', 'VALIDE', 7, NULL, '2026-10-26 15:39:00');
CALL sp_voter(2, 2, 32, 'EN_LIGNE', 'VALIDE', 8, NULL, '2026-10-26 08:37:00');
CALL sp_voter(2, 2, 94, 'EN_LIGNE', 'VALIDE', 7, NULL, '2026-10-26 15:59:00');
CALL sp_voter(2, 2, 73, 'EN_LIGNE', 'VALIDE', 7, NULL, '2026-10-26 16:48:00');
CALL sp_voter(2, 2, 69, 'EN_LIGNE', 'VALIDE', 7, NULL, '2026-10-26 08:36:00');
CALL sp_voter(2, 2, 97, 'EN_LIGNE', 'VALIDE', 8, NULL, '2026-10-26 11:15:00');
CALL sp_voter(2, 2, 67, 'PRESENTIEL', 'VALIDE', 8, 2, '2026-10-26 16:14:00');
CALL sp_voter(2, 2, 85, 'PRESENTIEL', 'VALIDE', 7, 2, '2026-10-26 09:34:00');
CALL sp_voter(2, 2, 57, 'PRESENTIEL', 'VALIDE', 7, 1, '2026-10-26 09:08:00');
CALL sp_voter(2, 2, 84, 'PRESENTIEL', 'NUL', NULL, 1, '2026-10-26 08:08:00');
CALL sp_voter(2, 2, 99, 'EN_LIGNE', 'VALIDE', 8, NULL, '2026-10-26 08:45:00');
CALL sp_voter(2, 2, 59, 'PRESENTIEL', 'VALIDE', 7, 3, '2026-10-26 12:26:00');
CALL sp_voter(2, 2, 91, 'PRESENTIEL', 'VALIDE', 7, 2, '2026-10-26 17:20:00');
CALL sp_voter(2, 2, 88, 'EN_LIGNE', 'BLANC', NULL, NULL, '2026-10-26 16:50:00');
CALL sp_voter(2, 2, 42, 'EN_LIGNE', 'VALIDE', 7, NULL, '2026-10-26 12:04:00');
CALL sp_voter(2, 2, 77, 'EN_LIGNE', 'VALIDE', 7, NULL, '2026-10-26 08:55:00');
CALL sp_voter(2, 2, 95, 'EN_LIGNE', 'VALIDE', 8, NULL, '2026-10-26 11:54:00');
-- Tour 1 - Tresorier : G 33, H 28, blancs 5, nuls 2 (G elu au 1er tour)
CALL sp_voter(2, 3, 67, 'EN_LIGNE', 'VALIDE', 10, NULL, '2026-10-26 10:50:00');
CALL sp_voter(2, 3, 110, 'EN_LIGNE', 'VALIDE', 11, NULL, '2026-10-26 11:56:00');
CALL sp_voter(2, 3, 68, 'EN_LIGNE', 'VALIDE', 11, NULL, '2026-10-26 13:44:00');
CALL sp_voter(2, 3, 56, 'PRESENTIEL', 'VALIDE', 10, 3, '2026-10-26 14:45:00');
CALL sp_voter(2, 3, 109, 'PRESENTIEL', 'VALIDE', 11, 2, '2026-10-26 17:23:00');
CALL sp_voter(2, 3, 63, 'EN_LIGNE', 'VALIDE', 11, NULL, '2026-10-26 17:16:00');
CALL sp_voter(2, 3, 23, 'EN_LIGNE', 'VALIDE', 10, NULL, '2026-10-26 14:28:00');
CALL sp_voter(2, 3, 21, 'EN_LIGNE', 'VALIDE', 10, NULL, '2026-10-26 13:56:00');
CALL sp_voter(2, 3, 26, 'PRESENTIEL', 'NUL', NULL, 3, '2026-10-26 15:44:00');
CALL sp_voter(2, 3, 41, 'PRESENTIEL', 'VALIDE', 11, 3, '2026-10-26 16:41:00');
CALL sp_voter(2, 3, 98, 'PRESENTIEL', 'VALIDE', 10, 3, '2026-10-26 11:21:00');
CALL sp_voter(2, 3, 65, 'EN_LIGNE', 'VALIDE', 11, NULL, '2026-10-26 15:21:00');
CALL sp_voter(2, 3, 77, 'EN_LIGNE', 'VALIDE', 11, NULL, '2026-10-26 10:09:00');
CALL sp_voter(2, 3, 101, 'EN_LIGNE', 'VALIDE', 11, NULL, '2026-10-26 14:25:00');
CALL sp_voter(2, 3, 81, 'EN_LIGNE', 'VALIDE', 11, NULL, '2026-10-26 09:01:00');
CALL sp_voter(2, 3, 73, 'EN_LIGNE', 'VALIDE', 10, NULL, '2026-10-26 08:38:00');
CALL sp_voter(2, 3, 84, 'PRESENTIEL', 'VALIDE', 10, 1, '2026-10-26 16:47:00');
CALL sp_voter(2, 3, 38, 'EN_LIGNE', 'VALIDE', 11, NULL, '2026-10-26 13:06:00');
CALL sp_voter(2, 3, 31, 'EN_LIGNE', 'VALIDE', 10, NULL, '2026-10-26 11:52:00');
CALL sp_voter(2, 3, 50, 'EN_LIGNE', 'BLANC', NULL, NULL, '2026-10-26 17:08:00');
CALL sp_voter(2, 3, 55, 'PRESENTIEL', 'VALIDE', 11, 2, '2026-10-26 16:44:00');
CALL sp_voter(2, 3, 45, 'EN_LIGNE', 'BLANC', NULL, NULL, '2026-10-26 16:39:00');
CALL sp_voter(2, 3, 106, 'EN_LIGNE', 'VALIDE', 10, NULL, '2026-10-26 14:00:00');
CALL sp_voter(2, 3, 39, 'PRESENTIEL', 'VALIDE', 11, 1, '2026-10-26 16:59:00');
CALL sp_voter(2, 3, 83, 'EN_LIGNE', 'VALIDE', 11, NULL, '2026-10-26 15:12:00');
CALL sp_voter(2, 3, 32, 'EN_LIGNE', 'VALIDE', 10, NULL, '2026-10-26 14:37:00');
CALL sp_voter(2, 3, 54, 'EN_LIGNE', 'VALIDE', 10, NULL, '2026-10-26 14:13:00');
CALL sp_voter(2, 3, 57, 'EN_LIGNE', 'VALIDE', 10, NULL, '2026-10-26 12:10:00');
CALL sp_voter(2, 3, 91, 'EN_LIGNE', 'VALIDE', 10, NULL, '2026-10-26 14:27:00');
CALL sp_voter(2, 3, 82, 'PRESENTIEL', 'VALIDE', 11, 2, '2026-10-26 08:30:00');
CALL sp_voter(2, 3, 88, 'PRESENTIEL', 'BLANC', NULL, 2, '2026-10-26 11:41:00');
CALL sp_voter(2, 3, 86, 'EN_LIGNE', 'VALIDE', 10, NULL, '2026-10-26 14:44:00');
CALL sp_voter(2, 3, 61, 'EN_LIGNE', 'BLANC', NULL, NULL, '2026-10-26 10:42:00');
CALL sp_voter(2, 3, 72, 'EN_LIGNE', 'VALIDE', 11, NULL, '2026-10-26 11:15:00');
CALL sp_voter(2, 3, 94, 'PRESENTIEL', 'VALIDE', 11, 2, '2026-10-26 17:19:00');
CALL sp_voter(2, 3, 75, 'PRESENTIEL', 'VALIDE', 11, 1, '2026-10-26 09:44:00');
CALL sp_voter(2, 3, 60, 'PRESENTIEL', 'VALIDE', 10, 1, '2026-10-26 14:48:00');
CALL sp_voter(2, 3, 25, 'EN_LIGNE', 'VALIDE', 11, NULL, '2026-10-26 13:56:00');
CALL sp_voter(2, 3, 69, 'EN_LIGNE', 'VALIDE', 10, NULL, '2026-10-26 09:41:00');
CALL sp_voter(2, 3, 76, 'PRESENTIEL', 'VALIDE', 11, 2, '2026-10-26 13:29:00');
CALL sp_voter(2, 3, 30, 'PRESENTIEL', 'VALIDE', 10, 1, '2026-10-26 08:04:00');
CALL sp_voter(2, 3, 92, 'EN_LIGNE', 'NUL', NULL, NULL, '2026-10-26 09:08:00');
CALL sp_voter(2, 3, 97, 'EN_LIGNE', 'VALIDE', 10, NULL, '2026-10-26 10:35:00');
CALL sp_voter(2, 3, 40, 'PRESENTIEL', 'VALIDE', 10, 2, '2026-10-26 15:04:00');
CALL sp_voter(2, 3, 59, 'EN_LIGNE', 'VALIDE', 10, NULL, '2026-10-26 09:49:00');
CALL sp_voter(2, 3, 62, 'EN_LIGNE', 'VALIDE', 10, NULL, '2026-10-26 11:16:00');
CALL sp_voter(2, 3, 107, 'EN_LIGNE', 'VALIDE', 11, NULL, '2026-10-26 17:28:00');
CALL sp_voter(2, 3, 34, 'EN_LIGNE', 'VALIDE', 11, NULL, '2026-10-26 13:50:00');
CALL sp_voter(2, 3, 104, 'PRESENTIEL', 'VALIDE', 10, 3, '2026-10-26 10:08:00');
CALL sp_voter(2, 3, 102, 'PRESENTIEL', 'VALIDE', 10, 1, '2026-10-26 12:03:00');
CALL sp_voter(2, 3, 90, 'EN_LIGNE', 'VALIDE', 10, NULL, '2026-10-26 15:58:00');
CALL sp_voter(2, 3, 108, 'EN_LIGNE', 'VALIDE', 10, NULL, '2026-10-26 09:42:00');
CALL sp_voter(2, 3, 47, 'EN_LIGNE', 'BLANC', NULL, NULL, '2026-10-26 17:24:00');
CALL sp_voter(2, 3, 42, 'EN_LIGNE', 'VALIDE', 11, NULL, '2026-10-26 15:14:00');
CALL sp_voter(2, 3, 27, 'PRESENTIEL', 'VALIDE', 10, 1, '2026-10-26 10:15:00');
CALL sp_voter(2, 3, 95, 'EN_LIGNE', 'VALIDE', 11, NULL, '2026-10-26 15:55:00');
CALL sp_voter(2, 3, 35, 'EN_LIGNE', 'VALIDE', 10, NULL, '2026-10-26 09:05:00');
CALL sp_voter(2, 3, 48, 'EN_LIGNE', 'VALIDE', 11, NULL, '2026-10-26 09:03:00');
CALL sp_voter(2, 3, 74, 'EN_LIGNE', 'VALIDE', 10, NULL, '2026-10-26 14:00:00');
CALL sp_voter(2, 3, 99, 'EN_LIGNE', 'VALIDE', 11, NULL, '2026-10-26 08:49:00');
CALL sp_voter(2, 3, 78, 'EN_LIGNE', 'VALIDE', 10, NULL, '2026-10-26 15:19:00');
CALL sp_voter(2, 3, 85, 'EN_LIGNE', 'VALIDE', 10, NULL, '2026-10-26 12:22:00');
CALL sp_voter(2, 3, 22, 'PRESENTIEL', 'VALIDE', 11, 2, '2026-10-26 16:57:00');
CALL sp_voter(2, 3, 70, 'EN_LIGNE', 'VALIDE', 11, NULL, '2026-10-26 09:52:00');
CALL sp_voter(2, 3, 46, 'PRESENTIEL', 'VALIDE', 10, 2, '2026-10-26 10:53:00');
CALL sp_voter(2, 3, 66, 'EN_LIGNE', 'VALIDE', 11, NULL, '2026-10-26 10:26:00');
CALL sp_voter(2, 3, 93, 'PRESENTIEL', 'VALIDE', 10, 1, '2026-10-26 13:15:00');
CALL sp_voter(2, 3, 71, 'EN_LIGNE', 'VALIDE', 10, NULL, '2026-10-26 15:26:00');
SET TIMESTAMP = UNIX_TIMESTAMP('2026-10-26 18:05:00');
UPDATE tour SET statut = 'CLOS' WHERE id_tour = 2;
SET TIMESTAMP = UNIX_TIMESTAMP('2026-10-26 19:00:00');
SET @id_compte_courant = 3;
CALL sp_calculer_resultats(2);
SET TIMESTAMP = UNIX_TIMESTAMP('2026-10-26 20:00:00');
CALL sp_generer_pv(2);
SET TIMESTAMP = UNIX_TIMESTAMP('2026-10-26 21:30:00');
INSERT INTO signer (id_pv, id_personne, date_signature) VALUES (2, 1, '2026-10-26 21:10:00'), (2, 3, '2026-10-26 21:20:00'), (2, 63, '2026-10-26 21:30:00');
UPDATE proces_verbal SET statut = 'SIGNE' WHERE id_pv = 2;
SET TIMESTAMP = UNIX_TIMESTAMP('2026-10-27 09:00:00');
SET @id_compte_courant = 1;
INSERT INTO tour (id_election, num_tour, date_debut, date_fin) VALUES (2, 2, '2026-10-28 08:00:00', '2026-10-28 18:00:00');
SET TIMESTAMP = UNIX_TIMESTAMP('2026-10-28 08:00:00');
UPDATE tour SET statut = 'OUVERT' WHERE id_tour = 4;
-- Tour 2 - President : A 30, B 36, blancs 3, nuls 2 (B elu)
CALL sp_voter(4, 1, 50, 'EN_LIGNE', 'VALIDE', 4, NULL, '2026-10-28 14:47:00');
CALL sp_voter(4, 1, 69, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-28 09:11:00');
CALL sp_voter(4, 1, 31, 'EN_LIGNE', 'VALIDE', 4, NULL, '2026-10-28 17:48:00');
CALL sp_voter(4, 1, 75, 'EN_LIGNE', 'VALIDE', 4, NULL, '2026-10-28 16:10:00');
CALL sp_voter(4, 1, 105, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-28 10:31:00');
CALL sp_voter(4, 1, 32, 'EN_LIGNE', 'VALIDE', 4, NULL, '2026-10-28 12:55:00');
CALL sp_voter(4, 1, 97, 'EN_LIGNE', 'VALIDE', 4, NULL, '2026-10-28 09:37:00');
CALL sp_voter(4, 1, 103, 'PRESENTIEL', 'VALIDE', 5, 2, '2026-10-28 15:21:00');
CALL sp_voter(4, 1, 56, 'EN_LIGNE', 'VALIDE', 4, NULL, '2026-10-28 15:54:00');
CALL sp_voter(4, 1, 63, 'PRESENTIEL', 'VALIDE', 4, 1, '2026-10-28 10:35:00');
CALL sp_voter(4, 1, 77, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-28 10:44:00');
CALL sp_voter(4, 1, 98, 'PRESENTIEL', 'VALIDE', 5, 3, '2026-10-28 13:03:00');
CALL sp_voter(4, 1, 62, 'PRESENTIEL', 'VALIDE', 4, 3, '2026-10-28 09:46:00');
CALL sp_voter(4, 1, 51, 'PRESENTIEL', 'BLANC', NULL, 1, '2026-10-28 14:36:00');
CALL sp_voter(4, 1, 91, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-28 14:41:00');
CALL sp_voter(4, 1, 45, 'EN_LIGNE', 'NUL', NULL, NULL, '2026-10-28 08:11:00');
CALL sp_voter(4, 1, 96, 'PRESENTIEL', 'VALIDE', 5, 1, '2026-10-28 09:35:00');
CALL sp_voter(4, 1, 76, 'PRESENTIEL', 'VALIDE', 5, 2, '2026-10-28 11:45:00');
CALL sp_voter(4, 1, 55, 'PRESENTIEL', 'BLANC', NULL, 2, '2026-10-28 12:23:00');
CALL sp_voter(4, 1, 25, 'EN_LIGNE', 'VALIDE', 4, NULL, '2026-10-28 17:12:00');
CALL sp_voter(4, 1, 92, 'PRESENTIEL', 'VALIDE', 5, 3, '2026-10-28 17:17:00');
CALL sp_voter(4, 1, 81, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-28 11:51:00');
CALL sp_voter(4, 1, 60, 'EN_LIGNE', 'VALIDE', 4, NULL, '2026-10-28 13:57:00');
CALL sp_voter(4, 1, 107, 'PRESENTIEL', 'VALIDE', 4, 3, '2026-10-28 10:21:00');
CALL sp_voter(4, 1, 70, 'EN_LIGNE', 'VALIDE', 4, NULL, '2026-10-28 11:19:00');
CALL sp_voter(4, 1, 100, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-28 10:03:00');
CALL sp_voter(4, 1, 78, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-28 16:03:00');
CALL sp_voter(4, 1, 38, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-28 11:13:00');
CALL sp_voter(4, 1, 35, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-28 14:09:00');
CALL sp_voter(4, 1, 68, 'EN_LIGNE', 'NUL', NULL, NULL, '2026-10-28 10:19:00');
CALL sp_voter(4, 1, 72, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-28 12:54:00');
CALL sp_voter(4, 1, 109, 'PRESENTIEL', 'VALIDE', 5, 2, '2026-10-28 17:08:00');
CALL sp_voter(4, 1, 87, 'PRESENTIEL', 'VALIDE', 5, 1, '2026-10-28 17:29:00');
CALL sp_voter(4, 1, 110, 'EN_LIGNE', 'VALIDE', 4, NULL, '2026-10-28 11:52:00');
CALL sp_voter(4, 1, 106, 'EN_LIGNE', 'VALIDE', 4, NULL, '2026-10-28 16:06:00');
CALL sp_voter(4, 1, 44, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-28 08:35:00');
CALL sp_voter(4, 1, 102, 'PRESENTIEL', 'VALIDE', 4, 1, '2026-10-28 10:36:00');
CALL sp_voter(4, 1, 41, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-28 14:43:00');
CALL sp_voter(4, 1, 82, 'PRESENTIEL', 'VALIDE', 4, 2, '2026-10-28 09:46:00');
CALL sp_voter(4, 1, 79, 'PRESENTIEL', 'VALIDE', 4, 2, '2026-10-28 10:07:00');
CALL sp_voter(4, 1, 29, 'PRESENTIEL', 'VALIDE', 4, 3, '2026-10-28 15:05:00');
CALL sp_voter(4, 1, 61, 'PRESENTIEL', 'VALIDE', 5, 2, '2026-10-28 13:24:00');
CALL sp_voter(4, 1, 37, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-28 10:15:00');
CALL sp_voter(4, 1, 21, 'EN_LIGNE', 'VALIDE', 4, NULL, '2026-10-28 08:49:00');
CALL sp_voter(4, 1, 34, 'EN_LIGNE', 'VALIDE', 4, NULL, '2026-10-28 12:59:00');
CALL sp_voter(4, 1, 80, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-28 09:33:00');
CALL sp_voter(4, 1, 64, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-28 11:28:00');
CALL sp_voter(4, 1, 43, 'PRESENTIEL', 'VALIDE', 4, 2, '2026-10-28 08:12:00');
CALL sp_voter(4, 1, 42, 'PRESENTIEL', 'VALIDE', 4, 1, '2026-10-28 13:23:00');
CALL sp_voter(4, 1, 83, 'PRESENTIEL', 'VALIDE', 4, 3, '2026-10-28 13:27:00');
CALL sp_voter(4, 1, 99, 'EN_LIGNE', 'VALIDE', 4, NULL, '2026-10-28 16:31:00');
CALL sp_voter(4, 1, 47, 'EN_LIGNE', 'VALIDE', 4, NULL, '2026-10-28 15:02:00');
CALL sp_voter(4, 1, 49, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-28 17:14:00');
CALL sp_voter(4, 1, 104, 'PRESENTIEL', 'VALIDE', 4, 3, '2026-10-28 11:45:00');
CALL sp_voter(4, 1, 46, 'EN_LIGNE', 'VALIDE', 4, NULL, '2026-10-28 17:50:00');
CALL sp_voter(4, 1, 27, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-28 16:21:00');
CALL sp_voter(4, 1, 33, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-28 09:04:00');
CALL sp_voter(4, 1, 57, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-28 13:51:00');
CALL sp_voter(4, 1, 48, 'EN_LIGNE', 'VALIDE', 4, NULL, '2026-10-28 11:27:00');
CALL sp_voter(4, 1, 88, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-28 12:21:00');
CALL sp_voter(4, 1, 90, 'PRESENTIEL', 'VALIDE', 5, 1, '2026-10-28 16:58:00');
CALL sp_voter(4, 1, 59, 'EN_LIGNE', 'BLANC', NULL, NULL, '2026-10-28 14:53:00');
CALL sp_voter(4, 1, 36, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-28 09:23:00');
CALL sp_voter(4, 1, 40, 'EN_LIGNE', 'VALIDE', 4, NULL, '2026-10-28 08:22:00');
CALL sp_voter(4, 1, 86, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-28 08:54:00');
CALL sp_voter(4, 1, 95, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-28 08:41:00');
CALL sp_voter(4, 1, 65, 'EN_LIGNE', 'VALIDE', 5, NULL, '2026-10-28 16:05:00');
CALL sp_voter(4, 1, 53, 'EN_LIGNE', 'VALIDE', 4, NULL, '2026-10-28 14:05:00');
CALL sp_voter(4, 1, 66, 'PRESENTIEL', 'VALIDE', 5, 1, '2026-10-28 12:31:00');
CALL sp_voter(4, 1, 85, 'PRESENTIEL', 'VALIDE', 5, 2, '2026-10-28 15:13:00');
CALL sp_voter(4, 1, 101, 'PRESENTIEL', 'VALIDE', 5, 3, '2026-10-28 11:33:00');
SET TIMESTAMP = UNIX_TIMESTAMP('2026-10-28 18:05:00');
UPDATE tour SET statut = 'CLOS' WHERE id_tour = 4;
SET TIMESTAMP = UNIX_TIMESTAMP('2026-10-28 19:00:00');
SET @id_compte_courant = 3;
CALL sp_calculer_resultats(4);
SET TIMESTAMP = UNIX_TIMESTAMP('2026-10-28 20:00:00');
CALL sp_generer_pv(4);
SET TIMESTAMP = UNIX_TIMESTAMP('2026-10-28 21:30:00');
INSERT INTO signer (id_pv, id_personne, date_signature) VALUES (3, 1, '2026-10-28 21:10:00'), (3, 3, '2026-10-28 21:20:00'), (3, 63, '2026-10-28 21:30:00');
UPDATE proces_verbal SET statut = 'SIGNE' WHERE id_pv = 3;
SET TIMESTAMP = UNIX_TIMESTAMP('2026-10-28 22:00:00');
SET @id_compte_courant = 1; SET @motif_courant = 'Cloture du scrutin';
UPDATE election SET statut = 'SCRUTIN_CLOS' WHERE id_election = 2;
SET TIMESTAMP = UNIX_TIMESTAMP('2026-10-29 10:00:00');
SET @id_compte_courant = NULL;
INSERT INTO recours (id_election, id_personne, date_depot, objet) VALUES
  (2, 38, '2026-10-29 10:00:00', 'Contestation du depouillement du bureau 2 au tour 1'),
  (2, 8, '2026-10-30 09:00:00', 'Contestation de la regularite de la liste electorale');
SET TIMESTAMP = UNIX_TIMESTAMP('2026-10-30 16:00:00');
SET @id_compte_courant = 2;
UPDATE recours SET decision = 'REJETE', date_decision = '2026-10-30 16:00:00', motif_decision = 'Aucune irregularite constatee apres recomptage des bulletins du bureau 2' WHERE id_recours = 1;
SET TIMESTAMP = UNIX_TIMESTAMP('2026-10-31 11:00:00');
UPDATE recours SET decision = 'REJETE', date_decision = '2026-10-31 11:00:00', motif_decision = 'La liste avait ete publiee et affichee avant l''ouverture du scrutin' WHERE id_recours = 2;
SET TIMESTAMP = UNIX_TIMESTAMP('2026-11-03 10:00:00');
SET @id_compte_courant = 1; SET @motif_courant = 'Proclamation des resultats';
CALL sp_proclamer_resultats(2, '2026-11-03 10:00:00');

-- ====== E3 : Delegues de classe ISE1 : reste au statut BROUILLON (utilise par les tests de contraintes) ======
SET TIMESTAMP = DEFAULT; SET @id_compte_courant = NULL; SET @motif_courant = NULL;
-- Fin du jeu d'essai.
