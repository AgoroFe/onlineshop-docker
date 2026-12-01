"""
db.py  -  all database access for the Online Shop app (no Streamlit code here)

The app (app.py) only calls these functions. Every value from the user is passed
as a parameter (%(name)s), never pasted into the SQL text: this prevents SQL injection.

Connection settings come from environment variables, set by docker-compose.yml from .env:
    PGHOST, PGPORT, PGDATABASE, PGUSER, PGPASSWORD
"""
import os
from decimal import Decimal

import pandas as pd
import psycopg


# ---------------------------------------------------------------------
# Connection
# ---------------------------------------------------------------------
def get_connection() -> psycopg.Connection:
    """Open a new connection. Used with 'with', it commits on success
    and rolls back automatically if an exception happens (one transaction)."""
    return psycopg.connect(
        host=os.getenv("PGHOST", "db"),          # inside Docker the database is called "db"
        port=os.getenv("PGPORT", "5432"),
        dbname=os.getenv("PGDATABASE", "onlineshop"),
        user=os.getenv("PGUSER", "postgres"),
        password=os.environ["PGPASSWORD"],       # no default: must come from .env
        connect_timeout=5,
    )


def read(sql: str, params: dict | None = None) -> pd.DataFrame:
    """Run a SELECT and return the result as a table (DataFrame)."""
    with get_connection() as conn, conn.cursor() as cur:
        cur.execute(sql, params or {})
        columns = [col.name for col in cur.description]
        df = pd.DataFrame(cur.fetchall(), columns=columns)
    # NUMERIC columns arrive as Python Decimal; charts need real numbers
    for col in df.columns:
        if df[col].map(lambda v: isinstance(v, Decimal)).any():
            df[col] = df[col].astype(float)
    return df


# ---------------------------------------------------------------------
# READ queries (the SQL text is also shown in the app under "SQL used")
# ---------------------------------------------------------------------

# Shared building block: every sold line with its MAIN category.
# Self-join: a sub-category (Laptops) counts for its parent (Electronics).
SALES_CTE = """
WITH sales AS (
    SELECT o.order_id, o.order_date, o.status, o.customer_id,
           p.name AS product,
           oi.quantity,
           oi.quantity * oi.unit_price AS line_total,
           COALESCE(main.name, c.name) AS main_category
    FROM orders AS o
    JOIN order_items AS oi ON oi.order_id   = o.order_id
    JOIN products    AS p  ON p.product_id  = oi.product_id
    JOIN categories  AS c  ON c.category_id = p.category_id
    LEFT JOIN categories AS main ON main.category_id = c.parent_category_id
    WHERE o.order_date >= %(start)s AND o.order_date < %(end)s
      AND o.status = ANY(%(statuses)s)
      AND COALESCE(main.name, c.name) = ANY(%(categories)s)
)
"""

DATE_RANGE_SQL = """
SELECT MIN(order_date)::date AS first_day, MAX(order_date)::date AS last_day
FROM orders
"""

MAIN_CATEGORIES_SQL = """
SELECT name
FROM categories
WHERE parent_category_id IS NULL
ORDER BY name
"""

KPI_SQL = SALES_CTE + """
SELECT COALESCE(SUM(line_total) FILTER (WHERE status <> 'Cancelled'), 0) AS revenue,
       COUNT(DISTINCT order_id)                                         AS orders,
       COUNT(DISTINCT order_id) FILTER (WHERE status <> 'Cancelled')    AS valid_orders,
       COALESCE(SUM(quantity) FILTER (WHERE status <> 'Cancelled'), 0)  AS units
FROM sales
"""

MONTHLY_SQL = SALES_CTE + """
SELECT month, revenue,
       SUM(revenue) OVER (ORDER BY month) AS running_total
FROM (
    SELECT TO_CHAR(order_date, 'YYYY-MM') AS month,
           SUM(line_total)                AS revenue
    FROM sales
    WHERE status <> 'Cancelled'
    GROUP BY 1
) AS monthly
ORDER BY month
"""

CATEGORY_REVENUE_SQL = SALES_CTE + """
SELECT main_category, SUM(line_total) AS revenue
FROM sales
WHERE status <> 'Cancelled'
GROUP BY main_category
ORDER BY revenue DESC
"""

BEST_SELLERS_SQL = SALES_CTE + """
SELECT product, main_category,
       SUM(quantity)   AS units_sold,
       SUM(line_total) AS revenue
FROM sales
WHERE status <> 'Cancelled'
GROUP BY product, main_category
ORDER BY units_sold DESC, revenue DESC
LIMIT 10
"""

LOW_STOCK_SQL = """
SELECT p.name AS product, p.sku, p.stock_qty,
       CASE WHEN p.stock_qty = 0 THEN 'Sold out' ELSE 'Low' END AS stock_status
FROM products AS p
WHERE p.stock_qty <= %(limit)s
ORDER BY p.stock_qty, p.name
"""

# JOIN view with a text filter (customer name or email)
CUSTOMER_ORDERS_SQL = """
SELECT o.order_id,
       o.order_date::date                 AS order_date,
       c.first_name || ' ' || c.last_name AS customer,
       c.email,
       o.status,
       COUNT(oi.order_item_id)                       AS items,
       COALESCE(SUM(oi.quantity * oi.unit_price), 0) AS order_total
FROM customers AS c
JOIN orders AS o           ON o.customer_id = c.customer_id
LEFT JOIN order_items AS oi ON oi.order_id  = o.order_id
WHERE (c.first_name || ' ' || c.last_name) ILIKE %(pattern)s
   OR c.email ILIKE %(pattern)s
GROUP BY o.order_id, o.order_date, c.first_name, c.last_name, c.email, o.status
ORDER BY o.order_date DESC
"""

UNPAID_SQL = """
SELECT o.order_id,
       o.order_date::date                 AS order_date,
       o.status,
       c.first_name || ' ' || c.last_name AS customer,
       t.order_total,
       COALESCE(SUM(p.amount) FILTER (WHERE p.status = 'Completed'), 0) AS paid
FROM orders AS o
JOIN customers AS c ON c.customer_id = o.customer_id
JOIN (SELECT order_id, SUM(quantity * unit_price) AS order_total
      FROM order_items
      GROUP BY order_id) AS t ON t.order_id = o.order_id
LEFT JOIN payments AS p ON p.order_id = o.order_id
WHERE o.status <> 'Cancelled'
  AND o.order_date >= %(start)s AND o.order_date < %(end)s
GROUP BY o.order_id, o.order_date, o.status, c.first_name, c.last_name, t.order_total
HAVING t.order_total > COALESCE(SUM(p.amount) FILTER (WHERE p.status = 'Completed'), 0)
ORDER BY o.order_id
"""

ORDER_IDS_SQL = "SELECT order_id FROM orders ORDER BY order_id"

ORDER_HEAD_SQL = """
SELECT o.order_id, o.order_date, o.status, o.shipping_address,
       c.first_name || ' ' || c.last_name AS customer, c.email
FROM orders AS o
JOIN customers AS c ON c.customer_id = o.customer_id
WHERE o.order_id = %(order_id)s
"""

ORDER_ITEMS_SQL = """
SELECT p.name AS product, oi.quantity, oi.unit_price,
       oi.quantity * oi.unit_price AS line_total,
       p.price AS price_today
FROM order_items AS oi
JOIN products AS p ON p.product_id = oi.product_id
WHERE oi.order_id = %(order_id)s
ORDER BY p.name
"""

ORDER_PAYMENTS_SQL = """
SELECT payment_id, payment_date::date AS payment_date, payment_method, amount, status
FROM payments
WHERE order_id = %(order_id)s
ORDER BY payment_date, payment_id
"""


# ---------------------------------------------------------------------
# WRITE operations (each one runs in its own transaction)
# ---------------------------------------------------------------------
ORDER_STATUSES = ["Pending", "Shipped", "Delivered", "Cancelled"]
PAYMENT_METHODS = ["Credit Card", "PayPal", "Bank Transfer", "Invoice"]
PAYMENT_STATUSES = ["Pending", "Completed", "Refunded", "Failed"]

UPDATE_STATUS_SQL = """
UPDATE orders
SET    status = %(status)s
WHERE  order_id = %(order_id)s
"""

INSERT_PAYMENT_SQL = """
INSERT INTO payments (order_id, amount, payment_method, status)
VALUES (%(order_id)s, %(amount)s, %(method)s, %(status)s)
RETURNING payment_id
"""


def update_order_status(order_id: int, new_status: str) -> int:
    """Change the status of one order. Returns the number of changed rows:
    0 means there is no order with this ID (nothing was updated)."""
    with get_connection() as conn, conn.cursor() as cur:
        cur.execute(UPDATE_STATUS_SQL, {"status": new_status, "order_id": order_id})
        return cur.rowcount
    # leaving the 'with' block commits; an exception rolls everything back


def record_payment(order_id: int, amount: float, method: str, status: str) -> int:
    """Insert a payment and return its new payment_id.
    PostgreSQL itself checks the rules: the order must exist (foreign key),
    amount > 0 (CHECK), method and status must be allowed values."""
    with get_connection() as conn, conn.cursor() as cur:
        cur.execute(INSERT_PAYMENT_SQL, {"order_id": order_id, "amount": amount,
                                         "method": method, "status": status})
        return cur.fetchone()[0]


def explain_db_error(error: psycopg.Error) -> str:
    """Turn a database error into a short, friendly message (no secrets, no stack trace)."""
    constraint = getattr(error.diag, "constraint_name", None) or ""
    if isinstance(error, psycopg.errors.ForeignKeyViolation):
        return "This order does not exist, so nothing was saved."
    if isinstance(error, psycopg.errors.CheckViolation):
        if "amount" in constraint:
            return "The amount must be greater than 0. Nothing was saved."
        if not constraint:  # raised by a trigger (06_fix_gaps.sql), not a named CHECK
            return f"Rejected by a database rule: {error.diag.message_primary}. Nothing was saved."
        return f"The value breaks a database rule ({constraint}). Nothing was saved."
    if isinstance(error, psycopg.errors.NotNullViolation):
        return "A required value is missing. Nothing was saved."
    if isinstance(error, psycopg.errors.UniqueViolation):
        return "This record already exists. Nothing was saved."
    if isinstance(error, psycopg.errors.RaiseException):
        # message from a trigger in 06_fix_gaps.sql, e.g. "Payment exceeds the total ..."
        return f"Rejected by a database rule: {error.diag.message_primary}. Nothing was saved."
    return "The database could not save this change. Nothing was saved."
