-- =====================================================================
--  ONLINE SHOP DATABASE - SEED DATA (02_seed.sql)
--  Fills the tables from 01_schema.sql with realistic sample data.
--  Run it as a whole file, after 01_schema.sql.
--  Running it again resets the data to exactly this state.
--
--  Expected rows: categories 9, customers 30, products 35, orders 32,
--                 order_items 36, payments 27
-- =====================================================================

BEGIN;   -- all or nothing: if any line fails, nothing is saved
 
 
-- Empty all tables and restart every ID at 1, so the IDs below are always right
TRUNCATE payments, order_items, orders, products, categories, customers
    RESTART IDENTITY CASCADE;
 

 
-- CATEGORIES Table -- 4 main categories first (ids 1..4) ...
INSERT INTO categories (name, description) VALUES
    ('Electronics', 'Computers, phones and accessories'),   -- 1
    ('Books', 'Printed books'),   -- 2
    ('Home & Kitchen', 'Cooking and household'),   -- 3
    ('Sports', 'Sport, fitness and outdoor equipment');   -- 4
 
-- ... then the sub-categories that point to them (ids 5..9)
INSERT INTO categories (name, description, parent_category_id) VALUES
    ('Laptops', 'Notebooks and ultrabooks', 1),   -- 5  (inside Electronics)
    ('Smartphones', 'Mobile phones', 1),   -- 6  (inside Electronics)
    ('Accessories', 'Chargers, earbuds, cables and cases', 1),   -- 7  (inside Electronics)
    ('Fiction', 'Novels and stories', 2),   -- 8  (inside Books)
    ('Non-Fiction', 'Science, technology, business', 2);   -- 9  (inside Books)



-- CUSTOMERS Table -- 30 customers, ids 1..30
--   Customers 25 to 30 have not ordered yet; Lena (30) has no phone or address.
INSERT INTO customers (first_name, last_name, email, phone_number, address, created_at) VALUES
    ('Anna', 'Müller', 'anna.mueller@example.com', '+49 151 1037531', 'Hauptstraße 12, 10115 Berlin', '2026-01-08 09:15'),  -- 1
    ('Ben', 'Schmidt', 'ben.schmidt@example.com', '+49 152 1075062', 'Elbchaussee 45, 22763 Hamburg', '2026-01-15 18:40'),  -- 2
    ('Clara', 'Weber', 'clara.weber@example.com', '+49 153 1112593', 'Leopoldstraße 8, 80802 Munich', '2026-01-22 12:05'),  -- 3
    ('David', 'Fischer', 'david.fischer@example.com', '+49 154 1150124', 'Torstraße 101, 10119 Berlin', '2026-02-02 20:30'),  -- 4
    ('Emma', 'Wagner', 'emma.wagner@example.com', '+49 155 1187655', 'Ehrenstraße 3, 50672 Cologne', '2026-02-09 08:55'),  -- 5
    ('Felix', 'Becker', 'felix.becker@example.com', '+49 156 1225186', 'Schanzenstraße 27, 20357 Hamburg', '2026-02-14 16:10'),  -- 6
    ('Greta', 'Hoffmann', 'greta.hoffmann@example.com', '+49 157 1262717', 'Sendlinger Straße 15, 80331 Munich', '2026-02-21 11:45'),  -- 7
    ('Hannah', 'Koch', 'hannah.koch@example.com', '+49 158 1300248', 'Löhrstraße 20, 56068 Koblenz', '2026-03-01 14:20'),  -- 8
    ('Jonas', 'Wolf', 'jonas.wolf@example.com', '+49 159 1337779', 'Zeil 88, 60313 Frankfurt', '2026-03-06 19:05'),  -- 9
    ('Laura', 'Schäfer', 'laura.schaefer@example.com', '+49 160 1375310', 'Königstraße 40, 70173 Stuttgart', '2026-03-11 10:30'),  -- 10
    ('Maximilian', 'Bauer', 'maximilian.bauer@example.com', '+49 161 1412841', 'Karl-Liebknecht-Straße 9, 04107 Leipzig', '2026-03-17 15:50'),  -- 11
    ('Sophie', 'Richter', 'sophie.richter@example.com', '+49 162 1450372', 'Prager Straße 21, 01069 Dresden', '2026-03-23 09:05'),  -- 12
    ('Paul', 'Klein', 'paul.klein@example.com', '+49 163 1487903', 'Schadowstraße 33, 40212 Düsseldorf', '2026-03-29 17:25'),  -- 13
    ('Mia', 'Neumann', 'mia.neumann@example.com', '+49 164 1525434', 'Poppelsdorfer Allee 7, 53115 Bonn', '2026-04-04 13:40'),  -- 14
    ('Lukas', 'Schwarz', 'lukas.schwarz@example.com', '+49 165 1562965', 'Große Bleiche 14, 55116 Mainz', '2026-04-09 08:10'),  -- 15
    ('Lea', 'Zimmermann', 'lea.zimmermann@example.com', '+49 166 1600496', 'Breite Gasse 52, 90402 Nuremberg', '2026-04-14 19:55'),  -- 16
    ('Elias', 'Braun', 'elias.braun@example.com', '+49 167 1638027', 'Lister Meile 18, 30161 Hanover', '2026-04-19 12:15'),  -- 17
    ('Marie', 'Krüger', 'marie.krueger@example.com', '+49 168 1675558', 'Sögestraße 6, 28195 Bremen', '2026-04-24 16:35'),  -- 18
    ('Noah', 'Hofmann', 'noah.hofmann@example.com', '+49 169 1713089', 'Kaiser-Joseph-Straße 11, 79098 Freiburg', '2026-04-29 10:50'),  -- 19
    ('Emilia', 'Hartmann', 'emilia.hartmann@example.com', '+49 170 1750620', 'Hauptstraße 77, 69117 Heidelberg', '2026-05-04 14:05'),  -- 20
    ('Finn', 'Lange', 'finn.lange@example.com', '+49 171 1788151', 'Ludgeristraße 29, 48143 Münster', '2026-05-09 18:20'),  -- 21
    ('Lina', 'Schmitt', 'lina.schmitt@example.com', '+49 172 1825682', 'Simeonstraße 4, 54290 Trier', '2026-05-14 09:45'),  -- 22
    ('Leon', 'Werner', 'leon.werner@example.com', '+49 173 1863213', 'Königsplatz 2, 34117 Kassel', '2026-05-19 20:10'),  -- 23
    ('Ella', 'Krause', 'ella.krause@example.com', '+49 174 1900744', 'Wilhelmstraße 36, 65183 Wiesbaden', '2026-05-24 11:30'),  -- 24
    ('Jakob', 'Meier', 'jakob.meier@example.com', '+49 175 1938275', 'Maximilianstraße 25, 86150 Augsburg', '2026-07-02 15:15'),  -- 25
    ('Clara', 'Lehmann', 'clara.lehmann@example.com', '+49 176 1975806', 'Domplatz 5, 93047 Regensburg', '2026-07-18 08:40'),  -- 26
    ('Moritz', 'Köhler', 'moritz.koehler@example.com', '+49 177 2013337', 'Juliuspromenade 13, 97070 Würzburg', '2026-08-05 17:00'),  -- 27
    ('Ida', 'Herrmann', 'ida.herrmann@example.com', '+49 178 2050868', 'Anger 30, 99084 Erfurt', '2026-08-27 12:50'),  -- 28
    ('Theo', 'König', 'theo.koenig@example.com', '+49 179 2088399', 'Kröpeliner Straße 48, 18055 Rostock', '2026-09-14 19:35'),  -- 29
    ('Lena', 'Schulz', 'lena.schulz@example.com', NULL, NULL, '2026-09-30 10:00');  -- 30
     



-- PRODUCTS Table -- 35 products, ids 1..35, each in its most specific category
--   Sold out: Night Train to Vienna (19), Knife Block Set (30), Camping Tent (33).
INSERT INTO products (name, sku, price, stock_qty, category_id) VALUES
    ('Aero 14 Ultrabook',          'LAP-001', 1199.00,  12, 5),   -- 1  Laptops
    ('StudentBook 13',             'LAP-002',  549.00,  20, 5),   -- 2  Laptops
    ('ProBook 16',                 'LAP-003', 1599.00,   6, 5),   -- 3  Laptops
    ('Chromebook 11',              'LAP-004',  299.00,  25, 5),   -- 4  Laptops
    ('Nova X Pro',                 'PHN-001',  999.00,  15, 6),   -- 5  Smartphones
    ('Nova Lite',                  'PHN-002',  399.00,  30, 6),   -- 6  Smartphones
    ('Nova Mini',                  'PHN-003',  649.00,  18, 6),   -- 7  Smartphones
    ('Basic Phone S',              'PHN-004',  149.00,  40, 6),   -- 8  Smartphones
    ('Wireless Earbuds',           'ACC-001',   79.00,  60, 7),   -- 9  Accessories
    ('USB-C Charger 65 W',         'ACC-002',   39.90,  80, 7),   -- 10 Accessories
    ('Laptop Sleeve 14 inch',      'ACC-003',   24.90,  45, 7),   -- 11 Accessories
    ('Phone Case Clear',           'ACC-004',   14.90, 100, 7),   -- 12 Accessories
    ('Bluetooth Mouse',            'ACC-005',   29.90,  55, 7),   -- 13 Accessories
    ('HDMI Cable 2 m',             'ACC-006',    9.90, 120, 7),   -- 14 Accessories
    ('The Silent Harbour',         'BOK-001',   14.99,  40, 8),   -- 15 Fiction
    ('Winter in Lisbon',           'BOK-002',   12.99,  35, 8),   -- 16 Fiction
    ('The Last Lighthouse',        'BOK-003',   16.50,  28, 8),   -- 17 Fiction
    ('Short Stories Collection',   'BOK-004',    9.99,  50, 8),   -- 18 Fiction
    ('Night Train to Vienna',      'BOK-005',   13.99,   0, 8),   -- 19 Fiction
    ('Databases Explained',        'BOK-101',   39.90,  25, 9),   -- 20 Non-Fiction
    ('Practical Statistics',       'BOK-102',   34.50,  18, 9),   -- 21 Non-Fiction
    ('Python for Beginners',       'BOK-103',   29.90,  30, 9),   -- 22 Non-Fiction
    ('A Short History of Trade',   'BOK-104',   24.00,  22, 9),   -- 23 Non-Fiction
    ('Clean Data',                 'BOK-105',   44.00,  12, 9),   -- 24 Non-Fiction
    ('Espresso Machine',           'KIT-001',  349.00,   8, 3),   -- 25 Home & Kitchen
    ('Chef''s Knife',              'KIT-002',   69.00,  30, 3),   -- 26 Home & Kitchen
    ('Cast Iron Pan',              'KIT-003',   49.90,  22, 3),   -- 27 Home & Kitchen
    ('Electric Kettle',            'KIT-004',   34.90,  40, 3),   -- 28 Home & Kitchen
    ('Hand Blender',               'KIT-005',   44.90,  26, 3),   -- 29 Home & Kitchen
    ('Knife Block Set',            'KIT-006',  129.00,   0, 3),   -- 30 Home & Kitchen
    ('Yoga Mat',                   'SPT-001',   29.90,  50, 4),   -- 31 Sports
    ('Running Shoes',              'SPT-002',  119.00,  25, 4),   -- 32 Sports
    ('Camping Tent',               'SPT-003',  149.00,   0, 4),   -- 33 Sports
    ('Adjustable Dumbbells',       'SPT-004',  189.00,  10, 4),   -- 34 Sports
    ('Resistance Bands',           'SPT-005',   19.90,  70, 4);   -- 35 Sports


-- ORDERS Table -- 32 orders, ids 1..32, June to November 2026
--   shipping_address = the customer's address at the time of the order.
INSERT INTO orders (customer_id, order_date, shipping_address, status) VALUES
    ( 1, '2026-06-02 10:15', 'Hauptstraße 12, 10115 Berlin',                'Delivered'),   -- 1  Anna
    ( 2, '2026-06-06 19:02', 'Elbchaussee 45, 22763 Hamburg',               'Delivered'),   -- 2  Ben
    ( 3, '2026-06-11 08:47', 'Leopoldstraße 8, 80802 Munich',               'Delivered'),   -- 3  Clara
    ( 4, '2026-06-15 21:30', 'Torstraße 101, 10119 Berlin',                 'Delivered'),   -- 4  David
    ( 5, '2026-06-20 13:12', 'Ehrenstraße 3, 50672 Cologne',                'Delivered'),   -- 5  Emma
    ( 6, '2026-06-24 17:55', 'Schanzenstraße 27, 20357 Hamburg',            'Cancelled'),   -- 6  Felix (paid, then refunded)
    ( 1, '2026-06-29 11:08', 'Hauptstraße 12, 10115 Berlin',                'Delivered'),   -- 7  Anna
    ( 7, '2026-07-03 15:40', 'Sendlinger Straße 15, 80331 Munich',          'Delivered'),   -- 8  Greta
    ( 8, '2026-07-08 09:25', 'Löhrstraße 20, 56068 Koblenz',                'Delivered'),   -- 9  Hannah (card failed, then PayPal)
    ( 9, '2026-07-12 20:18', 'Zeil 88, 60313 Frankfurt',                    'Delivered'),   -- 10 Jonas
    (10, '2026-07-17 12:33', 'Königstraße 40, 70173 Stuttgart',             'Delivered'),   -- 11 Laura
    (11, '2026-07-21 18:01', 'Karl-Liebknecht-Straße 9, 04107 Leipzig',     'Delivered'),   -- 12 Maximilian
    ( 2, '2026-07-26 07:50', 'Elbchaussee 45, 22763 Hamburg',               'Delivered'),   -- 13 Ben
    (12, '2026-07-30 22:14', 'Prager Straße 21, 01069 Dresden',             'Cancelled'),   -- 14 Sophie (cancelled before payment)
    (13, '2026-08-04 16:45', 'Schadowstraße 33, 40212 Düsseldorf',          'Delivered'),   -- 15 Paul
    (14, '2026-08-09 10:05', 'Poppelsdorfer Allee 7, 53115 Bonn',           'Delivered'),   -- 16 Mia
    (15, '2026-08-14 14:30', 'Große Bleiche 14, 55116 Mainz',               'Delivered'),   -- 17 Lukas
    ( 3, '2026-08-19 19:20', 'Leopoldstraße 8, 80802 Munich',               'Delivered'),   -- 18 Clara
    (16, '2026-08-24 08:35', 'Breite Gasse 52, 90402 Nuremberg',            'Delivered'),   -- 19 Lea
    (17, '2026-08-29 17:10', 'Lister Meile 18, 30161 Hanover',              'Cancelled'),   -- 20 Elias (cancelled before payment)
    (18, '2026-09-03 12:40', 'Sögestraße 6, 28195 Bremen',                  'Delivered'),   -- 21 Marie
    (19, '2026-09-14 09:55', 'Kaiser-Joseph-Straße 11, 79098 Freiburg',     'Shipped'),   -- 22 Noah (bought on sale)
    (20, '2026-09-26 21:05', 'Hauptstraße 77, 69117 Heidelberg',            'Shipped'),   -- 23 Emilia
    ( 4, '2026-10-08 13:25', 'Torstraße 101, 10119 Berlin',                 'Shipped'),   -- 24 David
    (21, '2026-10-20 18:50', 'Ludgeristraße 29, 48143 Münster',             'Shipped'),   -- 25 Finn
    (22, '2026-10-30 11:15', 'Simeonstraße 4, 54290 Trier',                 'Shipped'),   -- 26 Lina
    (23, '2026-11-02 15:35', 'Königsplatz 2, 34117 Kassel',                 'Pending'),   -- 27 Leon (paid, not shipped yet)
    (24, '2026-11-04 20:40', 'Wilhelmstraße 36, 65183 Wiesbaden',           'Pending'),   -- 28 Ella (invoice not paid yet)
    ( 1, '2026-11-06 09:10', 'Hauptstraße 12, 10115 Berlin',                'Pending'),   -- 29 Anna (not paid yet)
    ( 5, '2026-11-07 16:20', 'Ehrenstraße 3, 50672 Cologne',                'Pending'),   -- 30 Emma (not paid yet)
    ( 9, '2026-11-08 12:00', 'Zeil 88, 60313 Frankfurt',                    'Pending'),   -- 31 Jonas (not paid yet)
    (13, '2026-11-09 19:45', 'Schadowstraße 33, 40212 Düsseldorf',          'Pending');   -- 32 Paul (not paid yet)



    -- ORDER ITEMS Table -- 36 lines: (order, product, quantity, price paid per piece)
--   order_item_id is numbered automatically.
--   Order 22: the Aero 14 was bought on sale for 1149.00 (today's price: 1199.00).
INSERT INTO order_items (order_id, product_id, quantity, unit_price) VALUES
    ( 1,  1, 1, 1199.00), ( 1,  9, 1,   79.00),
    ( 2, 20, 2,   39.90),
    ( 3, 25, 1,  349.00),
    ( 4,  5, 1,  999.00),
    ( 5, 31, 2,   29.90),
    ( 6, 15, 1,   14.99),
    ( 7, 32, 1,  119.00),
    ( 8,  6, 1,  399.00),
    ( 9,  2, 1,  549.00), ( 9, 13, 1,   29.90),
    (10, 26, 1,   69.00),
    (11, 21, 1,   34.50),
    (12, 12, 3,   14.90),
    (13, 10, 2,   39.90),
    (14, 34, 1,  189.00),
    (15, 16, 1,   12.99),
    (16, 27, 1,   49.90),
    (17,  7, 1,  649.00), (17, 12, 1,   14.90),
    (18, 28, 1,   34.90),
    (19, 22, 1,   29.90),
    (20,  4, 1,  299.00),
    (21, 35, 2,   19.90),
    (22,  1, 1, 1149.00),
    (23, 17, 1,   16.50),
    (24, 11, 1,   24.90), (24,  3, 1, 1599.00),
    (25, 29, 1,   44.90),
    (26,  8, 1,  149.00),
    (27, 23, 1,   24.00),
    (28, 24, 1,   44.00),
    (29, 14, 2,    9.90),
    (30, 18, 1,    9.99),
    (31, 27, 1,   49.90),
    (32, 31, 1,   29.90);




    -- PAYMENTS Table -- 27 payments
--   Order 6: refunded after the cancellation.  Order 9: card failed, then PayPal.
--   Order 28: invoice still pending.  Orders 14, 20 (cancelled) and 29-32 (pending): no payment.
INSERT INTO payments (order_id, payment_date, amount, payment_method, status) VALUES
    ( 1, '2026-06-02 10:16', 1278.00, 'PayPal',        'Completed'),
    ( 2, '2026-06-06 19:03',   79.80, 'Credit Card',   'Completed'),
    ( 3, '2026-06-14 08:47',  349.00, 'Bank Transfer', 'Completed'),
    ( 4, '2026-06-15 21:31',  999.00, 'PayPal',        'Completed'),
    ( 5, '2026-07-02 13:12',   59.80, 'Invoice',       'Completed'),
    ( 6, '2026-06-24 17:56',   14.99, 'Credit Card',   'Refunded'),
    ( 7, '2026-06-29 11:09',  119.00, 'PayPal',        'Completed'),
    ( 8, '2026-07-03 15:41',  399.00, 'Credit Card',   'Completed'),
    ( 9, '2026-07-08 09:26',  578.90, 'Credit Card',   'Failed'),
    ( 9, '2026-07-08 09:29',  578.90, 'PayPal',        'Completed'),
    (10, '2026-07-12 20:19',   69.00, 'PayPal',        'Completed'),
    (11, '2026-07-29 12:33',   34.50, 'Invoice',       'Completed'),
    (12, '2026-07-21 18:02',   44.70, 'Credit Card',   'Completed'),
    (13, '2026-07-26 07:51',   79.80, 'PayPal',        'Completed'),
    (15, '2026-08-07 16:45',   12.99, 'Bank Transfer', 'Completed'),
    (16, '2026-08-09 10:06',   49.90, 'PayPal',        'Completed'),
    (17, '2026-08-26 14:30',  663.90, 'Invoice',       'Completed'),
    (18, '2026-08-19 19:21',   34.90, 'Credit Card',   'Completed'),
    (19, '2026-08-24 08:36',   29.90, 'PayPal',        'Completed'),
    (21, '2026-09-06 12:40',   39.80, 'Bank Transfer', 'Completed'),
    (22, '2026-09-14 09:56', 1149.00, 'PayPal',        'Completed'),
    (23, '2026-10-08 21:05',   16.50, 'Invoice',       'Completed'),
    (24, '2026-10-08 13:26', 1623.90, 'Credit Card',   'Completed'),
    (25, '2026-10-20 18:51',   44.90, 'PayPal',        'Completed'),
    (26, '2026-10-30 11:16',  149.00, 'Credit Card',   'Completed'),
    (27, '2026-11-02 15:36',   24.00, 'PayPal',        'Completed'),
    (28, '2026-11-04 20:41',   44.00, 'Invoice',       'Pending');
 
 
COMMIT;  -- save everything