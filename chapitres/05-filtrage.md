# Chapitre 05 — Filtrer les données avec WHERE

> **Objectif** : ne récupérer que les lignes qui nous intéressent, au lieu de lire toute la table.

## 1. Pourquoi filtrer ?

Une table de production peut contenir des millions de lignes. Sans filtre, `SELECT *` les renvoie toutes : c'est lent, coûteux et inutile. La clause `WHERE` garde uniquement les lignes pour lesquelles la condition est **vraie**.

```sql
SELECT colonnes
FROM table
WHERE condition;
```

Ordre d'écriture : `SELECT` → `FROM` → `WHERE` (le `WHERE` vient toujours après le `FROM`).

## 2. Jeu de données du chapitre

```sql
CREATE TABLE customers (
    id         INT PRIMARY KEY,
    first_name VARCHAR(50),
    country    VARCHAR(50),
    score      INT
);

INSERT INTO customers (id, first_name, country, score) VALUES
(1, 'Aminata', 'Senegal',   350),
(2, 'Moussa',  'Mali',      900),
(3, 'Mariam',  'Mali',      750),
(4, 'Mark',    'UK',        500),
(5, 'Anna',    'Allemagne', NULL),
(6, 'Ibrahima','Senegal',   0),
(7, 'Marc',    'France',    620),
(8, 'Awa',     'Guinee',    480);
```

## 3. Les opérateurs de comparaison

| Opérateur | Signification |
|---|---|
| `=` | égal |
| `<>` ou `!=` | différent |
| `>` | strictement supérieur |
| `<` | strictement inférieur |
| `>=` | supérieur ou égal |
| `<=` | inférieur ou égal |

```sql
SELECT * FROM customers WHERE country = 'Mali';
SELECT * FROM customers WHERE score >= 500;
SELECT * FROM customers WHERE country <> 'Mali';
```

**À retenir** : le texte s'écrit entre **apostrophes simples** (`'Mali'`), jamais entre guillemets doubles. En PostgreSQL, les comparaisons de texte sont **sensibles à la casse** (`'mali'` ≠ `'Mali'`).

## 4. Les opérateurs logiques

### AND — les deux conditions doivent être vraies

```sql
SELECT * FROM customers
WHERE country = 'Mali' AND score > 800;
-- Moussa
```

### OR — au moins une condition doit être vraie

```sql
SELECT * FROM customers
WHERE country = 'Mali' OR score > 600;
```

Si les deux sont vraies, la ligne est aussi retournée.

### NOT — inverse le résultat

```sql
SELECT * FROM customers
WHERE NOT country = 'Mali';
-- équivalent à : country <> 'Mali'
```

### Table de vérité

| A | B | A AND B | A OR B | NOT A |
|---|---|---|---|---|
| vrai | vrai | vrai | vrai | faux |
| vrai | faux | faux | vrai | faux |
| faux | vrai | faux | vrai | vrai |
| faux | faux | faux | faux | vrai |

### Priorité des opérateurs et parenthèses

Ordre : `NOT` > `AND` > `OR`. En cas de doute, **utilisez des parenthèses**.

```sql
-- Sans parenthèses : AND est évalué d'abord
SELECT * FROM customers
WHERE country = 'Mali' OR country = 'Senegal' AND score > 500;

-- Avec parenthèses : le sens change !
SELECT * FROM customers
WHERE (country = 'Mali' OR country = 'Senegal') AND score > 500;
```

## 5. BETWEEN — une plage de valeurs

```sql
SELECT * FROM customers
WHERE score BETWEEN 400 AND 700;
-- équivalent à : score >= 400 AND score <= 700
```

- Les **bornes sont incluses**.
- Toujours écrire la **plus petite valeur d'abord**, sinon le résultat est vide.
- Fonctionne aussi avec des dates et du texte (ordre alphabétique).
  Attention : `first_name BETWEEN 'A' AND 'M'` inclut `'M'` mais pas `'Mali'`, `'Mark'`… car ils sont après `'M'` dans l'ordre alphabétique.
- Contraire : `NOT BETWEEN`.

## 6. IN — appartenance à une liste

```sql
SELECT * FROM customers
WHERE country IN ('Mali', 'Senegal', 'Guinee');
-- équivalent à : country = 'Mali' OR country = 'Senegal' OR country = 'Guinee'
```

- Fonctionne avec des nombres, du texte, des dates.
- Contraire : `NOT IN`.
- Plus lisible que plusieurs `OR`.

## 7. LIKE — recherche par motif

Utilisé uniquement avec du **texte**, avec deux caractères joker :

| Joker | Signification |
|---|---|
| `%` | n'importe quelle suite de caractères (**zéro, un ou plusieurs**) |
| `_` | **exactement un** caractère |

```sql
WHERE first_name LIKE 'M%'      -- commence par M : Moussa, Mariam, Mark, Marc
WHERE first_name LIKE '%a'      -- finit par a : Aminata, Anna, Awa, Ibrahima
WHERE first_name LIKE '%ar%'    -- contient "ar" : Mariam, Mark, Marc
WHERE first_name LIKE 'Mar_'    -- Mar + 1 caractère : Mark, Marc
WHERE first_name LIKE '_n%'     -- 2e lettre = n : Anna
```

- `LIKE` est **sensible à la casse** en PostgreSQL ; pour ignorer la casse : `ILIKE`.
- Contraire : `NOT LIKE`.
- Différence entre SGBD : `ILIKE` n'existe pas partout (MySQL et SQL Server ne sont pas sensibles à la casse par défaut).

## 8. Le cas particulier de NULL

`NULL` signifie « valeur inconnue ». On ne peut **pas** le comparer avec `=`.

```sql
SELECT * FROM customers WHERE score = NULL;     -- ne renvoie rien
SELECT * FROM customers WHERE score IS NULL;    -- Anna
SELECT * FROM customers WHERE score IS NOT NULL;
```

Autre piège : `score <> 500` n'inclut **pas** les lignes où `score` est `NULL`.

## 9. Récapitulatif

| Besoin | Outil |
|---|---|
| Comparer | `=  <>  !=  >  <  >=  <=` |
| Combiner | `AND`, `OR`, `NOT` + parenthèses |
| Plage (bornes incluses) | `BETWEEN … AND …` |
| Liste de valeurs | `IN (…)` |
| Motif de texte | `LIKE` avec `%` et `_` |
| Valeur absente | `IS NULL` / `IS NOT NULL` |

## 10. Teste-toi

1. Quelle est la différence entre `OR` et `AND` ?
2. `BETWEEN 10 AND 20` inclut-il 10 et 20 ?
3. Que signifie `%` dans un `LIKE` ? Et `_` ?
4. Pourquoi `WHERE score = NULL` ne fonctionne-t-il pas ?
5. Quelle est la priorité entre `AND` et `OR` ?

## Exercices
 
Les exercices et leurs corrigés sont dans [`exercices_solutions/04-dml.md`](../exercices_solutions/05-filtrage_exercices.md). Essaie de lesregarder les solutions.
 
**Prochain chapitre** : Filtrer les données (`AND`, `OR`, `IN`, `BETWEEN`, `LIKE`, `NULL`), pour écrire des `WHERE` de plus en plus précis, dans `SELECT`, `UPDATE` et `DELETE`.
 
## Sources
 
- Documentation officielle de PostgreSQL : [manipulation des données](https://www.postgresql.org/docs/current/dml.html), [INSERT](https://www.postgresql.org/docs/current/sql-insert.html), [UPDATE](https://www.postgresql.org/docs/current/sql-update.html), [DELETE](https://www.postgresql.org/docs/current/sql-delete.html), [TRUNCATE](https://www.postgresql.org/docs/current/sql-truncate.html) et [transactions](https://www.postgresql.org/docs/current/tutorial-transactions.html)
- Cours SQL de Baraa (YouTube)
- Alan Beaulieu, *Learning SQL*

