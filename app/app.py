"""ERP de gestion des elections (generique) - ISE 2 ENSAE, Groupe 10.

Interface d'administration/commission : la base de donnees (schema + triggers +
procedures) garantit la quasi-totalite des regles de gestion. Cette application
ne fait que presenter les formulaires et relayer les erreurs renvoyees par MySQL.
"""
import os
from datetime import datetime, date

import pymysql
from flask import Flask, flash, redirect, render_template, request, url_for

import db

app = Flask(__name__)
app.secret_key = os.environ.get("SECRET_KEY", "dev-secret-a-changer")


# ------------------------------------------------------------------ utilitaires
def db_error_message(exc):
    """Extrait le message lisible d'une erreur MySQL (SIGNAL ou contrainte)."""
    if isinstance(exc, pymysql.err.MySQLError) and len(exc.args) >= 2:
        return str(exc.args[1])
    return str(exc)


def dt_local(val, fallback=""):
    if not val:
        return fallback
    if isinstance(val, str):
        return val[:16]
    return val.strftime("%Y-%m-%dT%H:%M")


@app.template_filter("dt")
def fmt_dt(val):
    if not val:
        return "-"
    if isinstance(val, str):
        return val
    return val.strftime("%d/%m/%Y %H:%M")


@app.template_filter("d")
def fmt_d(val):
    if not val:
        return "-"
    if isinstance(val, str):
        return val
    return val.strftime("%d/%m/%Y")


STATUTS_BADGE = {
    "BROUILLON": "secondary", "CANDIDATURES_OUVERTES": "info", "CANDIDATURES_CLOSES": "info",
    "SCRUTIN_OUVERT": "primary", "SCRUTIN_CLOS": "primary", "RESULTATS_PROCLAMES": "success",
    "ARCHIVEE": "dark", "ANNULEE": "danger",
    "PLANIFIE": "secondary", "OUVERT": "primary", "CLOS": "info", "VALIDE": "success", "NON_VALIDE": "danger",
    "DEPOSEE": "secondary", "VALIDEE": "success", "REJETEE": "danger", "RETIREE": "dark",
    "EN_ATTENTE": "secondary", "ACCEPTE": "success", "REJETE": "danger",
    "BROUILLON_PV": "secondary", "SIGNE": "success", "ARCHIVE": "dark",
}


@app.template_filter("badge")
def fmt_badge(statut):
    return STATUTS_BADGE.get(statut, "secondary")


@app.errorhandler(pymysql.err.OperationalError)
def erreur_base(_e):
    return render_template("erreur.html"), 503


# ------------------------------------------------------------------- dashboard
@app.route("/")
def accueil():
    orgs = db.query("SELECT COUNT(*) AS n FROM organisation", one=True)["n"]
    pers = db.query("SELECT COUNT(*) AS n FROM personne", one=True)["n"]
    elections = db.query(
        """SELECT e.id_election, e.titre, e.statut, o.nom AS org,
                  (SELECT COUNT(*) FROM tour t WHERE t.id_election = e.id_election) AS nb_tours
           FROM election e JOIN organisation o ON o.id_org = e.id_org
           ORDER BY e.date_creation DESC""")
    return render_template("accueil.html", orgs=orgs, pers=pers, elections=elections)


# ---------------------------------------------------------------- organisations
@app.route("/organisations", methods=["GET", "POST"])
def organisations():
    if request.method == "POST":
        nom = request.form.get("nom", "").strip()
        sigle = request.form.get("sigle", "").strip() or None
        type_org = request.form.get("type_org")
        if not nom:
            flash("Le nom est obligatoire.", "danger")
        else:
            try:
                db.execute(
                    "INSERT INTO organisation (nom, sigle, type_org, adresse, email) VALUES (%s,%s,%s,%s,%s)",
                    (nom, sigle, type_org, request.form.get("adresse") or None, request.form.get("email") or None))
                flash("Organisation creee.", "success")
            except pymysql.err.MySQLError as e:
                flash(db_error_message(e), "danger")
        return redirect(url_for("organisations"))
    rows = db.query(
        """SELECT o.*, (SELECT COUNT(*) FROM poste p WHERE p.id_org=o.id_org) AS nb_postes,
                  (SELECT COUNT(*) FROM college c WHERE c.id_org=o.id_org) AS nb_colleges,
                  (SELECT COUNT(*) FROM election e WHERE e.id_org=o.id_org) AS nb_elections
           FROM organisation o ORDER BY o.nom""")
    return render_template("organisations.html", rows=rows,
                           types=["ECOLE", "UNIVERSITE", "ASSOCIATION", "ENTREPRISE",
                                  "ORDRE_PROFESSIONNEL", "ADMINISTRATION", "AUTRE"])


@app.route("/organisations/<int:id_org>")
def organisation_detail(id_org):
    org = db.query("SELECT * FROM organisation WHERE id_org=%s", (id_org,), one=True)
    if not org:
        flash("Organisation introuvable.", "danger")
        return redirect(url_for("organisations"))
    postes = db.query("SELECT * FROM poste WHERE id_org=%s ORDER BY libelle", (id_org,))
    colleges = db.query("SELECT * FROM college WHERE id_org=%s ORDER BY libelle", (id_org,))
    return render_template("organisation_detail.html", org=org, postes=postes, colleges=colleges)


@app.route("/organisations/<int:id_org>/poste", methods=["POST"])
def poste_ajouter(id_org):
    try:
        db.execute(
            "INSERT INTO poste (id_org, code, libelle, description, duree_mandat_mois) VALUES (%s,%s,%s,%s,%s)",
            (id_org, request.form.get("code"), request.form.get("libelle"),
             request.form.get("description") or None, request.form.get("duree_mandat_mois") or 12))
        flash("Poste ajoute.", "success")
    except pymysql.err.MySQLError as e:
        flash(db_error_message(e), "danger")
    return redirect(url_for("organisation_detail", id_org=id_org))


@app.route("/organisations/<int:id_org>/college", methods=["POST"])
def college_ajouter(id_org):
    try:
        db.execute(
            "INSERT INTO college (id_org, libelle, critere_eligibilite) VALUES (%s,%s,%s)",
            (id_org, request.form.get("libelle"), request.form.get("critere_eligibilite") or None))
        flash("College ajoute.", "success")
    except pymysql.err.MySQLError as e:
        flash(db_error_message(e), "danger")
    return redirect(url_for("organisation_detail", id_org=id_org))


# ------------------------------------------------------------------- personnes
@app.route("/personnes", methods=["GET", "POST"])
def personnes():
    if request.method == "POST":
        try:
            db.execute(
                """INSERT INTO personne (matricule, nom, prenom, sexe, date_naissance, email, telephone)
                   VALUES (%s,%s,%s,%s,%s,%s,%s)""",
                (request.form.get("matricule"), request.form.get("nom"), request.form.get("prenom"),
                 request.form.get("sexe") or None, request.form.get("date_naissance") or None,
                 request.form.get("email") or None, request.form.get("telephone") or None))
            flash("Personne ajoutee.", "success")
        except pymysql.err.MySQLError as e:
            flash(db_error_message(e), "danger")
        return redirect(url_for("personnes"))
    rows = db.query(
        """SELECT p.*, GROUP_CONCAT(DISTINCT c.libelle SEPARATOR ', ') AS colleges
           FROM personne p
           LEFT JOIN appartenir a ON a.id_personne = p.id_personne
                 AND a.date_debut <= CURDATE() AND (a.date_fin IS NULL OR a.date_fin >= CURDATE())
           LEFT JOIN college c ON c.id_college = a.id_college
           GROUP BY p.id_personne ORDER BY p.nom, p.prenom""")
    colleges = db.query("SELECT c.id_college, c.libelle, o.nom AS org FROM college c JOIN organisation o ON o.id_org=c.id_org ORDER BY o.nom, c.libelle")
    return render_template("personnes.html", rows=rows, colleges=colleges, today=date.today().isoformat())


@app.route("/personnes/<int:id_personne>/appartenir", methods=["POST"])
def personne_appartenir(id_personne):
    try:
        db.execute(
            "INSERT INTO appartenir (id_personne, id_college, date_debut, date_fin) VALUES (%s,%s,%s,%s)",
            (id_personne, request.form.get("id_college"), request.form.get("date_debut"),
             request.form.get("date_fin") or None))
        flash("Rattachement au college enregistre.", "success")
    except pymysql.err.MySQLError as e:
        flash(db_error_message(e), "danger")
    return redirect(url_for("personnes"))


# -------------------------------------------------------------------- elections
@app.route("/elections", methods=["GET", "POST"])
def elections():
    orgs = db.query("SELECT id_org, nom FROM organisation ORDER BY nom")
    types = db.query("SELECT id_type, libelle FROM type_scrutin ORDER BY libelle")
    if request.method == "POST":
        try:
            db.execute(
                """INSERT INTO election (id_org, id_type, titre, description, date_debut_cand, date_fin_cand,
                                         date_ouverture, date_cloture, quorum)
                   VALUES (%s,%s,%s,%s,%s,%s,%s,%s,%s)""",
                (request.form.get("id_org"), request.form.get("id_type"), request.form.get("titre"),
                 request.form.get("description") or None, request.form.get("date_debut_cand"),
                 request.form.get("date_fin_cand"), request.form.get("date_ouverture"),
                 request.form.get("date_cloture"), request.form.get("quorum") or 0))
            flash("Election creee (statut BROUILLON).", "success")
        except pymysql.err.MySQLError as e:
            flash(db_error_message(e), "danger")
        return redirect(url_for("elections"))
    rows = db.query(
        """SELECT e.*, o.nom AS org, ts.libelle AS type_scrutin
           FROM election e JOIN organisation o ON o.id_org=e.id_org
           JOIN type_scrutin ts ON ts.id_type = e.id_type
           ORDER BY e.date_creation DESC""")
    return render_template("elections.html", rows=rows, orgs=orgs, types=types)


TRANSITIONS_ELECTION = {
    "BROUILLON": ["CANDIDATURES_OUVERTES", "ANNULEE"],
    "CANDIDATURES_OUVERTES": ["CANDIDATURES_CLOSES", "ANNULEE"],
    "CANDIDATURES_CLOSES": ["SCRUTIN_OUVERT", "ANNULEE"],
    "SCRUTIN_OUVERT": ["SCRUTIN_CLOS", "ANNULEE"],
    "SCRUTIN_CLOS": ["RESULTATS_PROCLAMES", "ANNULEE"],
    "RESULTATS_PROCLAMES": ["ARCHIVEE", "SCRUTIN_CLOS"],
    "ARCHIVEE": [],
    "ANNULEE": [],
}


@app.route("/elections/<int:id_election>")
def election_detail(id_election):
    e = db.query(
        """SELECT e.*, o.nom AS org, o.id_org, ts.libelle AS type_scrutin
           FROM election e JOIN organisation o ON o.id_org=e.id_org
           JOIN type_scrutin ts ON ts.id_type=e.id_type WHERE e.id_election=%s""",
        (id_election,), one=True)
    if not e:
        flash("Election introuvable.", "danger")
        return redirect(url_for("elections"))
    postes_org = db.query("SELECT * FROM poste WHERE id_org=%s ORDER BY libelle", (e["id_org"],))
    colleges_org = db.query("SELECT * FROM college WHERE id_org=%s ORDER BY libelle", (e["id_org"],))
    personnes_org = db.query(
        """SELECT DISTINCT p.id_personne, p.nom, p.prenom FROM personne p
           JOIN appartenir a ON a.id_personne=p.id_personne
           JOIN college c ON c.id_college=a.id_college WHERE c.id_org=%s ORDER BY p.nom""", (e["id_org"],))
    ouvrir = db.query(
        """SELECT o.*, po.libelle FROM ouvrir o JOIN poste po ON po.id_poste=o.id_poste
           WHERE o.id_election=%s ORDER BY po.libelle""", (id_election,))
    concerner = db.query(
        """SELECT c.*, col.libelle FROM concerner c JOIN college col ON col.id_college=c.id_college
           WHERE c.id_election=%s ORDER BY col.libelle""", (id_election,))
    parametres = db.query("SELECT * FROM parametre WHERE id_election=%s ORDER BY cle", (id_election,))
    commission = db.query(
        """SELECT s.*, p.nom, p.prenom FROM superviser s JOIN personne p ON p.id_personne=s.id_personne
           WHERE s.id_election=%s ORDER BY s.role_commission""", (id_election,))
    candidatures = db.query(
        """SELECT c.*, p.nom, p.prenom, po.libelle AS poste
           FROM candidature c JOIN personne p ON p.id_personne=c.id_personne
           JOIN poste po ON po.id_poste=c.id_poste
           WHERE c.id_election=%s ORDER BY po.libelle, p.nom""", (id_election,))
    inscriptions = db.query(
        """SELECT i.*, p.nom, p.prenom FROM inscription i JOIN personne p ON p.id_personne=i.id_personne
           WHERE i.id_election=%s ORDER BY i.statut_electeur, p.nom""", (id_election,))
    tours = db.query("SELECT * FROM tour WHERE id_election=%s ORDER BY num_tour", (id_election,))
    recours = db.query(
        """SELECT r.*, p.nom, p.prenom FROM recours r JOIN personne p ON p.id_personne=r.id_personne
           WHERE r.id_election=%s ORDER BY r.date_depot DESC""", (id_election,))
    transitions = TRANSITIONS_ELECTION.get(e["statut"], [])
    return render_template(
        "election_detail.html", e=e, postes_org=postes_org, colleges_org=colleges_org,
        personnes_org=personnes_org, ouvrir=ouvrir, concerner=concerner, parametres=parametres,
        commission=commission, candidatures=candidatures, inscriptions=inscriptions, tours=tours,
        recours=recours, transitions=transitions, aujourdhui=date.today().isoformat())


@app.route("/elections/<int:id_election>/statut", methods=["POST"])
def election_statut(id_election):
    try:
        db.execute("UPDATE election SET statut=%s WHERE id_election=%s",
                   (request.form.get("statut"), id_election))
        flash("Statut de l'election mis a jour.", "success")
    except pymysql.err.MySQLError as e:
        flash(db_error_message(e), "danger")
    return redirect(url_for("election_detail", id_election=id_election))


@app.route("/elections/<int:id_election>/ouvrir", methods=["POST"])
def election_ouvrir_poste(id_election):
    try:
        db.execute("INSERT INTO ouvrir (id_election, id_poste, id_org, nb_sieges) VALUES (%s,%s,(SELECT id_org FROM election WHERE id_election=%s),%s)",
                   (id_election, request.form.get("id_poste"), id_election, request.form.get("nb_sieges") or 1))
        flash("Poste ouvert pour cette election.", "success")
    except pymysql.err.MySQLError as e:
        flash(db_error_message(e), "danger")
    return redirect(url_for("election_detail", id_election=id_election))


@app.route("/elections/<int:id_election>/concerner", methods=["POST"])
def election_concerner(id_election):
    try:
        db.execute("INSERT INTO concerner (id_election, id_college, id_org) VALUES (%s,%s,(SELECT id_org FROM election WHERE id_election=%s))",
                   (id_election, request.form.get("id_college"), id_election))
        flash("College concerne ajoute.", "success")
    except pymysql.err.MySQLError as e:
        flash(db_error_message(e), "danger")
    return redirect(url_for("election_detail", id_election=id_election))


@app.route("/elections/<int:id_election>/parametre", methods=["POST"])
def election_parametre(id_election):
    cle, valeur = request.form.get("cle"), request.form.get("valeur")
    try:
        db.execute(
            """INSERT INTO parametre (id_election, cle, valeur, description) VALUES (%s,%s,%s,%s)
               ON DUPLICATE KEY UPDATE valeur=VALUES(valeur)""",
            (id_election, cle, valeur, request.form.get("description") or None))
        flash("Parametre enregistre.", "success")
    except pymysql.err.MySQLError as e:
        flash(db_error_message(e), "danger")
    return redirect(url_for("election_detail", id_election=id_election))


@app.route("/elections/<int:id_election>/commission", methods=["POST"])
def election_commission(id_election):
    try:
        db.execute("INSERT INTO superviser (id_election, id_personne, role_commission) VALUES (%s,%s,%s)",
                   (id_election, request.form.get("id_personne"), request.form.get("role_commission")))
        flash("Membre ajoute a la commission.", "success")
    except pymysql.err.MySQLError as e:
        flash(db_error_message(e), "danger")
    return redirect(url_for("election_detail", id_election=id_election))


@app.route("/elections/<int:id_election>/candidature", methods=["POST"])
def candidature_ajouter(id_election):
    try:
        db.execute(
            """INSERT INTO candidature (id_election, id_poste, id_personne, programme, slogan)
               VALUES (%s,%s,%s,%s,%s)""",
            (id_election, request.form.get("id_poste"), request.form.get("id_personne"),
             request.form.get("programme") or None, request.form.get("slogan") or None))
        flash("Candidature deposee.", "success")
    except pymysql.err.MySQLError as e:
        flash(db_error_message(e), "danger")
    return redirect(url_for("election_detail", id_election=id_election))


@app.route("/candidatures/<int:id_candidature>/statut", methods=["POST"])
def candidature_statut(id_candidature):
    id_election = request.form.get("id_election")
    statut = request.form.get("statut")
    motif = request.form.get("motif_rejet") or None
    try:
        db.execute("UPDATE candidature SET statut=%s, motif_rejet=%s WHERE id_candidature=%s",
                   (statut, motif, id_candidature))
        flash("Statut de la candidature mis a jour.", "success")
    except pymysql.err.MySQLError as e:
        flash(db_error_message(e), "danger")
    return redirect(url_for("election_detail", id_election=id_election))


@app.route("/elections/<int:id_election>/inscription", methods=["POST"])
def inscription_ajouter(id_election):
    try:
        db.execute(
            """INSERT INTO inscription (id_election, id_personne, numero_electeur) VALUES (%s,%s,%s)""",
            (id_election, request.form.get("id_personne"), request.form.get("numero_electeur")))
        flash("Inscription ajoutee (en attente de validation).", "success")
    except pymysql.err.MySQLError as e:
        flash(db_error_message(e), "danger")
    return redirect(url_for("election_detail", id_election=id_election))


@app.route("/inscriptions/<int:id_inscription>/statut", methods=["POST"])
def inscription_statut(id_inscription):
    id_election = request.form.get("id_election")
    statut = request.form.get("statut")
    motif = request.form.get("motif") or None
    try:
        db.execute("UPDATE inscription SET statut_electeur=%s, motif=%s WHERE id_inscription=%s",
                   (statut, motif, id_inscription))
        flash("Statut de l'inscription mis a jour.", "success")
    except pymysql.err.MySQLError as e:
        flash(db_error_message(e), "danger")
    return redirect(url_for("election_detail", id_election=id_election))


@app.route("/elections/<int:id_election>/tour", methods=["POST"])
def tour_ajouter(id_election):
    try:
        db.execute(
            "INSERT INTO tour (id_election, num_tour, date_debut, date_fin) VALUES (%s,%s,%s,%s)",
            (id_election, request.form.get("num_tour"), request.form.get("date_debut"), request.form.get("date_fin")))
        flash("Tour cree.", "success")
    except pymysql.err.MySQLError as e:
        flash(db_error_message(e), "danger")
    return redirect(url_for("election_detail", id_election=id_election))


@app.route("/elections/<int:id_election>/recours", methods=["POST"])
def recours_ajouter(id_election):
    try:
        db.execute("INSERT INTO recours (id_election, id_personne, objet) VALUES (%s,%s,%s)",
                   (id_election, request.form.get("id_personne"), request.form.get("objet")))
        flash("Recours depose.", "success")
    except pymysql.err.MySQLError as e:
        flash(db_error_message(e), "danger")
    return redirect(url_for("election_detail", id_election=id_election))


@app.route("/recours/<int:id_recours>/decision", methods=["POST"])
def recours_decision(id_recours):
    id_election = request.form.get("id_election")
    try:
        db.execute(
            "UPDATE recours SET decision=%s, date_decision=NOW(), motif_decision=%s WHERE id_recours=%s",
            (request.form.get("decision"), request.form.get("motif_decision"), id_recours))
        flash("Decision enregistree.", "success")
    except pymysql.err.MySQLError as e:
        flash(db_error_message(e), "danger")
    return redirect(url_for("election_detail", id_election=id_election))


@app.route("/elections/<int:id_election>/proclamer", methods=["POST"])
def election_proclamer(id_election):
    try:
        db.call_proc("sp_proclamer_resultats", (id_election, datetime.now().strftime("%Y-%m-%d %H:%M:%S")))
        flash("Resultats proclames.", "success")
    except pymysql.err.MySQLError as e:
        flash(db_error_message(e), "danger")
    return redirect(url_for("election_detail", id_election=id_election))


# ------------------------------------------------------------------------ tour
@app.route("/tours/<int:id_tour>")
def tour_detail(id_tour):
    t = db.query(
        """SELECT t.*, e.titre AS election, e.id_org FROM tour t JOIN election e ON e.id_election=t.id_election
           WHERE t.id_tour=%s""", (id_tour,), one=True)
    if not t:
        flash("Tour introuvable.", "danger")
        return redirect(url_for("elections"))
    postes_ouverts = db.query(
        """SELECT o.id_poste, po.libelle FROM ouvrir o JOIN poste po ON po.id_poste=o.id_poste
           WHERE o.id_election=%s ORDER BY po.libelle""", (t["id_election"],))
    electeurs = db.query(
        """SELECT i.id_inscription, i.numero_electeur, p.nom, p.prenom
           FROM inscription i JOIN personne p ON p.id_personne=i.id_personne
           WHERE i.id_election=%s AND i.statut_electeur='VALIDEE'
           ORDER BY p.nom""", (t["id_election"],))
    candidatures_validees = db.query(
        """SELECT c.id_candidature, c.id_poste, p.nom, p.prenom
           FROM candidature c JOIN personne p ON p.id_personne=c.id_personne
           WHERE c.id_election=%s AND c.statut='VALIDEE' ORDER BY p.nom""", (t["id_election"],))
    bureaux = db.query(
        """SELECT b.id_bureau, b.numero, cv.nom AS centre FROM bureau_vote b JOIN centre_vote cv ON cv.id_centre=b.id_centre
           ORDER BY cv.nom, b.numero""")
    resultats = db.query(
        """SELECT r.*, po.libelle AS poste, p.nom, p.prenom
           FROM resultat r JOIN poste po ON po.id_poste=r.id_poste
           JOIN candidature c ON c.id_candidature=r.id_candidature JOIN personne p ON p.id_personne=c.id_personne
           WHERE r.id_tour=%s ORDER BY po.libelle, r.rang""", (id_tour,))
    pv = db.query("SELECT * FROM proces_verbal WHERE id_tour=%s", (id_tour,), one=True)
    signatures = []
    commission = db.query(
        """SELECT s.id_personne, p.nom, p.prenom FROM superviser s JOIN personne p ON p.id_personne=s.id_personne
           WHERE s.id_election=%s""", (t["id_election"],))
    if pv:
        signatures = db.query(
            """SELECT sg.*, p.nom, p.prenom FROM signer sg JOIN personne p ON p.id_personne=sg.id_personne
               WHERE sg.id_pv=%s""", (pv["id_pv"],))
    participation = db.query(
        """SELECT (SELECT COUNT(*) FROM inscription WHERE id_election=%s AND statut_electeur='VALIDEE') AS inscrits,
                  (SELECT COUNT(DISTINCT id_inscription) FROM emargement WHERE id_tour=%s) AS votants""",
        (t["id_election"], id_tour), one=True)
    return render_template(
        "tour_detail.html", t=t, postes_ouverts=postes_ouverts, electeurs=electeurs,
        candidatures_validees=candidatures_validees, bureaux=bureaux, resultats=resultats,
        pv=pv, signatures=signatures, commission=commission, participation=participation,
        aujourdhui=datetime.now().strftime("%Y-%m-%dT%H:%M"))


@app.route("/tours/<int:id_tour>/statut", methods=["POST"])
def tour_statut(id_tour):
    try:
        db.execute("UPDATE tour SET statut=%s WHERE id_tour=%s", (request.form.get("statut"), id_tour))
        flash("Statut du tour mis a jour.", "success")
    except pymysql.err.MySQLError as e:
        flash(db_error_message(e), "danger")
    return redirect(url_for("tour_detail", id_tour=id_tour))


@app.route("/tours/<int:id_tour>/voter", methods=["POST"])
def tour_voter(id_tour):
    type_bulletin = request.form.get("type_bulletin")
    id_candidature = request.form.get("id_candidature") or None
    if type_bulletin != "VALIDE":
        id_candidature = None
    try:
        db.call_proc("sp_voter", (
            id_tour, request.form.get("id_poste"), request.form.get("id_inscription"),
            request.form.get("canal"), type_bulletin, id_candidature,
            request.form.get("id_bureau") or None, None))
        flash("Vote enregistre (emargement + bulletin).", "success")
    except pymysql.err.MySQLError as e:
        flash(db_error_message(e), "danger")
    return redirect(url_for("tour_detail", id_tour=id_tour))


@app.route("/tours/<int:id_tour>/depouiller", methods=["POST"])
def tour_depouiller(id_tour):
    try:
        db.call_proc("sp_calculer_resultats", (id_tour,))
        flash("Depouillement effectue.", "success")
    except pymysql.err.MySQLError as e:
        flash(db_error_message(e), "danger")
    return redirect(url_for("tour_detail", id_tour=id_tour))


@app.route("/tours/<int:id_tour>/generer_pv", methods=["POST"])
def tour_generer_pv(id_tour):
    try:
        db.call_proc("sp_generer_pv", (id_tour,))
        flash("Proces-verbal genere.", "success")
    except pymysql.err.MySQLError as e:
        flash(db_error_message(e), "danger")
    return redirect(url_for("tour_detail", id_tour=id_tour))


@app.route("/pv/<int:id_pv>/signer", methods=["POST"])
def pv_signer(id_pv):
    id_tour = request.form.get("id_tour")
    try:
        db.execute("INSERT INTO signer (id_pv, id_personne) VALUES (%s,%s)",
                   (id_pv, request.form.get("id_personne")))
        flash("Signature enregistree.", "success")
    except pymysql.err.MySQLError as e:
        flash(db_error_message(e), "danger")
    return redirect(url_for("tour_detail", id_tour=id_tour))


@app.route("/pv/<int:id_pv>/statut", methods=["POST"])
def pv_statut(id_pv):
    id_tour = request.form.get("id_tour")
    try:
        db.execute("UPDATE proces_verbal SET statut=%s WHERE id_pv=%s", (request.form.get("statut"), id_pv))
        flash("Statut du PV mis a jour.", "success")
    except pymysql.err.MySQLError as e:
        flash(db_error_message(e), "danger")
    return redirect(url_for("tour_detail", id_tour=id_tour))


# ------------------------------------------------------------------- vues publiques
@app.route("/vues")
def vues_publiques():
    candidats = db.query("SELECT * FROM v_candidats_publics ORDER BY election, poste, numero_ordre")
    resultats = db.query("SELECT * FROM v_resultats_publics ORDER BY election, num_tour, poste, rang")
    elus = db.query("SELECT * FROM v_elus ORDER BY election, poste")
    participation = db.query("SELECT * FROM v_participation_tour ORDER BY election, num_tour")
    audit = db.query("SELECT * FROM v_audit_integrite ORDER BY id_log DESC LIMIT 100")
    nb_anomalies = sum(1 for a in audit if a["ligne_integre"] == 0)
    return render_template("vues.html", candidats=candidats, resultats=resultats, elus=elus,
                           participation=participation, audit=audit, nb_anomalies=nb_anomalies)


if __name__ == "__main__":
    app.run(debug=True)
