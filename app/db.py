"""Connexion MySQL : parametres lus depuis l'environnement (+ .env en local)."""
import os
import pymysql
from pymysql.cursors import DictCursor


def _charger_env_local():
    chemin = os.path.join(os.path.dirname(__file__), ".env")
    if not os.path.exists(chemin):
        return
    with open(chemin, encoding="utf-8") as f:
        for ligne in f:
            ligne = ligne.strip()
            if ligne and not ligne.startswith("#") and "=" in ligne:
                cle, val = ligne.split("=", 1)
                os.environ.setdefault(cle.strip(), val.strip())


_charger_env_local()


def get_connection():
    return pymysql.connect(
        host=os.environ.get("DB_HOST", "localhost"),
        port=int(os.environ.get("DB_PORT", "3306")),
        database=os.environ.get("DB_NAME", "erp_elections"),
        user=os.environ.get("DB_USER", "root"),
        password=os.environ.get("DB_PASSWORD", ""),
        charset="utf8mb4",
        cursorclass=DictCursor,
        autocommit=True,
        connect_timeout=10,
    )


def query(sql, params=(), one=False):
    conn = get_connection()
    try:
        with conn.cursor() as cur:
            cur.execute(sql, params)
            rows = cur.fetchall()
        return (rows[0] if rows else None) if one else rows
    finally:
        conn.close()


def execute(sql, params=()):
    conn = get_connection()
    try:
        with conn.cursor() as cur:
            n = cur.execute(sql, params)
        return n
    finally:
        conn.close()


def call_proc(nom, params=()):
    """Appelle une procedure stockee (CALL ...), sans lire de jeu de resultat."""
    conn = get_connection()
    try:
        with conn.cursor() as cur:
            marks = ",".join(["%s"] * len(params))
            cur.execute(f"CALL {nom}({marks})", params)
            try:
                while cur.nextset():
                    pass
            except Exception:
                pass
    finally:
        conn.close()
