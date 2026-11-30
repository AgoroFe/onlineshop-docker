/*
Symbol	Meaning	Example
||	exactly one	each order has exactly one customer
o{	zero or many	a customer has 0..many orders
|{	one or many	an order has at least one order item
|o	zero or one	a category has 0 or 1 parent 
*/


erDiagram
    CUSTOMERS   ||--o{ ORDERS      : places  --each order has exactly one customer
    CATEGORIES  ||--o{ PRODUCTS    : groups
    CATEGORIES  |o--o{ CATEGORIES  : "parent of"
    ORDERS      ||--|{ ORDER_ITEMS : contains
    PRODUCTS    ||--o{ ORDER_ITEMS : "appears in"
    ORDERS      ||--o{ PAYMENTS    : "is paid by"

    CUSTOMERS {
        int         customer_id  PK
        varchar     first_name   "NOT NULL"
        varchar     last_name    "NOT NULL"
        varchar     email        UK "NOT NULL, CHECK format"
        varchar     address
        varchar     phone_number
        timestamptz created_at   "DEFAULT now()"
    }

    CATEGORIES {
        int     category_id         PK
        varchar name                UK "NOT NULL"
        text    description
        int     parent_category_id  FK "ON DELETE SET NULL"
    }

    PRODUCTS {
        int     product_id   PK
        int     category_id  FK "NOT NULL, ON DELETE RESTRICT"
        varchar sku          UK "NOT NULL"
        varchar name         "NOT NULL"
        numeric price        "CHECK >= 0"
        int     stock_qty    "DEFAULT 0, CHECK >= 0"
        
    }

    ORDERS {
        int         order_id     PK
        int         customer_id  FK "NOT NULL, ON DELETE RESTRICT"
        timestamptz order_date   "DEFAULT now()"
        varchar     shipping_address "NOT NULL"
        varchar     status       "Pending, Shipped, Delivered, Cancelled"
    }

    ORDER_ITEMS {
        int     order_item_id PK
        int     order_id    FK "ON DELETE CASCADE, UNIQUE (order_id, product_id)"
        int     product_id  FK "ON DELETE RESTRICT"
        int     quantity    "CHECK > 0"
        numeric unit_price  "price at time of purchase"
    }

    PAYMENTS {
        int         payment_id  PK
        int         order_id    FK "NOT NULL, ON DELETE CASCADE"
        numeric     amount      "CHECK > 0"
        varchar     payment_method      "Credit Card, PayPal, Bank Transfer, Invoice"
        varchar     status      "Pending, Completed, Failed, Refunded"
        timestamptz payment_date     "DEFAULT now()"
    }