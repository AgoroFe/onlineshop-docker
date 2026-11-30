-- =====================================================================
--  04_constraint_tests.sql  -  every statement must FAIL with an ERROR
--  Run them ONE BY ONE (select a statement, then run it).
--  The comment shows which constraint rejects it.
-- =====================================================================

-- 1  duplicate email in other capitalisation  -> idx_customers_email
INSERT INTO customers (first_name, last_name, email)
VALUES ('Anna', 'Mueller', 'ANNA.MUELLER@example.com');

-- 2  email without @  -> chk_customers_email
INSERT INTO customers (first_name, last_name, email)
VALUES ('Ben', 'Test', 'ben.example.com');

-- 3  unknown order status  -> orders_status_check
UPDATE orders SET status = 'Paid' WHERE order_id = 1;

-- 4  payment of 0  -> payments_amount_check
INSERT INTO payments (order_id, amount, payment_method, status)
VALUES (1, 0, 'PayPal', 'Completed');

-- 5  same product twice in one order  -> order_items_order_id_product_id_key
INSERT INTO order_items (order_id, product_id, quantity, unit_price)
SELECT order_id, product_id, 1, unit_price
FROM order_items
WHERE order_id = 1
LIMIT 1;

-- 6  delete a customer who has orders  -> orders_customer_id_fkey (ON DELETE RESTRICT)
DELETE FROM customers WHERE customer_id = 1;
