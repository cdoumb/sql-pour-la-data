-- Chapitre 7 : jeu de données (PostgreSQL)
-- Données volontairement « sales » : espaces parasites, NULL, chaînes vides,
-- vente négative, quantité à zéro.

DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS customers;

CREATE TABLE customers (
    customer_id INT PRIMARY KEY,
    first_name  VARCHAR(50),
    last_name   VARCHAR(50),
    country     VARCHAR(50),
    score       INT,
    phone       VARCHAR(20)
);

INSERT INTO customers (customer_id, first_name, last_name, country, score, phone) VALUES
(1, 'Maria',  'Garcia', 'Germany', 350,  '771234567'),
(2, 'John',   'Steel',  'USA',     900,  NULL),
(3, '  Ali ', 'Diop',   'Senegal', NULL, ''),
(4, 'Anna',   NULL,     'USA',     NULL, '   '),
(5, 'Sam',    'Traore', 'Mali',    750,  '765432109');

CREATE TABLE orders (
    order_id    INT PRIMARY KEY,
    customer_id INT,
    order_date  DATE,
    ship_date   DATE,
    sales       INT,
    quantity    INT
);

INSERT INTO orders (order_id, customer_id, order_date, ship_date, sales, quantity) VALUES
(1001, 1, '2025-01-10', '2025-01-15',  60, 3),
(1002, 2, '2025-01-25', '2025-02-02',  30, 0),
(1003, 3, '2025-02-14', '2025-02-16',  15, 5),
(1004, 1, '2025-03-05', '2025-03-09',  45, 3),
(1005, 5, '2025-08-20', NULL,         -20, 2),
(1006, 2, '2025-12-31', '2026-01-03',  80, 4);