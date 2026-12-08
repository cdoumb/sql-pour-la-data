
## . Exercices et solutions

> Utilise la table `orders` du début du chapitre 08. Essaie de répondre **avant** d'ouvrir la solution.

### Exercice 1 : Indicateurs globaux
Affiche le nombre de commandes, le nombre de commandes avec un montant, le total, la moyenne (arrondie à 2 décimales), le maximum et le minimum des ventes.

<details>
<summary>Solution</summary>

```sql
SELECT
    COUNT(*)             AS nb_commandes,
    COUNT(sales)         AS nb_avec_montant,
    SUM(sales)           AS total_ventes,
    ROUND(AVG(sales), 2) AS moyenne,
    MAX(sales)           AS vente_max,
    MIN(sales)           AS vente_min
FROM orders;
```
Résultat : 9 | 8 | 165 | 20.63 | 40 | 10
</details>

### Exercice 2 : Ventes par statut
Pour chaque `order_status`, affiche le nombre de commandes et le total des ventes, du plus grand total au plus petit (`NULL` en dernier).

<details>
<summary>Solution</summary>

```sql
SELECT
    order_status,
    COUNT(*)   AS nb_commandes,
    SUM(sales) AS total_ventes
FROM orders
GROUP BY order_status
ORDER BY total_ventes DESC NULLS LAST;
```
Résultat : Delivered | 6 | 130 ; Shipped | 3 | 35.
</details>

### Exercice 3 : Bons clients (`HAVING`)
Affiche les clients ayant passé au moins 3 commandes, avec leur moyenne de ventes arrondie à 2 décimales.

<details>
<summary>Solution</summary>

```sql
SELECT
    customer_id,
    COUNT(*)             AS nb_commandes,
    ROUND(AVG(sales), 2) AS moyenne_ventes
FROM orders
GROUP BY customer_id
HAVING COUNT(*) >= 3;
```
Résultat : client 1 (3 commandes, 18.33) et client 2 (3 commandes, 23.33).
</details>

### Exercice 4 : Gérer les `NULL`
Calcule, par client, le total des ventes en affichant **0** au lieu de `NULL` quand le client n'a aucune vente.

<details>
<summary>Solution</summary>

```sql
SELECT
    customer_id,
    COALESCE(SUM(sales), 0) AS total_ventes
FROM orders
GROUP BY customer_id
ORDER BY customer_id;
```
Résultat : 1 → 55 ; 2 → 70 ; 3 → 40 ; 4 → 0.
</details>

### Exercice 5 : Part de chaque commande dans le total de son client
Pour chaque commande avec un montant, affiche `order_id`, `customer_id`, `sales`, le total du client et le pourcentage que représente la commande dans ce total (arrondi à 2 décimales).

<details>
<summary>Solution</summary>

```sql
SELECT
    order_id,
    customer_id,
    sales,
    SUM(sales) OVER (PARTITION BY customer_id) AS total_client,
    ROUND(100.0 * sales / SUM(sales) OVER (PARTITION BY customer_id), 2) AS pct_client
FROM orders
WHERE sales IS NOT NULL
ORDER BY customer_id, order_id;
```
Exemple : commande 4 → 35 / 55 = 63.64 %.
</details>

### Exercice 6 : Classement des commandes
Classe les commandes par montant décroissant avec `RANK` **et** `DENSE_RANK` (en ignorant les commandes sans montant). Quelle différence observes-tu entre les deux ?

<details>
<summary>Solution</summary>

```sql
SELECT
    order_id,
    sales,
    RANK()       OVER (ORDER BY sales DESC) AS rang,
    DENSE_RANK() OVER (ORDER BY sales DESC) AS rang_dense
FROM orders
WHERE sales IS NOT NULL;
```
`RANK` saute des numéros après les égalités (1, 2, 3, 3, 5, 5, 7, 7) ; `DENSE_RANK` non (1, 2, 3, 3, 4, 4, 5, 5).
</details>

### Exercice 7 : Cumul des ventes par client
Pour chaque commande, affiche le cumul des ventes **du client** dans l'ordre chronologique.

<details>
<summary>Solution</summary>

```sql
SELECT
    order_id,
    customer_id,
    order_date,
    sales,
    SUM(sales) OVER (
        PARTITION BY customer_id
        ORDER BY order_date, order_id
    ) AS cumul_client
FROM orders
ORDER BY customer_id, order_date;
```
Client 1 : 10, 45, 55. Client 2 : 15, 30, 70.
</details>

### Exercice 8 : Évolution entre deux commandes
Pour chaque client, affiche chaque commande avec le montant de la commande précédente **du même client** et la variation en pourcentage (arrondie à 2 décimales).

<details>
<summary>Solution</summary>

```sql
SELECT
    order_id,
    customer_id,
    sales,
    LAG(sales) OVER (PARTITION BY customer_id ORDER BY order_date, order_id) AS precedente,
    ROUND(
        100.0 * (sales - LAG(sales) OVER (PARTITION BY customer_id ORDER BY order_date, order_id))
        / NULLIF(LAG(sales) OVER (PARTITION BY customer_id ORDER BY order_date, order_id), 0)
    , 2) AS variation_pct
FROM orders
ORDER BY customer_id, order_date;
```
Client 1 : commande 4 → (35 − 10) / 10 = +250 % ; commande 7 → (10 − 35) / 35 = −71.43 %.
</details>

### Exercice 9 : Première commande de chaque client
Affiche, pour chaque commande, le montant de la **première** commande du client et l'écart avec la commande courante.

<details>
<summary>Solution</summary>

```sql
SELECT
    order_id,
    customer_id,
    sales,
    FIRST_VALUE(sales) OVER (PARTITION BY customer_id ORDER BY order_date, order_id) AS premiere_commande,
    sales - FIRST_VALUE(sales) OVER (PARTITION BY customer_id ORDER BY order_date, order_id) AS ecart
FROM orders
ORDER BY customer_id, order_date;
```
</details>

### Exercice 10 : Top 1 par client avec ex æquo
Affiche, pour chaque client, **toutes** ses commandes de montant maximal (en cas d'égalité, garde-les toutes). Les commandes sans montant sont ignorées.

<details>
<summary>Solution</summary>

```sql
WITH classement AS (
    SELECT
        order_id,
        customer_id,
        sales,
        RANK() OVER (PARTITION BY customer_id ORDER BY sales DESC) AS rg
    FROM orders
    WHERE sales IS NOT NULL
)
SELECT order_id, customer_id, sales
FROM classement
WHERE rg = 1;
```
Client 3 renvoie ses **deux** commandes (3 et 6, toutes deux à 20), car `RANK` donne le rang 1 aux deux.
</details>

### Exercice 11 : Trouve l'erreur
Cette requête échoue. Pourquoi ? Corrige-la pour obtenir les deux commandes les plus élevées.

```sql
SELECT order_id, sales
FROM orders
WHERE ROW_NUMBER() OVER (ORDER BY sales DESC) <= 2;
```

<details>
<summary>Solution</summary>

Une fonction de fenêtrage ne peut pas être utilisée dans `WHERE` (règle n°1). Il faut une CTE :

```sql
WITH classement AS (
    SELECT
        order_id,
        sales,
        ROW_NUMBER() OVER (ORDER BY sales DESC NULLS LAST) AS rn
    FROM orders
)
SELECT order_id, sales
FROM classement
WHERE rn <= 2;
```
Résultat : commande 8 (40) et commande 4 (35). Sans `NULLS LAST`, la commande 9 (`NULL`) arriverait en premier !
</details>

### Exercice 12 : Moyenne mobile
Calcule la moyenne mobile des ventes sur la commande courante et les deux précédentes (ordre chronologique), arrondie à 2 décimales.

<details>
<summary>Solution</summary>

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
Début du résultat : 10.00, 12.50, 15.00, 23.33, …
</details>
