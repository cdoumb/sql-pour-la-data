# Chapitre 7 — Les fonctions SQL row-level

> **SGBD du livre : PostgreSQL.** Toute la syntaxe de ce chapitre est écrite pour PostgreSQL.
> Les vidéos de Data with Baraa utilisent SQL Server : quand une fonction porte un autre nom, le texte l'indique, et les encadrés **« Autres SGBD »** signalent les différences avec SQL Server, MySQL et Oracle. Un tableau de synthèse se trouve en section 7.8.
> **Prérequis** : `SELECT`, `WHERE`, `ORDER BY`, types de données de base.

## Objectifs d'apprentissage

À la fin de ce chapitre, tu sauras :

- expliquer ce qu'est une fonction SQL et distinguer les fonctions row-level des fonctions multi-lignes ;
- nettoyer et transformer du texte, des nombres et des dates avec PostgreSQL ;
- gérer correctement les valeurs `NULL`, les chaînes vides et les espaces ;
- créer de la logique conditionnelle avec `CASE WHEN` ;
- combiner plusieurs fonctions dans une même requête.

---

## 7.1 Qu'est-ce qu'une fonction SQL ?

Une fonction SQL est un bloc de code intégré qui :

1. reçoit une ou plusieurs valeurs en entrée ;
2. effectue un traitement ;
3. renvoie un résultat en sortie.

Les fonctions servent à **transformer**, **nettoyer**, **calculer** et **analyser** les données.

### Deux grandes familles

| Famille | Entrée | Sortie | Exemples |
|---|---|---|---|
| **Single-row (row-level)** | une valeur par ligne | une valeur par ligne | `LOWER`, `ROUND`, `COALESCE` |
| **Multi-row** | plusieurs lignes | un résultat par groupe ou par ligne | `SUM`, `AVG`, `ROW_NUMBER` |

Les fonctions multi-lignes se divisent elles-mêmes en **fonctions d'agrégation** et **fonctions de fenêtre**. Elles sont l'objet du chapitre 8.

### Comment les distinguer ?

Pose-toi trois questions :

1. La fonction a-t-elle besoin des **autres lignes** pour calculer son résultat ? Non → row-level.
2. Le **nombre de lignes** change-t-il en sortie ? Oui → agrégation.
3. Y a-t-il un **`OVER (...)`** ? Oui → fonction de fenêtre.

| | Row-level | Agrégation | Fenêtre |
|---|---|---|---|
| Lignes en sortie | identique | réduit | identique |
| Mot-clé | aucun | `GROUP BY` | `OVER (...)` |

En pratique : les **Data Engineers** utilisent surtout les fonctions row-level pour nettoyer et préparer les données, et les **Data Analysts** utilisent davantage les agrégations et les fonctions de fenêtre pour analyser.

### Imbrication (nesting)

Les fonctions peuvent être combinées. La fonction **la plus interne** s'exécute en premier.

```sql
SELECT LENGTH(LOWER(LEFT('Maria', 2)));
```

| Étape | Expression | Résultat |
|---|---|---|
| 1 | `LEFT('Maria', 2)` | `Ma` |
| 2 | `LOWER('Ma')` | `ma` |
| 3 | `LENGTH('ma')` | `2` |

### Les sous-catégories de ce chapitre

| Catégorie | Fonctions PostgreSQL |
|---|---|
| Chaînes de caractères | `CONCAT`, `CONCAT_WS`, `UPPER`, `LOWER`, `TRIM`, `REPLACE`, `LENGTH`, `LEFT`, `RIGHT`, `SUBSTRING` |
| Numériques | `ROUND`, `ABS` |
| Dates et heures | `NOW`, `CURRENT_DATE`, `EXTRACT`, `TO_CHAR`, `DATE_TRUNC`, `CAST` / `::`, `TO_DATE`, `AGE`, opérateurs `+` et `-` sur les dates |
| Gestion des NULL | `COALESCE`, `NULLIF`, `IS NULL`, `IS DISTINCT FROM` |
| Logique conditionnelle | `CASE WHEN` |

> **Remarque** : `CASE` est techniquement une *expression* et non une fonction, mais comme elle opère ligne par ligne, on l'étudie avec les fonctions row-level.

---

## 7.2 Jeu de données du chapitre

Les exemples utilisent surtout des valeurs littérales. Les exercices de la section 7.11 s'appuient sur deux petites tables, `customers` et `orders`. Le script complet est dans [`data/07_jeu_de_donnees.sql`](../data/07_jeu_de_donnees.sql). Exécute-le dans pgAdmin ou `psql` avant de commencer.

Les données sont volontairement « sales » : espaces parasites, NULL, chaînes vides, vente négative, quantité à zéro.

---

## 7.3 Fonctions de chaînes de caractères

Ces fonctions servent à **nettoyer** le texte, **le transformer** et **en extraire des informations**.

### `CONCAT()` et `CONCAT_WS()` : fusionner

```sql
SELECT CONCAT(first_name, ' ', country)
FROM customers;
-- Maria Germany
```

`CONCAT` traite les NULL comme des chaînes vides. PostgreSQL propose aussi `CONCAT_WS(séparateur, ...)` (*with separator*), qui **ignore les NULL et n'ajoute pas de séparateur en trop** :

```sql
SELECT CONCAT_WS(' ', 'Anna', NULL);        -- 'Anna'   (pas d'espace final)
SELECT CONCAT('Anna', ' ', NULL);           -- 'Anna '  (espace final)
SELECT 'Anna' || ' ' || NULL;               -- NULL     (l'opérateur || propage le NULL)
```

> **Autres SGBD** : SQL Server concatène aussi avec `+` (qui propage le NULL) et propose `CONCAT`. Oracle utilise `||` et son `CONCAT` n'accepte que 2 arguments. MySQL a `CONCAT` et `CONCAT_WS`, mais `||` y est un « OU » logique par défaut.

### `UPPER()` et `LOWER()` : changer la casse

```sql
SELECT UPPER('maria');   -- MARIA
SELECT LOWER('MARIA');   -- maria
```

Utile pour uniformiser les données et faciliter les comparaisons de texte. PostgreSQL propose aussi `INITCAP('maria garcia')` → `Maria Garcia`.

> **Important** : en PostgreSQL, les comparaisons de texte sont **sensibles à la casse** : `'maria' = 'Maria'` est faux. Pour comparer sans tenir compte de la casse, utilise `LOWER(col) = 'maria'` ou `ILIKE`. SQL Server et MySQL sont, eux, insensibles à la casse par défaut (selon la collation).

### `TRIM()` : supprimer les espaces de début et de fin

```sql
SELECT TRIM('  Maria  ');   -- 'Maria'
```

C'est la fonction de base pour nettoyer les saisies utilisateur. Les espaces cachés sont une cause fréquente d'erreurs de filtrage et de jointure.

Variantes : `LTRIM(s)` (début seulement) et `RTRIM(s)` (fin seulement). `TRIM` ne retire par défaut que les **espaces**, pas les tabulations ni les retours à la ligne. Pour retirer tous les blancs : `REGEXP_REPLACE(col, '^\s+|\s+$', '', 'g')`.

> **Autres SGBD** : `TRIM` n'existe dans SQL Server que depuis la version 2017 (avant : `LTRIM(RTRIM(x))`).

### `REPLACE()` : remplacer une valeur

```sql
SELECT REPLACE('123-456-789', '-', '/');   -- 123/456/789
SELECT REPLACE('123-456-789', '-', '');    -- 123456789 (suppression)
```

Utile pour nettoyer des numéros, changer une extension de fichier ou corriger un format.

### `LENGTH()` : compter les caractères

```sql
SELECT LENGTH('Maria');   -- 5
SELECT LENGTH(' ');       -- 1
SELECT LENGTH('');        -- 0
SELECT LENGTH(NULL);      -- NULL
```

Utile pour valider des longueurs et détecter des espaces inutiles. `CHAR_LENGTH` est un synonyme ; `OCTET_LENGTH` compte les **octets** (différent de `LENGTH` pour les caractères accentués : `OCTET_LENGTH('é')` vaut 2).

> **Autres SGBD** : la fonction s'appelle `LEN` dans SQL Server, et `LEN` **ignore les espaces de fin** (`LEN(' ')` vaut 0). Pour compter vraiment, SQL Server utilise `DATALENGTH` (octets), et c'est ce que montre la vidéo de Baraa. En MySQL, `LENGTH` compte les octets et `CHAR_LENGTH` les caractères.
> **Piège PostgreSQL** : sur le type `CHAR(n)`, les espaces de fin ne sont pas comptés. Préfère `VARCHAR` ou `TEXT`.

### `LEFT()` et `RIGHT()` : extraire depuis les extrémités

```sql
SELECT LEFT('Maria', 2);    -- Ma
SELECT RIGHT('Maria', 2);   -- ia
```

### `SUBSTRING()` : extraire une portion

```sql
SELECT SUBSTRING('Maria', 3, 2);          -- ri
SELECT SUBSTRING('Maria' FROM 3 FOR 2);   -- ri (syntaxe SQL standard)
SELECT SUBSTRING('Maria', 2);             -- aria (jusqu'à la fin)
```

Syntaxe : `SUBSTRING(valeur, position_départ, nombre_caractères)`. La première position est **1**, pas 0. En PostgreSQL, le **nombre de caractères est facultatif**.

> **Autres SGBD** : en SQL Server, le troisième argument est **obligatoire**. C'est pourquoi la vidéo écrit `SUBSTRING(TRIM(x), 2, LEN(TRIM(x)))` pour retirer la première lettre ; en PostgreSQL, `SUBSTRING(TRIM(x), 2)` suffit.

### Combiner les fonctions de chaînes

En pratique, on enchaîne souvent plusieurs fonctions. Exemple : supprimer le premier caractère d'un prénom après nettoyage des espaces.

```sql
SELECT SUBSTRING(TRIM(first_name), 2)
FROM customers;
-- 'Maria' → 'aria'
```

### Récapitulatif

| Fonction | Rôle |
|---|---|
| `CONCAT()` / `CONCAT_WS()` | Fusionner du texte (NULL ignoré) |
| `UPPER()` / `LOWER()` | Changer la casse |
| `TRIM()` | Supprimer les espaces de début et de fin |
| `REPLACE()` | Remplacer ou supprimer du texte |
| `LENGTH()` | Compter les caractères |
| `LEFT()` / `RIGHT()` | Extraire depuis le début ou la fin |
| `SUBSTRING()` | Extraire une partie précise |

---

## 7.4 Fonctions numériques

### `ROUND()` : arrondir

```sql
SELECT ROUND(3.516, 2);   -- 3.52
SELECT ROUND(3.516, 1);   -- 3.5
SELECT ROUND(3.516, 0);   -- 4
SELECT ROUND(3.516);      -- 4
```

Règle : si le chiffre suivant est **≥ 5**, on arrondit vers le haut ; sinon on conserve la valeur actuelle.

Le deuxième argument peut être **négatif** pour arrondir à gauche de la virgule : `ROUND(748.58, -2)` donne `700`.

> **Piège PostgreSQL** : `ROUND(x, n)` avec deux arguments n'accepte que le type `NUMERIC`. Sur un `DOUBLE PRECISION` (ou `FLOAT`), il faut convertir : `ROUND(col::numeric, 2)`. Sinon : `function round(double precision, integer) does not exist`.

### La division entière

En PostgreSQL, diviser deux entiers donne un **entier** :

```sql
SELECT 15 / 4;              -- 3
SELECT 15::numeric / 4;     -- 3.7500000000000000
SELECT 15 / 4.0;            -- 3.7500000000000000
```

Pense à convertir (`::numeric`) avant de diviser si tu veux des décimales.

> **Autres SGBD** : SQL Server se comporte comme PostgreSQL (`15 / 4` donne 3). MySQL, lui, renvoie `3.7500` avec `/` et réserve `DIV` à la division entière.

### `ABS()` : valeur absolue

```sql
SELECT ABS(-10);   -- 10
SELECT ABS(10);    -- 10
```

Cas pratique : corriger des ventes enregistrées en négatif par erreur.

```sql
SELECT ABS(sales_amount) FROM sales;
```

> Attention : corriger ainsi n'a de sens que si tu **sais** que les négatifs sont des erreurs. Un montant négatif peut aussi être un remboursement légitime. Vérifie toujours avec le métier avant de transformer.

### Bonus : `CEIL`, `FLOOR`, `TRUNC`

```sql
SELECT CEIL(3.2);     -- 4  (arrondi vers le haut)
SELECT FLOOR(3.8);    -- 3  (arrondi vers le bas)
SELECT TRUNC(3.789, 2); -- 3.78 (coupe sans arrondir)
```

### Récapitulatif

| Fonction | Rôle |
|---|---|
| `ROUND(nombre, n)` | Arrondit à n décimales |
| `ABS(nombre)` | Retourne la valeur absolue |

---

## 7.5 Fonctions de date et d'heure

> **Pour qui suit les vidéos de Baraa (SQL Server)** : les noms changent beaucoup. Voici la traduction.
>
> | SQL Server (vidéo) | PostgreSQL |
> |---|---|
> | `GETDATE()` | `NOW()` ou `CURRENT_TIMESTAMP` |
> | `YEAR(d)`, `MONTH(d)`, `DAY(d)` | `EXTRACT(YEAR FROM d)`, … |
> | `DATEPART(QUARTER, d)` | `EXTRACT(QUARTER FROM d)` |
> | `DATENAME(MONTH, d)` | `TO_CHAR(d, 'FMMonth')` |
> | `DATETRUNC(MONTH, d)` | `DATE_TRUNC('month', d)` |
> | `EOMONTH(d)` | `DATE_TRUNC` + intervalle (voir 7.5.5) |
> | `FORMAT(d, 'dd/MM/yyyy')` | `TO_CHAR(d, 'DD/MM/YYYY')` |
> | `CONVERT(type, x, style)` | `CAST(x AS type)`, `x::type` ou `TO_DATE` / `TO_CHAR` |
> | `DATEADD(DAY, 7, d)` | `d + 7` ou `d + INTERVAL '7 days'` |
> | `DATEDIFF(DAY, d1, d2)` | `d2 - d1` |
> | `ISDATE(x)` | `pg_input_is_valid(x, 'date')` (PostgreSQL 16+) |

### 7.5.1 Les types de données temporels

| Type | Contenu | Exemple |
|---|---|---|
| `DATE` | année, mois, jour | `2025-08-20` |
| `TIME` | heure, minute, seconde | `18:55:45` |
| `TIMESTAMP` | date et heure | `2025-08-20 18:55:45` |
| `TIMESTAMPTZ` | date, heure **et fuseau horaire** | `2025-08-20 18:55:45+00` |

Pour écrire un littéral précis : `DATE '2025-08-20'`, `TIMESTAMP '2025-08-20 18:55:45'`.

### 7.5.2 Obtenir la date et l'heure actuelles

```sql
SELECT NOW();             -- date et heure actuelles (avec fuseau)
SELECT CURRENT_DATE;      -- date du jour (type DATE)
SELECT CURRENT_TIMESTAMP; -- équivalent de NOW()
```

### 7.5.3 Extraire une partie : `EXTRACT` et `TO_CHAR`

`EXTRACT(partie FROM date)` extrait un **nombre** : année, mois, jour, trimestre, semaine, heure, minute…

```sql
SELECT EXTRACT(YEAR    FROM DATE '2025-08-20');   -- 2025
SELECT EXTRACT(MONTH   FROM DATE '2025-08-20');   -- 8
SELECT EXTRACT(DAY     FROM DATE '2025-08-20');   -- 20
SELECT EXTRACT(QUARTER FROM DATE '2025-08-20');   -- 3
SELECT EXTRACT(WEEK    FROM DATE '2025-08-20');   -- numéro de semaine ISO
SELECT EXTRACT(DOW     FROM DATE '2025-08-20');   -- jour de la semaine (0 = dimanche)
```

`DATE_PART('year', d)` fait la même chose (syntaxe plus ancienne, renvoie un `DOUBLE PRECISION`).

> `EXTRACT` renvoie un `NUMERIC` depuis PostgreSQL 14. Ajoute `::int` pour obtenir un entier propre : `EXTRACT(YEAR FROM d)::int`.

Pour obtenir un **nom** (texte), on utilise `TO_CHAR` :

```sql
SELECT TO_CHAR(DATE '2025-08-20', 'FMMonth');   -- August
SELECT TO_CHAR(DATE '2025-08-20', 'FMDay');     -- Wednesday
SELECT TO_CHAR(DATE '2025-08-20', 'Mon');       -- Aug
```

Le préfixe `FM` (*fill mode*) supprime les espaces de remplissage ajoutés par défaut (`'August   '`). Les noms sont en anglais par défaut ; le préfixe `TM` (`'TMMonth'`) utilise la langue configurée dans `lc_time`.

| Besoin | PostgreSQL |
|---|---|
| Année, mois, jour (nombres) | `EXTRACT(YEAR FROM d)`, `EXTRACT(MONTH FROM d)`, `EXTRACT(DAY FROM d)` |
| Trimestre, semaine, heure | `EXTRACT(QUARTER / WEEK / HOUR FROM d)` |
| Nom du mois ou du jour | `TO_CHAR(d, 'FMMonth')`, `TO_CHAR(d, 'FMDay')` |

> **Autres SGBD** : SQL Server a `YEAR()`, `MONTH()`, `DAY()`, `DATEPART` (nombre) et `DATENAME` (texte). MySQL a `YEAR()`, `MONTH()`, `DAY()`, `MONTHNAME()` et aussi `EXTRACT`. Oracle utilise `EXTRACT` et `TO_CHAR`.

### 7.5.4 Réduire la précision : `DATE_TRUNC()`

`DATE_TRUNC` met à zéro tout ce qui est plus fin que la partie demandée.

```sql
SELECT DATE_TRUNC('month', TIMESTAMP '2025-08-20 18:55:45');
-- 2025-08-01 00:00:00
SELECT DATE_TRUNC('year',  TIMESTAMP '2025-08-20 18:55:45');
-- 2025-01-01 00:00:00
```

Très utile pour regrouper par mois ou par année dans les rapports. Appliqué à un `DATE`, `DATE_TRUNC` renvoie un `TIMESTAMPTZ` : ajoute `::date` pour retrouver une date.

```sql
SELECT DATE_TRUNC('month', DATE '2025-08-20')::date;   -- 2025-08-01
```

> **Autres SGBD** : `DATETRUNC` n'existe dans SQL Server qu'à partir de 2022. MySQL n'a pas d'équivalent direct (on utilise `DATE_FORMAT` ou `DATE_SUB`).

### 7.5.5 Fin de mois

PostgreSQL n'a pas de fonction `EOMONTH`. On calcule le premier jour du mois suivant, moins un jour :

```sql
SELECT (DATE_TRUNC('month', DATE '2025-08-20')
        + INTERVAL '1 month' - INTERVAL '1 day')::date;
-- 2025-08-31

SELECT (DATE_TRUNC('month', DATE '2025-02-01')
        + INTERVAL '1 month' - INTERVAL '1 day')::date;
-- 2025-02-28
```

Cela gère correctement les années bissextiles.

> **Autres SGBD** : SQL Server a `EOMONTH(d)` et MySQL a `LAST_DAY(d)`.

### 7.5.6 Exemples d'usage

Nombre de commandes par année :

```sql
SELECT EXTRACT(YEAR FROM order_date)::int AS annee,
       COUNT(*)                           AS nb_commandes
FROM orders
GROUP BY EXTRACT(YEAR FROM order_date);
```

Commandes de février (toutes années confondues) :

```sql
SELECT *
FROM orders
WHERE EXTRACT(MONTH FROM order_date) = 2;
```

> **Performance** : appliquer une fonction à une colonne dans le `WHERE` empêche souvent d'utiliser l'index sur cette colonne. Sur une grande table, préfère un intervalle : `WHERE order_date >= '2025-02-01' AND order_date < '2025-03-01'`.

### 7.5.7 Formater ou convertir : `TO_CHAR`, `CAST`, `::`, `TO_DATE`

Deux notions à ne pas confondre :

- **Formater** : changer l'**apparence** sans changer la valeur. Une date peut s'afficher `2025-08-20` ou `20/08/2025`.
- **Convertir (casting)** : changer le **type**. `'123'` (texte) devient `123` (entier).

| Besoin | PostgreSQL | Change le type ? |
|---|---|---|
| Afficher une date dans un format précis | `TO_CHAR(d, 'DD/MM/YYYY')` | Renvoie du **texte** |
| Convertir un type | `CAST(x AS type)` ou `x::type` | Oui |
| Texte → date avec un format donné | `TO_DATE('20/08/2025', 'DD/MM/YYYY')` | Oui (renvoie une date) |

**`TO_CHAR()`** personnalise l'affichage des dates et des nombres :

```sql
SELECT TO_CHAR(DATE '2025-08-20', 'DD/MM/YYYY');   -- 20/08/2025
SELECT TO_CHAR(DATE '2025-08-20', 'FMDay FMDD FMMonth YYYY');
-- Wednesday 20 August 2025
```

Équivalence avec les codes de la vidéo de Baraa (SQL Server `FORMAT`) :

| SQL Server | PostgreSQL | Signification |
|---|---|---|
| `dd` | `DD` | jour sur 2 chiffres |
| `ddd` | `Dy` | jour abrégé |
| `dddd` | `Day` | nom complet du jour |
| `MM` | `MM` | mois numérique |
| `MMM` | `Mon` | mois abrégé |
| `MMMM` | `Month` | mois complet |
| `yyyy` | `YYYY` | année sur 4 chiffres |
| `HH:mm:ss` | `HH24:MI:SS` | heure sur 24 h |

**`CAST()` et `::`** ne font que convertir le type :

```sql
SELECT CAST('123' AS INTEGER);              -- 123
SELECT '123'::int;                          -- 123 (écriture courte, propre à PostgreSQL)
SELECT CAST(TIMESTAMP '2025-08-20 18:55:45' AS DATE);   -- 2025-08-20 (supprime l'heure)
SELECT TIMESTAMP '2025-08-20 18:55:45'::date;           -- idem
SELECT CAST(60 AS DECIMAL(10, 2));          -- 60.00
```

**`TO_DATE()`** convertit un texte en date selon un format que **tu** précises, ce qui évite toute ambiguïté entre `03/04/2025` (3 avril ou 4 mars ?) :

```sql
SELECT TO_DATE('20/08/2025', 'DD/MM/YYYY');   -- 2025-08-20
```

**Cas concret** : quand tu rassembles des données de plusieurs sources (CSV, API, bases), les dates arrivent dans des formats variés. On les standardise avec `TO_DATE` et `CAST` avant l'analyse, et on les affiche avec `TO_CHAR` dans les rapports.

> **Autres SGBD** : en SQL Server, `FORMAT` (lent sur de gros volumes) et `CONVERT(type, valeur, style)` avec des styles numériques (`101` = mm/dd/yyyy, `103` = dd/mm/yyyy). **`CONVERT` n'existe pas en PostgreSQL pour changer de type** : la fonction du même nom sert uniquement à changer l'encodage d'un texte. MySQL utilise `DATE_FORMAT(d, '%d/%m/%Y')` et `STR_TO_DATE`.

### 7.5.8 Calculs sur les dates

**Ajouter ou retirer du temps.** Avec un `DATE`, ajouter un **entier** ajoute des **jours** :

```sql
SELECT DATE '2025-01-15' + 7;     -- 2025-01-22
SELECT DATE '2025-01-15' - 10;    -- 2025-01-05
```

Pour les mois et les années, on utilise `INTERVAL` (le résultat est alors un `TIMESTAMP`, d'où le `::date`) :

```sql
SELECT (DATE '2025-08-20' + INTERVAL '2 years')::date;    -- 2027-08-20
SELECT (DATE '2025-01-15' + INTERVAL '3 months')::date;   -- 2025-04-15
SELECT (DATE '2025-01-15' - INTERVAL '10 days')::date;    -- 2025-01-05
```

Un intervalle positif ajoute, un intervalle négatif (ou le signe `-`) retire. Pour un nombre variable, multiplie un intervalle unitaire : `order_date + quantity * INTERVAL '1 day'`.

> **Cas limite** : `DATE '2025-01-31' + INTERVAL '1 month'` donne `2025-02-28` : PostgreSQL se cale sur le dernier jour du mois.

**Différence entre deux dates.** Soustraire deux `DATE` donne directement le **nombre de jours** :

```sql
SELECT DATE '2025-01-10' - DATE '2025-01-01';   -- 9
```

Cas pratique : durée de livraison.

```sql
SELECT order_id,
       ship_date - order_date AS shipping_days
FROM orders;
```

Pour un résultat en années et mois, on utilise `AGE(date_fin, date_début)`, qui renvoie un intervalle :

```sql
SELECT AGE(DATE '2025-08-20', DATE '2000-03-15');
-- 25 years 5 mons 5 days
SELECT EXTRACT(YEAR FROM AGE(DATE '2025-08-20', DATE '2000-03-15'))::int;
-- 25
```

Cas pratique : **âge exact** d'une personne.

```sql
SELECT EXTRACT(YEAR FROM AGE(CURRENT_DATE, birth_date))::int AS age
FROM employees;
```

Nombre de mois complets entre deux dates :

```sql
SELECT EXTRACT(YEAR FROM AGE(d2, d1)) * 12 + EXTRACT(MONTH FROM AGE(d2, d1)) AS nb_mois;
```

> **Autres SGBD** : SQL Server a `DATEADD(part, n, d)` et `DATEDIFF(part, début, fin)`. Attention : `DATEDIFF(YEAR, ...)` compte les **changements d'année**, pas les années complètes (`DATEDIFF(YEAR, '2024-12-31', '2025-01-01')` vaut 1), donc l'âge calculé ainsi est parfois faux d'un an. Les calculs de PostgreSQL avec `AGE` sont exacts. En MySQL : `DATE_ADD(d, INTERVAL 3 MONTH)`, `DATEDIFF(fin, début)` (jours, **ordre inversé** par rapport à SQL Server) et `TIMESTAMPDIFF(unité, début, fin)`.

**Combiner avec les fonctions de fenêtre (aperçu du chapitre 8)** : `LAG()` et la soustraction de dates permettent de calculer le nombre de jours entre une commande et la précédente du même client.

**Valider qu'une valeur est une date.** PostgreSQL n'a pas de `ISDATE`. Convertir une valeur invalide fait échouer **toute** la requête :

```sql
SELECT 'abc123'::date;
-- ERROR: invalid input syntax for type date: "abc123"
```

Depuis **PostgreSQL 16**, la fonction `pg_input_is_valid(texte, type)` teste la validité sans erreur :

```sql
SELECT pg_input_is_valid('2025-08-20', 'date');   -- true
SELECT pg_input_is_valid('abc123',     'date');   -- false
```

Conversion sûre (valeur invalide → NULL) :

```sql
SELECT CASE WHEN pg_input_is_valid(order_date_txt, 'date')
            THEN order_date_txt::date
       END AS order_date_clean
FROM raw_orders;
```

Sur une version antérieure à 16, on écrit sa propre fonction :

```sql
CREATE OR REPLACE FUNCTION is_date(txt text) RETURNS boolean AS $$
BEGIN
    PERFORM txt::date;
    RETURN TRUE;
EXCEPTION WHEN others THEN
    RETURN FALSE;
END;
$$ LANGUAGE plpgsql;
```

> **Autres SGBD** : SQL Server a `ISDATE(x)` (1 ou 0) et la version plus moderne `TRY_CAST(x AS DATE)` qui renvoie NULL en cas d'échec. MySQL : `STR_TO_DATE` renvoie NULL si le texte est invalide.

### Récapitulatif des fonctions de date

| Besoin | PostgreSQL |
|---|---|
| Date et heure actuelles | `NOW()`, `CURRENT_DATE` |
| Extraire un nombre | `EXTRACT(YEAR FROM d)` |
| Extraire un nom | `TO_CHAR(d, 'FMMonth')` |
| Réduire la précision | `DATE_TRUNC('month', d)` |
| Fin de mois | `DATE_TRUNC` + `INTERVAL` |
| Changer l'affichage | `TO_CHAR(d, 'DD/MM/YYYY')` |
| Changer le type | `CAST(x AS type)`, `x::type`, `TO_DATE` |
| Ajouter ou retirer une période | `d + 7`, `d + INTERVAL '3 months'` |
| Écart entre deux dates | `d2 - d1`, `AGE(d2, d1)` |
| Valider une date | `pg_input_is_valid(x, 'date')` (16+) |

---

## 7.6 Gérer les valeurs NULL

### 7.6.1 Qu'est-ce qu'un NULL ?

`NULL` signifie **valeur inconnue, manquante, absence d'information**. Ce n'est **pas** :

- `0` ;
- une chaîne vide `''` ;
- un espace `' '`.

| Nom | Téléphone |
|---|---|
| Marie | 771234567 |
| Ali | NULL |

Ici, on ne connaît simplement pas le téléphone d'Ali.

### 7.6.2 Tester les NULL : `IS NULL` et `IS NOT NULL`

```sql
SELECT * FROM customers WHERE score IS NULL;       -- clients sans score
SELECT * FROM customers WHERE score IS NOT NULL;   -- clients avec un score
```

> **Piège classique** : `WHERE score = NULL` ne renvoie **jamais** aucune ligne, car comparer quoi que ce soit à une valeur inconnue donne « inconnu », pas « vrai ». Utilise toujours `IS NULL`. Pour la même raison, `NULL = NULL` n'est pas vrai.

PostgreSQL propose aussi une comparaison **qui traite le NULL comme une valeur** : `IS DISTINCT FROM` et `IS NOT DISTINCT FROM`.

```sql
SELECT NULL = NULL;                      -- NULL (inconnu)
SELECT NULL IS NOT DISTINCT FROM NULL;   -- true
SELECT 1 IS DISTINCT FROM NULL;          -- true
```

### 7.6.3 `COALESCE()` : première valeur non NULL

```sql
SELECT COALESCE(shipping_address, billing_address, 'Unknown');
```

SQL teste `shipping_address`, puis `billing_address`, puis `'Unknown'`, et renvoie la première valeur non NULL. `COALESCE` accepte un nombre illimité d'arguments. C'est la **seule** fonction de remplacement de NULL de PostgreSQL, et c'est la version standard SQL.

### 7.6.4 `COALESCE`, `ISNULL`, `IFNULL`, `NVL` : une même idée, des noms différents

La vidéo de Baraa présente `ISNULL(x, y)`, qui est propre à SQL Server. En PostgreSQL, on utilise `COALESCE`.

| SGBD | Fonction à 2 arguments | Fonction standard |
|---|---|---|
| PostgreSQL | *(aucune)* | `COALESCE` |
| SQL Server | `ISNULL(x, y)` | `COALESCE` |
| MySQL | `IFNULL(x, y)` | `COALESCE` |
| Oracle | `NVL(x, y)` | `COALESCE` |

`COALESCE` marche partout : c'est la raison pour laquelle l'instructeur la recommande, et c'est aussi la bonne habitude pour écrire du SQL portable.

> **Nuance de type (SQL Server)** : `ISNULL` prend le type de son **premier** argument et peut tronquer la valeur de remplacement (`ISNULL(col_varchar5, 'Unknown')` donne `Unkno`). `COALESCE` choisit le type le plus large parmi ses arguments.
> **Attention MySQL** : `ISNULL(x)` existe aussi en MySQL, mais avec **un seul** argument, et renvoie 1 ou 0 (c'est un test, pas un remplacement).

### 7.6.5 `NULLIF()` : l'inverse

`NULLIF(valeur1, valeur2)` renvoie `NULL` si les deux valeurs sont égales, sinon `valeur1`.

```sql
SELECT NULLIF(price, -1);   -- NULL si price vaut -1
```

Très pratique pour transformer des **valeurs sentinelles** (-1, 999, 'N/A') en vrais NULL. `NULLIF` fonctionne de la même façon dans tous les SGBD.

### 7.6.6 Éviter la division par zéro

```sql
-- Erreur : division by zero
SELECT sales / quantity FROM orders;

-- Version sûre
SELECT sales::numeric / NULLIF(quantity, 0) FROM orders;
```

Quand `quantity` vaut 0, `NULLIF(quantity, 0)` renvoie NULL, et `100 / NULL` donne NULL au lieu d'une erreur.

> **Autres SGBD** : SQL Server et PostgreSQL lèvent une erreur. MySQL renvoie NULL (hors mode strict), ce qui peut masquer le problème.

### 7.6.7 L'effet des NULL sur les calculs

**Opérations mathématiques** : tout calcul avec un NULL donne NULL.

```sql
SELECT NULL + 10;   -- NULL
SELECT NULL * 3;    -- NULL
```

Solution : `COALESCE(score, 0) + 10`.

**Concaténation** : avec l'opérateur `||`, un NULL rend tout le résultat NULL.

```sql
SELECT first_name || last_name;                  -- NULL si last_name est NULL
SELECT first_name || COALESCE(last_name, '');    -- sûr
SELECT CONCAT(first_name, last_name);            -- sûr aussi : CONCAT ignore les NULL
```

**Agrégations** : elles **ignorent** les NULL.

```
score : 10, 20, NULL
AVG(score)                → (10 + 20) / 2     = 15
AVG(COALESCE(score, 0))   → (10 + 20 + 0) / 3 = 10
```

Lequel est « juste » ? Cela dépend du métier : un score manquant est-il *inconnu* ou *égal à zéro* ? Décide-le explicitement avant de calculer.

> **Remarque** : en PostgreSQL, `AVG` d'une colonne entière renvoie un `NUMERIC` (par exemple `666.6666666666666667`). En SQL Server, elle renvoie un **entier** (`666`) : il faut multiplier par `1.0` pour garder les décimales.

**Jointures** : des NULL dans les clés de jointure font perdre des correspondances, car `NULL = NULL` n'est pas vrai. En PostgreSQL, la solution la plus propre est `IS NOT DISTINCT FROM` :

```sql
SELECT *
FROM a
LEFT JOIN b
  ON a.type IS NOT DISTINCT FROM b.type;
```

La vidéo utilise l'astuce `COALESCE(A.type, '') = COALESCE(B.type, '')`, qui marche aussi et reste la solution portable.

> **Attention** : dans les deux cas, ces écritures peuvent empêcher PostgreSQL d'utiliser les index et ralentir la jointure sur de grosses tables. Quand c'est possible, nettoie les données en amont.

### 7.6.8 NULL, chaîne vide et espace : trois choses différentes

| | `NULL` | `''` | `' '` |
|---|---|---|---|
| Valeur connue ? | Non | Oui | Oui |
| Nombre de caractères | inconnu | 0 | ≥ 1 |
| Lisibilité à l'écran | Bonne | Moyenne | Mauvaise |

À l'écran, `''` et `' '` se ressemblent. On les distingue avec `LENGTH` :

| Valeur | `LENGTH` |
|---|---|
| `NULL` | `NULL` |
| `''` | 0 |
| `' '` | 1 |
| `'  '` | 2 |

> **Autres SGBD** : en SQL Server, `LEN(' ')` vaut 0 (les espaces de fin sont ignorés), d'où l'usage de `DATALENGTH` dans la vidéo. **Oracle traite la chaîne vide `''` comme un `NULL`**, ce qui n'est pas le cas de PostgreSQL, SQL Server et MySQL.

Pourquoi les espaces sont dangereux : ils sont souvent saisis par erreur dans un formulaire, semblent vides mais ne le sont pas, et provoquent des erreurs de filtrage, des problèmes de qualité de données et des analyses fausses.

**Trois stratégies de nettoyage :**

1. **Supprimer les espaces** : `TRIM(col)` transforme `'   '` en `''`.
2. **Standardiser en NULL** (recommandé pour le stockage) :
   ```sql
   NULLIF(TRIM(col), '')
   ```
   espaces → `NULL`, chaîne vide → `NULL`, `NULL` reste `NULL`.
3. **Afficher « Unknown »** (pour les rapports) :
   ```sql
   COALESCE(NULLIF(TRIM(col), ''), 'Unknown')
   ```

**Quelle stratégie choisir ?**

- Dans la **base de données** : préférer `NULL` (moins de stockage, plus simple à gérer, meilleures performances).
- Dans les **rapports** (Power BI, Tableau) : afficher `Unknown` ou `Not Available` pour que les utilisateurs comprennent qu'une donnée manque.

### Récapitulatif NULL

| Expression | Rôle |
|---|---|
| `COALESCE(v1, v2, v3)` | Première valeur non NULL |
| `NULLIF(v1, v2)` | NULL si v1 = v2 |
| `WHERE col IS NULL` | Filtrer les NULL |
| `WHERE col IS NOT NULL` | Filtrer les non-NULL |
| `a IS NOT DISTINCT FROM b` | Égalité qui traite deux NULL comme égaux |

**Principe clé** : traiter les NULL **avant** les calculs, les agrégations, les jointures et les tris.

---

## 7.7 `CASE WHEN` : la logique conditionnelle

`CASE` est l'équivalent SQL du `if ... else`. Il évalue plusieurs conditions et renvoie une valeur selon la **première condition vraie**. Sa syntaxe est identique dans tous les SGBD.

```sql
CASE
    WHEN condition1 THEN resultat1
    WHEN condition2 THEN resultat2
    ELSE resultat_par_defaut
END
```

```sql
SELECT sales,
       CASE
           WHEN sales > 50 THEN 'High'
           WHEN sales > 20 THEN 'Medium'
           ELSE 'Low'
       END AS category
FROM orders;
```

### Comment SQL exécute un `CASE`

SQL lit les conditions **de haut en bas**. Dès qu'une condition est vraie, il renvoie le résultat correspondant et **arrête l'évaluation**.

Avec `sales = 60` : `sales > 50` est vrai → `High`. Les autres `WHEN` ne sont pas vérifiés. Conséquence : **l'ordre des conditions compte**. Si tu écris `sales > 20` avant `sales > 50`, la valeur 60 sera classée `Medium`.

### L'importance de `ELSE`

Sans `ELSE`, une ligne qui ne remplit aucune condition reçoit **NULL**. Ajouter `ELSE` évite les NULL inattendus.

### Règle des types

Toutes les valeurs renvoyées doivent avoir des **types compatibles**.

```sql
-- Correct : tout est du texte
CASE WHEN sales > 50 THEN 'High' WHEN sales > 20 THEN 'Medium' ELSE 'Low' END

-- Incorrect : texte et nombre mélangés
CASE WHEN sales > 50 THEN 'High' ELSE 1 END
-- ERROR: CASE types text and integer cannot be matched
```

### Où utiliser `CASE` ?

Presque partout : `SELECT`, `WHERE`, `JOIN`, `GROUP BY`, `ORDER BY`.

### Les 4 cas d'usage

**1. Catégoriser les données** (voir l'exemple ci-dessus). On peut ensuite agréger :

```sql
SELECT category, SUM(sales) AS total_sales
FROM (
    SELECT sales,
           CASE WHEN sales > 50 THEN 'High'
                WHEN sales > 20 THEN 'Medium'
                ELSE 'Low' END AS category
    FROM orders
) AS t
GROUP BY category;
```

**2. Mapper des valeurs** : transformer des codes techniques en valeurs lisibles.

```sql
CASE
    WHEN gender = 'M' THEN 'Male'
    WHEN gender = 'F' THEN 'Female'
    ELSE 'Not Available'
END
```

Très utile pour les rapports et les tableaux de bord (Power BI, Tableau).

Forme courte, quand on compare toujours la **même colonne** :

```sql
CASE country
    WHEN 'Germany' THEN 'DE'
    WHEN 'USA'     THEN 'US'
    ELSE 'N/A'
END
```

Plus courte mais moins flexible : elle ne teste que l'**égalité**. Elle ne peut donc pas tester un NULL (`WHEN NULL` ne correspond jamais) ni utiliser `>` ou `<`. Rappel : en PostgreSQL, `'usa'` et `'USA'` sont différents.

**3. Gérer les NULL** :

```sql
CASE WHEN score IS NULL THEN 0 ELSE score END
```

Équivalent à `COALESCE(score, 0)`, en plus long. Préfère `COALESCE` quand c'est un simple remplacement.

**4. Agrégation conditionnelle** : compter, pour chaque client, les commandes dont les ventes dépassent 30.

```sql
SELECT customer_id,
       SUM(CASE WHEN sales > 30 THEN 1 ELSE 0 END) AS nb_commandes_sup_30
FROM orders
GROUP BY customer_id;
```

On crée un indicateur 1/0 avec `CASE`, puis on l'additionne. C'est une technique très utilisée en Data Analysis, BI et Data Engineering pour construire des KPI métier.

PostgreSQL propose aussi une écriture plus lisible avec `FILTER` :

```sql
SELECT customer_id,
       COUNT(*) FILTER (WHERE sales > 30) AS nb_commandes_sup_30
FROM orders
GROUP BY customer_id;
```

> **Autres SGBD** : `FILTER` n'existe pas dans SQL Server ni MySQL ; on utilise alors `SUM(CASE WHEN ...)`.

### Récapitulatif

Applications principales de `CASE` : catégoriser, créer de nouvelles colonnes, transformer des codes en texte lisible, remplacer des NULL, faire des agrégations conditionnelles, construire des KPI. Il crée de nouvelles informations **sans modifier la base de données**.

---

## 7.8 Différences entre SGBD (synthèse)

PostgreSQL est la référence du livre. Ce tableau te permet de traduire une requête vers un autre SGBD, ou de comprendre une vidéo écrite pour SQL Server.

| Besoin | PostgreSQL | SQL Server | MySQL |
|---|---|---|---|
| Concaténer (NULL ignoré) | `CONCAT`, `CONCAT_WS` | `CONCAT` | `CONCAT`, `CONCAT_WS` |
| Concaténer avec un opérateur | `\|\|` | `+` | *(pas de `\|\|` par défaut)* |
| Longueur en caractères | `LENGTH` | `LEN` (ignore les espaces de fin) | `CHAR_LENGTH` |
| Sous-chaîne | `SUBSTRING(s, 2)` (longueur facultative) | `SUBSTRING(s, 2, n)` (longueur obligatoire) | `SUBSTRING(s, 2)` |
| Supprimer les espaces | `TRIM` | `TRIM` (2017+) | `TRIM` |
| Remplacer un NULL | `COALESCE` | `ISNULL`, `COALESCE` | `IFNULL`, `COALESCE` |
| Date et heure actuelles | `NOW()` | `GETDATE()` | `NOW()` |
| Extraire une partie | `EXTRACT(... FROM d)` | `DATEPART`, `YEAR()`, `MONTH()` | `EXTRACT`, `YEAR()`, `MONTH()` |
| Nom du mois | `TO_CHAR(d, 'FMMonth')` | `DATENAME(MONTH, d)` | `MONTHNAME(d)` |
| Tronquer une date | `DATE_TRUNC('month', d)` | `DATETRUNC` (2022+) | pas d'équivalent direct |
| Fin de mois | `DATE_TRUNC` + `INTERVAL` | `EOMONTH(d)` | `LAST_DAY(d)` |
| Ajouter du temps | `d + INTERVAL '3 months'` | `DATEADD(MONTH, 3, d)` | `DATE_ADD(d, INTERVAL 3 MONTH)` |
| Écart entre dates | `d2 - d1`, `AGE(d2, d1)` | `DATEDIFF(DAY, d1, d2)` | `DATEDIFF(d2, d1)`, `TIMESTAMPDIFF` |
| Formater une date | `TO_CHAR(d, 'DD/MM/YYYY')` | `FORMAT`, `CONVERT` | `DATE_FORMAT(d, '%d/%m/%Y')` |
| Convertir un type | `CAST`, `::`, `TO_DATE` | `CAST`, `CONVERT`, `TRY_CAST` | `CAST`, `CONVERT` |
| Valider une date | `pg_input_is_valid` (16+) | `ISDATE`, `TRY_CAST` | `STR_TO_DATE` (NULL si invalide) |
| Division entière `15 / 4` | `3` | `3` | `3.7500` (`DIV` pour l'entier) |
| `AVG` d'une colonne entière | `NUMERIC` (décimales) | entier (tronqué) | `DECIMAL` |
| Comparaison de texte | sensible à la casse | insensible par défaut | insensible par défaut |
| `''` égal à `NULL` ? | Non | Non | Non *(Oracle : oui)* |
| Agrégation conditionnelle | `FILTER (WHERE ...)` ou `CASE` | `CASE` | `CASE` |

Attention à l'ordre des arguments de `DATEDIFF` : `(part, début, fin)` en SQL Server, mais `(fin, début)` en MySQL.

---

## 7.9 Erreurs fréquentes

| Erreur | Conséquence | Correction |
|---|---|---|
| `WHERE col = NULL` | Aucune ligne renvoyée | `WHERE col IS NULL` |
| `first_name \|\| last_name` avec un NULL | Résultat NULL | `CONCAT(...)` ou `COALESCE` |
| `x / quantity` avec `quantity = 0` | `ERROR: division by zero` | `x / NULLIF(quantity, 0)` |
| Diviser deux entiers | Résultat tronqué (`15 / 4 = 3`) | `x::numeric / y` |
| `ROUND(col, 2)` sur un `FLOAT` | `function round(double precision, integer) does not exist` | `ROUND(col::numeric, 2)` |
| Écrire `YEAR(d)`, `GETDATE()`, `ISNULL(...)` | `function ... does not exist` | `EXTRACT`, `NOW()`, `COALESCE` |
| Utiliser `CONVERT` pour changer de type | Erreur ou comportement inattendu | `CAST` ou `::` |
| `'abc123'::date` | Toute la requête échoue | Valider avant (`pg_input_is_valid`) |
| Comparer `'maria'` à `'Maria'` | Pas de correspondance | `LOWER(col) = 'maria'` ou `ILIKE` |
| `CASE` sans `ELSE` | NULL inattendus | Toujours ajouter `ELSE` |
| `CASE` avec types mélangés | `CASE types ... cannot be matched` | Types homogènes |
| Conditions `CASE` dans le mauvais ordre | Mauvaise catégorie | Du plus restrictif au plus large |
| Fonction sur une colonne dans le `WHERE` | Index inutilisé, requête lente | Filtrer par intervalle |
| Calculer avant de traiter les NULL | Moyennes et totaux faux | Nettoyer d'abord |

---

## 7.10 Résumé du chapitre

- Une fonction row-level prend **une valeur par ligne** et renvoie **une valeur par ligne** ; le nombre de lignes est inchangé.
- Les fonctions s'**imbriquent** : l'intérieur d'abord.
- Les fonctions de chaînes (`TRIM`, `REPLACE`, `SUBSTRING`…) nettoient et extraient du texte ; `CONCAT_WS` évite les séparateurs en trop.
- `ROUND` et `ABS` couvrent l'essentiel des besoins numériques de base ; attention à la division entière.
- Les dates se manipulent avec `EXTRACT`, `TO_CHAR`, `DATE_TRUNC`, les opérateurs `+` / `-` et `AGE`.
- `CAST` / `::` change le type, `TO_CHAR` change l'affichage, `TO_DATE` lit un texte selon un format.
- **NULL ≠ 0 ≠ `''` ≠ `' '`**. Le trio `COALESCE` + `NULLIF` + `TRIM` est la base du nettoyage.
- `CASE WHEN` ajoute de la logique conditionnelle et sert à catégoriser, mapper, remplacer et agréger conditionnellement.
- La syntaxe des dates varie beaucoup d'un SGBD à l'autre : garde le tableau 7.8 sous la main.

---
## 7.11 Pour s'entraîner

Exercices et solutions : [`exercices_solutions/chapitre_07_exercices_solutions.md`](../exercices_solutions/07-fonctions-exercices.md)

## Sources

- Data with Baraa : *SQL Joins Basics*, *Advanced SQL Joins (ANTI, CROSS)*, *Joining Multiple Tables* et *SQL SET Operators* (cours SQL).
- Alan Beaulieu, *Learning SQL*.