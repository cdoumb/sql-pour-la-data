-- Chapitre 9 : toutes les données (PostgreSQL)
-- Ce script peut être relancé : il supprime d'abord les anciennes tables.
-- CASCADE supprime aussi les vues construites sur ces tables.
DROP TABLE IF EXISTS transactions, clients, agents CASCADE;

CREATE TABLE clients (
    id_client        SERIAL PRIMARY KEY,
    nom              VARCHAR(50) NOT NULL,
    ville            VARCHAR(50) NOT NULL,
    date_inscription DATE        NOT NULL
);

CREATE TABLE transactions (
    id_transaction   SERIAL PRIMARY KEY,
    id_client        INT           NOT NULL REFERENCES clients (id_client),
    type_transaction VARCHAR(20)   NOT NULL,  -- depot, retrait, transfert, paiement
    montant          NUMERIC(12,0) NOT NULL,  -- en FCFA
    date_transaction DATE          NOT NULL,
    statut           VARCHAR(10)   NOT NULL   -- reussi, echoue
);

INSERT INTO clients (nom, ville, date_inscription) VALUES
    ('Awa Diop',          'Dakar',   '2025-01-15'),
    ('Moussa Traoré',     'Bamako',  '2025-03-02'),
    ('Fatou Sow',         'Thiès',   '2025-06-20'),
    ('Ibrahima Ndiaye',   'Mbour',   '2025-09-10'),
    ('Aminata Keita',     'Bamako',  '2026-01-05'),
    ('Cheikh Fall',       'Dakar',   '2026-02-18'),
    ('Mariam Coulibaly',  'Abidjan', '2026-04-22'),
    ('Ousmane Ba',        'Dakar',   '2026-07-30');

INSERT INTO transactions (id_client, type_transaction, montant, date_transaction, statut) VALUES
    (1, 'depot',     50000, '2026-10-03', 'reussi'),
    (2, 'retrait',   20000, '2026-10-05', 'reussi'),
    (3, 'transfert', 15000, '2026-10-07', 'reussi'),
    (1, 'paiement',   8500, '2026-10-10', 'reussi'),
    (4, 'depot',    100000, '2026-10-12', 'reussi'),
    (5, 'transfert', 30000, '2026-10-15', 'echoue'),
    (6, 'retrait',   45000, '2026-10-18', 'reussi'),
    (7, 'depot',     75000, '2026-10-21', 'reussi'),
    (2, 'paiement',  12000, '2026-10-25', 'reussi'),
    (8, 'transfert', 22000, '2026-10-28', 'reussi'),
    (1, 'depot',     60000, '2026-11-02', 'reussi'),
    (3, 'retrait',   10000, '2026-11-03', 'reussi'),
    (4, 'paiement',   5000, '2026-11-05', 'reussi'),
    (2, 'transfert', 40000, '2026-11-07', 'reussi'),
    (5, 'depot',     25000, '2026-11-09', 'reussi'),
    (6, 'transfert', 18000, '2026-11-12', 'echoue'),
    (7, 'paiement',   9500, '2026-11-14', 'reussi'),
    (1, 'retrait',   35000, '2026-11-16', 'reussi'),
    (8, 'depot',     80000, '2026-11-18', 'reussi'),
    (3, 'paiement',   7000, '2026-11-20', 'reussi'),
    (4, 'transfert', 55000, '2026-11-22', 'reussi'),
    (2, 'depot',     90000, '2026-11-25', 'reussi'),
    (6, 'paiement',  15000, '2026-11-27', 'reussi'),
    (5, 'retrait',   20000, '2026-11-29', 'reussi');

-- Réseau d'agents (qui supervise qui)
CREATE TABLE agents (
    id_agent       INT PRIMARY KEY,
    nom            VARCHAR(50) NOT NULL,
    id_superviseur INT REFERENCES agents (id_agent)
);
INSERT INTO agents (id_agent, nom, id_superviseur) VALUES
(1, 'Khady Sarr',     NULL),
(2, 'Modou Gueye',    1),
(3, 'Sira Diallo',    1),
(4, 'Pape Faye',      2),
(5, 'Nafi Cissé',     2),
(6, 'Boubacar Sidibé',3),
(7, 'Adja Mbaye',     4);