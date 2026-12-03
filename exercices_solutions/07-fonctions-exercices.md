
## 7.11 Exercices et solutions

> **Conseil** : essaie chaque exercice **sans regarder la solution**, puis compare. Les résultats attendus sont indiqués pour que tu puisses vérifier.
> Avant de commencer, exécute le script [`data/07-jeu-donnees.sql`](../data/07-jeu-donnees.sql).

<details>
<summary>Voir le script de création des tables</summary>

```sql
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
```
</details>

### Niveau 1 — Chaînes de caractères

#### Exercice 1 — Nom complet

Affiche le nom complet de chaque client (`first_name` suivi d'un espace puis de `last_name`) avec `CONCAT`. Que remarques-tu pour les clients 3 et 4 ?

<details>
<summary>Solution</summary>

```sql
SELECT customer_id,
       CONCAT(first_name, ' ', last_name) AS full_name
FROM customers;
```

| customer_id | full_name |
|---|---|
| 1 | Maria Garcia |
| 2 | John Steel |
| 3 | `  Ali  Diop` (espaces parasites) |
| 4 | `Anna ` (espace final, car `last_name` est NULL) |
| 5 | Sam Traore |

`CONCAT` traite le NULL comme une chaîne vide, donc il n'y a pas d'erreur, mais le résultat contient des espaces inutiles. Avec l'opérateur `||` (`first_name || ' ' || last_name`), le client 4 donnerait **NULL**. Voir l'exercice 2.
</details>

#### Exercice 2 — Nom complet propre

Corrige l'exercice 1 : le nom complet ne doit contenir aucun espace en trop. Écris deux versions : (a) avec `CONCAT` et `TRIM`, (b) avec `CONCAT_WS`.

<details>
<summary>Solution</summary>

```sql
-- (a) CONCAT + TRIM
SELECT customer_id,
       TRIM(CONCAT(TRIM(first_name), ' ', COALESCE(last_name, ''))) AS full_name_a
FROM customers;

-- (b) CONCAT_WS : ignore le NULL et n'ajoute pas de séparateur en trop
SELECT customer_id,
       CONCAT_WS(' ', TRIM(first_name), last_name) AS full_name_b
FROM customers;
```

| customer_id | full_name |
|---|---|
| 1 | Maria Garcia |
| 2 | John Steel |
| 3 | Ali Diop |
| 4 | Anna |
| 5 | Sam Traore |

**Explication** : (a) on nettoie le prénom, on remplace le NULL du nom par une chaîne vide, on concatène, puis on retire l'espace final avec un second `TRIM`. (b) est plus court : `CONCAT_WS` saute les NULL et ne met le séparateur qu'entre deux valeurs présentes.
</details>

#### Exercice 3 — Détecter les prénoms avec espaces

Liste les clients dont le prénom contient des espaces au début ou à la fin.

<details>
<summary>Solution</summary>

```sql
SELECT customer_id, first_name
FROM customers
WHERE first_name <> TRIM(first_name);
```

Résultat : le client **3** (`'  Ali '`).

**Explication** : on compare la valeur à sa version nettoyée. Si elles diffèrent, c'est qu'il y avait des espaces. En PostgreSQL, la comparaison de texte est exacte, donc même un espace final seul est détecté. Une alternative est `LENGTH(first_name) <> LENGTH(TRIM(first_name))`. Les prénoms NULL ne sont pas renvoyés (comparer à NULL donne « inconnu »).
</details>

#### Exercice 4 — Code pays

Crée un code pays à 2 lettres en majuscules à partir des deux premières lettres de `country`.

<details>
<summary>Solution</summary>

```sql
SELECT country,
       UPPER(LEFT(country, 2)) AS country_code
FROM customers;
```

| country | country_code |
|---|---|
| Germany | GE |
| USA | US |
| Senegal | SE |
| USA | US |
| Mali | MA |
</details>

#### Exercice 5 — Supprimer le premier caractère

Pour chaque prénom nettoyé, affiche le prénom **sans sa première lettre**.

<details>
<summary>Solution</summary>

```sql
SELECT first_name,
       SUBSTRING(TRIM(first_name), 2) AS sans_premiere_lettre
FROM customers;
```

| first_name | sans_premiere_lettre |
|---|---|
| Maria | aria |
| John | ohn |
| `  Ali ` | li |
| Anna | nna |
| Sam | am |

En PostgreSQL, le nombre de caractères de `SUBSTRING` est facultatif : sans lui, on prend tout jusqu'à la fin. (En SQL Server, il faudrait écrire `SUBSTRING(TRIM(x), 2, LEN(TRIM(x)))`.)
</details>

#### Exercice 6 — Remplacer du texte

Remplace `USA` par `United States` dans la colonne `country`.

<details>
<summary>Solution</summary>

```sql
SELECT country,
       REPLACE(country, 'USA', 'United States') AS country_full
FROM customers;
```

Les clients 2 et 4 affichent `United States`, les autres sont inchangés. `REPLACE` est sensible à la casse en PostgreSQL : `usa` ne serait pas remplacé.
</details>

### Niveau 2 — Nombres

#### Exercice 7 — Prix unitaire sans erreur

Calcule le prix unitaire (`sales / quantity`) arrondi à 2 décimales. La commande 1002 a une quantité de 0 : ta requête ne doit **pas** planter.

<details>
<summary>Solution</summary>

```sql
SELECT order_id,
       ROUND(sales::numeric / NULLIF(quantity, 0), 2) AS unit_price
FROM orders;
```

| order_id | unit_price |
|---|---|
| 1001 | 20.00 |
| 1002 | NULL |
| 1003 | 3.00 |
| 1004 | 15.00 |
| 1005 | -10.00 |
| 1006 | 20.00 |

**Explication** :
- `NULLIF(quantity, 0)` transforme le 0 en NULL, donc la division renvoie NULL au lieu de `ERROR: division by zero`.
- `sales::numeric` force une division décimale : sans cela, `15 / 5` serait une division entière. Le type `NUMERIC` est aussi celui qu'accepte `ROUND(x, 2)`.
</details>

#### Exercice 8 — Corriger les ventes négatives

Affiche `sales` et sa valeur absolue. Quelle commande est concernée ? Pourquoi faut-il être prudent avant de corriger ?

<details>
<summary>Solution</summary>

```sql
SELECT order_id, sales, ABS(sales) AS sales_abs
FROM orders;
```

La commande **1005** passe de `-20` à `20`.

**Prudence** : `ABS` n'est justifié que si le négatif est une **erreur de saisie**. Un montant négatif peut être un remboursement ou un avoir légitime. Confirme avec le métier avant de transformer.
</details>

### Niveau 3 — Dates

#### Exercice 9 — Décomposer une date

Pour chaque commande, affiche l'année, le numéro du mois, le nom du mois et le trimestre de `order_date`.

<details>
<summary>Solution</summary>

```sql
SELECT order_id,
       EXTRACT(YEAR    FROM order_date)::int AS annee,
       EXTRACT(MONTH   FROM order_date)::int AS mois_num,
       TO_CHAR(order_date, 'FMMonth')        AS mois_nom,
       EXTRACT(QUARTER FROM order_date)::int AS trimestre
FROM orders;
```

Exemple pour la commande 1005 (`2025-08-20`) : `2025 | 8 | August | 3`.

Le nom du mois est en anglais par défaut ; avec `'TMMonth'`, il suit la langue configurée dans `lc_time`.
</details>

#### Exercice 10 — Commandes de février

Affiche les commandes passées en février, (a) avec `EXTRACT`, puis (b) avec un intervalle de dates. Laquelle est préférable sur une grande table ?

<details>
<summary>Solution</summary>

```sql
-- (a) Avec EXTRACT
SELECT * FROM orders
WHERE EXTRACT(MONTH FROM order_date) = 2;

-- (b) Avec un intervalle (préférable)
SELECT * FROM orders
WHERE order_date >= '2025-02-01'
  AND order_date <  '2025-03-01';
```

Résultat : la commande **1003**.

**Pourquoi (b)** : appliquer `EXTRACT()` à la colonne empêche souvent d'utiliser l'index sur `order_date`. Notons aussi que (a) renverrait les commandes de février de **toutes** les années, alors que (b) cible février 2025.
</details>

#### Exercice 11 — Délai de livraison

Calcule le nombre de jours entre `order_date` et `ship_date`. Que se passe-t-il pour la commande 1005 ?

<details>
<summary>Solution</summary>

```sql
SELECT order_id,
       ship_date - order_date AS shipping_days
FROM orders;
```

| order_id | shipping_days |
|---|---|
| 1001 | 5 |
| 1002 | 8 |
| 1003 | 2 |
| 1004 | 4 |
| 1005 | NULL |
| 1006 | 3 |

La commande 1005 n'a pas de `ship_date` (NULL) : le résultat est donc NULL. C'est cohérent, la commande n'est pas encore expédiée. En PostgreSQL, soustraire deux `DATE` donne directement un nombre de jours (l'équivalent de `DATEDIFF(DAY, ...)` de SQL Server).
</details>

#### Exercice 12 — Livraison estimée et fin de mois

Pour chaque commande, calcule (a) une date de livraison estimée = `order_date` + 7 jours, (b) le dernier jour du mois de la commande.

<details>
<summary>Solution</summary>

```sql
SELECT order_id,
       order_date + 7 AS estimated_delivery,
       (DATE_TRUNC('month', order_date)
        + INTERVAL '1 month' - INTERVAL '1 day')::date AS end_of_month
FROM orders;
```

Exemple pour la commande 1001 : `2025-01-17` et `2025-01-31`.
Pour la commande 1006 (`2025-12-31`) : `2026-01-07` et `2025-12-31`.

**Explication** : `date + entier` ajoute des jours. Pour la fin de mois, on tronque au premier jour du mois, on ajoute un mois, on retire un jour, puis `::date` supprime l'heure.
</details>

#### Exercice 13 — Formater et convertir

Pour chaque commande, affiche :
(a) `order_date` au format `DD/MM/YYYY` ;
(b) `order_date` sous la forme `Friday 10 January 2025` (jour en toutes lettres, mois en toutes lettres) ;
(c) `sales` converti en `DECIMAL(10,2)` ;
puis, séparément, (d) convertis le texte `'20/08/2025'` en vraie date.

<details>
<summary>Solution</summary>

```sql
SELECT order_id,
       TO_CHAR(order_date, 'DD/MM/YYYY')              AS date_ddmmyyyy,
       TO_CHAR(order_date, 'FMDay FMDD FMMonth YYYY') AS date_longue,
       CAST(sales AS DECIMAL(10, 2))                  AS sales_decimal
FROM orders;

-- (d)
SELECT TO_DATE('20/08/2025', 'DD/MM/YYYY');   -- 2025-08-20
```

Exemple pour la commande 1001 : `10/01/2025 | Friday 10 January 2025 | 60.00`.

**À retenir** : `TO_CHAR` change l'affichage (le résultat est du texte), `CAST` change uniquement le type, `TO_DATE` lit un texte selon un format précis.
</details>

#### Exercice 14 — Valider avant de convertir

Une colonne texte contient `'2025-01-10'`, `'abc123'` et `'2025-12-01'`. Convertis-les en `DATE` sans que la requête échoue : les valeurs invalides doivent devenir NULL.

<details>
<summary>Solution</summary>

```sql
-- PostgreSQL 16 et plus
WITH raw_dates(d) AS (
    VALUES ('2025-01-10'), ('abc123'), ('2025-12-01')
)
SELECT d,
       CASE WHEN pg_input_is_valid(d, 'date') THEN d::date END AS date_clean
FROM raw_dates;
```

| d | date_clean |
|---|---|
| 2025-01-10 | 2025-01-10 |
| abc123 | NULL |
| 2025-12-01 | 2025-12-01 |

**Avant PostgreSQL 16**, crée d'abord la fonction `is_date` (section 7.5.8), puis remplace la condition par `WHEN is_date(d)`.

Sans validation, `'abc123'::date` provoquerait `ERROR: invalid input syntax for type date` et **toute** la requête échouerait. C'est l'équivalent de `ISDATE` / `TRY_CAST` en SQL Server.
</details>

### Niveau 4 — NULL et CASE WHEN

#### Exercice 15 — Clients sans score

Liste les clients dont le `score` est inconnu. Pourquoi `WHERE score = NULL` ne marche-t-il pas ?

<details>
<summary>Solution</summary>

```sql
SELECT customer_id, first_name, score
FROM customers
WHERE score IS NULL;
```

Résultat : les clients **3** et **4**.

`WHERE score = NULL` renvoie zéro ligne : comparer à une valeur inconnue donne « inconnu », jamais « vrai ». Il faut toujours `IS NULL` / `IS NOT NULL`.
</details>

#### Exercice 16 — Ajouter un bonus sans perdre les NULL

Ajoute 10 points de bonus à chaque score. Les clients sans score doivent être considérés comme ayant 0.

<details>
<summary>Solution</summary>

```sql
SELECT customer_id,
       score,
       COALESCE(score, 0) + 10 AS score_bonus
FROM customers;
```

| customer_id | score | score_bonus |
|---|---|---|
| 1 | 350 | 360 |
| 2 | 900 | 910 |
| 3 | NULL | 10 |
| 4 | NULL | 10 |
| 5 | 750 | 760 |

Sans `COALESCE`, `NULL + 10` donnerait NULL pour les clients 3 et 4.
</details>

#### Exercice 17 — Nettoyer les téléphones

La colonne `phone` contient des vrais numéros, un NULL, une chaîne vide et des espaces. Produis :
(a) une version standardisée où tout ce qui est vide devient NULL ;
(b) une version pour rapport où les valeurs manquantes affichent `Unknown`.

<details>
<summary>Solution</summary>

```sql
SELECT customer_id,
       NULLIF(TRIM(phone), '')                        AS phone_clean,
       COALESCE(NULLIF(TRIM(phone), ''), 'Unknown')   AS phone_report
FROM customers;
```

| customer_id | phone_clean | phone_report |
|---|---|---|
| 1 | 771234567 | 771234567 |
| 2 | NULL | Unknown |
| 3 | NULL (était `''`) | Unknown |
| 4 | NULL (était `'   '`) | Unknown |
| 5 | 765432109 | 765432109 |

**Mécanisme** : `TRIM('   ')` donne `''`, puis `NULLIF('', '')` donne NULL, puis `COALESCE` remplace le NULL par `Unknown`.
</details>

#### Exercice 18 — Catégoriser les ventes

Classe chaque commande : `High` si `sales > 50`, `Medium` si `sales > 20`, sinon `Low`.

<details>
<summary>Solution</summary>

```sql
SELECT order_id, sales,
       CASE
           WHEN sales > 50 THEN 'High'
           WHEN sales > 20 THEN 'Medium'
           ELSE 'Low'
       END AS category
FROM orders;
```

| order_id | sales | category |
|---|---|---|
| 1001 | 60 | High |
| 1002 | 30 | Medium |
| 1003 | 15 | Low |
| 1004 | 45 | Medium |
| 1005 | -20 | Low |
| 1006 | 80 | High |

**Piège** : si tu inverses l'ordre des deux premiers `WHEN`, la vente de 60 devient `Medium`, car `60 > 20` est vrai en premier.
</details>

#### Exercice 19 — Mapper les pays (forme courte)

Transforme `country` en code : `Germany` → `DE`, `USA` → `US`, tout le reste → `N/A`. Utilise la **forme courte** du `CASE`.

<details>
<summary>Solution</summary>

```sql
SELECT country,
       CASE country
           WHEN 'Germany' THEN 'DE'
           WHEN 'USA'     THEN 'US'
           ELSE 'N/A'
       END AS country_code
FROM customers;
```

| country | country_code |
|---|---|
| Germany | DE |
| USA | US |
| Senegal | N/A |
| USA | US |
| Mali | N/A |

Rappel : en PostgreSQL, la comparaison est sensible à la casse. Si les données pouvaient contenir `usa`, il faudrait écrire `CASE UPPER(country) ...`.
</details>

#### Exercice 20 — Moyenne avec et sans traitement des NULL

Calcule la moyenne des scores (a) en laissant les NULL, (b) en comptant les NULL comme 0. Explique l'écart.

<details>
<summary>Solution</summary>

```sql
SELECT ROUND(AVG(score), 2)                AS avg_ignore_null,
       ROUND(AVG(COALESCE(score, 0)), 2)   AS avg_null_as_zero
FROM customers;
```

| avg_ignore_null | avg_null_as_zero |
|---|---|
| 666.67 | 400.00 |

**Explication** :
- (a) l'agrégation **ignore** les NULL : (350 + 900 + 750) / **3** ≈ 666,67 ;
- (b) avec `COALESCE`, les 2 NULL deviennent 0 : (350 + 900 + 0 + 0 + 750) / **5** = 400.

Les deux sont « corrects » : la bonne réponse dépend de la définition métier (score *inconnu* ou score *égal à zéro* ?). Contrairement à SQL Server, `AVG` d'une colonne entière renvoie ici directement un `NUMERIC` avec décimales.
</details>

#### Exercice 21 (défi) — Rapport client propre

Produis un rapport avec, pour chaque client :
- `full_name` : nom complet propre (exercice 2) ;
- `country_code` : `UPPER(LEFT(country, 2))` ;
- `phone` : téléphone nettoyé, `Unknown` si manquant ;
- `score_level` : `Top` si score ≥ 800, `Good` si ≥ 500, `Low` sinon, et `Unknown` si le score est NULL.

<details>
<summary>Solution</summary>

```sql
SELECT customer_id,
       CONCAT_WS(' ', TRIM(first_name), last_name)      AS full_name,
       UPPER(LEFT(country, 2))                          AS country_code,
       COALESCE(NULLIF(TRIM(phone), ''), 'Unknown')     AS phone,
       CASE
           WHEN score IS NULL THEN 'Unknown'
           WHEN score >= 800  THEN 'Top'
           WHEN score >= 500  THEN 'Good'
           ELSE 'Low'
       END                                              AS score_level
FROM customers;
```

| customer_id | full_name | country_code | phone | score_level |
|---|---|---|---|---|
| 1 | Maria Garcia | GE | 771234567 | Low |
| 2 | John Steel | US | Unknown | Top |
| 3 | Ali Diop | SE | Unknown | Unknown |
| 4 | Anna | US | Unknown | Unknown |
| 5 | Sam Traore | MA | 765432109 | Good |

**Point clé** : le test `score IS NULL` est placé **en premier**. Sinon, un score NULL tomberait dans le `ELSE` et serait classé `Low` à tort. C'est exactement l'idée du chapitre : traiter les NULL avant le reste.
</details>

### Bonus — Aperçu du chapitre 8 : agrégation conditionnelle

Pour chaque client ayant passé commande, compte le nombre de commandes avec `sales > 30`.

<details>
<summary>Solution</summary>

```sql
-- Version portable (tous les SGBD)
SELECT customer_id,
       SUM(CASE WHEN sales > 30 THEN 1 ELSE 0 END) AS nb_commandes_sup_30
FROM orders
GROUP BY customer_id;

-- Version PostgreSQL avec FILTER
SELECT customer_id,
       COUNT(*) FILTER (WHERE sales > 30) AS nb_commandes_sup_30
FROM orders
GROUP BY customer_id;
```

| customer_id | nb_commandes_sup_30 |
|---|---|
| 1 | 2 |
| 2 | 1 |
| 3 | 0 |
| 5 | 0 |

Ici `CASE` (row-level) fabrique un indicateur 1/0 sur chaque ligne, puis `SUM` + `GROUP BY` (agrégation) l'additionne. Les deux familles travaillent ensemble.
</details>



**Si tu bloques** : relis la section correspondante du cours (7.3 chaînes, 7.4 nombres, 7.5 dates, 7.6 NULL, 7.7 CASE), refais l'exercice sans la solution, puis invente une variante sur les mêmes tables.

---

## Pour aller plus loin : pont vers le chapitre 8

Tu as appris à **transformer chaque ligne**. Le chapitre 8 t'apprend à **résumer plusieurs lignes** avec les fonctions d'agrégation (`SUM`, `COUNT`, `AVG`, `MIN`, `MAX` avec `GROUP BY`) puis à **calculer sur plusieurs lignes sans les résumer** avec les fonctions de fenêtre (`OVER`, `ROW_NUMBER`, `RANK`, `LAG`). Les deux familles s'appuient sur ce que tu viens de voir : on nettoie d'abord (chapitre 7), on analyse ensuite (chapitre 8).