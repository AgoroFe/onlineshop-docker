CREATE TABLE test_products (
    product_id  SERIAL        PRIMARY KEY,
    name        VARCHAR(100)  NOT NULL,
    price       NUMERIC(8,2)  NOT NULL CHECK (price > 0)
);

INSERT INTO test_products (name, price) VALUES
    ('Laptop',     899.00),
    ('Headphones',  79.90),
    ('Yoga Mat',    24.90);

SELECT * FROM test_products;