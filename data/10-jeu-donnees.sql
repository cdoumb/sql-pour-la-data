-- Chapitre 10 : un gros jeu de données fictif (PostgreSQL)
-- Ce script peut être relancé. Il REMPLACE les tables clients et transactions.
DROP TABLE IF EXISTS tx_part, transactions, clients CASCADE;

CREATE TABLE clients (
    id_client INT PRIMARY KEY,
    nom       VARCHAR(50) NOT NULL,
    telephone VARCHAR(20) NOT NULL,
    ville     VARCHAR(50) NOT NULL
);

INSERT INTO clients
SELECT g,
       'Client ' || g,
       '77' || LPAD(g::text, 7, '0'),
       (ARRAY['Dakar','Bamako','Thiès','Mbour','Abidjan'])[1 + g % 5]
FROM generate_series(1, 100000) AS g;

CREATE TABLE transactions (
    id_transaction   INT PRIMARY KEY,
    id_client        INT           NOT NULL REFERENCES clients (id_client),
    type_transaction VARCHAR(20)   NOT NULL,
    montant          NUMERIC(12,0) NOT NULL,  -- en FCFA
    date_transaction DATE          NOT NULL,
    statut           VARCHAR(10)   NOT NULL
);

INSERT INTO transactions
SELECT g,
       1 + (g::bigint * 7919) % 100000,
       (ARRAY['depot','retrait','transfert','paiement'])[1 + g % 4],
       500 + (g::bigint * 7717) % 200000,
       DATE '2024-01-01' + ((g - 1)::bigint * 1096 / 1000000)::int,
       CASE WHEN g % 50 = 0 THEN 'echoue' ELSE 'reussi' END
FROM generate_series(1, 1000000) AS g;

VACUUM ANALYZE clients;
VACUUM ANALYZE transactions;