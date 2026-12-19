-- =====================================================================
--  30 REQUETES SQL  -  base erp_elections
--  A. 10 requetes simples        (S1 a S10)  : monitoring operationnel
--  B. 10 requetes intermediaires (I1 a I10)  : analyse et consolidation
--  C. 10 requetes avancees       (A1 a A10)  : controle, fenetrage, integrite
--  Prerequis : 01_schema_erp_elections.sql puis 02_donnees_test.sql
--  Les identifiants (election 2, tours 2 et 4...) correspondent au jeu d'essai.
-- =====================================================================
SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci;


-- ---------------------------------------------------------------------
-- A. REQUETES SIMPLES (monitoring operationnel)
-- ---------------------------------------------------------------------

-- S1 - Catalogue des elections
-- Question : Lister les elections avec leur organisation, leur type de scrutin, leur statut et leurs dates.
SELECT e.id_election, o.sigle AS organisation, e.titre, ts.libelle AS type_scrutin,
       e.statut, DATE(e.date_ouverture) AS ouverture, e.quorum
FROM election e
JOIN organisation o  ON o.id_org = e.id_org
JOIN type_scrutin ts ON ts.id_type = e.id_type
ORDER BY e.date_ouverture;

-- S2 - Liste electorale
-- Question : Afficher les dix premiers electeurs (ordre alphabetique) de la liste electorale validee de l'election 2.
SELECT numero_electeur, nom, prenom, id_bureau
FROM v_liste_electorale
WHERE id_election = 2
ORDER BY nom, prenom
LIMIT 10;

-- S3 - Candidats par poste
-- Question : Lister les candidats valides de l'election 2, poste par poste, avec leur slogan.
SELECT poste, numero_ordre, candidat, slogan
FROM v_candidats_publics
WHERE id_election = 2
ORDER BY poste, numero_ordre;

-- S4 - Parametres des elections
-- Question : Afficher les parametres propres a chaque election (ce qui rend l'ERP parametrable).
SELECT e.id_election, p.cle, p.valeur, p.description
FROM parametre p
JOIN election e ON e.id_election = p.id_election
ORDER BY e.id_election, p.cle;

-- S5 - Commission electorale
-- Question : Donner la composition de la commission electorale de l'election 2 avec le role de chaque membre.
SELECT pe.nom, pe.prenom, s.role_commission
FROM superviser s
JOIN personne pe ON pe.id_personne = s.id_personne
WHERE s.id_election = 2
ORDER BY FIELD(s.role_commission, 'PRESIDENT', 'SECRETAIRE', 'ASSESSEUR', 'SCRUTATEUR');

-- S6 - Tours de scrutin
-- Question : Lister les tours de chaque election avec leur fenetre de vote et leur statut.
SELECT t.id_election, t.num_tour, t.date_debut, t.date_fin, t.statut
FROM tour t
ORDER BY t.id_election, t.num_tour;

-- S7 - Candidatures non retenues
-- Question : Lister les candidatures rejetees ou retirees, avec le motif de rejet.
SELECT pe.nom, pe.prenom, po.libelle AS poste, c.statut, c.motif_rejet
FROM candidature c
JOIN personne pe ON pe.id_personne = c.id_personne
JOIN poste po    ON po.id_poste = c.id_poste
WHERE c.statut IN ('REJETEE', 'RETIREE');

-- S8 - Etat de la liste electorale
-- Question : Compter les inscriptions de l'election 2 selon leur statut.
SELECT statut_electeur, COUNT(*) AS nb
FROM inscription
WHERE id_election = 2
GROUP BY statut_electeur
ORDER BY nb DESC;

-- S9 - Elus proclames
-- Question : Afficher les elus proclames de toutes les elections.
SELECT election, poste, elu, num_tour, nb_voix, pourcentage
FROM v_elus
ORDER BY election, poste;

-- S10 - Recours
-- Question : Lister les recours deposes, leur auteur et la decision de la commission.
SELECT r.id_recours, CONCAT(pe.prenom, ' ', pe.nom) AS auteur, DATE(r.date_depot) AS depot,
       r.objet, r.decision, r.motif_decision
FROM recours r
JOIN personne pe ON pe.id_personne = r.id_personne
ORDER BY r.date_depot;

-- ---------------------------------------------------------------------
-- B. REQUETES INTERMEDIAIRES (analyse et consolidation)
-- ---------------------------------------------------------------------

-- I1 - Participation par tour et quorum
-- Question : Calculer le taux de participation de chaque tour et verifier si le quorum est atteint.
SELECT election, num_tour, inscrits, votants, taux_participation, quorum,
       IF(taux_participation >= quorum, 'oui', 'non') AS quorum_atteint
FROM v_participation_tour
WHERE statut_tour <> 'PLANIFIE'
ORDER BY id_election, num_tour;

-- I2 - Electeurs inscrits par college
-- Question : Compter les inscrits de l'election 2 par college d'appartenance.
SELECT c.libelle AS college, COUNT(*) AS inscrits, SUM(i.statut_electeur = 'VALIDEE') AS valides
FROM inscription i
JOIN appartenir a ON a.id_personne = i.id_personne
                 AND a.date_debut <= DATE(i.date_inscription)
                 AND (a.date_fin IS NULL OR a.date_fin >= DATE(i.date_inscription))
JOIN concerner cn ON cn.id_college = a.id_college AND cn.id_election = i.id_election
JOIN college c    ON c.id_college = a.id_college
WHERE i.id_election = 2
GROUP BY c.id_college, c.libelle
ORDER BY inscrits DESC;

-- I3 - Participation par college
-- Question : Mesurer le taux de participation de chaque college au tour 1 de l'election 2 (poste de president).
SELECT c.libelle AS college,
       COUNT(DISTINCT i.id_inscription)  AS inscrits_valides,
       COUNT(DISTINCT em.id_inscription) AS votants,
       ROUND(100 * COUNT(DISTINCT em.id_inscription) / COUNT(DISTINCT i.id_inscription), 1) AS taux
FROM inscription i
JOIN appartenir a ON a.id_personne = i.id_personne AND a.date_fin IS NULL
JOIN concerner cn ON cn.id_college = a.id_college AND cn.id_election = i.id_election
JOIN college c    ON c.id_college = a.id_college
LEFT JOIN emargement em ON em.id_inscription = i.id_inscription AND em.id_tour = 2 AND em.id_poste = 1
WHERE i.id_election = 2 AND i.statut_electeur = 'VALIDEE'
GROUP BY c.id_college, c.libelle
ORDER BY taux DESC;

-- I4 - Bulletins valides, blancs et nuls
-- Question : Repartir les bulletins de l'election 2 entre valides, blancs et nuls, par tour et par poste.
SELECT t.num_tour, po.libelle AS poste,
       SUM(b.type_bulletin = 'VALIDE') AS valides,
       SUM(b.type_bulletin = 'BLANC')  AS blancs,
       SUM(b.type_bulletin = 'NUL')    AS nuls,
       COUNT(*) AS total,
       ROUND(100 * SUM(b.type_bulletin <> 'VALIDE') / COUNT(*), 1) AS pct_blancs_nuls
FROM bulletin b
JOIN tour t   ON t.id_tour = b.id_tour
JOIN poste po ON po.id_poste = b.id_poste
WHERE b.id_election = 2
GROUP BY t.num_tour, po.id_poste, po.libelle
ORDER BY t.num_tour, po.libelle;

-- I5 - Vote en ligne ou en presentiel
-- Question : Comparer le volume d'emargements par canal (en ligne / presentiel) et par tour dans l'election 2.
SELECT t.num_tour, em.canal, COUNT(*) AS emargements,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (PARTITION BY t.num_tour), 1) AS part_pct
FROM emargement em
JOIN tour t ON t.id_tour = em.id_tour
WHERE em.id_election = 2
GROUP BY t.num_tour, em.canal
ORDER BY t.num_tour, em.canal;

-- I6 - Fréquentation des bureaux de vote
-- Question : Compter les electeurs ayant vote en presentiel au tour 1, par centre et bureau de vote.
SELECT cv.nom AS centre, bv.numero AS bureau, COUNT(DISTINCT em.id_inscription) AS votants_presentiel
FROM emargement em
JOIN inscription i   ON i.id_inscription = em.id_inscription
JOIN bureau_vote bv  ON bv.id_bureau = i.id_bureau
JOIN centre_vote cv  ON cv.id_centre = bv.id_centre
WHERE em.id_tour = 2 AND em.canal = 'PRESENTIEL'
GROUP BY cv.id_centre, cv.nom, bv.id_bureau, bv.numero
ORDER BY cv.nom, bv.numero;

-- I7 - Participation selon le sexe
-- Question : Comparer la participation des electeurs masculins et feminins au tour 1 de l'election 2.
SELECT pe.sexe,
       COUNT(DISTINCT i.id_inscription)  AS inscrits,
       COUNT(DISTINCT em.id_inscription) AS votants,
       ROUND(100 * COUNT(DISTINCT em.id_inscription) / COUNT(DISTINCT i.id_inscription), 1) AS taux
FROM inscription i
JOIN personne pe ON pe.id_personne = i.id_personne
LEFT JOIN emargement em ON em.id_inscription = i.id_inscription AND em.id_tour = 2 AND em.id_poste = 1
WHERE i.id_election = 2 AND i.statut_electeur = 'VALIDEE'
GROUP BY pe.sexe;

-- I8 - Profil des candidats
-- Question : Donner, par poste, le nombre de candidats valides et leur age moyen, minimal et maximal a l'ouverture des candidatures.
SELECT po.libelle AS poste, COUNT(*) AS candidats,
       ROUND(AVG(TIMESTAMPDIFF(YEAR, pe.date_naissance, '2026-10-05')), 1) AS age_moyen,
       MIN(TIMESTAMPDIFF(YEAR, pe.date_naissance, '2026-10-05')) AS age_min,
       MAX(TIMESTAMPDIFF(YEAR, pe.date_naissance, '2026-10-05')) AS age_max
FROM candidature c
JOIN personne pe ON pe.id_personne = c.id_personne
JOIN poste po    ON po.id_poste = c.id_poste
WHERE c.id_election = 2 AND c.statut = 'VALIDEE'
GROUP BY po.id_poste, po.libelle;

-- I9 - Historique d'une election
-- Question : Retracer chronologiquement les changements de statut de l'election 2 et leur auteur.
SELECT h.date_modification, h.ancien_statut, h.nouveau_statut, h.motif, cp.login AS auteur
FROM historique_election h
LEFT JOIN compte cp ON cp.id_compte = h.id_compte
WHERE h.id_election = 2
ORDER BY h.date_modification, h.id_historique;

-- I10 - Fidelite et abstention
-- Question : Compter, dans l'election 2, les electeurs ayant vote aux deux tours pour la presidence, ceux qui n'ont vote qu'a un tour et ceux qui n'ont jamais vote.
SELECT
  (SELECT COUNT(DISTINCT id_inscription) FROM emargement WHERE id_tour = 2 AND id_poste = 1) AS votants_tour1,
  (SELECT COUNT(DISTINCT id_inscription) FROM emargement WHERE id_tour = 4 AND id_poste = 1) AS votants_tour2,
  (SELECT COUNT(*) FROM emargement a JOIN emargement b ON b.id_inscription = a.id_inscription
                                                       AND b.id_tour = 4 AND b.id_poste = 1
    WHERE a.id_tour = 2 AND a.id_poste = 1) AS votants_aux_deux_tours,
  (SELECT COUNT(*) FROM inscription i
    WHERE i.id_election = 2 AND i.statut_electeur = 'VALIDEE'
      AND NOT EXISTS (SELECT 1 FROM emargement em WHERE em.id_inscription = i.id_inscription)) AS jamais_votes;

-- ---------------------------------------------------------------------
-- C. REQUETES AVANCEES (controle, fenetrage, integrite)
-- ---------------------------------------------------------------------

-- A1 - Recomptage independant
-- Question : Recompter les voix directement dans la table des bulletins et verifier qu'elles coincident avec les resultats enregistres.
SELECT COUNT(*) AS resultats_controles, SUM(x.conforme) AS resultats_conformes
FROM (SELECT r.id_resultat,
             (r.nb_voix = COUNT(b.id_bulletin)) AS conforme
      FROM resultat r
      LEFT JOIN bulletin b ON b.id_tour = r.id_tour
                          AND b.id_candidature = r.id_candidature
                          AND b.type_bulletin = 'VALIDE'
      GROUP BY r.id_resultat, r.nb_voix) x;

-- A2 - Coherence emargements / bulletins
-- Question : Controler la regle RG20 : pour chaque tour et chaque poste, le nombre de bulletins doit egaler le nombre d'emargements ; verifier aussi chaque urne de bureau.
SELECT x.id_election, x.num_tour, x.poste, x.emargements, x.bulletins,
       (x.emargements = x.bulletins) AS coherent
FROM (SELECT t.id_election, t.num_tour, po.libelle AS poste,
             (SELECT COUNT(*) FROM emargement em WHERE em.id_tour = t.id_tour AND em.id_poste = o.id_poste) AS emargements,
             (SELECT COUNT(*) FROM bulletin b   WHERE b.id_tour = t.id_tour  AND b.id_poste = o.id_poste)  AS bulletins
      FROM tour t
      JOIN ouvrir o ON o.id_election = t.id_election
      JOIN poste po ON po.id_poste = o.id_poste
      WHERE t.statut IN ('VALIDE', 'NON_VALIDE')) x
WHERE x.emargements > 0 OR x.bulletins > 0
ORDER BY x.id_election, x.num_tour, x.poste;
SELECT u.id_tour, u.id_poste, u.id_bureau, u.bulletins_urne,
       (SELECT COUNT(*) FROM emargement em JOIN inscription i ON i.id_inscription = em.id_inscription
         WHERE em.id_tour = u.id_tour AND em.id_poste = u.id_poste
           AND i.id_bureau = u.id_bureau AND em.canal = 'PRESENTIEL') AS emargements_presentiel
FROM (SELECT id_tour, id_poste, id_bureau, COUNT(*) AS bulletins_urne
      FROM bulletin WHERE id_bureau IS NOT NULL
      GROUP BY id_tour, id_poste, id_bureau) u
ORDER BY u.id_tour, u.id_poste, u.id_bureau
LIMIT 8;

-- A3 - Marge de victoire
-- Question : Calculer, avec une fonction de fenetrage, l'ecart de voix entre chaque candidat et le suivant au classement.
SELECT election, num_tour, poste, candidat, nb_voix, pourcentage, rang,
       nb_voix - LEAD(nb_voix) OVER (PARTITION BY id_election, num_tour, poste ORDER BY rang) AS ecart_avec_le_suivant
FROM v_resultats_publics
ORDER BY id_election, num_tour, poste, rang;

-- A4 - Detection d'alteration du journal d'audit
-- Question : Verifier la chaine d'empreintes du journal d'audit, puis simuler la falsification d'une ligne sur une copie et montrer qu'elle est detectee.
SELECT COUNT(*) AS lignes_journal, SUM(ligne_integre) AS lignes_integres FROM v_audit_integrite;
DROP TEMPORARY TABLE IF EXISTS audit_copie;
CREATE TEMPORARY TABLE audit_copie AS SELECT * FROM journal_audit;
UPDATE audit_copie SET details = 'Participation 99% (valeur falsifiee)' WHERE id_log = 10;
SELECT id_log, action, objet, 'ALTERATION DETECTEE' AS verdict
FROM (SELECT id_log, action, objet,
             (empreinte = SHA2(CONCAT_WS('|',
                  IFNULL(LAG(empreinte) OVER (ORDER BY id_log), REPEAT('0', 64)),
                  horodatage, IFNULL(id_compte, ''), action, objet, IFNULL(id_objet, ''), IFNULL(details, '')), 256)) AS ligne_integre
      FROM audit_copie) t
WHERE ligne_integre = 0;
DROP TEMPORARY TABLE audit_copie;

-- A5 - Integrite des proces-verbaux
-- Question : Recalculer l'empreinte SHA-256 de chaque PV et la comparer a l'empreinte enregistree a la generation.
SELECT pv.id_pv, pv.id_tour, pv.statut,
       (SHA2(pv.contenu, 256) = pv.empreinte) AS pv_integre,
       (SELECT COUNT(*) FROM signer s WHERE s.id_pv = pv.id_pv) AS signatures
FROM proces_verbal pv
ORDER BY pv.id_pv;

-- A6 - Participation cumulee dans la journee
-- Question : Suivre heure par heure le nombre d'emargements et le taux de participation cumule du tour 1 de l'election 2.
SELECT h.heure, h.emargements,
       SUM(h.emargements) OVER (ORDER BY h.heure) AS cumul,
       ROUND(100 * SUM(h.emargements) OVER (ORDER BY h.heure)
             / (SELECT COUNT(*) FROM inscription WHERE id_election = 2 AND statut_electeur = 'VALIDEE'), 1) AS taux_cumule
FROM (SELECT HOUR(date_heure) AS heure, COUNT(*) AS emargements
      FROM emargement WHERE id_tour = 2 AND id_poste = 1
      GROUP BY HOUR(date_heure)) h
ORDER BY h.heure;

-- A7 - Preuve du secret du vote
-- Question : Prouver par le schema qu'aucune cle etrangere ne relie un bulletin a un electeur, une inscription ou un emargement.
SELECT column_name AS colonne_de_bulletin, referenced_table_name AS table_referencee
FROM information_schema.key_column_usage
WHERE table_schema = DATABASE() AND table_name = 'bulletin' AND referenced_table_name IS NOT NULL
ORDER BY referenced_table_name, column_name;
SELECT COUNT(*) AS liens_bulletin_vers_electeur
FROM information_schema.key_column_usage
WHERE table_schema = DATABASE() AND table_name = 'bulletin'
  AND referenced_table_name IN ('inscription', 'personne', 'emargement', 'compte');

-- A8 - Decision apres depouillement
-- Question : Pour chaque poste depouille, indiquer si un elu est designe, si un tour supplementaire est requis ou si la commission doit trancher.
SELECT e.titre AS election, t.num_tour, po.libelle AS poste,
       MAX(r.pourcentage) AS meilleur_score, ts.majorite_requise, ts.nb_tours_max,
       CASE WHEN SUM(r.est_elu) > 0 THEN 'Elu(e) designe(e)'
            WHEN t.num_tour < ts.nb_tours_max THEN 'Tour supplementaire requis'
            ELSE 'Sans elu : decision de la commission' END AS decision
FROM resultat r
JOIN tour t        ON t.id_tour = r.id_tour
JOIN election e    ON e.id_election = t.id_election
JOIN type_scrutin ts ON ts.id_type = e.id_type
JOIN poste po      ON po.id_poste = r.id_poste
GROUP BY e.id_election, e.titre, t.id_tour, t.num_tour, po.id_poste, po.libelle, ts.majorite_requise, ts.nb_tours_max
ORDER BY e.id_election, t.num_tour, poste;

-- A9 - Localisation des bureaux (CTE recursive)
-- Question : Reconstituer le chemin geographique complet (region > departement > commune > quartier) de chaque bureau de vote avec le nombre d'inscrits de l'election 2.
WITH RECURSIVE chemin AS (
  SELECT id_zone, nom, id_parent, CAST(nom AS CHAR(300)) AS chemin
  FROM zone_geographique WHERE id_parent IS NULL
  UNION ALL
  SELECT z.id_zone, z.nom, z.id_parent, CONCAT(c.chemin, ' > ', z.nom)
  FROM zone_geographique z JOIN chemin c ON c.id_zone = z.id_parent
)
SELECT cv.nom AS centre, bv.numero AS bureau, ch.chemin AS localisation, COUNT(i.id_inscription) AS inscrits
FROM chemin ch
JOIN centre_vote cv ON cv.id_zone = ch.id_zone
JOIN bureau_vote bv ON bv.id_centre = cv.id_centre
LEFT JOIN inscription i ON i.id_bureau = bv.id_bureau AND i.id_election = 2
GROUP BY cv.id_centre, cv.nom, bv.id_bureau, bv.numero, ch.chemin
ORDER BY cv.nom, bv.numero;

-- A10 - Comparaison inter-elections
-- Question : Comparer la participation moyenne des tours valides par election, avec un sous-total par organisation et un total general.
SELECT IFNULL(o.sigle, 'TOUTES') AS organisation, IFNULL(e.titre, '(toutes les elections)') AS election,
       COUNT(*) AS tours_valides, ROUND(AVG(p.taux_participation), 2) AS participation_moyenne
FROM v_participation_tour p
JOIN election e    ON e.id_election = p.id_election
JOIN organisation o ON o.id_org = e.id_org
WHERE p.statut_tour = 'VALIDE'
GROUP BY o.sigle, e.titre WITH ROLLUP;
