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


