# 30. Database DevOps & State Management

## Overview

Databases are the hardest part of DevOps to automate because state is permanent, schema changes can be irreversible, and migrations must be coordinated with application deployments. The goal is to treat database changes with the same rigor as code changes.

---

## Schema Migrations

Schema migrations are versioned, incremental SQL scripts applied in order to evolve a database schema. They are committed to Git and applied as part of CI/CD.

### Flyway

Flyway is a migration tool that tracks which scripts have been applied using a `flyway_schema_history` table.

```
migrations/
  V1__create_orders_table.sql
  V2__add_customer_id_index.sql
  V3__add_status_column.sql
  R__create_reporting_view.sql    # Repeatable migration (re-runs if checksum changes)
```

```sql
-- V3__add_status_column.sql
ALTER TABLE orders ADD COLUMN status VARCHAR(20) NOT NULL DEFAULT 'pending';
CREATE INDEX idx_orders_status ON orders(status);
```

```bash
# Run pending migrations
flyway -url=jdbc:postgresql://localhost:5432/orders \
       -user=orders_user \
       -password=$DB_PASSWORD \
       migrate

# Check migration status
flyway info

# Validate checksums (detect if applied migrations were modified)
flyway validate

# Undo last migration (requires Flyway Teams)
flyway undo
```

### Flyway in CI/CD

```yaml
# GitHub Actions - run migrations before deploying the app
- name: Run database migrations
  run: |
    flyway \
      -url="${{ secrets.DATABASE_URL }}" \
      -user="${{ secrets.DB_USER }}" \
      -password="${{ secrets.DB_PASSWORD }}" \
      -locations=filesystem:./migrations \
      migrate
```

### Liquibase

Similar to Flyway but supports XML, YAML, JSON, and SQL changelog formats. More enterprise features (rollback, diff).

```yaml
# changelog.yaml
databaseChangeLog:
  - changeSet:
      id: 3
      author: jane.smith
      changes:
        - addColumn:
            tableName: orders
            columns:
              - column:
                  name: status
                  type: varchar(20)
                  constraints:
                    nullable: false
                  defaultValue: pending
      rollback:
        - dropColumn:
            tableName: orders
            columnName: status
```

---

## Zero-Downtime Migration Patterns

Schema changes must be backward compatible while old and new app versions run simultaneously during a rolling deployment.

### Expand-Contract Pattern (recommended)

Never change a column in one step. Use three deployment phases:

```
Phase 1 - Expand (add new, keep old):
  ALTER TABLE orders ADD COLUMN customer_ref VARCHAR(50);  -- new column, nullable

Phase 2 - Migrate (backfill + dual-write in app):
  UPDATE orders SET customer_ref = customer_id::text WHERE customer_ref IS NULL;
  -- App writes to BOTH old customer_id and new customer_ref

Phase 3 - Contract (remove old):
  ALTER TABLE orders DROP COLUMN customer_id;
  -- Only after all app instances use customer_ref
```

### Safe vs. Unsafe Operations

| Operation | Safe for zero-downtime | Notes |
|---|---|---|
| Add nullable column | Yes | Old code ignores it |
| Add column with default | Yes (Postgres 11+) | Older versions rewrite table |
| Add index | Yes (CONCURRENTLY) | `CREATE INDEX CONCURRENTLY` - doesn't lock |
| Add NOT NULL constraint | No | Locks table, fails if nulls exist |
| Rename column | No | Old app uses old name |
| Drop column | Only after app no longer uses it | Two-phase: ignore then drop |
| Change column type | No | Table rewrite + lock |

```sql
-- Safe index creation (no table lock)
CREATE INDEX CONCURRENTLY idx_orders_customer ON orders(customer_id);

-- Unsafe - locks the entire table
CREATE INDEX idx_orders_customer ON orders(customer_id);
```

---

## Azure Managed Databases

### Azure SQL / SQL Managed Instance

```hcl
resource "azurerm_mssql_server" "main" {
  name                         = "sql-orders-prod"
  resource_group_name          = azurerm_resource_group.main.name
  location                     = var.location
  version                      = "12.0"
  administrator_login          = "sqladmin"
  administrator_login_password = var.sql_admin_password

  identity { type = "SystemAssigned" }

  azuread_administrator {
    login_username = "dba-group@company.com"
    object_id      = var.dba_group_object_id
    azuread_authentication_only = true   # disable SQL auth, Entra only
  }
}

resource "azurerm_mssql_database" "orders" {
  name           = "orders"
  server_id      = azurerm_mssql_server.main.id
  sku_name       = "GP_Gen5_4"    # General Purpose, 4 vCores
  max_size_gb    = 256

  short_term_retention_policy {
    retention_days = 35    # point-in-time restore window
  }

  long_term_retention_policy {
    weekly_retention  = "P4W"   # keep weekly backups for 4 weeks
    monthly_retention = "P12M"  # keep monthly backups for 12 months
  }
}
```

### Connection Pooling

Raw database connections are expensive. Always use a connection pool between application and database.

```python
# SQLAlchemy connection pool (Python)
from sqlalchemy import create_engine

engine = create_engine(
    "postgresql+psycopg2://user:pass@db:5432/orders",
    pool_size=10,          # maintain 10 persistent connections
    max_overflow=20,       # allow up to 20 additional connections under load
    pool_timeout=30,       # wait up to 30s for a connection before error
    pool_recycle=1800,     # recycle connections every 30 min (avoids stale connections)
    pool_pre_ping=True,    # verify connection health before use
)
```

**PgBouncer** (for PostgreSQL): A dedicated connection pooler that sits between app and PostgreSQL. Supports transaction pooling - hundreds of app connections share a small pool of actual database connections.

```ini
# pgbouncer.ini
[databases]
orders = host=orders-db port=5432 dbname=orders

[pgbouncer]
pool_mode = transaction       # connection released after each transaction
max_client_conn = 1000        # up to 1000 app connections
default_pool_size = 25        # but only 25 real DB connections
```

### Read Replicas

```
Primary (read-write) ──async replication──> Replica 1 (read-only)
                                         └─> Replica 2 (read-only)

Application:
  Writes → Primary connection string
  Reads  → Replica connection string (or load-balanced across replicas)
```

```python
# Route reads to replica, writes to primary
write_engine = create_engine(os.environ["DATABASE_PRIMARY_URL"])
read_engine  = create_engine(os.environ["DATABASE_REPLICA_URL"])

def get_order(order_id: str):
    with read_engine.connect() as conn:     # read from replica
        return conn.execute(select(orders).where(orders.c.id == order_id)).one()

def create_order(data: dict):
    with write_engine.begin() as conn:      # write to primary
        conn.execute(insert(orders).values(**data))
```

---

## Persistent Volumes in Kubernetes

```yaml
# StorageClass - defines the type of storage
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: premium-ssd
provisioner: disk.csi.azure.com
parameters:
  skuName: Premium_LRS
reclaimPolicy: Retain          # keep disk when PVC is deleted
volumeBindingMode: WaitForFirstConsumer   # don't provision until pod is scheduled
allowVolumeExpansion: true

---
# PersistentVolumeClaim - request storage
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: postgres-data
  namespace: orders
spec:
  accessModes:
    - ReadWriteOnce     # only one pod can mount (suitable for databases)
  storageClassName: premium-ssd
  resources:
    requests:
      storage: 100Gi

---
# StatefulSet - for stateful workloads (databases, message brokers)
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: postgres
  namespace: orders
spec:
  serviceName: postgres-headless
  replicas: 1
  selector:
    matchLabels:
      app: postgres
  template:
    spec:
      containers:
        - name: postgres
          image: postgres:15
          env:
            - name: PGDATA
              value: /var/lib/postgresql/data/pgdata
          volumeMounts:
            - name: postgres-data
              mountPath: /var/lib/postgresql/data
  volumeClaimTemplates:
    - metadata:
        name: postgres-data
      spec:
        accessModes: ["ReadWriteOnce"]
        storageClassName: premium-ssd
        resources:
          requests:
            storage: 100Gi
```

---

## Common Interview Questions

<details>
<summary>How do you handle database migrations in a zero-downtime deployment?</summary>

Zero-downtime deployments require that database schema changes are backward compatible - the old application version must still work with the new schema while the deployment is in progress (rolling update means both versions run simultaneously).

**The expand-contract pattern:**

1. **Expand phase** (migration deployed before new app): Add new columns as nullable. Add new tables. Create indexes with CONCURRENTLY. Never remove or rename anything yet. Old app ignores new columns.

2. **Dual-write phase** (new app deployed): New app version writes to both old and new structures. Background job backfills existing rows into new format.

3. **Contract phase** (cleanup migration after all old app instances are gone): Drop old columns/tables. Add NOT NULL constraints now that all rows are populated.

**What NOT to do:**
- Rename a column in a single migration (old app breaks immediately)
- Add a NOT NULL column without a default (old app can't insert rows)
- Drop a column while old app is still reading it
- Run migrations and deployment as a single atomic step (if deploy fails after migration, rollback is hard)

Always run `EXPLAIN ANALYZE` on migration queries against production-sized data before deploying - a 10-second migration on dev might lock a production table for 10 minutes.
</details>

<details>
<summary>What is connection pooling and why does it matter for cloud applications?</summary>

Every database connection has overhead: a backend process on the database server (~5-10MB RAM), authentication, TCP handshake, TLS negotiation. Opening a new connection per request at scale (100 req/s = 100 new connections/s) exhausts the database's connection limit quickly (PostgreSQL defaults to 100 max connections).

Connection pooling maintains a pre-opened pool of database connections. Requests borrow a connection from the pool, use it, and return it. The pool size is much smaller than the number of concurrent requests.

**Three pooling modes (PgBouncer):**
- **Session pooling**: One connection per client session. Doesn't save much.
- **Transaction pooling**: Connection returned to pool at end of each transaction. Best for most apps - allows hundreds of clients to share dozens of DB connections.
- **Statement pooling**: Connection returned after each statement. Breaks transactions that span multiple statements.

**Cloud-specific issue**: Azure App Service and AKS pods auto-scale. If each pod maintains 10 connections and you scale to 100 pods, you have 1,000 connections - hitting database limits. PgBouncer or Azure SQL's built-in connection pooling is essential at scale.
</details>
