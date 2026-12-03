# Chapitre 06 — Exercices et solutions : jointures et opérateurs ensemblistes

Utilisez les tables `customers` (chapitre 05), `orders`, `products` et `employees` créées dans la section 2 du [chapitre 06](../chapitres/06-jointures.md).

> Essayez chaque exercice avant d'ouvrir la solution. Le nombre de lignes attendu est indiqué pour vérifier votre résultat.

---

## Partie A — Jointures de base

### Exercice 1
Afficher le prénom du client, le numéro de commande et le montant (`sales`) des clients qui ont passé au moins une commande, avec `INNER JOIN`.

<details>
<summary>Solution</summary>

```sql
SELECT c.first_name, o.order_id, o.sales
FROM customers AS c
INNER JOIN orders AS o
    ON c.id = o.customer_id;
-- 6 lignes
```
</details>

### Exercice 2
Afficher **tous** les clients avec leurs commandes (prénom, numéro de commande, montant). Les clients sans commande doivent apparaître.

<details>
<summary>Solution</summary>

```sql
SELECT c.first_name, o.order_id, o.sales
FROM customers AS c
LEFT JOIN orders AS o
    ON c.id = o.customer_id;
-- 9 lignes (Mark, Anna et Awa ont NULL ; Moussa apparaît 2 fois)
```
</details>

### Exercice 3
Trouver les clients qui n'ont passé **aucune commande** (LEFT ANTI JOIN).

<details>
<summary>Solution</summary>

```sql
SELECT c.*
FROM customers AS c
LEFT JOIN orders AS o
    ON c.id = o.customer_id
WHERE o.customer_id IS NULL;
-- 3 lignes : Mark, Anna, Awa
```
</details>

### Exercice 4
Afficher **toutes les commandes** avec le prénom du client, en utilisant un `RIGHT JOIN` à partir de `customers`.

<details>
<summary>Solution</summary>

```sql
SELECT o.order_id, c.first_name, o.sales
FROM customers AS c
RIGHT JOIN orders AS o
    ON c.id = o.customer_id;
-- 7 lignes (la commande 6 a first_name = NULL)
```
</details>

### Exercice 5
Trouver les commandes dont le client **n'existe pas** dans `customers`. Écrire la requête avec un `LEFT JOIN` (en partant de `orders`), pas avec un `RIGHT JOIN`.

<details>
<summary>Solution</summary>

```sql
SELECT o.*
FROM orders AS o
LEFT JOIN customers AS c
    ON o.customer_id = c.id
WHERE c.id IS NULL;
-- 1 ligne : la commande 6
```
</details>

### Exercice 6
Afficher toutes les lignes des deux tables `customers` et `orders` (prénom, numéro de commande), qu'il y ait correspondance ou non.

<details>
<summary>Solution</summary>

```sql
SELECT c.first_name, o.order_id
FROM customers AS c
FULL JOIN orders AS o
    ON c.id = o.customer_id;
-- 10 lignes : 6 correspondances + 3 clients sans commande + 1 commande sans client
```
</details>

### Exercice 7
Afficher uniquement les lignes **sans correspondance** entre `customers` et `orders` (FULL ANTI JOIN).

<details>
<summary>Solution</summary>

```sql
SELECT c.id, c.first_name, o.order_id
FROM customers AS c
FULL JOIN orders AS o
    ON c.id = o.customer_id
WHERE c.id IS NULL
   OR o.customer_id IS NULL;
-- 4 lignes : Mark, Anna, Awa et la commande 6
```
</details>

### Exercice 8
Obtenir le même résultat que l'exercice 1 (`INNER JOIN`), mais en utilisant un `LEFT JOIN`.

<details>
<summary>Solution</summary>

```sql
SELECT c.first_name, o.order_id, o.sales
FROM customers AS c
LEFT JOIN orders AS o
    ON c.id = o.customer_id
WHERE o.customer_id IS NOT NULL;
-- 6 lignes
```
</details>

---

## Partie B — CROSS JOIN et ANTI JOIN sur d'autres tables

### Exercice 9
Générer toutes les combinaisons possibles entre les clients (prénom) et les produits (nom). Combien de lignes attendez-vous avant d'exécuter la requête ?

<details>
<summary>Solution</summary>

```sql
SELECT c.first_name, p.product_name
FROM customers AS c
CROSS JOIN products AS p;
-- 8 clients x 4 produits = 32 lignes
```
</details>

### Exercice 10
Trouver les produits qui n'ont **jamais été commandés**.

<details>
<summary>Solution</summary>

```sql
SELECT p.*
FROM products AS p
LEFT JOIN orders AS o
    ON p.product_id = o.product_id
WHERE o.product_id IS NULL;
-- 1 ligne : Webcam
```
</details>

---

## Partie C — Jointures de plusieurs tables

### Exercice 11
Afficher **toutes les commandes** avec : le numéro de commande, le prénom du client (`customer_name`), le nom du produit, le prix, le prénom du vendeur (`salesperson_name`) et le montant. Prenez `orders` comme table principale et utilisez des alias.

<details>
<summary>Solution</summary>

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
-- 7 lignes : la commande 6 a customer_name NULL, la commande 7 a salesperson_name NULL
```
</details>

### Exercice 12
Reprendre l'exercice 11 en ne gardant que les commandes des clients dont le pays est `'Mali'`. Que devient la commande 6 ? Pourquoi ?

<details>
<summary>Solution</summary>

```sql
SELECT
    o.order_id,
    c.first_name AS customer_name,
    p.product_name,
    e.first_name AS salesperson_name,
    o.sales
FROM orders AS o
LEFT JOIN customers AS c
    ON o.customer_id = c.id
LEFT JOIN products AS p
    ON o.product_id = p.product_id
LEFT JOIN employees AS e
    ON o.salesperson_id = e.employee_id
WHERE c.country = 'Mali';
-- 3 lignes (commandes 2, 3 et 4)
```

La commande 6 disparaît : son client n'existe pas, donc `c.country` vaut `NULL`, et `NULL = 'Mali'` n'est pas vrai. Le `WHERE` sur une colonne de la table de droite élimine les lignes sans correspondance.
</details>

---

## Partie D — Opérateurs ensemblistes

Dans les exercices 13 à 17, on compare les prénoms de `customers` et de `employees`.

### Exercice 13
Afficher tous les prénoms (clients **et** employés) **sans doublons**, triés par ordre alphabétique.

<details>
<summary>Solution</summary>

```sql
SELECT first_name FROM customers
UNION
SELECT first_name FROM employees
ORDER BY first_name;
-- 10 lignes
```
</details>

### Exercice 14
Afficher tous les prénoms (clients et employés) **en gardant les doublons**. Combien de lignes obtient-on, et quelle est la différence avec l'exercice 13 ?

<details>
<summary>Solution</summary>

```sql
SELECT first_name FROM customers
UNION ALL
SELECT first_name FROM employees;
-- 12 lignes : Mariam et Marc apparaissent 2 fois (client et employé)
```
</details>

### Exercice 15
Trouver les prénoms qui sont à la fois ceux d'un client **et** d'un employé.

<details>
<summary>Solution</summary>

```sql
SELECT first_name FROM customers
INTERSECT
SELECT first_name FROM employees;
-- Mariam, Marc
```
</details>

### Exercice 16
a) Trouver les prénoms de clients qui ne sont pas des prénoms d'employés.
b) Trouver les prénoms d'employés qui ne sont pas des prénoms de clients.
Que constatez-vous sur l'ordre des requêtes ?

<details>
<summary>Solution</summary>

```sql
-- a)
SELECT first_name FROM customers
EXCEPT
SELECT first_name FROM employees;
-- 6 lignes : Aminata, Moussa, Mark, Anna, Ibrahima, Awa

-- b)
SELECT first_name FROM employees
EXCEPT
SELECT first_name FROM customers;
-- 2 lignes : Fatou, Oumar
```

L'ordre compte : `A EXCEPT B` n'est pas égal à `B EXCEPT A`.
</details>

---

## Défi

### Exercice 17
Trouver les `id` des clients qui n'ont passé aucune commande **sans utiliser de jointure**, avec un opérateur ensembliste.

<details>
<summary>Solution</summary>

```sql
SELECT id FROM customers
EXCEPT
SELECT customer_id FROM orders;
-- 3 lignes : 4, 5 et 8
```

Les colonnes comparées ont le même type (`INT`). La commande 6 (client 99) n'a aucun effet, car `EXCEPT` retire seulement de la première requête des valeurs trouvées dans la seconde.
</details>