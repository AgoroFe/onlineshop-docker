-- =====================================================================
--  05_index_experiment.sql  -  does the foreign-key index pay off?
--  Run the WHOLE file at once. ROLLBACK at the end removes the 200,000
--  test orders and brings the dropped index back: nothing is changed.
-- =====================================================================
BEGIN;

-- 1  add 200,000 test orders (only inside this transaction)
INSERT INTO orders (customer_id, order_date, shipping_address, status)
SELECT 1 + (g % 29), '2026-01-01'::timestamptz + (g % 300) * interval '1 day',
       'Test address', 'Delivered'
FROM generate_series(1, 200000) g;
ANALYZE orders;

-- 2  with the index      -> Bitmap Index Scan on idx_orders_customer
EXPLAIN ANALYZE SELECT * FROM orders WHERE customer_id = 7;

-- 3  without the index   -> Seq Scan on orders
DROP INDEX idx_orders_customer;
EXPLAIN ANALYZE SELECT * FROM orders WHERE customer_id = 7;

-- 4  undo everything: test orders gone, index back
ROLLBACK;
