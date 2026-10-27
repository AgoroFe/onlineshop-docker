# Online Shop Database (PostgreSQL + pgAdmin + VS Code)

A PostgreSQL database for a small online shop, running in Docker with pgAdmin.
The database `onlineshop` starts empty; all tables, data and queries are created
with the SQL files in `sql/`, written and run in VS Code.

```
onlineshop-docker/
├── docker-compose.yml          PostgreSQL 18 + pgAdmin 4 (the only setup file)
├── sql/
│   ├── 01_schema.sql           creates the tables, keys and constraints
│   ├── 02_seed.sql             inserts the sample data
│   ├── 03_queries.sql          queries on the data
│   └── 04_constraint_tests.sql statements that must fail (tests the constraints)
├── er-diagram.png              ER diagram of the data model
├── Testing.sql                 scratch file for test queries
└── README.md                   this file
```

## Start with Docker

Change the two passwords marked `<-- CHANGE` in `docker-compose.yml`, then run:

```bash
docker compose up -d
docker compose ps        # both containers: Up, onlineshop-db: (healthy)
```

| What | Where |
| --- | --- |
| pgAdmin | http://localhost:5050 (login: admin@example.com / your pgAdmin password) |
| Database from VS Code / your computer | localhost:5434, user postgres, database onlineshop |
| Database from pgAdmin | host db, port 5432 |

Stop: `docker compose stop` · Reset everything (deletes all data): `docker compose down -v`, then `docker compose up -d`.

## Create the tables and data

Connect VS Code (extension **PostgreSQL** by Microsoft) to `localhost:5434`, then run the files in order:

```bash
01_schema.sql            # 1. create the tables
02_seed.sql              # 2. fill them with data
03_queries.sql           # 3. run the queries
04_constraint_tests.sql  # 4. every statement should return an ERROR
```

To start over, drop your tables (or reset the containers) and run `01` and `02` again.
