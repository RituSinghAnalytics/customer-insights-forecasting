USE CustomerInsightsDB;
GO

-- Dates and prices are stored as text so that invalid values can be loaded
CREATE TABLE raw.customers (
    customer_id      INT,
    customer_name    VARCHAR(150),
    segment          VARCHAR(50),
    region           VARCHAR(50),
    city             VARCHAR(80),
    email            VARCHAR(150),
    signup_date      VARCHAR(30),
    credit_limit     VARCHAR(30)
);

CREATE TABLE raw.products (
    product_id       INT,
    product_name     VARCHAR(150),
    category         VARCHAR(50),
    unit_price       VARCHAR(30),
    unit_cost        VARCHAR(30)
);

CREATE TABLE raw.orders (
    order_id         BIGINT,
    order_date       VARCHAR(30),
    customer_id      INT,
    product_id       INT,
    quantity         INT,
    unit_price       VARCHAR(30),
    discount_pct     VARCHAR(10),
    order_status     VARCHAR(30)
);
GO