"""
app.py  -  Online Shop dashboard and order management (Streamlit UI only)

All SQL lives in db.py. This file only builds the page:
  Tab 1  Dashboard  - key figures, revenue per month, revenue per category, top sellers
  Tab 2  Orders     - customer search (JOIN), unpaid orders, order lookup
  Tab 3  Products   - stock to reorder
  Tab 4  Manage     - safe writes: update an order status, record a payment

Layout: every panel is a bordered card with a small heading. The SQL behind a
panel is hidden by default; switch on "Show SQL" in the sidebar and an [SQL]
button appears next to each heading.

Start with Docker:  docker compose up -d --build   ->  http://localhost:8501
"""
import logging
from contextlib import contextmanager
from datetime import timedelta

import pandas as pd
import psycopg
import streamlit as st

import db

st.set_page_config(page_title="Online Shop", page_icon="🛒", layout="wide")
log = logging.getLogger("onlineshop")

CHART_HEIGHT = 260          # one height for every chart, so the cards line up
MONEY = st.column_config.NumberColumn(format="€%.2f")


# ---------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------
@st.cache_data(ttl=60, show_spinner=False)
def read(sql: str, **params) -> pd.DataFrame:
    """Cached read: the same query with the same parameters is reused for 60 s."""
    return db.read(sql, params)


def euro(value) -> str:
    return f"€{float(value or 0):,.2f}"


def sql_button(sql: str) -> None:
    """Small [SQL] button that opens the query in a pop-up (only if switched on)."""
    if st.session_state.get("show_sql"):
        with st.popover("SQL", use_container_width=True):
            st.code(sql.strip(), language="sql")


@contextmanager
def card(title: str, sql: str | None = None):
    """A bordered card: small heading on the left, optional [SQL] button on the right."""
    with st.container(border=True):
        head, button = st.columns([6, 1], vertical_alignment="center")
        head.markdown(f"#### {title}")
        if sql:
            with button:
                sql_button(sql)
        yield


# ---------------------------------------------------------------------
# Connection check (not cached, so freshly loaded data shows at once)
# ---------------------------------------------------------------------
try:
    bounds = db.read(db.DATE_RANGE_SQL)
except (psycopg.Error, KeyError):
    log.exception("Database connection failed")
    st.error("Could not connect to the database.")
    st.markdown("- Is the database running? `docker compose ps`\n"
                "- Does `.env` exist and contain the right password?")
    st.stop()

first_day, last_day = bounds.loc[0, "first_day"], bounds.loc[0, "last_day"]
if pd.isna(first_day):
    st.warning("The database has no orders yet. Run 01_schema.sql and 02_seed.sql, then reload.")
    st.stop()


# ---------------------------------------------------------------------
# Sidebar: filters (passed to SQL as parameters) + SQL switch
# ---------------------------------------------------------------------
all_categories = read(db.MAIN_CATEGORIES_SQL)["name"].tolist()

with st.sidebar:
    st.header("Filters")
    period = st.date_input("Order date", (first_day, last_day),
                           min_value=first_day, max_value=last_day)
    statuses = st.multiselect("Order status", db.ORDER_STATUSES, default=db.ORDER_STATUSES)
    categories = st.multiselect("Main category", all_categories, default=all_categories)
    st.caption("Revenue never counts cancelled orders.")
    st.divider()
    st.toggle("Show SQL", key="show_sql",
              help="Adds an SQL button to every panel that shows the query behind it.")
    if st.button("Refresh data", use_container_width=True):
        st.cache_data.clear()
        st.rerun()

if not isinstance(period, tuple) or len(period) != 2:
    st.info("Pick a start and an end date.")
    st.stop()
if not statuses or not categories:
    st.info("Select at least one status and one category.")
    st.stop()

P = dict(start=period[0], end=period[1] + timedelta(days=1),
         statuses=statuses, categories=categories)

st.title("🛒 Online Shop")
st.caption(f"PostgreSQL · {period[0]:%d %b %Y} – {period[1]:%d %b %Y}")

tab_dash, tab_orders, tab_products, tab_manage = st.tabs(
    ["📊 Dashboard", "📦 Orders", "🏷️ Products", "✏️ Manage"])


# =====================================================================
# TAB 1  DASHBOARD  (aggregation / reports)
#   row 1: key figures  ·  row 2: revenue per month (full width)
#   row 3: revenue per category  |  top 5 products
# =====================================================================
with tab_dash:
    if st.session_state.get("show_sql"):            # SQL for the key figures, above the row
        label, kpi_button = st.columns([6, 1], vertical_alignment="center")
        label.caption("Key figures")
        with kpi_button:
            sql_button(db.KPI_SQL)
    k = read(db.KPI_SQL, **P).iloc[0]
    c1, c2, c3, c4 = st.columns(4)
    c1.metric("Revenue", euro(k.revenue), border=True)
    c2.metric("Orders", int(k.orders), border=True)
    c3.metric("Average order value", euro(k.revenue / max(int(k.valid_orders), 1)), border=True)
    c4.metric("Units sold", int(k.units), border=True)

    with card("Revenue per month", db.MONTHLY_SQL):
        monthly = read(db.MONTHLY_SQL, **P)
        if monthly.empty:
            st.info("No revenue in this selection.")
        else:
            st.bar_chart(monthly, x="month", y="revenue", height=CHART_HEIGHT,
                         x_label="Month", y_label="Revenue (€)")
            st.caption(f"Running total (window function): **{euro(monthly['running_total'].iloc[-1])}**")

    left, right = st.columns(2)
    with left, card("Revenue per main category", db.CATEGORY_REVENUE_SQL):
        per_cat = read(db.CATEGORY_REVENUE_SQL, **P)
        if per_cat.empty:
            st.info("No revenue in this selection.")
        else:
            st.bar_chart(per_cat, x="main_category", y="revenue", horizontal=True,
                         height=CHART_HEIGHT, x_label="Main category",
                         y_label="Revenue (€)", sort="-revenue")
    with right, card("Top 5 products", db.BEST_SELLERS_SQL):
        top = read(db.BEST_SELLERS_SQL, **P).head(5)
        st.dataframe(top, hide_index=True, use_container_width=True,
                     height=(len(top) + 1) * 35 + 3,        # exactly fits, no empty rows
                     column_config={"revenue": MONEY})


# =====================================================================
# TAB 2  ORDERS  (JOIN views)
# =====================================================================
with tab_orders:
    with card("Find a customer's orders", db.CUSTOMER_ORDERS_SQL):
        search = st.text_input("Customer name or email", placeholder="e.g. Anna or @example.com",
                               label_visibility="collapsed")
        found = read(db.CUSTOMER_ORDERS_SQL, pattern=f"%{search.strip()}%")
        if found.empty:
            st.info("No orders match this search.")
        else:
            st.caption(f"{len(found)} order(s) found")
            st.dataframe(found, hide_index=True, use_container_width=True,
                         column_config={"order_total": MONEY})

    with card("Orders not fully paid", db.UNPAID_SQL):
        unpaid = read(db.UNPAID_SQL, start=P["start"], end=P["end"])
        if unpaid.empty:
            st.success("All orders in this period are paid.")
        else:
            open_amount = (unpaid["order_total"] - unpaid["paid"]).sum()
            st.caption(f"{len(unpaid)} order(s) · open amount **{euro(open_amount)}**")
            st.dataframe(unpaid, hide_index=True, use_container_width=True,
                         column_config={"order_total": MONEY, "paid": MONEY})

    lookup_sql = db.ORDER_HEAD_SQL + "\n" + db.ORDER_ITEMS_SQL + "\n" + db.ORDER_PAYMENTS_SQL
    with card("Order lookup", lookup_sql):
        order_id = st.selectbox("Order", read(db.ORDER_IDS_SQL)["order_id"].tolist())
        if order_id is not None:
            head = read(db.ORDER_HEAD_SQL, order_id=order_id).iloc[0]
            st.markdown(f"**Order {head.order_id}** · {head.customer} ({head.email}) · "
                        f"{head.order_date:%d %b %Y} · status **{head.status}** · "
                        f"ships to {head.shipping_address}")
            a, b = st.columns(2)
            with a:
                st.caption("Items (unit_price = price paid, price_today = current price)")
                st.dataframe(read(db.ORDER_ITEMS_SQL, order_id=order_id), hide_index=True,
                             use_container_width=True,
                             column_config={"unit_price": MONEY, "line_total": MONEY,
                                            "price_today": MONEY})
            with b:
                st.caption("Payments (failed and refunded ones are kept as history)")
                st.dataframe(read(db.ORDER_PAYMENTS_SQL, order_id=order_id), hide_index=True,
                             use_container_width=True, column_config={"amount": MONEY})


# =====================================================================
# TAB 3  PRODUCTS
# =====================================================================
with tab_products:
    with card("Stock to reorder", db.LOW_STOCK_SQL):
        limit = st.slider("Show products with stock at or below", 0, 20, 5)
        st.dataframe(read(db.LOW_STOCK_SQL, limit=limit), hide_index=True,
                     use_container_width=True)


# =====================================================================
# TAB 4  MANAGE  (safe writes: parameterized, one transaction, feedback)
# =====================================================================
def parse_order_id(text: str) -> int | None:
    """Accept only a positive whole number; anything else is invalid input."""
    text = text.strip()
    return int(text) if text.isdigit() and int(text) > 0 else None


with tab_manage:
    st.info("Changes here are saved in the database. Use test orders for experiments.")
    left, right = st.columns(2)

    # ---- Write 1: UPDATE an order status -----------------------------
    with left, card("Update an order status", db.UPDATE_STATUS_SQL):
        with st.form("update_status", border=False):
            raw_id = st.text_input("Order ID", placeholder="e.g. 28", key="status_order_id")
            new_status = st.selectbox("New status", db.ORDER_STATUSES)
            save_status = st.form_submit_button("Save status", type="primary")

        if save_status:
            oid = parse_order_id(raw_id)
            if oid is None:
                st.warning("Please enter an order ID as a whole number greater than 0.")
            else:
                try:
                    changed = db.update_order_status(oid, new_status)
                    if changed:
                        st.success(f"Order {oid} is now '{new_status}'.")
                        st.cache_data.clear()          # show the new value everywhere
                    else:
                        st.info(f"No order with ID {oid} exists. Nothing was updated.")
                except psycopg.Error as error:
                    log.exception("Status update failed")
                    st.error(db.explain_db_error(error))

    # ---- Write 2: INSERT a payment ------------------------------------
    with right, card("Record a payment", db.INSERT_PAYMENT_SQL):
        with st.form("record_payment", border=False):
            raw_pid = st.text_input("Order ID", placeholder="e.g. 28", key="payment_order_id")
            amount = st.number_input("Amount (€)", min_value=0.0, step=1.0, format="%.2f")
            m, s = st.columns(2)
            method = m.selectbox("Method", db.PAYMENT_METHODS)
            pay_status = s.selectbox("Payment status", db.PAYMENT_STATUSES, index=1)
            save_payment = st.form_submit_button("Save payment", type="primary")

        if save_payment:
            oid = parse_order_id(raw_pid)
            if oid is None:
                st.warning("Please enter an order ID as a whole number greater than 0.")
            else:
                # amount = 0 is deliberately NOT checked here: the database rule
                # CHECK (amount > 0) rejects it, and the app reports it politely.
                try:
                    new_id = db.record_payment(oid, round(amount, 2), method, pay_status)
                    st.success(f"Payment {new_id} saved for order {oid}.")
                    st.cache_data.clear()
                except psycopg.Error as error:
                    log.exception("Payment insert failed")
                    st.error(db.explain_db_error(error))
