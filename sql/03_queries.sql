-- CHECK 1: rows per table
--   Expected: categories 9, customers 30, products 35, orders 32,
--             order_items 36, payments 27
SELECT 'categories'  AS table_name, COUNT(*) AS row_count FROM categories
UNION ALL SELECT 'customers',   COUNT(*) FROM customers
UNION ALL SELECT 'products',    COUNT(*) FROM products
UNION ALL SELECT 'orders',      COUNT(*) FROM orders
UNION ALL SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL SELECT 'payments',    COUNT(*) FROM payments;


-- CHECK 2: revenue without cancelled orders  -- expected 8082.78
SELECT SUM(oi.quantity * oi.unit_price) AS revenue
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id
WHERE o.status <> 'Cancelled';




-- =====================================================================
--  PRACTICE QUERIES (moved here from Testing.sql)
-- =====================================================================

--customers from Berlin
SELECT customer_id, first_name, last_name, address 
FROM customers
WHERE address LIKE '%Berlin%';



--5 most expensive products
SELECT name, price
FROM products
ORDER BY price DESC
LIMIT 5;

--sold out products
SELECT product_id,name, stock_qty
FROM products
WHERE stock_qty = 0;

--products costs between 20 and 50; starting with the cheapest
SELECT product_id, name, price
FROM products
WHERE price BETWEEN 20 AND 50
ORDER BY price ASC; 

--customer without phone number

SELECT customer_id, first_name, last_name, phone_number
FROM customers
WHERE phone_number IS NULL;


--orders created in october 2026
SELECT order_id, customer_id, order_date, status
FROM orders
WHERE order_date >= '2026-10-01' AND order_date < '2026-11-01';


--number of orders per status
SELECT status, COUNT(*) AS order_count
FROM orders
GROUP BY status; 


--Average product price, rounded to 2 decimal places
SELECT ROUND(AVG(price), 2) AS average_price
FROM products;

--total value of all stock(price * stock_qty)
SELECT SUM(price * stock_qty) AS total_stock_value
FROM products;


--payments made per method; and how much money completed per method
SELECT payment_method, COUNT(*) AS payment_count, SUM(amount) AS total_amount
FROM payments
WHERE status = 'Completed'
GROUP BY payment_method
ORDER BY total_amount DESC;




-- =====================================================================
--  PRESENTATION QUERIES (slides 7-9)
-- =====================================================================

-- Q1  Revenue per MAIN category (self-join): sub-categories count for their parent
--     expected: Electronics 6985.00, Home & Kitchen 597.60, Books 251.68, Sports 248.50
SELECT COALESCE(main.name, c.name)      AS main_category,
       SUM(oi.quantity * oi.unit_price) AS revenue
FROM order_items AS oi
JOIN orders     AS o ON o.order_id    = oi.order_id
JOIN products   AS p ON p.product_id  = oi.product_id
JOIN categories AS c ON c.category_id = p.category_id
LEFT JOIN categories AS main ON main.category_id = c.parent_category_id
WHERE o.status <> 'Cancelled'
GROUP BY 1
ORDER BY revenue DESC;


-- Q2  Orders not fully paid (subquery against fan-out, FILTER, HAVING)
--     expected: orders 28-32
SELECT o.order_id, o.status, t.order_total,
       COALESCE(SUM(p.amount) FILTER (WHERE p.status = 'Completed'), 0) AS paid
FROM orders AS o
JOIN (SELECT order_id, SUM(quantity * unit_price) AS order_total
      FROM order_items
      GROUP BY order_id) AS t ON t.order_id = o.order_id
LEFT JOIN payments AS p ON p.order_id = o.order_id
WHERE o.status <> 'Cancelled'
GROUP BY o.order_id, o.status, t.order_total
HAVING t.order_total > COALESCE(SUM(p.amount) FILTER (WHERE p.status = 'Completed'), 0)
ORDER BY o.order_id;


-- Q3  Monthly revenue with a running total (window function)
--     expected: the last running total is 8082.78
SELECT month, revenue,
       SUM(revenue) OVER (ORDER BY month) AS running_total
FROM (
    SELECT TO_CHAR(o.order_date, 'YYYY-MM') AS month,
           SUM(oi.quantity * oi.unit_price) AS revenue
    FROM orders AS o
    JOIN order_items AS oi ON oi.order_id = o.order_id
    WHERE o.status <> 'Cancelled'
    GROUP BY 1
) AS monthly
ORDER BY month;
