-- =====================================================================
--  06_fix_gaps_simple.sql  -  the gaps fixed with "doorman" rules
--  Run after 01_schema.sql and 02_seed.sql.
--
--  Every trigger has 2 parts:
--    PART 1  the function = WHAT to do
--    PART 2  the trigger  = WHEN to do it
--  NEW = the row as it will be   OLD = the row as it was
--  RAISE EXCEPTION = say no (cancel everything and show a message)
-- =====================================================================


-- ---------------------------------------------------------------------
-- FIX 1  Stock goes down when someone orders
-- ---------------------------------------------------------------------
-- PART 1: WHAT - take the ordered amount off the product's stock.
--         If stock would go below 0, the CHECK (stock_qty >= 0)
--         says no and the order item is cancelled.
CREATE OR REPLACE FUNCTION f_stock() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    UPDATE products
    SET    stock_qty  = stock_qty - NEW.quantity
    WHERE  product_id = NEW.product_id;
    RETURN NEW;
END $$;

-- PART 2: WHEN - every time a new order item is added
CREATE OR REPLACE TRIGGER t_stock
AFTER INSERT ON order_items
FOR EACH ROW EXECUTE FUNCTION f_stock();


-- ---------------------------------------------------------------------
-- FIX 2  A payment may not be more than the order costs
-- ---------------------------------------------------------------------
-- PART 1: WHAT - already paid + this payment must not exceed the total.
CREATE OR REPLACE FUNCTION f_payment() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE
    total NUMERIC;
    paid  NUMERIC;
BEGIN
    -- what the order costs
    SELECT COALESCE(SUM(quantity * unit_price), 0) INTO total
    FROM order_items WHERE order_id = NEW.order_id;

    -- what was already paid (completed payments only)
    SELECT COALESCE(SUM(amount), 0) INTO paid
    FROM payments WHERE order_id = NEW.order_id AND status = 'Completed';

    IF NEW.status = 'Completed' AND paid + NEW.amount > total THEN
        RAISE EXCEPTION 'Too much: order % costs %, already paid %', NEW.order_id, total, paid;
    END IF;
    RETURN NEW;
END $$;

-- PART 2: WHEN - before a new payment is saved
CREATE OR REPLACE TRIGGER t_payment
BEFORE INSERT ON payments
FOR EACH ROW EXECUTE FUNCTION f_payment();


-- ---------------------------------------------------------------------
-- FIX 3  Every order must have at least one item
-- ---------------------------------------------------------------------
-- PART 1: WHAT - look whether the new order has any items.
CREATE OR REPLACE FUNCTION f_has_items() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM order_items WHERE order_id = NEW.order_id) THEN
        RAISE EXCEPTION 'Order % has no items', NEW.order_id;
    END IF;
    RETURN NULL;
END $$;

-- PART 2: WHEN - not immediately, but when you press save (COMMIT).
--         That gives you time to add the items after the order.
DROP TRIGGER IF EXISTS t_has_items ON orders;
CREATE CONSTRAINT TRIGGER t_has_items
AFTER INSERT ON orders
DEFERRABLE INITIALLY DEFERRED           -- = wait until COMMIT
FOR EACH ROW EXECUTE FUNCTION f_has_items();


-- ---------------------------------------------------------------------
-- FIX 4  No loops in the category tree (A under B under A)
-- ---------------------------------------------------------------------
-- PART 1: WHAT - follow the parents upward, step by step.
--         If we meet the category itself, it would be a loop.
CREATE OR REPLACE FUNCTION f_no_loop() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF EXISTS (
        WITH RECURSIVE parents AS (
            SELECT category_id, parent_category_id           -- start: the new parent
            FROM categories WHERE category_id = NEW.parent_category_id
            UNION
            SELECT c.category_id, c.parent_category_id       -- then: its parent, and so on
            FROM categories c JOIN parents p ON c.category_id = p.parent_category_id
        )
        SELECT 1 FROM parents WHERE category_id = NEW.category_id
    ) THEN
        RAISE EXCEPTION 'Category % would create a loop', NEW.category_id;
    END IF;
    RETURN NEW;
END $$;

-- PART 2: WHEN - before a category gets a (new) parent
CREATE OR REPLACE TRIGGER t_no_loop
BEFORE INSERT OR UPDATE ON categories
FOR EACH ROW EXECUTE FUNCTION f_no_loop();


-- ---------------------------------------------------------------------
-- FIX 5  Allowed statuses live in their own table (no trigger needed)
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS order_statuses (status VARCHAR(50) PRIMARY KEY);
INSERT INTO order_statuses VALUES ('Pending'), ('Shipped'), ('Delivered'), ('Cancelled')
ON CONFLICT DO NOTHING;

ALTER TABLE orders DROP CONSTRAINT IF EXISTS orders_status_check;   -- remove the old list
ALTER TABLE orders DROP CONSTRAINT IF EXISTS orders_status_fkey;
ALTER TABLE orders ADD CONSTRAINT orders_status_fkey                -- point to the new table
    FOREIGN KEY (status) REFERENCES order_statuses (status);
-- A new status is now just:  INSERT INTO order_statuses VALUES ('Returned');


-- ---------------------------------------------------------------------
-- FIX 6  Remove a rule that did the same job twice (no trigger needed)
-- ---------------------------------------------------------------------
-- The index on lower(email) already blocks duplicate emails.
ALTER TABLE customers DROP CONSTRAINT IF EXISTS customers_email_key;
