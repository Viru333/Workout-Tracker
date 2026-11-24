import psycopg2
from psycopg2.extensions import ISOLATION_LEVEL_AUTOCOMMIT

conn = psycopg2.connect(dbname='postgres', user='postgres', host='127.0.0.1', port=5432)
conn.set_isolation_level(ISOLATION_LEVEL_AUTOCOMMIT)
cur = conn.cursor()

cur.execute("SELECT 1 FROM pg_roles WHERE rolname='gymuser'")
if not cur.fetchone():
    cur.execute("CREATE ROLE gymuser WITH LOGIN PASSWORD 'gympassword' SUPERUSER")
    print("Created gymuser")
else:
    print("gymuser already exists")

for db_name in ['gymtracker', 'gymtracker_test']:
    cur.execute(f"SELECT 1 FROM pg_database WHERE datname='{db_name}'")
    if not cur.fetchone():
        cur.execute(f"CREATE DATABASE {db_name} OWNER gymuser")
        print(f"Created {db_name}")
    else:
        print(f"{db_name} already exists")

cur.close()
conn.close()
print("PostgreSQL databases and user ready!")
