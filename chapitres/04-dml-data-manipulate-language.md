# Chapitre 4 : Modifier les données avec le DML
 
> **Objectifs du chapitre**
> - Comprendre ce que fait le DML et en quoi il diffère du DDL et de `SELECT`.
> - Ajouter des lignes avec `INSERT` : une par une, plusieurs à la fois, ou depuis une autre table avec `SELECT`.
> - Modifier des lignes avec `UPDATE` et en supprimer avec `DELETE`, sans jamais oublier le `WHERE`.
> - Vider une table avec `TRUNCATE` et le distinguer de `DELETE` et de `DROP TABLE`.
> - Regrouper plusieurs commandes dans une transaction (`BEGIN`, `COMMIT`, `ROLLBACK`) pour les valider ou les annuler d'un bloc.
> - Relire la fin du script du chapitre 2 et comprendre enfin chacun de ses `INSERT`.
>
> **Ici, on vise le contenu.** Au chapitre 3, nous avons construit la structure des tables. Nous apprenons maintenant à les faire vivre. Nos conditions `WHERE` restent simples (`=`, `<`) : les filtres complets (`AND`, `OR`, `IN`, `BETWEEN`, `LIKE`, `NULL`) viennent au chapitre 5. Les encadrés **On y reviendra** te disent quoi ne pas approfondir pour l'instant.
 
---
 
## Partie A : Le DML
 
### Faire vivre les données
 
Dans une vraie base, les lignes arrivent, se corrigent et disparaissent en permanence : un paiement est enregistré, son statut change, un marchand ferme son compte. C'est le rôle du **DML** (*Data Manipulation Language*, « langage de manipulation des données ») : `INSERT`, `UPDATE`, `DELETE`.
 
| Commande | Rôle |
|---|---|
| `INSERT` | Ajouter des lignes |
| `UPDATE` | Modifier des lignes qui existent déjà |
| `DELETE` | Supprimer des lignes |
 
On y ajoute `TRUNCATE`, qui lui ressemble, et surtout les **transactions**, qui permettent d'**annuler** une modification avant qu'elle ne devienne définitive. C'est le filet de sécurité de tout professionnel de la data.
 
### Où on en est
 
| Famille | Commandes | Fait quoi ? | Chapitre |
|---|---|---|---|
| DQL | `SELECT` | **Lit** les données | 2 |
| DDL | `CREATE`, `ALTER`, `DROP` (et `TRUNCATE`) | **Définit** la structure | 3 |
| DML | `INSERT`, `UPDATE`, `DELETE` | **Modifie** le contenu | 4 (ici) |
| TCL | `BEGIN`, `COMMIT`, `ROLLBACK` | **Valide ou annule** les modifications | 4 (ici) |
 
Deux remarques sur ce classement :
 
- Certains manuels rangent `SELECT` dans le DML. Les deux usages existent : ce qui compte, c'est de savoir que `SELECT` ne modifie rien.
- Comme on l'a vu au chapitre 3, `TRUNCATE` supprime des lignes mais se classe en général dans le **DDL** : il agit sur la table entière plutôt que ligne par ligne. Nous le traitons ici parce qu'on le compare naturellement à `DELETE`.
> **Attention.** Contrairement à `SELECT`, une commande DML **modifie les données**. Un `UPDATE` ou un `DELETE` mal écrit peut abîmer toute une table. Les réflexes de ce chapitre (`SELECT` avant de modifier, transaction avec `ROLLBACK`) servent à s'entraîner et à travailler sans danger.
 
### Le script de départ
 
Comme au chapitre 3, ce chapitre utilise ses **propres** tables, pour ne pas toucher à `clients` ni à `transactions`. Voici trois tables : des marchands, les paiements qu'ils reçoivent, et une table d'archive.
 
```sql
DROP TABLE IF EXISTS paiements_archive;
DROP TABLE IF EXISTS paiements;
DROP TABLE IF EXISTS marchands;
 
CREATE TABLE marchands (
    id_marchand      SERIAL PRIMARY KEY,
    nom              VARCHAR(50) NOT NULL,
    ville            VARCHAR(50) NOT NULL,
    statut           VARCHAR(10) NOT NULL DEFAULT 'actif',
    date_inscription DATE        NOT NULL DEFAULT CURRENT_DATE
);
 
CREATE TABLE paiements (
    id_paiement   SERIAL PRIMARY KEY,
    id_marchand   INT           NOT NULL REFERENCES marchands (id_marchand),
    montant       NUMERIC(12,0) NOT NULL CHECK (montant > 0),
    statut        VARCHAR(10)   NOT NULL DEFAULT 'en_attente',
    date_paiement TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP
);
 
CREATE TABLE paiements_archive (
    id_paiement   INT           PRIMARY KEY,
    id_marchand   INT           NOT NULL,
    montant       NUMERIC(12,0) NOT NULL,
    statut        VARCHAR(10)   NOT NULL,
    date_paiement TIMESTAMP     NOT NULL
);
```
 
Quelques points à relever, car tout vient du chapitre 3 :
 
- `paiements.id_marchand` est une **clé étrangère** : un paiement doit appartenir à un marchand qui existe.
- `statut`, `date_inscription` et `date_paiement` ont une valeur par défaut (`DEFAULT`) : on pourra les omettre à l'insertion.
- `paiements_archive` a la même forme que `paiements`, mais **sans `SERIAL`** ni clé étrangère. Elle recevra des paiements déjà numérotés, qu'on recopie tels quels (rappelle-toi l'exercice 4 du chapitre 3 : une colonne qu'on recopie est un `INT`, pas un `SERIAL`).
---
 
## Partie B : Ajouter des lignes avec `INSERT`
 
### Une ligne
 
```sql
INSERT INTO nom_table (colonne1, colonne2, ...)
VALUES (valeur1, valeur2, ...);
```
 
Les valeurs sont données **dans le même ordre** que les colonnes listées. Ajoutons un premier marchand :
 
```sql
INSERT INTO marchands (nom, ville)
VALUES ('Boutique Teranga', 'Dakar');
```
 
```
INSERT 0 1
```
 
Le message `INSERT 0 1` signifie : une ligne insérée (le `0` est un reste historique, ignore-le). Vérifions :
 
```sql
SELECT * FROM marchands;
```
 
```
 id_marchand |       nom        | ville | statut | date_inscription
-------------+------------------+-------+--------+------------------
           1 | Boutique Teranga | Dakar | actif  | 2026-12-01
(1 row)
```
 
On n'a fourni que `nom` et `ville`, et pourtant la ligne est complète. Pour chaque colonne **omise**, PostgreSQL applique cette règle :
 
| Colonne omise | Ce qui se passe |
|---|---|
| `SERIAL` | le numéro suivant est attribué automatiquement (`id_marchand = 1`) |
| avec `DEFAULT` | la valeur par défaut est utilisée (`statut = 'actif'`, date du jour) |
| sans `DEFAULT`, facultative | la valeur est `NULL` |
| sans `DEFAULT`, **`NOT NULL`** | **erreur** : la ligne est refusée |
 
La date que tu verras dans `date_inscription` sera celle du jour où tu exécutes la commande.
 
### Plusieurs lignes en une seule commande
 
Après `VALUES`, on peut écrire autant de lignes qu'on veut, **séparées par des virgules** :
 
```sql
INSERT INTO marchands (nom, ville, statut)
VALUES
    ('Chez Fatou',   'Thiès', 'actif'),
    ('Mbour Market', 'Mbour', 'actif'),
    ('Saly Shop',    'Mbour', 'suspendu'),
    ('Kër Pharma',   'Dakar', 'actif');
```
 
```
INSERT 0 4
```
 
Chaque ligne est entre parenthèses, et **une virgule** sépare deux lignes (pas de virgule après la dernière, et le `;` ne vient qu'à la fin). Oublier la virgule entre deux lignes est une erreur de syntaxe classique.
 
Écrire une seule commande pour plusieurs lignes est plus rapide que d'écrire une commande par ligne. Surtout, c'est une opération **tout ou rien** : si une seule des lignes est refusée, **aucune** n'est insérée.
 
Ajoutons maintenant des paiements :
 
```sql
INSERT INTO paiements (id_marchand, montant, statut, date_paiement)
VALUES
    (1, 15000, 'valide',     '2026-11-28 09:15:00'),
    (1,  2500, 'valide',     '2026-11-28 11:40:00'),
    (2, 40000, 'echoue',     '2026-11-29 16:05:00'),
    (3,  7500, 'valide',     '2026-11-30 08:20:00'),
    (3, 12000, 'en_attente', '2026-11-30 10:10:00'),
    (5, 30000, 'valide',     '2026-11-30 14:45:00');
```
 
```
INSERT 0 6
```
 
Et un paiement où l'on laisse faire les valeurs par défaut :
 
```sql
INSERT INTO paiements (id_marchand, montant)
VALUES (2, 18000);
```
 
```
INSERT 0 1
```
 
Ce paiement aura le statut `'en_attente'` et la date et l'heure de l'instant où tu l'as inséré.
 
### Écrire correctement les valeurs
 
- Le **texte** et les **dates** s'écrivent entre **apostrophes simples** : `'Dakar'`, `'2026-11-28'`. Les guillemets doubles `"..."` servent à nommer des colonnes ou des tables, pas à écrire du texte.
- Les **nombres** s'écrivent **sans apostrophes** : `15000`.
- Pour une apostrophe **dans** un texte, on la **double** : `'L''Escale'`.
- Pour insérer explicitement une valeur vide, on écrit `NULL` (sans apostrophes).
### Toujours nommer les colonnes
 
PostgreSQL accepte d'omettre la liste de colonnes :
 
```sql
INSERT INTO marchands VALUES ('Sans id', 'Dakar');
```
 
La commande suppose alors que tu fournis **toutes** les colonnes, **dans l'ordre de création**, y compris `id_marchand`. Elle échoue ici :
 
```
ERROR:  invalid input syntax for type integer: "Sans id"
```
 
PostgreSQL a essayé de ranger `'Sans id'` dans la première colonne, `id_marchand`, qui est un entier. Le pire cas est celui où ça **marche** par hasard, avec des valeurs rangées dans les mauvaises colonnes. Et si quelqu'un ajoute une colonne à la table plus tard (chapitre 3, `ALTER TABLE`), la commande se casse. **Prends l'habitude de toujours écrire la liste des colonnes.**
 
### Quand PostgreSQL refuse une ligne
 
Les contraintes du chapitre 3 font maintenant leur travail. Voici les quatre erreurs les plus fréquentes, et comment les lire :
 
```sql
INSERT INTO marchands (ville) VALUES ('Dakar');
```
 
```
ERROR:  null value in column "nom" of relation "marchands" violates not-null constraint
DETAIL:  Failing row contains (6, null, Dakar, actif, 2026-12-01).
```
 
`nom` est `NOT NULL` et on ne l'a pas fourni.
 
```sql
INSERT INTO paiements (id_marchand, montant) VALUES (1, -500);
```
 
```
ERROR:  new row for relation "paiements" violates check constraint "paiements_montant_check"
DETAIL:  Failing row contains (8, 1, -500, en_attente, 2026-12-01 21:07:25.686976).
```
 
Le `CHECK (montant > 0)` interdit un montant négatif.
 
```sql
INSERT INTO paiements (id_marchand, montant) VALUES (99, 1000);
```
 
```
ERROR:  insert or update on table "paiements" violates foreign key constraint "paiements_id_marchand_fkey"
DETAIL:  Key (id_marchand)=(99) is not present in table "marchands".
```
 
Le marchand 99 n'existe pas : la clé étrangère protège la cohérence entre les tables.
 
```sql
INSERT INTO paiements (id_marchand, montant) VALUES (1, 'beaucoup');
```
 
```
ERROR:  invalid input syntax for type numeric: "beaucoup"
```
 
Le type de la colonne (`NUMERIC`) refuse du texte.
 
Le message **`DETAIL`** est ton meilleur ami : il montre la ligne refusée ou la valeur en cause.
 
> **Les numéros sautés.** Comme annoncé au chapitre 3, un `INSERT` refusé consomme quand même un numéro `SERIAL`. Regarde les messages ci-dessus : la ligne refusée portait déjà un numéro (`6`, puis `8`). PostgreSQL a bien **consommé** ces numéros `SERIAL`, même si la ligne n'a pas été enregistrée. Après ces erreurs, le prochain marchand n'aura pas le numéro 6 mais 7 : il y a donc un « trou ». C'est normal et sans danger : un `SERIAL` garantit des numéros **uniques**, pas des numéros **consécutifs**. Ne cherche jamais à « boucher » ces trous.
 
### Récupérer ce qu'on vient d'insérer : `RETURNING`
 
PostgreSQL permet d'afficher directement les lignes créées, avec la clause `RETURNING`. C'est pratique pour connaître le numéro attribué par `SERIAL` :
 
```sql
INSERT INTO marchands (nom, ville)
VALUES ('Touba Express', 'Touba')
RETURNING id_marchand, nom;
```
 
```
 id_marchand |      nom
-------------+---------------
           7 | Touba Express
(1 row)
 
INSERT 0 1
```
 
`RETURNING *` renvoie toutes les colonnes. Cette clause fonctionne aussi avec `UPDATE` et `DELETE`.
 
> **Différence entre SGBD**
>
> `RETURNING` est une facilité de PostgreSQL. MySQL n'a pas d'équivalent, et SQL Server utilise une clause `OUTPUT`.
 
### Insérer le résultat d'un `SELECT`
 
On peut remplir une table avec les lignes d'une **autre** table, en remplaçant `VALUES` par un `SELECT` :
 
```sql
INSERT INTO paiements_archive (id_paiement, id_marchand, montant, statut, date_paiement)
SELECT id_paiement, id_marchand, montant, statut, date_paiement
FROM paiements;
```
 
```
INSERT 0 7
```
 
Ici, les 7 paiements ont été copiés dans `paiements_archive`. Les règles :
 
- **pas de mot `VALUES`** : le `SELECT` le remplace ;
- le `SELECT` doit fournir **autant de colonnes** que la liste, **dans le même ordre**, avec des **types compatibles** ;
- les **noms** de colonnes n'ont pas besoin d'être identiques : seul l'ordre compte ;
- on peut filtrer le `SELECT` avec `WHERE` pour ne copier qu'une partie des lignes (le filtrage est détaillé au chapitre 5).
C'est la technique de base pour **archiver** des données ou remplir une table de travail.
 
### Le jeu de données de référence
 
Pour que ta base ressemble à la mienne dans la suite du chapitre, **repars de zéro** : exécute à nouveau le script de départ, puis ce jeu de données (les mêmes lignes que ci-dessus, avec des dates fixes et sans « trous » de numéros) :
 
```sql
INSERT INTO marchands (nom, ville, statut) VALUES
    ('Boutique Teranga', 'Dakar', 'actif'),
    ('Chez Fatou',       'Thiès', 'actif'),
    ('Mbour Market',     'Mbour', 'actif'),
    ('Saly Shop',        'Mbour', 'suspendu'),
    ('Kër Pharma',       'Dakar', 'actif');
 
INSERT INTO paiements (id_marchand, montant, statut, date_paiement) VALUES
    (1, 15000, 'valide',     '2026-11-28 09:15:00'),
    (1,  2500, 'valide',     '2026-11-28 11:40:00'),
    (2, 40000, 'echoue',     '2026-11-29 16:05:00'),
    (3,  7500, 'valide',     '2026-11-30 08:20:00'),
    (3, 12000, 'en_attente', '2026-11-30 10:10:00'),
    (5, 30000, 'valide',     '2026-11-30 14:45:00'),
    (2, 18000, 'en_attente', '2026-12-01 10:30:00');
```
 
---
 
## Partie C : Modifier et supprimer des lignes
 
### `UPDATE` : modifier des lignes
 
```sql
UPDATE nom_table
SET colonne1 = nouvelle_valeur1,
    colonne2 = nouvelle_valeur2
WHERE condition;
```
 
`UPDATE` change les valeurs de lignes **qui existent déjà**. Le paiement n° 5, en attente, vient d'être validé :
 
```sql
UPDATE paiements
SET statut = 'valide'
WHERE id_paiement = 5;
```
 
```
UPDATE 1
```
 
`UPDATE 1` indique le **nombre de lignes modifiées**. Vérifions :
 
```sql
SELECT * FROM paiements WHERE id_paiement = 5;
```
 
```
 id_paiement | id_marchand | montant | statut |    date_paiement
-------------+-------------+---------+--------+---------------------
           5 |           3 |   12000 | valide | 2026-11-30 10:10:00
(1 row)
```
 
#### Modifier plusieurs colonnes
 
On sépare les affectations par des **virgules** dans le `SET`. Le marchand « Saly Shop » déménage à Saly et est réactivé :
 
```sql
UPDATE marchands
SET ville  = 'Saly',
    statut = 'actif'
WHERE id_marchand = 4;
```
 
```
UPDATE 1
```
 
#### Calculer la nouvelle valeur à partir de l'ancienne
 
Dans le `SET`, la valeur de droite peut être un **calcul** qui utilise la valeur actuelle de la colonne :
 
```sql
UPDATE paiements
SET montant = montant + 500
WHERE id_paiement = 2;
```
 
Le paiement 2 passe de 2 500 à 3 000. C'est la forme la plus courante en pratique (augmenter un prix, ajouter des frais, incrémenter un compteur).
 
#### Si aucune ligne ne correspond
 
```sql
UPDATE paiements SET statut = 'valide' WHERE id_paiement = 999;
```
 
```
UPDATE 0
```
 
Ce n'est **pas** une erreur : la commande a simplement trouvé **0 ligne** à modifier. Le nombre affiché est donc un excellent contrôle : si tu attendais une ligne et que tu lis `UPDATE 0`, ta condition est fausse. Si tu en attendais une et que tu lis `UPDATE 200`, arrête-toi.
 
#### Le piège numéro 1 : oublier le `WHERE`
 
Sans `WHERE`, `UPDATE` modifie **toutes les lignes de la table**. Pour le démontrer sans rien casser, on entoure la commande d'un `BEGIN` et d'un `ROLLBACK` (expliqués plus bas dans ce chapitre : ils annulent ce qui a été fait) :
 
```sql
BEGIN;
 
UPDATE paiements SET statut = 'echoue';
 
SELECT id_paiement, statut FROM paiements ORDER BY id_paiement;
 
ROLLBACK;
```
 
```
BEGIN
UPDATE 7
 
 id_paiement | statut
-------------+--------
           1 | echoue
           2 | echoue
           3 | echoue
           4 | echoue
           5 | echoue
           6 | echoue
           7 | echoue
(7 rows)
 
ROLLBACK
```
 
Les **sept** paiements sont passés à `'echoue'`, y compris ceux qui avaient réussi. Le `ROLLBACK` a tout annulé, mais sans lui, c'était définitif.
 
**Deux habitudes qui sauvent des carrières :**
 
1. **Teste ta condition avec un `SELECT` avant de modifier.** Écris d'abord `SELECT * FROM paiements WHERE id_paiement = 5;` : tu vois exactement les lignes qui seront touchées. Quand elles te conviennent, remplace `SELECT *` par `UPDATE ... SET ...` en gardant le même `WHERE`.
2. **Lis le nombre de lignes** (`UPDATE n`) après chaque exécution.
> **Pourquoi `ORDER BY` dans le `SELECT` ci-dessus ?** Sans `ORDER BY`, SQL ne garantit aucun ordre. Après un `UPDATE`, PostgreSQL peut renvoyer les lignes modifiées à un autre endroit de la liste. Dès que l'ordre compte, précise-le.
 
#### Les contraintes s'appliquent aussi à `UPDATE`
 
Une modification qui violerait une contrainte est refusée, comme à l'insertion :
 
```sql
UPDATE paiements SET montant = 0 WHERE id_paiement = 1;
```
 
```
ERROR:  new row for relation "paiements" violates check constraint "paiements_montant_check"
DETAIL:  Failing row contains (1, 1, 0, valide, 2026-11-28 09:15:00).
```
 
```sql
UPDATE marchands SET nom = NULL WHERE id_marchand = 1;
```
 
```
ERROR:  null value in column "nom" of relation "marchands" violates not-null constraint
DETAIL:  Failing row contains (1, null, Dakar, actif, 2026-12-01).
```
 
Dans les deux cas, **rien n'a été modifié**.
 
#### `RETURNING` avec `UPDATE`
 
```sql
UPDATE paiements
SET statut = 'valide'
WHERE id_paiement = 7
RETURNING id_paiement, statut;
```
 
```
 id_paiement | statut
-------------+--------
           7 | valide
(1 row)
 
UPDATE 1
```
 
### `DELETE` : supprimer des lignes
 
```sql
DELETE FROM nom_table
WHERE condition;
```
 
Attention à la syntaxe : c'est **`DELETE FROM`**, avec le mot `FROM` (écrire `DELETE paiements WHERE ...` est une erreur de syntaxe). Supprimons le paiement n° 3, qui a échoué :
 
```sql
DELETE FROM paiements
WHERE id_paiement = 3;
```
 
```
DELETE 1
```
 
Comme pour `UPDATE`, le nombre affiché est le **nombre de lignes supprimées**, et **sans `WHERE`, toutes les lignes disparaissent**. Le même réflexe s'impose : `SELECT` d'abord, `DELETE` ensuite.
 
`DELETE` supprime des **lignes**, jamais la table : sa structure reste, vide si on a tout supprimé.
 
#### La clé étrangère protège les données
 
Essayons de supprimer le marchand n° 1, qui a des paiements :
 
```sql
DELETE FROM marchands WHERE id_marchand = 1;
```
 
```
ERROR:  update or delete on table "marchands" violates foreign key constraint "paiements_id_marchand_fkey" on table "paiements"
DETAIL:  Key (id_marchand)=(1) is still referenced from table "paiements".
```
 
PostgreSQL refuse de laisser des paiements « orphelins ». Pour supprimer ce marchand, il faudrait **d'abord supprimer ses paiements**, puis lui. La règle générale : on supprime dans l'ordre **inverse** de celui de la création, **les lignes « enfants » avant les lignes « parents »** (comme on a supprimé `transactions` avant `clients` au chapitre 3).
 
Le marchand n° 4, lui, n'a aucun paiement :
 
```sql
DELETE FROM marchands WHERE id_marchand = 4;
```
 
```
DELETE 1
```
 
```sql
SELECT * FROM marchands ORDER BY id_marchand;
```
 
```
 id_marchand |       nom        | ville | statut | date_inscription
-------------+------------------+-------+--------+------------------
           1 | Boutique Teranga | Dakar | actif  | 2026-12-01
           2 | Chez Fatou       | Thiès | actif  | 2026-12-01
           3 | Mbour Market     | Mbour | actif  | 2026-12-01
           5 | Kër Pharma       | Dakar | actif  | 2026-12-01
(4 rows)
```
 
#### `RETURNING` avec `DELETE`
 
```sql
DELETE FROM paiements
WHERE id_paiement = 6
RETURNING *;
```
 
```
 id_paiement | id_marchand | montant | statut |    date_paiement
-------------+-------------+---------+--------+---------------------
           6 |           5 |   30000 | valide | 2026-11-30 14:45:00
(1 row)
 
DELETE 1
```
 
Utile pour garder une trace de ce qu'on vient de supprimer.
 
---
 
## Partie D : `TRUNCATE`, et ne pas tout confondre
 
### `TRUNCATE` : vider une table d'un coup
 
```sql
TRUNCATE TABLE nom_table;
```
 
`TRUNCATE` supprime **toutes** les lignes, et il n'a **pas de `WHERE`** : c'est tout ou rien. On l'écrit **`TRUNCATE TABLE`** (le mot `TABLE` est facultatif en PostgreSQL, mais c'est plus clair).
 
```sql
TRUNCATE TABLE paiements_archive;
```
 
```
TRUNCATE TABLE
```
 
La table est vide, mais elle existe toujours avec toute sa structure.
 
#### Pourquoi ne pas simplement écrire `DELETE FROM table` ?
 
Le résultat visible est le même (une table vide), mais ils ne travaillent pas de la même façon :
 
- `TRUNCATE` est **beaucoup plus rapide** sur une grosse table : il vide la table en bloc au lieu de supprimer les lignes une par une.
- `TRUNCATE` peut **remettre les compteurs `SERIAL` à zéro**, avec l'option `RESTART IDENTITY`. `DELETE`, lui, ne les touche **jamais**.
Pour le voir, on fait l'expérience dans une transaction qu'on annule à la fin (pour ne rien perdre) :
 
```sql
BEGIN;
 
DELETE FROM paiements;
 
INSERT INTO paiements (id_marchand, montant)
VALUES (1, 1000)
RETURNING id_paiement;
 
TRUNCATE TABLE paiements RESTART IDENTITY;
 
INSERT INTO paiements (id_marchand, montant)
VALUES (1, 1000)
RETURNING id_paiement;
 
ROLLBACK;
```
 
```
BEGIN
DELETE 5
 id_paiement
-------------
           8
(1 row)
 
INSERT 0 1
TRUNCATE TABLE
 id_paiement
-------------
           1
(1 row)
 
INSERT 0 1
ROLLBACK
```
 
Le nombre de lignes supprimées (`DELETE 5`) dépend de ce qu'il reste dans ta table à ce stade. Après le `DELETE`, la table est vide mais le prochain numéro est **8** : le compteur a continué. Après `TRUNCATE ... RESTART IDENTITY`, il repart à **1**.
 
#### `TRUNCATE` et les clés étrangères
 
Une table **référencée** par une clé étrangère ne peut pas être vidée seule :
 
```sql
TRUNCATE TABLE marchands;
```
 
```
ERROR:  cannot truncate a table referenced in a foreign key constraint
DETAIL:  Table "paiements" references "marchands".
HINT:  Truncate table "paiements" at the same time, or use TRUNCATE ... CASCADE.
```
 
PostgreSQL te propose deux issues :
 
1. **Vider les deux tables dans la même commande** : `TRUNCATE TABLE paiements, marchands;`. C'est explicite, tu sais exactement ce qui part.
2. **Ajouter `CASCADE`** : `TRUNCATE TABLE marchands CASCADE;`. Toutes les tables qui référencent `marchands` sont vidées **automatiquement**. C'est puissant et dangereux : on ne voit pas toujours toutes les tables concernées. Mieux vaut la première solution.
#### `TRUNCATE` est-il annulable ?
 
Dans **PostgreSQL**, oui : à l'intérieur d'une transaction, un `TRUNCATE` peut être annulé par un `ROLLBACK`, comme tu l'as vu dans l'expérience ci-dessus.
 
> **Différence entre SGBD**
> PostgreSQL permet d'annuler un `TRUNCATE` dans une transaction. MySQL et Oracle le **valident automatiquement** : il y est définitif, sans retour arrière possible. Dans le doute, ne compte jamais sur le `ROLLBACK` pour `TRUNCATE`.
 
### `DELETE`, `TRUNCATE` ou `DROP TABLE` ?
 
Ces trois commandes « font disparaître des données », mais pas les mêmes :
 
| | `DELETE FROM` | `TRUNCATE TABLE` | `DROP TABLE` |
|---|---|---|---|
| **Supprime** | les lignes choisies (ou toutes) | toutes les lignes | les lignes **et** la table |
| **Garde la structure** | oui | oui | **non** |
| **Accepte `WHERE`** | oui | non | non |
| **Compteur `SERIAL`** | jamais remis à zéro | remis à zéro avec `RESTART IDENTITY` | la table (et son compteur) disparaît |
| **Vitesse sur une grosse table** | plus lent (ligne par ligne) | très rapide | très rapide |
| **Famille** | DML | DDL (en général) | DDL |
 
Comment choisir ? Une seule question : **que veux-tu garder ?**
 
- Une partie des lignes seulement ? → `DELETE ... WHERE`.
- La table, mais vide ? → `TRUNCATE`.
- Rien du tout, pas même la table ? → `DROP TABLE`.
---
 
## Partie E : Les transactions, valider ou annuler
 
### Le problème
 
Quand tu exécutes une commande seule, PostgreSQL la **valide aussitôt** et définitivement : c'est le mode **auto-commit** (« validation automatique »). Pas de retour en arrière possible. Or beaucoup d'opérations réelles demandent **plusieurs** commandes qui n'ont de sens **que toutes ensemble**. Par exemple : copier des paiements dans l'archive **puis** les supprimer de la table d'origine. Si la copie réussit et que la suppression échoue (ou l'inverse), les données sont incohérentes.
 
La solution est la **transaction** : un groupe de commandes traité comme **un tout indivisible**, qui s'applique en entier ou pas du tout. On parle d'**atomicité**.
 
### Les trois commandes
 
| Commande | Rôle |
|---|---|
| `BEGIN;` | ouvre une transaction : les commandes suivantes sont **provisoires** |
| `COMMIT;` | **valide** : tout devient définitif, visible par les autres utilisateurs |
| `ROLLBACK;` | **annule** : on revient exactement à l'état d'avant le `BEGIN` |
 
### Exemple : annuler une bêtise
 
Pour toute cette section, **repars du jeu de données de référence** (script de départ, puis jeu de données), pour que tes résultats ressemblent aux miens. Supprimons « par erreur » tous les paiements validés, et regardons :
 
```sql
BEGIN;
 
DELETE FROM paiements WHERE statut = 'valide';
 
SELECT id_paiement, statut FROM paiements ORDER BY id_paiement;
```
 
```
BEGIN
DELETE 4
 
 id_paiement |   statut
-------------+------------
           3 | echoue
           5 | en_attente
           7 | en_attente
(3 rows)
```
 
Quatre paiements ont disparu. Mais on n'a pas validé. On annule :
 
```sql
ROLLBACK;
 
SELECT id_paiement, statut FROM paiements ORDER BY id_paiement;
```
 
```
ROLLBACK
 
 id_paiement |   statut
-------------+------------
           1 | valide
           2 | valide
           3 | echoue
           4 | valide
           5 | en_attente
           6 | valide
           7 | en_attente
(7 rows)
```
 
Les sept paiements sont revenus. Si, au contraire, on avait écrit `COMMIT;`, la suppression serait devenue définitive.
 
Deux choses à savoir :
 
- À l'intérieur de la transaction, **tu vois** tes propres modifications (le `SELECT` montre les 3 lignes restantes), mais **les autres utilisateurs, eux, ne voient rien** tant que tu n'as pas fait `COMMIT`.
- Si ta connexion se coupe avant le `COMMIT` (panne, fermeture du logiciel), la transaction est **annulée automatiquement**.
### Quand une erreur survient en pleine transaction
 
C'est un comportement propre à PostgreSQL, et c'est important :
 
```sql
BEGIN;
 
UPDATE paiements SET statut = 'valide' WHERE id_paiement = 3;
 
UPDATE paiements SET montant = -1 WHERE id_paiement = 3;
```
 
```
BEGIN
UPDATE 1
ERROR:  new row for relation "paiements" violates check constraint "paiements_montant_check"
DETAIL:  Failing row contains (3, 2, -1, valide, 2026-11-29 16:05:00).
```
 
La deuxième commande a échoué. Si on essaie de continuer :
 
```sql
SELECT * FROM paiements;
```
 
```
ERROR:  current transaction is aborted, commands ignored until end of transaction block
```
 
La transaction est dans un état **« avortée »** : PostgreSQL ignore toute commande tant qu'on ne la termine pas. Et si on écrit `COMMIT;` ?
 
```sql
COMMIT;
```
 
```
ROLLBACK
```
 
Le message est `ROLLBACK`, pas `COMMIT` : PostgreSQL refuse de valider une transaction qui a eu une erreur, et **annule tout**, y compris la première commande qui avait réussi. Le paiement 3 est donc resté `'echoue'`. C'est le principe « tout ou rien » appliqué sans exception.
 
La règle pratique : **quand une commande échoue dans une transaction, tape `ROLLBACK;`**, corrige, puis recommence depuis le `BEGIN`.
 
### Un exemple réel : archiver puis supprimer
 
Voici le cas d'usage typique, que tu retrouveras en entreprise :
 
```sql
BEGIN;
 
INSERT INTO paiements_archive (id_paiement, id_marchand, montant, statut, date_paiement)
SELECT id_paiement, id_marchand, montant, statut, date_paiement
FROM paiements
WHERE statut = 'valide';
 
DELETE FROM paiements
WHERE statut = 'valide';
 
COMMIT;
```
 
Les deux commandes ont le même `WHERE` : ce qu'on copie est exactement ce qu'on supprime. Et grâce à la transaction, il est impossible de se retrouver avec des paiements copiés mais pas supprimés (ou supprimés sans avoir été copiés).
 
### À savoir sur les transactions
 
- **Le `DDL` aussi est annulable dans PostgreSQL** : tu l'as vu au chapitre 3 avec `DROP TABLE` suivi de `ROLLBACK`.
- **Les compteurs `SERIAL` ne reviennent pas en arrière.** Un `ROLLBACK` annule les lignes, mais pas les numéros consommés : encore un cas de « trou » dans la numérotation. C'est normal.
- **L'auto-commit dépend de ton logiciel.** Dans `psql`, il est activé : chaque commande est validée seule, sauf entre `BEGIN` et `COMMIT`. Certains outils graphiques (DBeaver, pgAdmin...) ont leur propre réglage, parfois en mode manuel. Vérifie-le dans les paramètres de ton outil avant de travailler sur des données qui comptent.
- Une transaction a d'autres propriétés (cohérence, isolation entre utilisateurs, durabilité). Elles ne te sont pas utiles pour l'instant : retiens `BEGIN`, `COMMIT`, `ROLLBACK` et le principe du tout ou rien.
---
 
> **On y reviendra** : trois commandes existent mais demandent des notions qu'on n'a pas encore. Retiens seulement leur nom : `INSERT ... ON CONFLICT` (insérer une ligne, ou la modifier si elle existe déjà : on parle d'*upsert*) ; `UPDATE ... FROM` et `DELETE ... USING` (modifier ou supprimer à partir d'une **jointure**, chapitre 6) ; `MERGE` (l'équivalent standard de l'*upsert*, disponible à partir de PostgreSQL 15).
 
---
 
## Partie F : Relire la fin du script du chapitre 2
 
Au chapitre 3, tu as appris à lire les `CREATE TABLE` du script du chapitre 2. Il reste la partie qui **remplit** les tables. Tu y reconnais maintenant la forme vue en partie B :
 
- une commande `INSERT INTO ... VALUES (...), (...);` : une liste de colonnes, puis une ligne entre parenthèses par enregistrement, **séparées par des virgules** ;
- pour `clients`, la colonne `id_client` n'est pas fournie : c'est un `SERIAL`, PostgreSQL numérote (1, 2, 3...) dans l'ordre d'arrivée ;
- les textes et les dates sont entre **apostrophes**, les montants non ;
- pour `transactions`, `id_client` est fourni : c'est une clé étrangère, elle doit désigner un client **déjà inséré**. C'est pourquoi on remplit `clients` **avant** `transactions`, exactement comme on les crée dans cet ordre.
Relis ton script en cherchant chacune de ces règles. Si une ligne est écrite autrement, les règles restent les mêmes.
 
---
 
## Les erreurs classiques du chapitre
 
| Erreur | Conséquence | Réflexe |
|---|---|---|
| `UPDATE` ou `DELETE` **sans `WHERE`** | toutes les lignes sont touchées | `SELECT` avec le même `WHERE` avant, et lire `UPDATE n` / `DELETE n` |
| Écrire `DELETE table WHERE ...` | erreur de syntaxe | `DELETE FROM table WHERE ...` |
| Oublier la virgule entre deux lignes d'un `INSERT` | erreur de syntaxe | une virgule après chaque ligne, sauf la dernière |
| `INSERT` sans liste de colonnes | valeurs dans les mauvaises colonnes, ou erreur | toujours nommer les colonnes |
| Texte sans apostrophes | PostgreSQL croit à un nom de colonne | `'Dakar'`, jamais `Dakar` |
| Supprimer un « parent » avant ses « enfants » | refus par la clé étrangère | supprimer d'abord les lignes qui le référencent |
| `TRUNCATE ... CASCADE` sans réfléchir | des tables entières vidées par ricochet | nommer explicitement les tables à vider |
| Continuer après une erreur dans une transaction | `current transaction is aborted` | `ROLLBACK;` puis recommencer |
| Croire qu'on peut annuler après un `COMMIT` | les données sont perdues | `BEGIN` **avant** une opération risquée |
 
---
 
## À retenir
 
- **DML** = modifier le **contenu** : `INSERT`, `UPDATE`, `DELETE`. `TRUNCATE` vide une table (famille DDL en général).
- `INSERT INTO table (colonnes) VALUES (...), (...);` : lignes séparées par des **virgules**, texte entre **apostrophes**, colonnes toujours **nommées**.
- `INSERT INTO table (colonnes) SELECT ...` copie des lignes d'une table à une autre, sans `VALUES`.
- Une colonne omise prend sa valeur par défaut, ou `NULL`, ou fait échouer la ligne si elle est `NOT NULL`.
- `UPDATE table SET col = valeur WHERE ...;` et `DELETE FROM table WHERE ...;` : **sans `WHERE`, toute la table est touchée**.
- Le nombre `UPDATE n` / `DELETE n` est un contrôle : lis-le toujours.
- `TRUNCATE TABLE` vide d'un coup, sans `WHERE`, plus vite que `DELETE`, et peut remettre le `SERIAL` à zéro avec `RESTART IDENTITY`.
- `DELETE` = des lignes, `TRUNCATE` = toutes les lignes, `DROP TABLE` = la table elle-même.
- Une **transaction** (`BEGIN` ... `COMMIT` ou `ROLLBACK`) rend un groupe de commandes **tout ou rien**. Après un `COMMIT`, on ne revient plus en arrière.
- Une erreur dans une transaction PostgreSQL oblige à faire `ROLLBACK`.
## Teste-toi
 
1. Que signifie DML, et quelles sont ses trois commandes principales ?
2. Quelle est la différence entre une commande DML et une commande DDL ?
3. Comment sépare-t-on plusieurs lignes dans un `INSERT` ?
4. Pourquoi faut-il toujours nommer les colonnes dans un `INSERT` ?
5. Que fait `INSERT INTO ... SELECT ...`, et que remplace le `SELECT` ?
6. Que se passe-t-il si on oublie le `WHERE` dans un `UPDATE` ou un `DELETE` ? Quel réflexe adopter ?
7. Que signifie la réponse `UPDATE 0` ?
8. Pourquoi un `DELETE` sur un marchand peut-il être refusé ?
9. Donne deux différences entre `DELETE FROM t` (sans `WHERE`) et `TRUNCATE TABLE t`.
10. Que fait `ROLLBACK` ? Que devient un `COMMIT` écrit après une erreur dans une transaction PostgreSQL ?
<details>
<summary>Réponses</summary>
1. *Data Manipulation Language* : les commandes qui modifient le **contenu** des tables : `INSERT` (ajouter), `UPDATE` (modifier), `DELETE` (supprimer).
2. Le DDL agit sur la **structure** (tables, colonnes, contraintes) ; le DML agit sur les **lignes**.
3. Par des **virgules** entre les parenthèses. Le `;` n'apparaît qu'à la fin de la commande.
4. Sans liste de colonnes, PostgreSQL attend toutes les colonnes dans l'ordre de création : les valeurs peuvent être rangées dans les mauvaises colonnes, et la commande casse si on ajoute une colonne plus tard.
5. Elle copie dans une table les lignes renvoyées par un `SELECT`. Le `SELECT` remplace le mot `VALUES` ; il doit fournir autant de colonnes que la liste, dans le même ordre, avec des types compatibles.
6. **Toutes** les lignes de la table sont modifiées ou supprimées. Réflexe : écrire d'abord le même `WHERE` dans un `SELECT`, vérifier les lignes, puis lire le nombre `UPDATE n` / `DELETE n` après exécution. Et ouvrir une transaction (`BEGIN`) avant une opération risquée.
7. Aucune ligne ne correspondait à la condition. Ce n'est **pas** une erreur.
8. Si des lignes d'une autre table le référencent par une clé étrangère (par exemple des paiements). Il faut d'abord supprimer les lignes « enfants ».
9. `TRUNCATE` est beaucoup plus rapide, et il peut remettre le compteur `SERIAL` à zéro avec `RESTART IDENTITY` (`DELETE` ne le remet jamais à zéro). Il n'accepte pas de `WHERE`.
10. `ROLLBACK` annule tout ce qui a été fait depuis le `BEGIN`. Après une erreur, PostgreSQL transforme le `COMMIT` en `ROLLBACK` : **tout** est annulé, y compris les commandes qui avaient réussi.
</details>
## Exercices
 
Les exercices et leurs corrigés sont dans [`exercices_solutions/04-dml.md`](../exercices_solutions/04-dml.md). Essaie de les faire avant de regarder les solutions.
 
**Prochain chapitre** : Filtrer les données (`AND`, `OR`, `IN`, `BETWEEN`, `LIKE`, `NULL`), pour écrire des `WHERE` de plus en plus précis, dans `SELECT`, `UPDATE` et `DELETE`.
 
## Sources
 
- Documentation officielle de PostgreSQL : [manipulation des données](https://www.postgresql.org/docs/current/dml.html), [INSERT](https://www.postgresql.org/docs/current/sql-insert.html), [UPDATE](https://www.postgresql.org/docs/current/sql-update.html), [DELETE](https://www.postgresql.org/docs/current/sql-delete.html), [TRUNCATE](https://www.postgresql.org/docs/current/sql-truncate.html) et [transactions](https://www.postgresql.org/docs/current/tutorial-transactions.html)
- Cours SQL de Baraa (YouTube)
- Alan Beaulieu, *Learning SQL*
 