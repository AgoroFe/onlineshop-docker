"""
app.py  -  Online Shop dashboard and order management (Streamlit UI only)

All SQL lives in db.py. This file only builds the page:
  Tab 1  Dashboard   - KPIs, revenue per month/category, best sellers, stock
  Tab 2  Orders      - customer search (JOIN), unpaid orders, order lookup
  Tab 3  Manage      - safe writes: update an order status, record a payment

Start with Docker:  docker compose up -d --build   ->  http://localhost:8501
"""
import logging
from datetime import timedelta

import pandas as pd
import psycopg
import streamlit as st

import db

st.set_page_config(page_title="Online Shop", page_icon="🛒", layout="wide")
log = logging.getLogger("onlineshop")


# ---------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------
@st.cache_data(ttl=60, show_spinner=False)
def read(sql: str, **params) -> pd.DataFrame:
    """Cached read: the same query with the same parameters is reused for 60 s."""
    return db.read(sql, params)


def show_sql(sql: str) -> None:
    with st.expander("SQL used"):
        st.code(sql.strip(), language="sql")


def euro(value) -> str:
    return f"€{float(value or 0):,.2f}"


MONEY = st.column_config.NumberColumn(format="€%.2f")


# ---------------------------------------------------------------------
# Connection check: a short message for the user, details only in the log
# ---------------------------------------------------------------------
try:
    bounds = read(db.DATE_RANGE_SQL)
except (psycopg.Error, KeyError) as error:
    log.exception("Database connection failed")
    st.error("Could not connect to the database.")
    st.markdown("- Is the database running? `docker compose ps`\n"
                "- Does `.env` exist and contain the right password?")
    st.stop()

first_day, last_day = bounds.loc[0, "first_day"], bounds.loc[0, "last_day"]
if pd.isna(first_day):
    st.warning("The database has no orders yet. Load 02_seed.sql first.")
    st.stop()


# ---------------------------------------------------------------------
# Sidebar filters (passed to SQL as parameters, never pasted into it)
# ---------------------------------------------------------------------
all_categories = read(db.MAIN_CATEGORIES_SQL)["name"].tolist()

with st.sidebar:
    st.header("Filters")
    period = st.date_input("Order date", (first_day, last_day),
                           min_value=first_day, max_value=last_day)
    statuses = st.multiselect("Order status", db.ORDER_STATUSES, default=db.ORDER_STATUSES)
    categories = st.multiselect("Main category", all_categories, default=all_categories)
    st.caption("Revenue never counts cancelled orders.")
    if st.button("Refresh data"):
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

tab_dash, tab_orders, tab_manage = st.tabs(["📊 Dashboard", "📦 Orders", "✏️ Manage"])


# =====================================================================
# TAB 1  DASHBOARD  (aggregation / reports)
# =====================================================================
with tab_dash:
    k = read(db.KPI_SQL, **P).iloc[0]
    c1, c2, c3, c4 = st.columns(4)
    c1.metric("Revenue", euro(k.revenue))
    c2.metric("Orders", int(k.orders))
    c3.metric("Average order value", euro(k.revenue / max(int(k.valid_orders), 1)))
    c4.metric("Units sold", int(k.units))
    show_sql(db.KPI_SQL)
    st.divider()

    left, right = st.columns(2)
    with left:
        st.subheader("Revenue per month")
        monthly = read(db.MONTHLY_SQL, **P)
        if monthly.empty:
            st.info("No revenue in this selection.")
        else:
            st.bar_chart(monthly, x="month", y="revenue", x_label="Month", y_label="Revenue (€)")
            st.caption(f"Running total (window function): {euro(monthly['running_total'].iloc[-1])}")
        show_sql(db.MONTHLY_SQL)
    with right:
        st.subheader("Revenue per main category")
        per_cat = read(db.CATEGORY_REVENUE_SQL, **P)
        if per_cat.empty:
            st.info("No revenue in this selection.")
        else:
            st.bar_chart(per_cat, x="main_category", y="revenue", horizontal=True,
                         x_label="Main category", y_label="Revenue (€)", sort="-revenue")
        show_sql(db.CATEGORY_REVENUE_SQL)
    st.divider()

    left, right = st.columns(2)
    with left:
        st.subheader("Best-selling products")
        st.dataframe(read(db.BEST_SELLERS_SQL, **P), hide_index=True,
                     use_container_width=True, column_config={"revenue": MONEY})
        show_sql(db.BEST_SELLERS_SQL)
    with right:
        st.subheader("Stock to reorder")
        limit = st.slider("Show products with stock at or below", 0, 20, 5)
        st.dataframe(read(db.LOW_STOCK_SQL, limit=limit), hide_index=True, use_container_width=True)
        show_sql(db.LOW_STOCK_SQL)


# =====================================================================
# TAB 2  ORDERS  (JOIN views)
# =====================================================================
with tab_orders:
    st.subheader("Find a customer's orders")
    search = st.text_input("Customer name or email", placeholder="e.g. Anna or @example.com")
    found = read(db.CUSTOMER_ORDERS_SQL, pattern=f"%{search.strip()}%")
    if found.empty:
        st.info("No orders match this search.")
    else:
        st.caption(f"{len(found)} order(s) found")
        st.dataframe(found, hide_index=True, use_container_width=True,
                     column_config={"order_total": MONEY})
    show_sql(db.CUSTOMER_ORDERS_SQL)
    st.divider()

    st.subheader("Orders not fully paid")
    unpaid = read(db.UNPAID_SQL, start=P["start"], end=P["end"])
    if unpaid.empty:
        st.success("All orders in this period are paid.")
    else:
        open_amount = (unpaid["order_total"] - unpaid["paid"]).sum()
        st.caption(f"{len(unpaid)} order(s) · open amount {euro(open_amount)}")
        st.dataframe(unpaid, hide_index=True, use_container_width=True,
                     column_config={"order_total": MONEY, "paid": MONEY})
    show_sql(db.UNPAID_SQL)
    st.divider()

    st.subheader("Order lookup")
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
                         column_config={"unit_price": MONEY, "line_total": MONEY, "price_today": MONEY})
        with b:
            st.caption("Payments (failed and refunded ones are kept as history)")
            st.dataframe(read(db.ORDER_PAYMENTS_SQL, order_id=order_id), hide_index=True,
                         use_container_width=True, column_config={"amount": MONEY})
        show_sql(db.ORDER_HEAD_SQL + "\n" + db.ORDER_ITEMS_SQL + "\n" + db.ORDER_PAYMENTS_SQL)


# =====================================================================
# TAB 3  MANAGE  (safe writes: parameterized, one transaction, feedback)
# =====================================================================
def parse_order_id(text: str) -> int | None:
    """Accept only a positive whole number; anything else is invalid input."""
    text = text.strip()
    return int(text) if text.isdigit() and int(text) > 0 else None


with tab_manage:
    st.info("Changes here are saved in the database. Use test orders for experiments.")
    left, right = st.columns(2)

    # ---- Write 1: UPDATE an order status -----------------------------
    with left:
        st.subheader("Update an order status")
        with st.form("update_status", clear_on_submit=False):
            raw_id = st.text_input("Order ID", placeholder="e.g. 28", key="status_order_id")
            new_status = st.selectbox("New status", db.ORDER_STATUSES)
            save_status = st.form_submit_button("Save status")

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
        show_sql(db.UPDATE_STATUS_SQL)

    # ---- Write 2: INSERT a payment ------------------------------------
    with right:
        st.subheader("Record a payment")
        with st.form("record_payment", clear_on_submit=False):
            raw_pid = st.text_input("Order ID", placeholder="e.g. 28", key="payment_order_id")
            amount = st.number_input("Amount (€)", min_value=0.0, step=1.0, format="%.2f")
            method = st.selectbox("Method", db.PAYMENT_METHODS)
            pay_status = st.selectbox("Payment status", db.PAYMENT_STATUSES, index=1)
            save_payment = st.form_submit_button("Save payment")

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
        show_sql(db.INSERT_PAYMENT_SQL)
