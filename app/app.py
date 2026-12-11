"""Tier 2 of a three-tier app: Flask between the browser (tier 1) and PostgreSQL (tier 3).

The page counts its visits and keeps a guestbook, both stored in PostgreSQL, so a working page
proves that the app container reaches the database container.
"""
import os
import time
from contextlib import closing

from urllib.parse import urlparse

import psycopg2
from flask import Flask, redirect, render_template, request, url_for

app = Flask(__name__)

# Connection settings come from the environment, so the same image runs anywhere.
# Render gives one DATABASE_URL; the DB_* variables are kept for the local Docker setup of Module 1.
DATABASE_URL = os.environ.get("DATABASE_URL", "")
DB = {
    "host": os.environ.get("DB_HOST", "db"),
    "port": int(os.environ.get("DB_PORT", "5432")),
    "dbname": os.environ.get("DB_NAME", "appdb"),
    "user": os.environ.get("DB_USER", "appuser"),
    "password": os.environ.get("DB_PASSWORD", ""),
}
# Shown on the page: the database host only, never the password.
DB_HOST_SHOWN = urlparse(DATABASE_URL).hostname if DATABASE_URL else DB["host"]


def connect(retries=15, delay=2):
    """Connect to PostgreSQL, waiting while the database container is still starting.

    Callers use `with closing(connect()) as conn, conn`: the inner `with conn` commits the
    transaction, and `closing` closes the connection, which psycopg2's own `with` does not.
    """
    for attempt in range(1, retries + 1):
        try:
            if DATABASE_URL:
                return psycopg2.connect(DATABASE_URL, connect_timeout=3)
            return psycopg2.connect(connect_timeout=3, **DB)
        except psycopg2.OperationalError:
            if attempt == retries:
                raise
            time.sleep(delay)


def init_db():
    with closing(connect()) as conn, conn, conn.cursor() as cur:
        cur.execute("CREATE TABLE IF NOT EXISTS visits (id SERIAL PRIMARY KEY, at TIMESTAMPTZ DEFAULT now())")
        cur.execute(
            "CREATE TABLE IF NOT EXISTS messages ("
            "id SERIAL PRIMARY KEY, name VARCHAR(50) NOT NULL, text VARCHAR(280) NOT NULL, at TIMESTAMPTZ DEFAULT now())"
        )


@app.route("/")
def index():
    with closing(connect()) as conn, conn, conn.cursor() as cur:
        cur.execute("INSERT INTO visits DEFAULT VALUES")
        cur.execute("SELECT count(*) FROM visits")
        visits = cur.fetchone()[0]
        cur.execute("SELECT name, text, at FROM messages ORDER BY at DESC LIMIT 20")
        messages = cur.fetchall()
        cur.execute("SHOW server_version")
        pg_version = cur.fetchone()[0]
    return render_template(
        "index.html", visits=visits, messages=messages, pg_version=pg_version,
        db_host=DB_HOST_SHOWN, app_host=os.environ.get("HOSTNAME", "local"),
    )


@app.post("/messages")
def add_message():
    name = request.form.get("name", "").strip()[:50]
    text = request.form.get("text", "").strip()[:280]
    if name and text:
        with closing(connect()) as conn, conn, conn.cursor() as cur:
            cur.execute("INSERT INTO messages (name, text) VALUES (%s, %s)", (name, text))
    return redirect(url_for("index"))


@app.route("/health")
def health():
    """Liveness for Docker: the app is up and the database answers."""
    try:
        with closing(connect(retries=1)) as conn, conn, conn.cursor() as cur:
            cur.execute("SELECT 1")
        return {"status": "ok", "database": "reachable"}
    except psycopg2.Error as e:
        return {"status": "error", "database": str(e).strip()}, 503


init_db()

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=int(os.environ.get("PORT", "5000")))
