# Chapitre 09 : Sous-requêtes, CTE, vues, CTAS et tables temporaires

> **À la fin de ce chapitre, tu sauras** découper une question compliquée en petites étapes, et choisir où ranger le résultat de chaque étape.

> **SGBD : PostgreSQL.** Les vidéos de Baraa utilisent SQL Server : les encadrés « Autres SGBD » signalent les différences.

---

## 0. Charger les données (avec pgAdmin)

1. Dans pgAdmin, clique sur ta base de données.
2. Ouvre le **Query Tool** (menu *Tools → Query Tool*).
3. Copie tout le script ci-dessous et colle-le.
4. Clique sur Run (ou appuie sur **F5**).
5. Vérifie avec `SELECT COUNT(*) FROM transactions;` : tu dois obtenir **24**.

> Autre possibilité : télécharger [`data/09-jeu-donnees.sql`](../data/09-jeu-donnees.sql), puis l'ouvrir dans le Query Tool avec l'icône dossier **Open File** avant de cliquer sur Run.

>  Ce script **remplace** les tables `clients`, `transactions` et `agents` si elles existent déjà.

<details>
<summary><b>Voir le script à copier</b></summary>

```sql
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
```

</details>

Tu as maintenant trois tables :

| Table | Contenu |
|---|---|
| `clients` | 8 clients (nom, ville) |
| `transactions` | 24 opérations (dépôt, retrait, transfert, paiement) |
| `agents` | 7 agents, et qui est le chef de qui |

---

## 1. Le contexte : pourquoi ces techniques ?

### Dans une vraie entreprise

Plusieurs personnes utilisent la **même base** : analystes financiers, data analysts, data engineers, data scientists, responsables métier. Chacun écrit ses propres requêtes, et des problèmes apparaissent :

| Problème | Exemple | Ce qui aide |
|---|---|---|
| **Répétition** | cinq personnes réécrivent la même jointure | vue |
| **Lenteur** | un rapport recalcule tout à chaque ouverture | vue matérialisée, CTAS |
| **Complexité** | une requête de 100 lignes illisible | CTE, sous-requête |
| **Charge sur le serveur** | la même grosse requête lancée toute la journée | vue matérialisée, CTAS |
| **Sécurité** | tout le monde voit toutes les colonnes | vue |
| **Essais risqués** | on veut nettoyer des données sans abîmer l'original | table temporaire |

Pour comprendre ces solutions, il faut d'abord savoir **où PostgreSQL travaille et range les choses**.

### Les composantes du serveur

Imagine un **restaurant** : le moteur est le cuisinier, le disque est la réserve, la RAM est le plan de travail.

```
        Toi (pgAdmin) : le client
                 |
                 |  requête SQL          ^  résultat
                 v                       |
   +-------------------------------------------------+
   |               SERVEUR PostgreSQL                |
   |                                                 |
   |   MOTEUR (database engine) : exécute            |
   |        |                                        |
   |   RAM : rapide, limitée, temporaire             |
   |     - cache des données lues                    |
   |     - mémoire de travail (tris, calculs)        |
   |        |                                        |
   |   DISQUE : plus lent, grand, permanent          |
   |     - données des utilisateurs (tables)         |
   |     - catalogue système (métadonnées)           |
   |     - espace temporaire                         |
   +-------------------------------------------------+
```

#### Le moteur (*database engine*)

C'est le **cerveau**. Il reçoit ta requête, vérifie qu'elle est correcte, choisit la meilleure façon de l'exécuter, lit les données et te renvoie le résultat.

pgAdmin n'est **pas** le moteur : c'est seulement l'écran qui lui envoie tes requêtes.

#### La RAM : rapide mais temporaire

Tout ce qui est en RAM disparaît si le serveur s'arrête. PostgreSQL l'utilise surtout pour :

| Zone | Nom dans PostgreSQL | Rôle |
|---|---|---|
| Cache | `shared_buffers` | garder les données lues récemment, pour éviter de retourner sur le disque |
| Mémoire de travail | `work_mem` | faire les tris, les regroupements, certaines jointures |
| Mémoire des tables temporaires | `temp_buffers` | garder en mémoire une partie de tes tables temporaires |

#### Le disque : lent mais permanent

| Zone | Contenu |
|---|---|
| **Données des utilisateurs** | tes tables : `clients`, `transactions`, `agents` |
| **Catalogue système** | les informations **sur** les tables : noms, colonnes, types, définitions des vues |
| **Espace temporaire** | les tables temporaires, et les fichiers créés quand un calcul ne tient pas en RAM |

Les informations du catalogue s'appellent des **métadonnées** : des données sur les données. Tu peux les lire :

```sql
SELECT column_name, data_type
FROM information_schema.columns
WHERE table_name = 'transactions'
ORDER BY ordinal_position;
```

> **Autres SGBD :** SQL Server regroupe son espace temporaire dans une base appelée `tempdb`. PostgreSQL n'a pas de `tempdb`.

### Que se passe-t-il quand tu exécutes une requête ?

Pour `SELECT * FROM transactions;` :

1. pgAdmin envoie la requête au serveur.
2. Le moteur vérifie la requête et prépare un plan.
3. Il cherche les données dans le **cache** (RAM).
4. Si elles n'y sont pas, il les lit sur le **disque** et les place dans le cache.
5. Il renvoie le résultat à pgAdmin.

### Où va chaque technique ?

| Technique | Ce qui est gardé | Où |
|---|---|---|
| Sous-requête, CTE | un résultat intermédiaire, le temps de la requête | RAM (disque temporaire si c'est trop gros) |
| Table temporaire | des données, le temps de ta connexion | espace temporaire (avec `temp_buffers` en RAM) |
| Vue | le **texte** de la requête | catalogue système |
| CTAS | une vraie table | données des utilisateurs, sur disque |
| Vue matérialisée | la requête **et** son résultat | catalogue pour la requête, disque pour le résultat |

> **À retenir :** la RAM sert à aller vite, le disque sert à conserver.

### L'idée commune aux cinq techniques

Une question difficile se résout **par étapes**. « Quelles transactions dépassent la moyenne ? » : d'abord calculer la moyenne, puis comparer. Les techniques diffèrent surtout par **la durée de vie** du résultat d'une étape.

---

## 2. La sous-requête : une requête dans une requête

### L'idée

On met un `SELECT` **entre parenthèses** à l'intérieur d'un autre. PostgreSQL calcule ce qui est entre parenthèses, puis s'en sert.

### Pas à pas

**Étape 1 :** la moyenne des transactions réussies.

```sql
SELECT AVG(montant) FROM transactions WHERE statut = 'reussi';
-- environ 36 318
```

**Étape 2 :** au lieu de recopier ce nombre à la main, on colle la requête à sa place.

```sql
SELECT id_transaction, montant
FROM transactions
WHERE statut = 'reussi'
  AND montant > (SELECT AVG(montant) FROM transactions WHERE statut = 'reussi')
ORDER BY montant DESC;
```

Résultat : 9 transactions. Si de nouvelles données arrivent, la moyenne se recalcule toute seule.

### Quand la sous-requête renvoie une liste : `IN`

« Les transactions des clients de Dakar » :

```sql
SELECT id_transaction, id_client, montant
FROM transactions
WHERE id_client IN (SELECT id_client FROM clients WHERE ville = 'Dakar');
```

La parenthèse donne la liste `1, 6, 8`. `IN` garde les lignes dont le client est dans cette liste.

### Dans `FROM` : une table provisoire

« En moyenne, combien un client a-t-il dépensé au total ? » On calcule d'abord le total de chaque client, puis la moyenne de ces totaux.

```sql
SELECT ROUND(AVG(total), 2) AS total_moyen
FROM (
    SELECT id_client, SUM(montant) AS total
    FROM transactions
    WHERE statut = 'reussi'
    GROUP BY id_client
) AS totaux;
-- 99875.00
```

`AS totaux` donne un nom à cette table provisoire.

### Vérifier qu'une ligne existe : `EXISTS`

« Quels clients ont au moins un échec ? »

```sql
SELECT nom
FROM clients c
WHERE EXISTS (
    SELECT 1
    FROM transactions t
    WHERE t.id_client = c.id_client
      AND t.statut = 'echoue'
);
-- Aminata Keita, Cheikh Fall
```

Lis-le comme ceci : PostgreSQL prend un client, puis demande « existe-t-il une transaction échouée pour **lui** ? ». Si oui, il garde le client. Puis il passe au suivant.

- `SELECT 1` : on veut seulement savoir si une ligne existe, pas ce qu'elle contient.
- `NOT EXISTS` fait l'inverse.
- Cette sous-requête utilise `c.id_client`, qui vient de la requête du dehors : on dit qu'elle est **corrélée**.

### `ANY` et `ALL`

- `montant > ANY (liste)` : plus grand qu'**au moins un** élément.
- `montant > ALL (liste)` : plus grand que **tous** les éléments.

```sql
-- Les dépôts plus gros que tous les retraits
SELECT id_transaction, montant
FROM transactions
WHERE type_transaction = 'depot'
  AND montant > ALL (SELECT montant FROM transactions
                     WHERE type_transaction = 'retrait');
```

###  Le piège de `NOT IN`

`NULL` veut dire « valeur inconnue ». Si la liste d'un `NOT IN` contient un `NULL`, la requête ne renvoie **rien**.

Khady est la cheffe de tous : elle n'a pas de chef, donc sa case `id_superviseur` est `NULL`.

```sql
-- Qui n'est le chef de personne ? Ceci renvoie 0 ligne
SELECT nom FROM agents
WHERE id_agent NOT IN (SELECT id_superviseur FROM agents);

-- Solution : retirer les NULL de la liste
SELECT nom FROM agents
WHERE id_agent NOT IN (SELECT id_superviseur FROM agents
                       WHERE id_superviseur IS NOT NULL);
-- Nafi Cissé, Boubacar Sidibé, Adja Mbaye
```

---

## 3. La CTE : donner un nom à une étape

### L'idée

Une CTE fait souvent le même travail qu'une sous-requête, mais on écrit l'étape **en haut**, avec un **nom**. La requête se lit alors de haut en bas.

```sql
WITH totaux AS (                      -- étape 1 : total par client
    SELECT id_client, SUM(montant) AS total
    FROM transactions
    WHERE statut = 'reussi'
    GROUP BY id_client
)
SELECT c.nom, t.total                 -- étape 2 : on utilise "totaux"
FROM totaux t
JOIN clients c ON c.id_client = t.id_client
ORDER BY t.total DESC;
```

La CTE disparaît dès que la requête est finie.

### Plusieurs étapes

Un seul `WITH`, et une virgule entre les étapes.

```sql
WITH totaux AS (
    SELECT id_client, SUM(montant) AS total
    FROM transactions
    WHERE statut = 'reussi'
    GROUP BY id_client
),
segments AS (
    SELECT id_client, total,
           CASE WHEN total >= 150000 THEN 'Or'
                WHEN total >= 100000 THEN 'Argent'
                ELSE 'Bronze'
           END AS segment
    FROM totaux
)
SELECT * FROM segments ORDER BY total DESC;
```

### La CTE récursive : répéter une étape

Elle sert quand on doit avancer **niveau par niveau** : le chef, puis son équipe, puis l'équipe de son équipe.

Elle a deux morceaux :

1. le **départ** ;
2. la **répétition**, qui repart de ce qu'on vient de trouver.

Commençons par compter de 1 à 5 :

```sql
WITH RECURSIVE compteur AS (
    SELECT 1 AS n                      -- départ
    UNION ALL
    SELECT n + 1 FROM compteur         -- répétition
    WHERE n < 5                        -- quand s'arrêter
)
SELECT * FROM compteur;
```

Même principe avec les agents : on part de Khady, puis on cherche à chaque tour les personnes dirigées par celles du tour précédent.

```sql
WITH RECURSIVE equipe AS (
    SELECT id_agent, nom, 1 AS niveau
    FROM agents
    WHERE id_superviseur IS NULL       -- départ : la cheffe

    UNION ALL

    SELECT a.id_agent, a.nom, e.niveau + 1
    FROM agents a
    JOIN equipe e ON a.id_superviseur = e.id_agent
)
SELECT niveau, nom FROM equipe ORDER BY niveau, id_agent;
```

| niveau | noms |
|---|---|
| 1 | Khady |
| 2 | Modou, Sira |
| 3 | Pape, Nafi, Boubacar |
| 4 | Adja |

> **Autres SGBD :** SQL Server écrit `WITH` sans le mot `RECURSIVE`.

---

## 4. La vue : enregistrer une requête

### L'idée

Une vue est une requête **enregistrée sous un nom**. On l'utilise ensuite comme une table. Elle ne garde **pas les données** : à chaque appel, la requête est relancée, donc le résultat est toujours à jour.

```sql
CREATE OR REPLACE VIEW v_transactions_detail AS
SELECT t.id_transaction, c.nom, c.ville,
       t.type_transaction, t.montant, t.date_transaction, t.statut
FROM transactions t
JOIN clients c ON c.id_client = t.id_client;

-- Plus besoin de réécrire la jointure
SELECT ville, SUM(montant) AS total
FROM v_transactions_detail
WHERE statut = 'reussi'
GROUP BY ville
ORDER BY total DESC;
```

### À quoi ça sert ?

- **Ne pas répéter** la même jointure partout.
- **Simplifier** la vie de ceux qui lisent les données.
- **Cacher** des colonnes : on donne accès à la vue et pas aux tables.

```sql
-- Les transactions de Dakar, sans les noms
CREATE OR REPLACE VIEW v_dakar_anonyme AS
SELECT id_transaction, type_transaction, montant, date_transaction, statut
FROM v_transactions_detail
WHERE ville = 'Dakar';
```

Pour supprimer une vue : `DROP VIEW nom_de_la_vue;`

### La vue matérialisée

Ici, PostgreSQL **garde le résultat**. La lecture est plus rapide, mais il faut demander la mise à jour avec `REFRESH`.

```sql
CREATE MATERIALIZED VIEW mv_ventes_mensuelles AS
SELECT date_trunc('month', date_transaction)::date AS mois,
       SUM(montant) AS total
FROM transactions
WHERE statut = 'reussi'
GROUP BY 1;

REFRESH MATERIALIZED VIEW mv_ventes_mensuelles;
```

`date_trunc('month', ...)` ramène chaque date au 1er jour de son mois.

> **Autres SGBD :** SQL Server propose les « vues indexées » ; MySQL n'a pas de vue matérialisée.

---

## 5. CTAS : faire une photo

`CREATE TABLE ... AS SELECT` crée une **vraie table** avec le résultat d'une requête.

```sql
CREATE TABLE snapshot_resume AS
SELECT statut, COUNT(*) AS nb, SUM(montant) AS total
FROM transactions
GROUP BY statut;
```

C'est une **photo** : si `transactions` change ensuite, `snapshot_resume` ne change pas. Les clés et les contraintes des tables d'origine ne sont pas copiées.

> **Autres SGBD :** SQL Server écrit `SELECT ... INTO nouvelle_table FROM ...`.

---

## 6. La table temporaire : un brouillon

Une table temporaire n'existe que pendant **ta connexion**. Tu peux la modifier sans toucher aux vraies données.

```sql
CREATE TEMP TABLE tmp_tx AS
SELECT * FROM transactions;

DELETE FROM tmp_tx WHERE statut = 'echoue';

SELECT COUNT(*) FROM tmp_tx;        -- 22
SELECT COUNT(*) FROM transactions;  -- 24 : rien n'a changé
```

Dans pgAdmin, la table disparaît quand la connexion du Query Tool se ferme.

> **Autres SGBD :** SQL Server écrit `#nom_table` au lieu du mot `TEMP`.

---

## 7. Laquelle choisir ?

| Je veux... | J'utilise | Le résultat dure |
|---|---|---|
| un petit calcul au milieu d'une requête | sous-requête | le temps de la requête |
| plusieurs étapes bien lisibles | CTE | le temps de la requête |
| un brouillon à modifier | table temporaire | le temps de la connexion |
| réutiliser une requête, toujours à jour | vue | jusqu'au `DROP` |
| la même chose, mais plus rapide à lire | vue matérialisée | jusqu'au `DROP`, à rafraîchir |
| garder une photo | CTAS | jusqu'au `DROP` |

---

## 8. Teste-toi

1. Qu'est-ce qu'une sous-requête ?
2. Quand une sous-requête est-elle corrélée ?
3. Quel est l'avantage d'une CTE ?
4. Une vue garde-t-elle les données ?
5. Quelle différence entre une vue et un CTAS ?

<details>
<summary>Réponses</summary>

1. Un `SELECT` placé à l'intérieur d'une autre requête.
2. Quand elle utilise une colonne de la requête du dehors.
3. Chaque étape a un nom et la requête se lit de haut en bas.
4. Non, seulement la requête.
5. La vue est toujours à jour ; la table créée par CTAS est une photo.

</details>

---

## 9. Pour s'entraîner

[Exercices et solutions](../exercices_solutions/09-techniques-avancees-exercices.md)

## Sources

- Data with Baraa, cours SQL (YouTube).
- Documentation officielle de PostgreSQL.
- Alan Beaulieu, *Learning SQL*.