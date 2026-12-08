# Chapitre 08 : Agrégation et fonctions de fenêtrage

> **Objectifs du chapitre**
> - Résumer des données avec les fonctions d'agrégation (`COUNT`, `SUM`, `AVG`, `MIN`, `MAX`) et `GROUP BY` / `HAVING`.
> - Comprendre ce que sont les fonctions de fenêtrage (*window functions*) et en quoi elles diffèrent de `GROUP BY`.
> - Maîtriser la syntaxe `OVER (PARTITION BY ... ORDER BY ... frame)`.
> - Utiliser les fonctions de classement (`ROW_NUMBER`, `RANK`, `DENSE_RANK`, `NTILE`, `CUME_DIST`, `PERCENT_RANK`) et de valeur (`LAG`, `LEAD`, `FIRST_VALUE`, `LAST_VALUE`).

> **SGBD utilisé : PostgreSQL.** Les vidéos de référence utilisent SQL Server ; les différences utiles sont signalées dans les encadrés « Différences entre SGBD ».

---

## 0. Jeu de données du chapitre

Tous les exemples utilisent la même petite table `orders`. Copie-colle ce script dans ton outil (VS Code, pgAdmin, psql) pour pouvoir tout rejouer.

```sql
DROP TABLE IF EXISTS orders;

CREATE TABLE orders (
    order_id     INT PRIMARY KEY,
    customer_id  INT,
    order_date   DATE,
    order_status VARCHAR(20),
    sales        INT
);

INSERT INTO orders (order_id, customer_id, order_date, order_status, sales) VALUES
(1, 1, '2025-01-01', 'Delivered', 10),
(2, 2, '2025-01-05', 'Delivered', 15),
(3, 3, '2025-01-10', 'Shipped',   20),
(4, 1, '2025-01-15', 'Delivered', 35),
(5, 2, '2025-02-01', 'Shipped',   15),
(6, 3, '2025-02-10', 'Delivered', 20),
(7, 1, '2025-02-20', 'Delivered', 10),
(8, 2, '2025-03-01', 'Delivered', 40),
(9, 4, '2025-03-05', 'Shipped',   NULL);
```

La commande 9 a volontairement `sales = NULL` : elle sert à montrer comment les fonctions se comportent face aux valeurs manquantes.

---

## 1. Fonctions d'agrégation

### 1.1 Principe

Une **fonction d'agrégation** prend **plusieurs lignes en entrée** et renvoie **une seule valeur**.

| Fonction | Rôle | Résultat sur `orders.sales` |
|---|---|---|
| `COUNT(*)` | nombre de lignes | 9 |
| `COUNT(sales)` | nombre de valeurs non `NULL` | 8 |
| `SUM(sales)` | somme | 165 |
| `AVG(sales)` | moyenne | 20.625 |
| `MAX(sales)` | maximum | 40 |
| `MIN(sales)` | minimum | 10 |

```sql
SELECT
    COUNT(*)              AS nb_commandes,
    SUM(sales)            AS total_ventes,
    ROUND(AVG(sales), 2)  AS moyenne_ventes,
    MAX(sales)            AS vente_max,
    MIN(sales)            AS vente_min
FROM orders;
```

| nb_commandes | total_ventes | moyenne_ventes | vente_max | vente_min |
|---|---|---|---|---|
| 9 | 165 | 20.63 | 40 | 10 |

### 1.2 Le piège des `NULL`

Toutes les fonctions d'agrégation **ignorent les `NULL`**, sauf `COUNT(*)` qui compte les lignes.

- `COUNT(*)` = 9 (toutes les lignes) mais `COUNT(sales)` = 8 (la commande 9 est ignorée).
- `AVG(sales)` = 165 / **8** = 20.625, et non 165 / 9.

Pour compter la commande sans vente comme un 0, remplace le `NULL` avant d'agréger :

```sql
SELECT ROUND(AVG(COALESCE(sales, 0)), 2) AS moyenne_avec_zero
FROM orders;   -- 165 / 9 = 18.33
```

> **À retenir** : ce n'est pas la même moyenne ! Choisis selon le sens métier : une commande sans montant est-elle « 0 » ou « inconnue » ?

### 1.3 `COUNT(DISTINCT ...)`

```sql
SELECT COUNT(DISTINCT customer_id) AS nb_clients
FROM orders;      -- 4
```

### 1.4 `GROUP BY` : agréger par catégorie

`GROUP BY` regroupe les lignes qui ont la même valeur, puis applique la fonction d'agrégation à **chaque groupe**.

```sql
SELECT
    customer_id,
    COUNT(*)    AS nb_commandes,
    SUM(sales)  AS total_ventes
FROM orders
GROUP BY customer_id
ORDER BY customer_id;
```

| customer_id | nb_commandes | total_ventes |
|---|---|---|
| 1 | 3 | 55 |
| 2 | 3 | 70 |
| 3 | 2 | 40 |
| 4 | 1 | NULL |

**Règle d'or** : toute colonne du `SELECT` doit être soit dans le `GROUP BY`, soit à l'intérieur d'une fonction d'agrégation.

### 1.5 `WHERE` ou `HAVING` ?

- `WHERE` filtre les **lignes** avant le regroupement.
- `HAVING` filtre les **groupes** après l'agrégation.

```sql
-- Clients dont le total des ventes dépasse 50
SELECT customer_id, SUM(sales) AS total_ventes
FROM orders
GROUP BY customer_id
HAVING SUM(sales) > 50;
```

| customer_id | total_ventes |
|---|---|
| 1 | 55 |
| 2 | 70 |

### 1.6 Ordre d'exécution (simplifié)

```
FROM → WHERE → GROUP BY → HAVING → SELECT → ORDER BY → LIMIT
```

C'est pour cela qu'on ne peut pas utiliser une fonction d'agrégation dans un `WHERE` : au moment où il s'exécute, les groupes n'existent pas encore.

> **Différences entre SGBD**
> - PostgreSQL propose la clause `FILTER` pour agréger sous condition :
>   `COUNT(*) FILTER (WHERE order_status = 'Delivered')` → 6.
>   Ailleurs (SQL Server, MySQL), on écrit `SUM(CASE WHEN order_status = 'Delivered' THEN 1 ELSE 0 END)`.
> - Concaténer des textes par groupe : `STRING_AGG(col, ', ')` existe en PostgreSQL et SQL Server (MySQL : `GROUP_CONCAT`).

---

## 2. Fonctions de fenêtrage : le concept

### 2.1 Le problème que `GROUP BY` ne résout pas

Avec `GROUP BY`, le nombre de lignes **diminue** : on perd le détail. Or on veut souvent voir **à la fois** le détail (l'ID de la commande, sa date) **et** un chiffre global (le total du client).

Une **fonction de fenêtrage** calcule une valeur sur un sous-ensemble de lignes (la « fenêtre ») **sans réduire le nombre de lignes**.

| | `GROUP BY` | Fonction de fenêtrage |
|---|---|---|
| Nombre de lignes en sortie | réduit (une par groupe) | **inchangé** |
| Détail conservé | non | **oui** |
| Granularités mélangées dans une requête | non | **oui** |

```sql
-- GROUP BY : 4 lignes, détail perdu
SELECT customer_id, SUM(sales) AS total_client
FROM orders
GROUP BY customer_id;

-- Window function : 9 lignes, détail conservé
SELECT
    order_id,
    customer_id,
    sales,
    SUM(sales) OVER (PARTITION BY customer_id) AS total_client
FROM orders
ORDER BY order_id;
```

| order_id | customer_id | sales | total_client |
|---|---|---|---|
| 1 | 1 | 10 | 55 |
| 2 | 2 | 15 | 70 |
| 3 | 3 | 20 | 40 |
| 4 | 1 | 35 | 55 |
| 5 | 2 | 15 | 70 |
| 6 | 3 | 20 | 40 |
| 7 | 1 | 10 | 55 |
| 8 | 2 | 40 | 70 |
| 9 | 4 | NULL | NULL |

### 2.2 Les trois grandes familles de fonctions

| Famille | Fonctions | Idée |
|---|---|---|
| **Agrégation** (en fenêtre) | `COUNT`, `SUM`, `AVG`, `MIN`, `MAX` | mêmes fonctions qu'avant, mais avec `OVER` |
| **Classement** (*ranking*) | `ROW_NUMBER`, `RANK`, `DENSE_RANK`, `NTILE`, `CUME_DIST`, `PERCENT_RANK` | donner un rang ou une position |
| **Valeur** (*value*) | `LAG`, `LEAD`, `FIRST_VALUE`, `LAST_VALUE` | aller chercher la valeur d'une autre ligne |

### 2.3 Récapitulatif : row-level, agrégation, fenêtrage

C'est la question du chapitre 07 : comment les distinguer ?

| Type | Entrée → sortie | Lignes en sortie | Exemples |
|---|---|---|---|
| Fonction **row-level** (single-row) | 1 ligne → 1 valeur | inchangé | `UPPER`, `ROUND`, `COALESCE` |
| Fonction d'**agrégation** | N lignes → 1 valeur | **réduit** | `SUM ... GROUP BY` |
| Fonction de **fenêtrage** | N lignes → 1 valeur **par ligne** | **inchangé** | `SUM(...) OVER (...)` |

---

## 3. Syntaxe : `OVER`, `PARTITION BY`, `ORDER BY`, frame

```sql
fonction( [argument] ) OVER (
    [PARTITION BY colonne1, colonne2, ...]
    [ORDER BY colonne [ASC|DESC] [NULLS FIRST|LAST]]
    [frame_clause]
)
```

### 3.1 `OVER()` seul : une seule fenêtre = toute la table

```sql
SELECT order_id, sales, SUM(sales) OVER () AS total_global
FROM orders;
```
Chaque ligne affiche le total global (165). Utile pour calculer une part du total :

```sql
SELECT
    order_id,
    sales,
    ROUND(100.0 * sales / SUM(sales) OVER (), 2) AS pct_du_total
FROM orders
WHERE sales IS NOT NULL;
```
La commande 8 : 40 / 165 = **24,24 %**.

### 3.2 `PARTITION BY` : découper en fenêtres

`PARTITION BY` crée une fenêtre par valeur distincte (ici par client). Le calcul est refait indépendamment dans chaque partition (voir l'exemple du total par client en 2.1).

`PARTITION BY` ressemble à `GROUP BY`, mais **ne supprime aucune ligne**.

### 3.3 `ORDER BY` dans `OVER` : ordonner dans la fenêtre

Indispensable pour le classement et les fonctions de valeur. Avec une fonction d'agrégation, il transforme le calcul en **cumul** :

```sql
SELECT
    order_id,
    order_date,
    sales,
    SUM(sales) OVER (ORDER BY order_date, order_id) AS cumul_ventes
FROM orders
ORDER BY order_date, order_id;
```

| order_id | order_date | sales | cumul_ventes |
|---|---|---|---|
| 1 | 2025-01-01 | 10 | 10 |
| 2 | 2025-01-05 | 15 | 25 |
| 3 | 2025-01-10 | 20 | 45 |
| 4 | 2025-01-15 | 35 | 80 |
| 5 | 2025-02-01 | 15 | 95 |
| 6 | 2025-02-10 | 20 | 115 |
| 7 | 2025-02-20 | 10 | 125 |
| 8 | 2025-03-01 | 40 | 165 |
| 9 | 2025-03-05 | NULL | 165 |

> **Attention aux `NULL` au tri** : en PostgreSQL, les `NULL` sont considérés comme **plus grands** que toutes les valeurs. Avec `ORDER BY sales DESC`, ils arrivent **en premier** ! Ajoute `NULLS LAST` pour les mettre à la fin.
> *(En SQL Server, c'est l'inverse : `NULL` est la plus petite valeur.)*

### 3.4 La clause de frame : `ROWS` / `RANGE`

Le **frame** délimite, à l'intérieur de la partition, les lignes autour de la **ligne courante** qui participent au calcul.

```sql
{ ROWS | RANGE } BETWEEN borne_début AND borne_fin
```

Bornes possibles :

| Borne | Signification |
|---|---|
| `UNBOUNDED PRECEDING` | depuis la première ligne de la partition |
| `n PRECEDING` | n lignes avant la ligne courante |
| `CURRENT ROW` | la ligne courante |
| `n FOLLOWING` | n lignes après |
| `UNBOUNDED FOLLOWING` | jusqu'à la dernière ligne de la partition |

Exemple : **moyenne mobile** sur la commande courante et les 2 précédentes :

```sql
SELECT
    order_id,
    sales,
    ROUND(AVG(sales) OVER (
        ORDER BY order_date, order_id
        ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
    ), 2) AS moyenne_mobile_3
FROM orders
ORDER BY order_date, order_id;
```

| order_id | sales | moyenne_mobile_3 |
|---|---|---|
| 1 | 10 | 10.00 |
| 2 | 15 | 12.50 |
| 3 | 20 | 15.00 |
| 4 | 35 | 23.33 |

**Frame par défaut** (à connaître, c'est la source de nombreux pièges) :

- sans `ORDER BY` → toute la partition ;
- avec `ORDER BY` → `RANGE BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW` (du début jusqu'à la ligne courante **et ses ex æquo**).

`ROWS` compte des **lignes physiques** ; `RANGE` regroupe les lignes ex æquo sur la clé de tri.

### 3.5 Les 4 règles à retenir

1. Une fonction de fenêtrage s'utilise **uniquement** dans `SELECT` et `ORDER BY`.
2. Elle **ne peut pas être imbriquée** dans une autre fonction de fenêtrage.
3. Elle s'exécute **après** `WHERE` (donc elle ne voit que les lignes déjà filtrées).
4. Elle peut cohabiter avec `GROUP BY`, mais elle ne peut alors utiliser que des colonnes du `GROUP BY` ou des agrégats.

```sql
-- Règle 4 : classer les clients selon leur total de ventes
SELECT
    customer_id,
    SUM(sales) AS total_ventes,
    RANK() OVER (ORDER BY SUM(sales) DESC NULLS LAST) AS rang
FROM orders
GROUP BY customer_id;
```

| customer_id | total_ventes | rang |
|---|---|---|
| 2 | 70 | 1 |
| 1 | 55 | 2 |
| 3 | 40 | 3 |
| 4 | NULL | 4 |

**Conséquence de la règle 1** : on ne peut pas écrire `WHERE ROW_NUMBER() OVER (...) = 1`. Il faut passer par une sous-requête ou une CTE (voir section 6).

---

## 4. Fonctions de classement (*ranking*)

### 4.1 `ROW_NUMBER`, `RANK`, `DENSE_RANK` côte à côte

```sql
SELECT
    order_id,
    sales,
    ROW_NUMBER() OVER (ORDER BY sales DESC NULLS LAST) AS row_num,
    RANK()       OVER (ORDER BY sales DESC NULLS LAST) AS rang,
    DENSE_RANK() OVER (ORDER BY sales DESC NULLS LAST) AS rang_dense
FROM orders;
```

| order_id | sales | row_num | rang | rang_dense |
|---|---|---|---|---|
| 8 | 40 | 1 | 1 | 1 |
| 4 | 35 | 2 | 2 | 2 |
| 3 | 20 | 3 | 3 | 3 |
| 6 | 20 | 4 | 3 | 3 |
| 2 | 15 | 5 | 5 | 4 |
| 5 | 15 | 6 | 5 | 4 |
| 1 | 10 | 7 | 7 | 5 |
| 7 | 10 | 8 | 7 | 5 |
| 9 | NULL | 9 | 9 | 6 |

*(L'ordre entre lignes ex æquo n'est pas garanti : ajoute une colonne de départage dans le `ORDER BY` si tu veux un résultat déterministe.)*

| Fonction | Ex æquo | Trous dans la numérotation | Idée |
|---|---|---|---|
| `ROW_NUMBER()` | non (numéros uniques) | non | numéroter |
| `RANK()` | oui (même rang) | **oui** (1, 1, 3) | classement « sportif » |
| `DENSE_RANK()` | oui (même rang) | **non** (1, 1, 2) | classement continu |

**Cas d'usage**

- `ROW_NUMBER` : Top N / Bottom N par catégorie, identifiant unique, **détection de doublons** (garder `row_num = 1`, supprimer les autres).
- `RANK` / `DENSE_RANK` : classements où les égalités comptent.

### 4.2 `NTILE(n)` : découper en n groupes

`NTILE(n)` répartit les lignes ordonnées en **n groupes de taille aussi égale que possible** (si la division ne tombe pas juste, les premiers groupes ont une ligne de plus).

```sql
SELECT
    order_id,
    sales,
    NTILE(3) OVER (ORDER BY sales DESC NULLS LAST) AS groupe
FROM orders;
```

9 lignes et 3 groupes → 3 lignes par groupe (groupe 1 = les 3 plus grosses ventes, groupe 3 = les 3 plus petites, dont le `NULL`). Avec `NTILE(4)` sur 9 lignes, les tailles seraient 3, 2, 2, 2.

**Cas d'usage** : quartiles/déciles, segmentation de clients (A/B/C), répartition de charge.

### 4.3 `PERCENT_RANK` et `CUME_DIST` : classement en pourcentage

| Fonction | Formule | Plage |
|---|---|---|
| `PERCENT_RANK()` | `(rang − 1) / (nb_lignes − 1)` | 0 à 1 |
| `CUME_DIST()` | `nb_lignes ≤ ligne courante / nb_lignes` | > 0 à 1 |

```sql
SELECT
    salaire,
    PERCENT_RANK() OVER (ORDER BY salaire DESC) AS percent_rank,
    ROUND(CUME_DIST() OVER (ORDER BY salaire DESC)::numeric, 4) AS cume_dist
FROM (VALUES (5000), (5000), (4000)) AS t(salaire);
```

| salaire | percent_rank | cume_dist |
|---|---|---|
| 5000 | 0 | 0.6667 |
| 5000 | 0 | 0.6667 |
| 4000 | 1 | 1.0000 |

---

## 5. Fonctions de valeur (*value / analytic*)

Elles permettent de lire la valeur d'**une autre ligne** sans auto-jointure.

### 5.1 `LAG` et `LEAD`

```sql
LAG(colonne  [, décalage [, valeur_par_défaut]]) OVER (ORDER BY ...)
LEAD(colonne [, décalage [, valeur_par_défaut]]) OVER (ORDER BY ...)
```

- `LAG` → valeur de la ligne **précédente** (le passé).
- `LEAD` → valeur de la ligne **suivante** (le futur).
- Le décalage vaut 1 par défaut ; s'il n'y a pas de ligne, le résultat est `NULL` (sauf valeur par défaut fournie).

```sql
SELECT
    order_id,
    order_date,
    sales,
    LAG(sales)  OVER (ORDER BY order_date, order_id) AS vente_precedente,
    LEAD(sales) OVER (ORDER BY order_date, order_id) AS vente_suivante,
    sales - LAG(sales) OVER (ORDER BY order_date, order_id) AS variation
FROM orders
ORDER BY order_date, order_id;
```

| order_id | order_date | sales | vente_precedente | vente_suivante | variation |
|---|---|---|---|---|---|
| 1 | 2025-01-01 | 10 | NULL | 15 | NULL |
| 2 | 2025-01-05 | 15 | 10 | 20 | 5 |
| 3 | 2025-01-10 | 20 | 15 | 35 | 5 |
| 4 | 2025-01-15 | 35 | 20 | 15 | 15 |
| 5 | 2025-02-01 | 15 | 35 | 20 | -20 |
| 6 | 2025-02-10 | 20 | 15 | 10 | 5 |
| 7 | 2025-02-20 | 10 | 20 | 40 | -10 |
| 8 | 2025-03-01 | 40 | 10 | NULL | 30 |
| 9 | 2025-03-05 | NULL | 40 | NULL | NULL |

**Cas d'usage** : évolution d'une période à l'autre (MoM, YoY), écart avec la période suivante, temps écoulé entre deux événements.

> Pour une variation en pourcentage : `100.0 * (sales - LAG(sales) OVER (...)) / NULLIF(LAG(sales) OVER (...), 0)` (le `NULLIF` évite la division par zéro).

### 5.2 `FIRST_VALUE` et `LAST_VALUE`

- `FIRST_VALUE(col)` → première valeur de la fenêtre.
- `LAST_VALUE(col)` → dernière valeur de la fenêtre.

```sql
SELECT
    order_id,
    order_date,
    sales,
    FIRST_VALUE(sales) OVER (ORDER BY order_date)           AS premiere_vente,
    LAST_VALUE(sales)  OVER (ORDER BY order_date)           AS derniere_vente_piege,
    LAST_VALUE(sales)  OVER (
        ORDER BY order_date
        ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
    )                                                        AS derniere_vente
FROM orders
WHERE customer_id = 2
ORDER BY order_date;
```

| order_id | order_date | sales | premiere_vente | derniere_vente_piege | derniere_vente |
|---|---|---|---|---|---|
| 2 | 2025-01-05 | 15 | 15 | 15 | 40 |
| 5 | 2025-02-01 | 15 | 15 | 15 | 40 |
| 8 | 2025-03-01 | 40 | 15 | 40 | 40 |

> **Piège classique** : avec le frame par défaut (qui s'arrête à la ligne courante), `LAST_VALUE` renvoie simplement **la valeur de la ligne courante**. Pour obtenir la vraie dernière valeur, il faut étendre le frame jusqu'à `UNBOUNDED FOLLOWING`. `FIRST_VALUE` n'a pas ce problème.

*(PostgreSQL propose aussi `NTH_VALUE(col, n)` pour la n-ième valeur de la fenêtre.)*

### 5.3 Mémo

```
LAG()          → passé
LEAD()         → futur
FIRST_VALUE()  → début de la fenêtre
LAST_VALUE()   → fin de la fenêtre (attention au frame !)
```

---

## 6. Filtrer sur le résultat d'une fonction de fenêtrage

Comme une fonction de fenêtrage ne peut pas être dans un `WHERE`, on l'encapsule dans une **CTE** (ou une sous-requête) puis on filtre à l'extérieur. Exemple classique : **la meilleure commande de chaque client** (Top 1 par catégorie).

```sql
WITH classement AS (
    SELECT
        order_id,
        customer_id,
        sales,
        ROW_NUMBER() OVER (
            PARTITION BY customer_id
            ORDER BY sales DESC NULLS LAST, order_id
        ) AS rn
    FROM orders
)
SELECT order_id, customer_id, sales
FROM classement
WHERE rn = 1;
```

| order_id | customer_id | sales |
|---|---|---|
| 4 | 1 | 35 |
| 8 | 2 | 40 |
| 3 | 3 | 20 |
| 9 | 4 | NULL |

> Pour garder les ex æquo, remplace `ROW_NUMBER` par `RANK`.

---

## 7. Résumé du chapitre

- **Agrégation** : N lignes → 1 ligne (`GROUP BY`) ; les `NULL` sont ignorés (sauf `COUNT(*)`) ; `WHERE` filtre les lignes, `HAVING` filtre les groupes.
- **Fenêtrage** : calcul sur une fenêtre **sans supprimer de lignes** ; syntaxe `fonction() OVER (PARTITION BY ... ORDER BY ... frame)`.
- **Classement** : `ROW_NUMBER` (unique), `RANK` (trous), `DENSE_RANK` (sans trous), `NTILE` (groupes), `PERCENT_RANK` / `CUME_DIST` (pourcentages).
- **Valeur** : `LAG` / `LEAD` (ligne précédente / suivante), `FIRST_VALUE` / `LAST_VALUE` (attention au frame).
- **4 règles** : seulement dans `SELECT` et `ORDER BY` ; pas d'imbrication ; exécution après `WHERE` ; avec `GROUP BY`, seulement colonnes groupées ou agrégats.
- Pour filtrer sur un rang : **CTE + `WHERE`**.

---

## 8. Teste-toi

1. Quelle est la différence entre `COUNT(*)` et `COUNT(colonne)` ?
2. Pourquoi `AVG(sales)` ne vaut-il pas 165 / 9 dans notre table ?
3. Quelle différence entre `WHERE` et `HAVING` ?
4. Quelle est la différence principale entre `GROUP BY` et une fonction de fenêtrage ?
5. À quoi sert `PARTITION BY` ? Supprime-t-il des lignes ?
6. Pour les valeurs 100, 100, 90, que renvoient `ROW_NUMBER`, `RANK` et `DENSE_RANK` ?
7. Pourquoi `LAST_VALUE` renvoie-t-il souvent la valeur de la ligne courante ? Comment corriger ?
8. Pourquoi ne peut-on pas écrire `WHERE RANK() OVER (...) = 1` ? Quelle est la solution ?

<details>
<summary>Réponses</summary>

1. `COUNT(*)` compte toutes les lignes ; `COUNT(colonne)` ne compte que les valeurs non `NULL`.
2. Parce que `AVG` ignore les `NULL` : il divise par 8 (valeurs non nulles), pas par 9.
3. `WHERE` filtre les lignes avant le regroupement ; `HAVING` filtre les groupes après l'agrégation (il peut utiliser des fonctions d'agrégation).
4. `GROUP BY` réduit le nombre de lignes ; une fonction de fenêtrage les conserve toutes et ajoute une valeur calculée sur la fenêtre.
5. Il découpe les données en fenêtres indépendantes (par exemple une par client). Il ne supprime aucune ligne.
6. `ROW_NUMBER` : 1, 2, 3 ; `RANK` : 1, 1, 3 ; `DENSE_RANK` : 1, 1, 2.
7. Parce que le frame par défaut s'arrête à la ligne courante. Il faut ajouter `ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING`.
8. Les fonctions de fenêtrage ne sont autorisées que dans `SELECT` et `ORDER BY` (et s'exécutent après `WHERE`). Solution : les calculer dans une CTE/sous-requête, puis filtrer à l'extérieur.

</details>

## 9 Pour s'entraîner

Exercices et solutions : [`exercices_solutions/chapitre_08_exercices_solutions.md`](../exercices_solutions/08-agregrations-exercices.md)

## Sources

- Cours SQL de Data with Baraa (vidéos : fonctions d'agrégation, introduction aux window functions, ranking, value functions).
- Documentation officielle PostgreSQL : *Window Functions* et *Aggregate Functions*.
- Alan Beaulieu, *Learning SQL*.