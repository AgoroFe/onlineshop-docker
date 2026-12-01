-- =====================================================================
--  07_test_fixes.sql  -  proves that 06_fix_gaps.sql works
--  Every test runs inside BEGIN ... ROLLBACK, so your data never changes.
--  Run each block on its own and compare with the "Expected" line.
--  IDs used: customer 1, product 3 (Phone Case Clear). Adjust if needed.
-- =====================================================================


-- ---------- Fix 1  Stock ---------------------------------------------
-- 1a  Ordering 2 units reduces stock by 2.
BEGIN;
SELECT stock_qty AS before FROM products WHERE product_id = 3;
INSERT INTO orders (customer_id, shipping_address) VALUES (1, 'Test street 1, Berlin');
INSERT INTO order_items (order_id, product_id, quantity, unit_price)
VALUES (currval(pg_get_serial_sequence('orders', 'order_id')), 3, 2, 9.99);
SELECT stock_qty AS after FROM products WHERE product_id = 3;
ROLLBACK;
-- Expected: after = before - 2

-- 1b  Ordering more than is in stock is rejected.
/*BEGIN;
INSERT INTO orders (customer_id, shipping_address) VALUES (1, 'Test street 1, Berlin');
INSERT INTO order_items (order_id, product_id, quantity, unit_price)
VALUES (currval(pg_get_serial_sequence('orders', 'order_id')), 3, 100000, 9.99);
ROLLBACK; */
-- Expected: ERROR: new row for relation "products" violates check
--           constraint "products_stock_qty_check"


-- ---------- Fix 2  Payments ------------------------------------------
-- 2a  Paying more than the order total is rejected.
/*
BEGIN;
INSERT INTO orders (customer_id, shipping_address) VALUES (1, 'Test street 1, Berlin');
INSERT INTO order_items (order_id, product_id, quantity, unit_price)
VALUES (currval(pg_get_serial_sequence('orders', 'order_id')), 3, 1, 9.99);
INSERT INTO payments (order_id, amount, payment_method, status)
VALUES (currval(pg_get_serial_sequence('orders', 'order_id')), 50.00, 'PayPal', 'Completed');
ROLLBACK;
*/
-- Expected: ERROR: Payment of 50.00 for order ... exceeds the open amount 9.99

-- 2b  A FAILED payment of any amount is still allowed (it is no money).
/*BEGIN;
INSERT INTO orders (customer_id, shipping_address) VALUES (1, 'Test street 1, Berlin');
INSERT INTO order_items (order_id, product_id, quantity, unit_price)
VALUES (currval(pg_get_serial_sequence('orders', 'order_id')), 3, 1, 9.99);
INSERT INTO payments (order_id, amount, payment_method, status)
VALUES (currval(pg_get_serial_sequence('orders', 'order_id')), 50.00, 'Credit Card', 'Failed');
SELECT 'failed payment accepted' AS result;
ROLLBACK; */
-- Expected: failed payment accepted


-- ---------- Fix 3  At least one item ---------------------------------
-- 3a  An order without items is rejected at COMMIT.
/*BEGIN;
INSERT INTO orders (customer_id, shipping_address) VALUES (1, 'Test street 1, Berlin');
COMMIT; */
-- Expected: ERROR: Order ... must contain at least one item
--           (the transaction is rolled back, nothing is saved)

-- 3b  Order + item in one transaction is fine (check waits for COMMIT).
--     Rolled back here only to keep your data clean.
/*BEGIN;
INSERT INTO orders (customer_id, shipping_address) VALUES (1, 'Test street 1, Berlin');
INSERT INTO order_items (order_id, product_id, quantity, unit_price)
VALUES (currval(pg_get_serial_sequence('orders', 'order_id')), 3, 1, 9.99);
SET CONSTRAINTS ALL IMMEDIATE;          -- run the deferred check now
SELECT 'order with one item accepted' AS result;
ROLLBACK; */
-- Expected: order with one item accepted


-- ---------- Fix 4  Category cycles -----------------------------------
-- 4a  Putting a main category under its own sub-category is rejected.
/*BEGIN;
UPDATE categories
SET    parent_category_id = (SELECT category_id FROM categories WHERE name = 'Laptops')
WHERE  name = 'Electronics';
ROLLBACK; */
-- Expected: ERROR: Category ... cannot be placed under ... (this would create a cycle)


-- ---------- Fix 5  Lookup tables -------------------------------------
-- 5a  An unknown status is still rejected, now by a foreign key.
/* BEGIN;
UPDATE orders SET status = 'Paid' WHERE order_id = 1;
ROLLBACK;*/
-- Expected: ERROR: ... violates foreign key constraint "orders_status_fkey"

-- 5b  A new status is just an INSERT, no ALTER TABLE.
/*BEGIN;
INSERT INTO order_statuses VALUES ('Returned');
UPDATE orders SET status = 'Returned' WHERE order_id = 1;
SELECT order_id, status FROM orders WHERE order_id = 1;
ROLLBACK; */
-- Expected: order 1 | Returned


-- ---------- Fix 6  Email ---------------------------------------------
-- 6a  Duplicates in other capitalisation are still blocked.
/* BEGIN;
INSERT INTO customers (first_name, last_name, email)
VALUES ('Anna', 'Mueller', 'ANNA.MUELLER@example.com');
ROLLBACK; */
-- Expected: ERROR: duplicate key value violates unique constraint "idx_customers_email"
