# Online Shop Database (PostgreSQL + pgAdmin + Streamlit)

A PostgreSQL database for a small online shop, running in Docker with pgAdmin
and a Streamlit app (dashboard, orders, order management).
The database `onlineshop` starts empty; all tables, data and queries are created
with the SQL files in `sql/`, written and run in VS Code.

```
onlineshop-docker/
├── .env.example                template for .env (copy it; .env is never committed)
├── .gitignore                  keeps .env and caches out of Git
├── docker-compose.yml          PostgreSQL 18 + pgAdmin 4 + Streamlit
├── sql/
│   ├── 01_schema.sql           creates the tables, keys and constraints
│   ├── 02_seed.sql             inserts the sample data
│   ├── 03_queries.sql          practice and presentation queries
│   ├── 04_constraint_tests.sql statements that must fail (tests the constraints)
│   ├── 05_index_experiment.sql EXPLAIN ANALYZE with/without index (changes nothing)
│   ├── 06_fix_gaps_simple.sql  optional triggers: stock, payments, items, category loops
│   └── 07_test_fixes.sql       tests for 06 (all inside BEGIN ... ROLLBACK)
├── streamlit/
│   ├── app.py                  the web app (user interface only)
│   ├── db.py                   all SQL and database functions
│   ├── requirements.txt
│   └── Dockerfile
├── er-diagram.md               ER diagram (Mermaid code)
├── er-diagram.png              ER diagram of the data model
└── README.md                   this file
```

## Start with Docker

Copy `.env.example` to `.env` and fill in your passwords (Windows: `copy .env.example .env`).
If the database already exists, `POSTGRES_PASSWORD` must be the password it was created with.
Then run:

```bash
docker compose config --quiet   # prints nothing if the setup is OK
docker compose up -d --build
docker compose ps               # all containers: Up, onlineshop-db: (healthy)
```

| What | Where |
| --- | --- |
| Streamlit app | http://localhost:8501 |
| pgAdmin | http://localhost:5050 (login: admin@example.com / your pgAdmin password) |
| Database from VS Code / your computer | localhost:5434, user postgres, database onlineshop |
| Database from pgAdmin | host db, port 5432 |

Stop: `docker compose stop` · App logs: `docker compose logs -f streamlit` · Reset everything (deletes all data!): `docker compose down -v`, then `docker compose up -d --build`.

## Create the tables and data

Connect VS Code (extension **PostgreSQL** by Microsoft) to `localhost:5434`, then run the files in order:

```bash
01_schema.sql            # 1. create the tables
02_seed.sql              # 2. fill them with data
03_queries.sql           # 3. run the queries
04_constraint_tests.sql  # 4. every statement should return an ERROR (run one by one)
05_index_experiment.sql  # 5. run as a whole; changes nothing
06_fix_gaps_simple.sql   # 6. optional: triggers for the known gaps
07_test_fixes.sql        # 7. tests for 06
```

To start over, drop your tables (or reset the containers) and run `01` and `02` again.
