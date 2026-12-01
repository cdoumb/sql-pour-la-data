# Chapitre 2 : Installer son environnement et lire des données avec `SELECT`

> **Objectifs du chapitre**
> - Installer PostgreSQL et vérifier que tout fonctionne.
> - Charger le jeu de données du livre.
> - Écrire des requêtes `SELECT` de plus en plus complètes.
> - Comprendre dans quel ordre le moteur exécute une requête.
>
> **Ici, on vise la vue d'ensemble.** Chaque clause est présentée dans sa forme la plus simple pour que tu comprennes la structure d'une requête et son ordre d'exécution. Les détails viennent dans les chapitres suivants : tu verras des encadrés **On y reviendra** pour te dire quoi ne pas approfondir pour l'instant.

---

## Partie A : Mettre en place l'environnement

### Pourquoi PostgreSQL ?

Dans ce livre, nous utilisons **PostgreSQL** comme SGBD (système de gestion de bases de données). Il est gratuit, open source, très utilisé en entreprise et dans la data/IA.

Le langage SQL est un standard, donc la grande majorité du code fonctionne partout. Mais chaque SGBD a ses petites différences. Quand une syntaxe change d'un SGBD à l'autre, tu verras un encadré comme celui-ci :

> **Différence entre SGBD**
> Limiter le nombre de lignes : `LIMIT n` en PostgreSQL et MySQL, `TOP n` en SQL Server et Azure SQL.

### Installation

Je ne détaille pas l'installation ici : les interfaces changent souvent et la vidéo est plus claire qu'un texte. Cherche sur YouTube un tutoriel récent du type **« installer PostgreSQL sur Windows »** (ou Mac / Linux selon ta machine) et suis-le jusqu'au bout. Tu dois obtenir :

- le serveur PostgreSQL installé et démarré ;
- un outil pour écrire des requêtes : **pgAdmin** (fourni avec l'installateur) ou **psql** (en ligne de commande). VS Code avec une extension SQL fonctionne aussi.

Retiens bien le **mot de passe** que tu choisis pour l'utilisateur `postgres` pendant l'installation.

### Vérifier que tout fonctionne

Crée une base de données nommée `livre`, ouvre-y un éditeur de requêtes et exécute :

```sql
SELECT version();
```

Si une ligne apparaît avec « PostgreSQL » et un numéro de version, l'installation est réussie.

### Charger le jeu de données

Tout au long du chapitre, nous utilisons un mini **mobile money** : une table `clients` et une table `transactions` (montants en FCFA). Le script se trouve dans [`data/transactions.sql`](../data/transactions.sql). Ouvre-le dans ton éditeur de requêtes et exécute-le en entier. Avec `psql`, par exemple :

```bash
psql -U postgres -d livre -f data/transactions.sql
```

Ce script utilise des commandes (`CREATE TABLE`, `INSERT`) que nous étudierons aux chapitres 3 et 4. Pour l'instant, exécute-le sans t'en préoccuper.

Les deux tables :

| Table | Colonnes |
|---|---|
| `clients` | `id_client`, `nom`, `ville`, `date_inscription` |
| `transactions` | `id_transaction`, `id_client`, `type_transaction` (depot, retrait, transfert, paiement), `montant`, `date_transaction`, `statut` (reussi, echoue) |

La colonne `id_client` de `transactions` renvoie à la colonne du même nom dans `clients` : c'est ce lien qui permettra de joindre les tables.

---

## Partie B : Lire des données avec `SELECT`

### Le DQL : interroger sans modifier

Le **DQL** (*Data Query Language*) regroupe les commandes qui servent à **lire** des données. Sa commande centrale est `SELECT`. Elle répond à ce genre de demande :

- « Quelles transactions ont été faites ce mois-ci ? »
- « Quels sont les trois plus gros montants ? »
- « Quel est le total des dépôts par ville ? »

`SELECT` ne modifie jamais les données : on peut l'exécuter sans risque. C'est ce qui le distingue du DML (`INSERT`, `UPDATE`, `DELETE`, chapitre 4).

### La syntaxe complète

Voici toutes les clauses, **dans l'ordre où on les écrit** :

```sql
SELECT DISTINCT colonnes
FROM table
JOIN autre_table ON condition
WHERE condition
GROUP BY colonnes
HAVING condition
ORDER BY colonne ASC | DESC
LIMIT n;
```

| Clause | Rôle |
|---|---|
| `SELECT` | Choisit les colonnes à afficher (`*` = toutes les colonnes) |
| `DISTINCT` | Supprime les doublons dans le résultat |
| `FROM` | Indique la table d'où viennent les données |
| `JOIN ... ON` | Combine deux tables selon une condition |
| `WHERE` | Filtre les **lignes** (avant le regroupement) |
| `GROUP BY` | Regroupe les lignes qui ont la même valeur, pour les agréger |
| `HAVING` | Filtre les **groupes** (après l'agrégation) |
| `ORDER BY` | Trie le résultat (`ASC` croissant, par défaut ; `DESC` décroissant) |
| `LIMIT` | Limite le nombre de lignes affichées |

Seuls `SELECT` et `FROM` sont obligatoires. Toutes les autres clauses sont facultatives, mais elles doivent respecter cet ordre.

Allons-y une clause à la fois.

### 1. `SELECT` et `FROM` : choisir les colonnes

Toutes les colonnes :

```sql
SELECT * FROM clients;
```

```
 id_client |       nom        |  ville  | date_inscription
-----------+------------------+---------+------------------
         1 | Awa Diop         | Dakar   | 2025-01-15
         2 | Moussa Traoré    | Bamako  | 2025-03-02
         3 | Fatou Sow        | Thiès   | 2025-06-20
         4 | Ibrahima Ndiaye  | Mbour   | 2025-09-10
         5 | Aminata Keita    | Bamako  | 2026-01-05
         6 | Cheikh Fall      | Dakar   | 2026-02-18
         7 | Mariam Coulibaly | Abidjan | 2026-04-22
         8 | Ousmane Ba       | Dakar   | 2026-07-30
(8 rows)
```

Seulement certaines colonnes :

```sql
SELECT nom, ville FROM clients;
```

```
       nom        |  ville
------------------+---------
 Awa Diop         | Dakar
 Moussa Traoré    | Bamako
 ...
(8 rows)
```

>  `SELECT *` est pratique pour explorer une table, mais en pratique on liste les colonnes dont on a besoin : c'est plus clair et plus rapide sur de grosses tables.

### 2. `DISTINCT` : supprimer les doublons

Dans quelles villes habitent nos clients ?

```sql
SELECT DISTINCT ville
FROM clients
ORDER BY ville;
```

```
  ville
---------
 Abidjan
 Bamako
 Dakar
 Mbour
 Thiès
(5 rows)
```

Sans `DISTINCT`, Dakar et Bamako apparaîtraient plusieurs fois.

### 3. `WHERE` : filtrer les lignes

Quels clients habitent à Dakar ?

```sql
SELECT nom, ville
FROM clients
WHERE ville = 'Dakar';
```

```
     nom     | ville
-------------+-------
 Awa Diop    | Dakar
 Cheikh Fall | Dakar
 Ousmane Ba  | Dakar
(3 rows)
```

`WHERE` garde uniquement les lignes qui respectent la condition. Les textes se mettent entre **apostrophes simples** : `'Dakar'`. On peut aussi comparer des nombres ou des dates : `montant >= 50000`, `date_transaction >= '2026-11-01'` (« les transactions à partir du 1er novembre »).

>  **On y reviendra** : on peut combiner plusieurs conditions (`AND`, `OR`, `NOT`) et utiliser d'autres opérateurs (`BETWEEN`, `IN`, `LIKE`...). Tout cela est détaillé au chapitre 5 (Filtrage). Pour l'instant, retiens simplement que `WHERE` sert à filtrer les lignes.

### 4. `GROUP BY` : regrouper et agréger

Combien de transactions réussies par type, et pour quel montant total ?

```sql
SELECT type_transaction,
       COUNT(*)     AS nb_transactions,
       SUM(montant) AS total_fcfa
FROM transactions
WHERE statut = 'reussi'
GROUP BY type_transaction;
```

```
 type_transaction | nb_transactions | total_fcfa
------------------+-----------------+------------
 depot            |               7 |     480000
 paiement         |               6 |      57000
 retrait          |               5 |     130000
 transfert        |               4 |     132000
(4 rows)
```

`GROUP BY` forme un groupe par valeur de `type_transaction`, puis `COUNT(*)` (nombre de lignes) et `SUM(montant)` (somme) calculent une valeur par groupe. Le mot-clé `AS` donne un nom (un **alias**) à une colonne du résultat.

>  **On y reviendra** : `COUNT` et `SUM` sont des **fonctions d'agrégation**. Il en existe d'autres (`AVG`, `MIN`, `MAX`...), détaillées au chapitre 8 (Agrégation et fonctions analytiques). Pour l'instant, concentre-toi sur la structure : `GROUP BY` regroupe, la fonction calcule une valeur par groupe.

### 5. `HAVING` : filtrer les groupes

Quels types de transaction dépassent 200 000 FCFA au total ?

```sql
SELECT type_transaction, SUM(montant) AS total_fcfa
FROM transactions
WHERE statut = 'reussi'
GROUP BY type_transaction
HAVING SUM(montant) > 200000;
```

```
 type_transaction | total_fcfa
------------------+------------
 depot            |     480000
(1 row)
```

**`WHERE` ou `HAVING` ?**

- `WHERE` filtre les **lignes**, avant le regroupement.
- `HAVING` filtre les **groupes**, après le calcul des agrégations.

On ne peut donc pas écrire `WHERE SUM(montant) > 200000` : la somme n'existe pas encore à ce moment-là. PostgreSQL répond :

```
ERROR:  aggregate functions are not allowed in WHERE
```

### 6. `ORDER BY` et `LIMIT` : trier et limiter

Les trois plus gros montants :

```sql
SELECT id_transaction, type_transaction, montant
FROM transactions
ORDER BY montant DESC
LIMIT 3;
```

```
 id_transaction | type_transaction | montant
----------------+------------------+---------
              5 | depot            |  100000
             22 | depot            |   90000
             19 | depot            |   80000
(3 rows)
```

- `ASC` (croissant) est la valeur par défaut ; on écrit `DESC` pour décroissant.
- **Sans `ORDER BY`, l'ordre des lignes n'est pas garanti.** Un `LIMIT` sans `ORDER BY` renvoie donc des lignes arbitraires : on les associe presque toujours.

>  **Différence entre SGBD**
>
> | SGBD | Pour garder 3 lignes |
> |---|---|
> | PostgreSQL, MySQL | `LIMIT 3` (à la fin de la requête) |
> | SQL Server, Azure SQL | `SELECT TOP 3 ...` (juste après `SELECT`) |
>
> Oracle utilise une troisième écriture (`FETCH FIRST 3 ROWS ONLY`), que PostgreSQL accepte aussi.

### 7. `JOIN` : combiner des tables

Dans `transactions`, on ne voit que `id_client`, pas le nom. Pour afficher le nom, on joint les deux tables :

```sql
SELECT c.nom, t.type_transaction, t.montant
FROM transactions AS t
JOIN clients AS c ON c.id_client = t.id_client
ORDER BY t.montant DESC
LIMIT 5;
```

```
       nom        | type_transaction | montant
------------------+------------------+---------
 Ibrahima Ndiaye  | depot            |  100000
 Moussa Traoré    | depot            |   90000
 Ousmane Ba       | depot            |   80000
 Mariam Coulibaly | depot            |   75000
 Awa Diop         | depot            |   60000
(5 rows)
```

- `ON` dit comment relier les lignes : ici, un `id_client` identique des deux côtés.
- `t` et `c` sont des alias de tables : ils raccourcissent l'écriture et indiquent de quelle table vient chaque colonne.

>  **On y reviendra** : il existe plusieurs types de jointures (`INNER`, `LEFT`, `RIGHT`, `FULL`). Le chapitre 6 leur est entièrement consacré. Pour l'instant, retiens que `JOIN ... ON` relie deux tables grâce à une colonne commune.

### 8. Tout ensemble

Quel est le total des transactions réussies par ville, en ne gardant que les villes au-dessus de 150 000 FCFA, de la plus grosse à la plus petite ?

```sql
SELECT c.ville, SUM(t.montant) AS total_fcfa
FROM transactions AS t
JOIN clients AS c ON c.id_client = t.id_client
WHERE t.statut = 'reussi'
GROUP BY c.ville
HAVING SUM(t.montant) > 150000
ORDER BY total_fcfa DESC;
```

```
 ville  | total_fcfa
--------+------------
 Dakar  |     315500
 Bamako |     207000
 Mbour  |     160000
(3 rows)
```

---

## L'ordre d'exécution : pas celui qu'on écrit

On écrit `SELECT` en premier, mais le moteur le traite presque en dernier. Voici l'ordre réel :

| Étape | Clause | Ce qui se passe |
|---|---|---|
| 1 | `FROM` (+ `JOIN`) | On identifie les tables et on les combine |
| 2 | `WHERE` | On filtre les lignes |
| 3 | `GROUP BY` | On forme les groupes |
| 4 | `HAVING` | On filtre les groupes |
| 5 | `SELECT` | On calcule les colonnes à afficher (et leurs alias) |
| 6 | `DISTINCT` | On supprime les doublons |
| 7 | `ORDER BY` | On trie |
| 8 | `LIMIT` | On garde les premières lignes |

### Pourquoi c'est important

Cet ordre explique des erreurs courantes. Par exemple :

```sql
SELECT montant * 2 AS double_montant
FROM transactions
WHERE double_montant > 100000;
```

```
ERROR:  column "double_montant" does not exist
```

`WHERE` s'exécute à l'étape 2, mais l'alias n'est créé qu'à l'étape 5 : il n'existe pas encore. Deux solutions : répéter l'expression (`WHERE montant * 2 > 100000`), ou filtrer avec un `WHERE` sur la colonne d'origine.

À l'inverse, `ORDER BY` s'exécute après `SELECT` : il peut utiliser l'alias, comme dans notre dernière requête (`ORDER BY total_fcfa DESC`).

---

## À retenir

- `SELECT` lit les données sans jamais les modifier.
- Ordre d'écriture : `SELECT, DISTINCT, FROM, JOIN, WHERE, GROUP BY, HAVING, ORDER BY, LIMIT`.
- Ordre d'exécution : `FROM, WHERE, GROUP BY, HAVING, SELECT, DISTINCT, ORDER BY, LIMIT`.
- `WHERE` filtre les lignes, `HAVING` filtre les groupes.
- Un alias défini dans `SELECT` est utilisable dans `ORDER BY`, mais pas dans `WHERE` ni `HAVING` (en PostgreSQL).
- Sans `ORDER BY`, l'ordre des lignes n'est pas garanti.
- `LIMIT` (PostgreSQL, MySQL), `TOP` (SQL Server, Azure SQL), `FETCH FIRST` (Oracle, standard).

## Teste-toi

1. Quelle commande du DQL sert à lire des données ?
2. Pourquoi `SELECT` peut-il être exécuté sans risque pour les données ?
3. Quelle est la différence entre `WHERE` et `HAVING` ?
4. Dans quel ordre le moteur exécute-t-il `SELECT`, `WHERE` et `FROM` ?
5. Pourquoi un alias défini dans `SELECT` ne marche-t-il pas dans `WHERE` ?
6. Comment limiter le résultat à 10 lignes en PostgreSQL ? Et en SQL Server ?
7. Pourquoi faut-il presque toujours associer `LIMIT` à `ORDER BY` ?

<details>
<summary>Réponses</summary>

1. `SELECT`.
2. Il ne fait que lire : il ne crée, ne modifie et ne supprime rien.
3. `WHERE` filtre les lignes avant le regroupement ; `HAVING` filtre les groupes après l'agrégation.
4. `FROM`, puis `WHERE`, puis `SELECT`.
5. `WHERE` s'exécute avant `SELECT` : l'alias n'existe pas encore.
6. `LIMIT 10` en PostgreSQL ; `SELECT TOP 10 ...` en SQL Server.
7. Sans tri, l'ordre des lignes n'est pas garanti : on obtiendrait 10 lignes arbitraires.

</details>

## Exercices

Les exercices et leurs corrigés sont dans [`exercices_solutions/02-select.md`](../exercices_solutions/02-select.md). Essaie de les faire avant de regarder les solutions.

## Sources

- Documentation officielle de PostgreSQL : [SELECT](https://www.postgresql.org/docs/current/sql-select.html) et [tutoriel SQL](https://www.postgresql.org/docs/current/tutorial-sql.html)
- Cours SQL de Baraa (YouTube)
- Alan Beaulieu, *Learning SQL*