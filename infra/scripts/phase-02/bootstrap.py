from pathlib import Path

import psycopg
from psycopg import sql


def lambda_handler(event, context):
    migration = Path(__file__).with_name("001_bus_stops.sql").read_text(encoding="utf-8")
    with psycopg.connect(event["admin_url"]) as conn:
        conn.execute(migration)
        for role, privileges in (
            ("mapping_import", "INSERT, UPDATE, SELECT"),
            ("mapping_lookup", "SELECT"),
        ):
            exists = conn.execute("SELECT 1 FROM pg_roles WHERE rolname = %s", (role,)).fetchone()
            operation = sql.SQL("ALTER ROLE" if exists else "CREATE ROLE")
            conn.execute(
                sql.SQL("{} {} LOGIN PASSWORD {}").format(
                    operation, sql.Identifier(role), sql.Literal(event[role])
                )
            )
            conn.execute(sql.SQL("GRANT USAGE ON SCHEMA public TO {}").format(sql.Identifier(role)))
            conn.execute(
                sql.SQL("GRANT {} ON TABLE public.bus_stops TO {}").format(
                    sql.SQL(privileges), sql.Identifier(role)
                )
            )
        version = conn.execute("SELECT postgis_lib_version()").fetchone()[0]
        index_exists = conn.execute(
            "SELECT to_regclass('public.bus_stops_location_gist') IS NOT NULL"
        ).fetchone()[0]
        return {"postgis": version, "gist_index": index_exists}
