# Chapitre 06 — Combiner des données : JOINs et opérateurs ensemblistes

> **Objectif** : réunir les données de plusieurs tables dans un seul résultat, vérifier si des données existent et détecter ce qui manque.

## 1. Deux façons de combiner des tables

| | **JOIN** | **Opérateurs ensemblistes (SET)** |
|---|---|---|
| Combine… | les **colonnes** | les **lignes** |
| Résultat | table plus **large** | table plus **longue** |
| Condition | une clé de jointure (`ON`) | des colonnes compatibles |
| Outils | `INNER`, `LEFT`, `RIGHT`, `FULL`, `CROSS` | `UNION`, `UNION ALL`, `EXCEPT`, `INTERSECT` |

### Pourquoi utiliser les JOINs ?

1. **Reconstituer une vue complète** : clients + adresses + commandes + avis dans un seul résultat.
2. **Enrichir des données** : ajouter le pays ou le code postal d'un client depuis une table de référence.
3. **Vérifier l'existence de données** : quels clients ont passé (ou non) une commande ?

## 2. Jeu de données du chapitre

On réutilise la table `customers` du chapitre 05, et on ajoute trois tables.

```sql
CREATE TABLE products (
    product_id   INT PRIMARY KEY,
    product_name VARCHAR(50),
    price        INT
);

CREATE TABLE employees (
    employee_id INT PRIMARY KEY,
    first_name  VARCHAR(50),
    department  VARCHAR(50)
);

-- Pas de clé étrangère volontairement : on veut pouvoir simuler
-- une commande dont le client n'existe pas (donnée "sale").
CREATE TABLE orders (
    order_id       INT PRIMARY KEY,
    customer_id    INT,
    product_id     INT,
    salesperson_id INT,
    sales          INT,
    order_date     DATE
);

INSERT INTO products (product_id, product_name, price) VALUES
(1, 'Clavier', 40),
(2, 'Ecran',   250),
(3, 'Casque',  80),
(4, 'Webcam',  55);

INSERT INTO employees (employee_id, first_name, department) VALUES
(1, 'Mariam', 'Ventes'),
(2, 'Fatou',  'Ventes'),
(3, 'Marc',   'Marketing'),
(4, 'Oumar',  'Ventes');

INSERT INTO orders (order_id, customer_id, product_id, salesperson_id, sales, order_date) VALUES
(1, 1,  1, 2,    120, '2026-01-05'),
(2, 2,  2, 1,    250, '2026-01-12'),
(3, 2,  1, 2,     80, '2026-02-03'),
(4, 3,  3, 3,    300, '2026-02-10'),
(5, 7,  2, 1,    150, '2026-03-01'),
(6, 99, 1, 4,     60, '2026-03-15'),   -- client 99 inexistant
(7, 6,  3, NULL, 200, '2026-03-20');   -- pas de vendeur
```

À retenir sur ces données :
- les clients **4 (Mark), 5 (Anna) et 8 (Awa)** n'ont aucune commande ;
- la commande **6** a un `customer_id` qui n'existe pas dans `customers` ;
- la commande **7** n'a pas de vendeur (`NULL`) ;
- le produit **4 (Webcam)** n'a jamais été commandé.

## 3. Les jointures de base

### Syntaxe générale

```sql
SELECT colonnes
FROM table_gauche
TYPE_DE_JOIN table_droite
    ON table_gauche.cle = table_droite.cle;
```

La table écrite après `FROM` est la table de **gauche**, celle écrite après `JOIN` est la table de **droite**.

### INNER JOIN : seulement les correspondances

```sql
SELECT c.first_name, o.order_id, o.sales
FROM customers AS c
INNER JOIN orders AS o
    ON c.id = o.customer_id;
```

- Retourne uniquement les lignes présentes **dans les deux tables** (intersection A ∩ B).
- Un client sans commande **n'apparaît pas**. Une commande sans client non plus.
- L'ordre des tables n'a pas d'importance pour le résultat (seul l'ordre des colonnes change).
- Résultat sur nos données : **6 lignes** (la commande 6 est exclue).

### LEFT JOIN : tout à gauche + les correspondances à droite

```sql
SELECT c.first_name, o.order_id, o.sales
FROM customers AS c
LEFT JOIN orders AS o
    ON c.id = o.customer_id;
```

- Garde **toutes** les lignes de la table de gauche.
- Si aucune correspondance à droite, les colonnes de droite valent `NULL`.
- **L'ordre des tables est crucial.**
- Résultat : **9 lignes** (8 clients, Moussa apparaît 2 fois car il a 2 commandes ; Mark, Anna et Awa ont `NULL`).

### RIGHT JOIN : tout à droite + les correspondances à gauche

```sql
SELECT c.first_name, o.order_id, o.sales
FROM customers AS c
RIGHT JOIN orders AS o
    ON c.id = o.customer_id;
```

- Exactement l'inverse du `LEFT JOIN`.
- Résultat : **7 lignes** (toutes les commandes ; la commande 6 a `first_name = NULL`).
- **Conseil** : on préfère presque toujours un `LEFT JOIN` en **inversant l'ordre des tables**, c'est plus lisible :

```sql
SELECT c.first_name, o.order_id, o.sales
FROM orders AS o
LEFT JOIN customers AS c
    ON c.id = o.customer_id;     -- même résultat que le RIGHT JOIN ci-dessus
```

### FULL JOIN : tout des deux côtés

```sql
SELECT c.first_name, o.order_id, o.sales
FROM customers AS c
FULL JOIN orders AS o
    ON c.id = o.customer_id;
```

- Retourne toutes les lignes des deux tables ; les correspondances sont fusionnées, les autres ont des `NULL` du côté manquant.
- Résultat : **10 lignes** (6 correspondances + 3 clients sans commande + 1 commande sans client).
- `FULL JOIN` n'existe pas dans **MySQL** (on le simule avec `LEFT JOIN … UNION … RIGHT JOIN`).

### Récapitulatif

| JOIN | Résultat |
|---|---|
| `INNER JOIN` | seulement les correspondances |
| `LEFT JOIN` | tout à gauche + correspondances à droite |
| `RIGHT JOIN` | tout à droite + correspondances à gauche |
| `FULL JOIN` | tout des deux tables |

## 4. Les jointures « anti » : trouver ce qui manque

Il n'existe pas de mot-clé `ANTI JOIN`. On le construit avec un `LEFT`/`RIGHT`/`FULL JOIN` suivi d'un filtre `IS NULL` sur la **clé** de l'autre table.

### LEFT ANTI JOIN : lignes de gauche sans correspondance

Clients qui n'ont passé **aucune commande** :

```sql
SELECT c.*
FROM customers AS c
LEFT JOIN orders AS o
    ON c.id = o.customer_id
WHERE o.customer_id IS NULL;
-- Mark, Anna, Awa
```

### RIGHT ANTI JOIN : lignes de droite sans correspondance

Commandes dont le client **n'existe pas** :

```sql
SELECT o.*
FROM customers AS c
RIGHT JOIN orders AS o
    ON c.id = o.customer_id
WHERE c.id IS NULL;
-- commande 6
```

Version préférée (même résultat, en inversant les tables) :

```sql
SELECT o.*
FROM orders AS o
LEFT JOIN customers AS c
    ON c.id = o.customer_id
WHERE c.id IS NULL;
```

### FULL ANTI JOIN : toutes les lignes sans correspondance

```sql
SELECT c.id, c.first_name, o.order_id
FROM customers AS c
FULL JOIN orders AS o
    ON c.id = o.customer_id
WHERE c.id IS NULL
   OR o.customer_id IS NULL;
-- Mark, Anna, Awa + commande 6
```

C'est l'**inverse conceptuel** de l'`INNER JOIN` : `INNER JOIN` = données qui correspondent, `FULL ANTI JOIN` = données qui ne correspondent pas.

### Bonus : reproduire un INNER JOIN avec un LEFT JOIN

```sql
SELECT *
FROM customers AS c
LEFT JOIN orders AS o
    ON c.id = o.customer_id
WHERE o.customer_id IS NOT NULL;
```

> **Astuce** : dans un test d'absence, filtre toujours sur la **clé de jointure** (`o.customer_id`), pas sur une colonne qui peut déjà contenir des `NULL` dans la table d'origine.

## 5. CROSS JOIN : toutes les combinaisons

```sql
SELECT c.first_name, p.product_name
FROM customers AS c
CROSS JOIN products AS p;
```

- Aucune clause `ON` : chaque ligne de la table A est associée à **chaque** ligne de la table B (produit cartésien).
- Nombre de lignes = lignes(A) × lignes(B). Ici : 8 × 4 = **32 lignes**.
- Utile pour générer des données de test, ou toutes les combinaisons possibles (produits × couleurs, par exemple).
- Le nombre de lignes explose vite, avec un impact sur les performances.

## 6. Quelle jointure choisir ?

```
Je veux seulement les lignes qui correspondent ?          → INNER JOIN
Une table est la plus importante, je garde toutes ses lignes ? → LEFT JOIN
Toutes les tables comptent, je ne veux rien perdre ?      → FULL JOIN
Je cherche ce qui n'a PAS de correspondance ?             → ANTI JOIN (JOIN + IS NULL)
Je veux toutes les combinaisons ?                         → CROSS JOIN
```

En analyse de données, le `LEFT JOIN` est le plus fréquent.

## 7. Joindre 3 tables ou plus

### Méthode

1. Choisir la **table principale** (souvent la table des faits, ici `orders`).
2. Relier la deuxième table avec un `LEFT JOIN`.
3. Relier la troisième, puis la quatrième, etc.
4. Pour chaque jointure, retrouver les clés primaires et étrangères grâce au **diagramme ERD** (entité-relation).

```
orders ──(customer_id)────▶ customers
   │
   ├────(product_id)──────▶ products
   │
   └────(salesperson_id)──▶ employees
```

### Exemple : toutes les commandes avec le client, le produit et le vendeur

```sql
SELECT
    o.order_id,
    c.first_name AS customer_name,
    p.product_name,
    p.price,
    e.first_name AS salesperson_name,
    o.sales
FROM orders AS o
LEFT JOIN customers AS c
    ON o.customer_id = c.id
LEFT JOIN products AS p
    ON o.product_id = p.product_id
LEFT JOIN employees AS e
    ON o.salesperson_id = e.employee_id;
```

Résultat : **7 lignes**, une par commande. La commande 6 a `customer_name = NULL` et la commande 7 a `salesperson_name = NULL`, mais aucune n'est perdue.

### Règle d'or

> Relie chaque nouvelle table à la table qui contient **la clé correspondante** (en pratique, la table principale), et pas à une table avec laquelle elle n'a aucune relation.

Dans un schéma en flocon (snowflake), une table peut aussi être reliée à une autre table de dimension : l'important est de suivre les clés du diagramme ERD.

### Piège : WHERE après un LEFT JOIN

Un filtre `WHERE` sur une colonne de la table de droite élimine les lignes `NULL` et transforme le `LEFT JOIN` en `INNER JOIN` de fait.

```sql
-- Garde toutes les commandes, mais n'associe que les clients du Mali
SELECT o.order_id, c.first_name
FROM orders AS o
LEFT JOIN customers AS c
    ON o.customer_id = c.id
   AND c.country = 'Mali';
```

Pour ne **garder que** les commandes des clients maliens, on utilise bien le `WHERE c.country = 'Mali'`. Le choix entre `ON` et `WHERE` dépend de ce qu'on veut conserver.

## 8. Bonnes pratiques

1. **Préciser le type de jointure** : écrire `INNER JOIN` plutôt que `JOIN`, même si c'est le comportement par défaut.
2. **Éviter `SELECT *`** : sélectionner uniquement les colonnes utiles.
3. **Utiliser des alias** : `customers AS c`, `orders AS o`, puis `c.id`, `o.order_id`.
4. **Préfixer les colonnes** pour éviter l'ambiguïté : si `first_name` existe dans `customers` et `employees`, `SELECT first_name` provoque une erreur. Écrire `c.first_name` ou `e.first_name`.
5. **Renommer les colonnes** avec `AS` quand deux colonnes ont le même nom : `c.first_name AS customer_name`.
6. **Attention aux relations un-à-plusieurs** : un client avec 2 commandes apparaît 2 fois dans le résultat. Le nombre de lignes peut donc dépasser celui de la table principale.

## 9. Les opérateurs ensemblistes

Ils combinent les résultats de **plusieurs requêtes** (on empile des lignes).

### Les 4 règles obligatoires

1. **Même nombre de colonnes** dans toutes les requêtes.
2. **Types de données compatibles** (`INT` avec `INT`, `VARCHAR` avec `VARCHAR`).
3. **Même ordre des colonnes** (sinon SQL associe les mauvaises colonnes, sans erreur si les types sont compatibles).
4. **`ORDER BY` une seule fois, à la fin**.

Les **noms de colonnes** du résultat sont ceux de la **première** requête.

Pour les exemples : on compare `first_name` de `customers` et de `employees`.
- customers : Aminata, Moussa, Mariam, Mark, Anna, Ibrahima, Marc, Awa
- employees : Mariam, Fatou, Marc, Oumar

### UNION : tout, sans doublons

```sql
SELECT first_name FROM customers
UNION
SELECT first_name FROM employees
ORDER BY first_name;
-- 10 lignes
```

### UNION ALL : tout, avec doublons

```sql
SELECT first_name FROM customers
UNION ALL
SELECT first_name FROM employees;
-- 12 lignes (Mariam et Marc apparaissent 2 fois)
```

`UNION ALL` est **plus rapide** : il n'a aucun doublon à chercher. Si tu sais qu'il n'y a pas de doublons, ou si tu veux les garder, préfère-le.

### EXCEPT : dans la 1re requête mais pas dans la 2e

```sql
SELECT first_name FROM customers
EXCEPT
SELECT first_name FROM employees;
-- Aminata, Moussa, Mark, Anna, Ibrahima, Awa
```

 **L'ordre compte** : `A EXCEPT B` est différent de `B EXCEPT A`. Dans Oracle, `EXCEPT` s'appelle `MINUS`.

### INTERSECT : présent dans les deux requêtes

```sql
SELECT first_name FROM customers
INTERSECT
SELECT first_name FROM employees;
-- Mariam, Marc
```

### Récapitulatif

| Opérateur | Renvoie |
|---|---|
| `UNION` | tout, sans doublons |
| `UNION ALL` | tout, avec doublons |
| `EXCEPT` | ce qui est dans A mais pas dans B |
| `INTERSECT` | ce qui est dans A et dans B |

Autres points :
- `UNION`, `EXCEPT` et `INTERSECT` suppriment aussi les doublons à l'intérieur d'une même requête ; seul `UNION ALL` garde tout.
- Pour les opérateurs ensemblistes, deux `NULL` sont considérés comme **égaux** (contrairement à une jointure).
- MySQL ne gère `EXCEPT` et `INTERSECT` que depuis la version 8.0.31.

### Cas d'usage professionnels

- **Analyse de données** : fusionner plusieurs tables similaires (clients, employés, fournisseurs) en une table « Personnes ».
- **Data engineering** : comparer deux chargements avec `TodayData EXCEPT YesterdayData` pour trouver les nouvelles lignes.
- **Contrôle de migration** : `SourceTable EXCEPT TargetTable` ; si le résultat est vide, la migration est complète (à vérifier aussi dans l'autre sens).

## 10. Récapitulatif du chapitre

| Besoin | Outil |
|---|---|
| Ajouter des colonnes d'une autre table | `JOIN` |
| Garder uniquement les correspondances | `INNER JOIN` |
| Garder toute la table principale | `LEFT JOIN` |
| Ne rien perdre des deux tables | `FULL JOIN` |
| Trouver ce qui n'a pas de correspondance | `LEFT JOIN … WHERE cle IS NULL` |
| Toutes les combinaisons | `CROSS JOIN` |
| Empiler des lignes sans doublons / avec doublons | `UNION` / `UNION ALL` |
| Différence / intersection de deux résultats | `EXCEPT` / `INTERSECT` |

## 11. Teste-toi

1. Quelle est la différence entre un `JOIN` et un `UNION` ?
2. Quels clients disparaissent d'un `INNER JOIN` entre `customers` et `orders` ?
3. Pourquoi l'ordre des tables compte-t-il pour un `LEFT JOIN` mais pas pour un `INNER JOIN` ?
4. Comment trouver les clients sans commande ? Sur quelle colonne fait-on le `IS NULL` ?
5. Combien de lignes produit un `CROSS JOIN` entre une table de 5 lignes et une table de 4 lignes ?
6. Pourquoi relie-t-on souvent les tables à une table principale avec des `LEFT JOIN` ?
7. Quelle est la différence entre `UNION` et `UNION ALL` ? Lequel est le plus rapide, et pourquoi ?
8. Quelles sont les 4 règles pour utiliser un opérateur ensembliste ?

## 12. Pour s'entraîner

Exercices et solutions : [`exercices_solutions/chapitre_06_exercices_solutions.md`](../exercices_solutions/06-jointures-exercices.md)

## Sources

- Data with Baraa : *SQL Joins Basics*, *Advanced SQL Joins (ANTI, CROSS)*, *Joining Multiple Tables* et *SQL SET Operators* (cours SQL).
- Alan Beaulieu, *Learning SQL*.