# Exercices : chapitre 4 (DML)
 
> **Avant de commencer**
> - Ces exercices utilisent leurs **propres** tables (`marchands`, `paiements`, `paiements_archive`) : ils ne touchent ni à `clients` ni à `transactions`.
> - Exécute d'abord le **script de départ** ci-dessous. Il supprime puis recrée les trois tables, avec des données de départ. Tu peux le relancer à tout moment pour **repartir de zéro**.
> - Fais les exercices **dans l'ordre** : chacun part de l'état laissé par le précédent.
> - Essaie toujours de répondre avant d'ouvrir la solution.
> - Certaines lignes contiennent la date et l'heure de ton exécution (valeurs par défaut) : les tiennes seront différentes des miennes.
 
## Script de départ
 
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
 
## Exercice 1 : insérer une ligne
 
*Niveau : facile.*
 
Ajoute un nouveau marchand : **Pikine Mobile**, situé à **Pikine**. Ne précise ni le statut ni la date d'inscription. Affiche ensuite tous les marchands, triés par numéro, pour vérifier.
 
<details>
<summary>Solution</summary>
```sql
INSERT INTO marchands (nom, ville)
VALUES ('Pikine Mobile', 'Pikine');
 
SELECT * FROM marchands ORDER BY id_marchand;
```
 
```
INSERT 0 1
 
 id_marchand |       nom        | ville  |  statut  | date_inscription
-------------+------------------+--------+----------+------------------
           1 | Boutique Teranga | Dakar  | actif    | 2026-12-01
           2 | Chez Fatou       | Thiès  | actif    | 2026-12-01
           3 | Mbour Market     | Mbour  | actif    | 2026-12-01
           4 | Saly Shop        | Mbour  | suspendu | 2026-12-01
           5 | Kër Pharma       | Dakar  | actif    | 2026-12-01
           6 | Pikine Mobile    | Pikine | actif    | 2026-12-01
(6 rows)
```
 
Le nouveau marchand a reçu le numéro 6 (`SERIAL`), le statut `'actif'` et la date du jour (valeurs par défaut), sans qu'on ait eu à les écrire.
 
</details>
---
 
## Exercice 2 : insérer plusieurs lignes
 
*Niveau : facile.*
 
En **une seule commande**, ajoute ces trois paiements :
 
| Marchand | Montant | Statut | Date et heure |
|---|---|---|---|
| 5 | 4 500 | `valide` | `2026-12-01 08:00:00` |
| 5 | 22 000 | `valide` | `2026-12-01 09:30:00` |
| 1 | 9 000 | `echoue` | `2026-12-01 11:15:00` |
 
Affiche ensuite tous les paiements, triés par numéro.
 
<details>
<summary>Solution</summary>
```sql
INSERT INTO paiements (id_marchand, montant, statut, date_paiement)
VALUES
    (5,  4500, 'valide', '2026-12-01 08:00:00'),
    (5, 22000, 'valide', '2026-12-01 09:30:00'),
    (1,  9000, 'echoue', '2026-12-01 11:15:00');
 
SELECT * FROM paiements ORDER BY id_paiement;
```
 
```
INSERT 0 3
 
 id_paiement | id_marchand | montant |   statut   |    date_paiement
-------------+-------------+---------+------------+---------------------
           1 |           1 |   15000 | valide     | 2026-11-28 09:15:00
           2 |           1 |    2500 | valide     | 2026-11-28 11:40:00
           3 |           2 |   40000 | echoue     | 2026-11-29 16:05:00
           4 |           3 |    7500 | valide     | 2026-11-30 08:20:00
           5 |           3 |   12000 | en_attente | 2026-11-30 10:10:00
           6 |           5 |   30000 | valide     | 2026-11-30 14:45:00
           7 |           2 |   18000 | en_attente | 2026-12-01 10:30:00
           8 |           5 |    4500 | valide     | 2026-12-01 08:00:00
           9 |           5 |   22000 | valide     | 2026-12-01 09:30:00
          10 |           1 |    9000 | echoue     | 2026-12-01 11:15:00
(10 rows)
```
 
Les trois lignes sont entre parenthèses et **séparées par des virgules**. Le `;` n'apparaît qu'à la fin. Les paiements ont reçu les numéros 8, 9 et 10.
 
</details>
---
 
## Exercice 3 : laisser jouer les valeurs par défaut
 
*Niveau : facile.*
 
Ajoute un paiement de **6 000** FCFA pour le marchand **3**, en ne fournissant que ces deux informations. Puis affiche cette ligne (c'est le paiement n° 11). Quel statut a-t-il reçu ? Pourquoi la commande n'échoue-t-elle pas, alors que `statut` et `date_paiement` sont `NOT NULL` ?
 
<details>
<summary>Solution</summary>
```sql
INSERT INTO paiements (id_marchand, montant)
VALUES (3, 6000);
 
SELECT * FROM paiements WHERE id_paiement = 11;
```
 
```
INSERT 0 1
 
 id_paiement | id_marchand | montant |   statut   |       date_paiement
-------------+-------------+---------+------------+----------------------------
          11 |           3 |    6000 | en_attente | 2026-12-01 21:08:45.493126
(1 row)
```
 
Le statut est `'en_attente'`. Les colonnes `statut` et `date_paiement` sont `NOT NULL`, mais elles ont aussi un `DEFAULT` : quand on les omet, PostgreSQL utilise la valeur par défaut au lieu de mettre `NULL`. La commande n'échouerait que pour une colonne **à la fois** `NOT NULL` **et sans** `DEFAULT` (et que l'on omet).
 
</details>
---
 
## Exercice 4 : repérer les erreurs d'`INSERT`
 
*Niveau : moyen.*
 
Chacune de ces commandes est refusée. Pour chacune, **prédis** le motif du refus avant de l'exécuter, puis explique comment la corriger.
 
**a.**
 
```sql
INSERT INTO marchands (nom, ville) VALUES ('Dakar Pay');
```
 
**b.**
 
```sql
INSERT INTO paiements (id_marchand, montant) VALUES (1, -500);
```
 
**c.**
 
```sql
INSERT INTO paiements (id_marchand, montant) VALUES (42, 1000);
```
 
**d.**
 
```sql
INSERT INTO marchands (ville) VALUES ('Dakar');
```
 
**e.**
 
```sql
INSERT INTO marchands (nom, ville) VALUES (Sandaga, 'Dakar');
```
 
**f.** Celle-ci n'a pas de liste de colonnes. Pourquoi est-ce dangereux ?
 
```sql
INSERT INTO paiements VALUES (1, 5000);
```
 
<details>
<summary>Solution</summary>
**a.** Deux colonnes annoncées, **une seule valeur** :
 
```
ERROR:  INSERT has more target columns than expressions
```
 
Il faut fournir une valeur par colonne listée : `VALUES ('Dakar Pay', 'Dakar')`.
 
**b.** Le `CHECK (montant > 0)` refuse un montant négatif :
 
```
ERROR:  new row for relation "paiements" violates check constraint "paiements_montant_check"
DETAIL:  Failing row contains (12, 1, -500, en_attente, 2026-12-01 21:08:45.493893).
```
 
Il faut un montant strictement positif, par exemple `500`.
 
**c.** Le marchand 42 n'existe pas :
 
```
ERROR:  insert or update on table "paiements" violates foreign key constraint "paiements_id_marchand_fkey"
DETAIL:  Key (id_marchand)=(42) is not present in table "marchands".
```
 
Il faut utiliser le numéro d'un marchand existant (ou créer d'abord le marchand 42).
 
**d.** `nom` est `NOT NULL` et n'a pas de valeur par défaut :
 
```
ERROR:  null value in column "nom" of relation "marchands" violates not-null constraint
DETAIL:  Failing row contains (7, null, Dakar, actif, 2026-12-01).
```
 
Il faut fournir un nom : `INSERT INTO marchands (nom, ville) VALUES ('Dakar Pay', 'Dakar');`.
 
**e.** `Sandaga` est écrit **sans apostrophes** : PostgreSQL le prend pour un nom de colonne.
 
```
ERROR:  column "sandaga" does not exist
```
 
Le texte s'écrit entre apostrophes simples : `VALUES ('Sandaga', 'Dakar')`.
 
**f.** Sans liste de colonnes, PostgreSQL range les valeurs **dans l'ordre de création des colonnes** : `1` va dans `id_paiement`, `5000` dans `id_marchand`, et `montant` reste vide :
 
```
ERROR:  null value in column "montant" of relation "paiements" violates not-null constraint
DETAIL:  Failing row contains (1, 5000, null, en_attente, 2026-12-01 21:08:45.494831).
```
 
Ici l'erreur nous protège, mais avec d'autres valeurs la commande pourrait réussir en rangeant tout dans les mauvaises colonnes. La bonne version : `INSERT INTO paiements (id_marchand, montant) VALUES (1, 5000);`.
 
**Remarque.** Les lignes refusées ont tout de même consommé des numéros `SERIAL` (12, 7...). Ces « trous » sont normaux.
 
</details>
---
 
## Exercice 5 : un premier `UPDATE`
 
*Niveau : facile.*
 
Écris deux commandes :
 
1. Le paiement n° 7, qui était en attente, vient d'être validé : passe son statut à `'valide'`.
2. Le marchand n° 4 (Saly Shop) est réactivé : passe son statut à `'actif'`.
Vérifie chaque modification avec un `SELECT`.
 
<details>
<summary>Solution</summary>
```sql
UPDATE paiements SET statut = 'valide' WHERE id_paiement = 7;
 
UPDATE marchands SET statut = 'actif' WHERE id_marchand = 4;
 
SELECT * FROM paiements WHERE id_paiement = 7;
 
SELECT * FROM marchands WHERE id_marchand = 4;
```
 
```
UPDATE 1
UPDATE 1
 
 id_paiement | id_marchand | montant | statut |    date_paiement
-------------+-------------+---------+--------+---------------------
           7 |           2 |   18000 | valide | 2026-12-01 10:30:00
(1 row)
 
 id_marchand |    nom    | ville | statut | date_inscription
-------------+-----------+-------+--------+------------------
           4 | Saly Shop | Mbour | actif  | 2026-12-01
(1 row)
```
 
Chaque commande répond `UPDATE 1` : exactement une ligne modifiée, comme prévu. Le `WHERE` sur la clé primaire garantit qu'on ne touche qu'une seule ligne.
 
</details>
---
 
## Exercice 6 : plusieurs colonnes et un calcul
 
*Niveau : moyen.*
 
1. Le marchand n° 3 (Mbour Market) déménage à **Saly** et il est **suspendu**. Modifie **ses deux colonnes** (`ville` et `statut`) avec **une seule** commande.
2. Ajoute **500** FCFA de frais au montant du paiement n° 2, **sans écrire le montant actuel**.
Vérifie avec deux `SELECT`.
 
<details>
<summary>Solution</summary>
```sql
UPDATE marchands
SET ville  = 'Saly',
    statut = 'suspendu'
WHERE id_marchand = 3;
 
UPDATE paiements
SET montant = montant + 500
WHERE id_paiement = 2;
 
SELECT * FROM marchands WHERE id_marchand = 3;
 
SELECT id_paiement, montant FROM paiements WHERE id_paiement = 2;
```
 
```
UPDATE 1
UPDATE 1
 
 id_marchand |     nom      | ville |  statut  | date_inscription
-------------+--------------+-------+----------+------------------
           3 | Mbour Market | Saly  | suspendu | 2026-12-01
 
 id_paiement | montant
-------------+---------
           2 |    3000
```
 
Dans le `SET`, les affectations sont séparées par une **virgule**. Et `montant = montant + 500` calcule la nouvelle valeur à partir de l'ancienne : 2 500 + 500 = 3 000.
 
</details>
---
 
## Exercice 7 : prévisualiser avant de modifier
 
*Niveau : moyen.*
 
Tous les paiements restés en attente (`'en_attente'`) doivent passer à `'annule'`.
 
1. **Avant de modifier**, écris le `SELECT` qui affiche les paiements concernés (numéro, marchand, montant, statut).
2. Écris l'`UPDATE` correspondant, en réutilisant la même condition. Combien de lignes attends-tu ?
3. Affiche les numéros et statuts de tous les paiements pour vérifier.
<details>
<summary>Solution</summary>
```sql
SELECT id_paiement, id_marchand, montant, statut
FROM paiements
WHERE statut = 'en_attente'
ORDER BY id_paiement;
 
UPDATE paiements
SET statut = 'annule'
WHERE statut = 'en_attente';
 
SELECT id_paiement, statut FROM paiements ORDER BY id_paiement;
```
 
```
 id_paiement | id_marchand | montant |   statut
-------------+-------------+---------+------------
           5 |           3 |   12000 | en_attente
          11 |           3 |    6000 | en_attente
(2 rows)
 
UPDATE 2
 
 id_paiement | statut
-------------+--------
           1 | valide
           2 | valide
           3 | echoue
           4 | valide
           5 | annule
           6 | valide
           7 | valide
           8 | valide
           9 | valide
          10 | echoue
          11 | annule
(11 rows)
```
 
Le `SELECT` annonce **2 lignes**, et l'`UPDATE` répond `UPDATE 2` : les deux nombres concordent, la modification a bien touché ce qu'on avait vu. C'est le réflexe à garder : **même `WHERE`, d'abord en `SELECT`, ensuite en `UPDATE`**.
 
</details>
---
 
## Exercice 8 : `DELETE` et clé étrangère
 
*Niveau : moyen.*
 
1. Supprime tous les paiements dont le statut est `'echoue'`.
2. Essaie de supprimer le marchand n° 1 (Boutique Teranga). Que se passe-t-il, et pourquoi ?
3. Supprime le marchand n° 4 (Saly Shop).
4. Sans l'exécuter : que faudrait-il faire pour pouvoir supprimer le marchand n° 1 ?
Affiche ensuite les marchands et les paiements restants.
 
<details>
<summary>Solution</summary>
```sql
DELETE FROM paiements WHERE statut = 'echoue';
 
DELETE FROM marchands WHERE id_marchand = 1;
 
DELETE FROM marchands WHERE id_marchand = 4;
 
SELECT * FROM marchands ORDER BY id_marchand;
 
SELECT * FROM paiements ORDER BY id_paiement;
```
 
```
DELETE 2
 
ERROR:  update or delete on table "marchands" violates foreign key constraint "paiements_id_marchand_fkey" on table "paiements"
DETAIL:  Key (id_marchand)=(1) is still referenced from table "paiements".
 
DELETE 1
 
 id_marchand |       nom        | ville  |  statut  | date_inscription
-------------+------------------+--------+----------+------------------
           1 | Boutique Teranga | Dakar  | actif    | 2026-12-01
           2 | Chez Fatou       | Thiès  | actif    | 2026-12-01
           3 | Mbour Market     | Saly   | suspendu | 2026-12-01
           5 | Kër Pharma       | Dakar  | actif    | 2026-12-01
           6 | Pikine Mobile    | Pikine | actif    | 2026-12-01
(5 rows)
 
 id_paiement | id_marchand | montant | statut |       date_paiement
-------------+-------------+---------+--------+----------------------------
           1 |           1 |   15000 | valide | 2026-11-28 09:15:00
           2 |           1 |    3000 | valide | 2026-11-28 11:40:00
           4 |           3 |    7500 | valide | 2026-11-30 08:20:00
           5 |           3 |   12000 | annule | 2026-11-30 10:10:00
           6 |           5 |   30000 | valide | 2026-11-30 14:45:00
           7 |           2 |   18000 | valide | 2026-12-01 10:30:00
           8 |           5 |    4500 | valide | 2026-12-01 08:00:00
           9 |           5 |   22000 | valide | 2026-12-01 09:30:00
          11 |           3 |    6000 | annule | 2026-12-01 21:08:45.493126
(9 rows)
```
 
1. Deux paiements échoués (les numéros 3 et 10) ont été supprimés : `DELETE 2`.
2. Le marchand 1 a encore des paiements (les numéros 1 et 2). La clé étrangère refuse de les laisser « orphelins ». **Rien n'a été supprimé.**
3. Le marchand 4 n'avait aucun paiement : la suppression passe.
4. Il faudrait **d'abord supprimer ses paiements** (`DELETE FROM paiements WHERE id_marchand = 1;`), **puis** le marchand. On supprime toujours les lignes « enfants » avant les lignes « parents ». Ne l'exécute pas : l'exercice 10 a besoin de ces paiements.
</details>
---
 
## Exercice 9 : vrai ou faux ?
 
*Niveau : facile.*
 
Réponds par vrai ou faux, et corrige quand c'est faux.
 
1. `DELETE paiements WHERE id_paiement = 3;` supprime le paiement n° 3.
2. Un `UPDATE` sans `WHERE` ne modifie que la première ligne de la table.
3. Si on omet une colonne facultative sans `DEFAULT` dans un `INSERT`, elle reçoit `NULL`.
4. Un `UPDATE` qui ne trouve aucune ligne à modifier renvoie une erreur.
5. `DELETE FROM paiements;` remet le compteur `SERIAL` à 1.
6. Dans un `INSERT` de plusieurs lignes, si une ligne est refusée, les autres sont quand même insérées.
7. Un `INSERT ... SELECT` s'écrit avec le mot `VALUES`.
8. Sans `BEGIN`, chaque commande est validée immédiatement.
9. Dans une transaction, après une erreur, on peut continuer avec d'autres commandes puis faire `COMMIT` pour garder celles qui ont réussi.
10. Un `ROLLBACK` annule aussi les numéros `SERIAL` consommés.
<details>
<summary>Solution</summary>
1. **Faux.** Il manque le mot `FROM` : c'est une erreur de syntaxe. La bonne forme est `DELETE FROM paiements WHERE id_paiement = 3;`.
2. **Faux.** Sans `WHERE`, `UPDATE` modifie **toutes** les lignes de la table.
3. **Vrai.** Une colonne facultative sans valeur par défaut reçoit `NULL`.
4. **Faux.** Ce n'est pas une erreur : PostgreSQL répond `UPDATE 0`. D'où l'importance de lire le nombre de lignes.
5. **Faux.** `DELETE` ne touche jamais au compteur. Seul `TRUNCATE TABLE ... RESTART IDENTITY` le remet à zéro.
6. **Faux.** Une commande `INSERT` est **tout ou rien** : si une seule ligne est refusée, aucune n'est insérée.
7. **Faux.** Le `SELECT` **remplace** `VALUES` : `INSERT INTO table (colonnes) SELECT ...`.
8. **Vrai.** C'est l'auto-commit : chaque commande est validée seule, sauf entre un `BEGIN` et un `COMMIT` ou `ROLLBACK`.
9. **Faux.** Après une erreur, PostgreSQL ignore les commandes suivantes (`current transaction is aborted`) et un `COMMIT` se transforme en `ROLLBACK` : **tout** est annulé, y compris ce qui avait réussi.
10. **Faux.** Les numéros consommés ne reviennent pas en arrière : il restera un « trou » dans la numérotation.
</details>
---
 
## Exercice 10 : archiver, puis supprimer
 
*Niveau : moyen.*
 
Les paiements datés **d'avant le 30 novembre 2026** doivent quitter la table `paiements` et être conservés dans `paiements_archive`. Écris la suite de commandes qui :
 
1. **copie** ces paiements dans `paiements_archive` ;
2. **les supprime** de `paiements` ;
3. le fait de façon à ce que les deux opérations réussissent **ou échouent ensemble**.
Affiche ensuite les deux tables.
 
*Indice : une date comme `'2026-11-30'` est comprise comme minuit ce jour-là.*
 
<details>
<summary>Solution</summary>
```sql
BEGIN;
 
INSERT INTO paiements_archive (id_paiement, id_marchand, montant, statut, date_paiement)
SELECT id_paiement, id_marchand, montant, statut, date_paiement
FROM paiements
WHERE date_paiement < '2026-11-30';
 
DELETE FROM paiements
WHERE date_paiement < '2026-11-30';
 
COMMIT;
 
SELECT * FROM paiements_archive ORDER BY id_paiement;
 
SELECT * FROM paiements ORDER BY id_paiement;
```
 
```
BEGIN
INSERT 0 2
DELETE 2
COMMIT
 
 id_paiement | id_marchand | montant | statut |    date_paiement
-------------+-------------+---------+--------+---------------------
           1 |           1 |   15000 | valide | 2026-11-28 09:15:00
           2 |           1 |    3000 | valide | 2026-11-28 11:40:00
(2 rows)
 
 id_paiement | id_marchand | montant | statut |       date_paiement
-------------+-------------+---------+--------+----------------------------
           4 |           3 |    7500 | valide | 2026-11-30 08:20:00
           5 |           3 |   12000 | annule | 2026-11-30 10:10:00
           6 |           5 |   30000 | valide | 2026-11-30 14:45:00
           7 |           2 |   18000 | valide | 2026-12-01 10:30:00
           8 |           5 |    4500 | valide | 2026-12-01 08:00:00
           9 |           5 |   22000 | valide | 2026-12-01 09:30:00
          11 |           3 |    6000 | annule | 2026-12-01 21:08:45.493126
(7 rows)
```
 
Le `INSERT ... SELECT` copie 2 lignes (`INSERT 0 2`), puis le `DELETE` en supprime autant (`DELETE 2`) : les deux nombres concordent. Le `BEGIN` ... `COMMIT` garantit qu'on ne peut pas avoir des paiements copiés mais non supprimés, ou supprimés sans avoir été copiés. Les deux commandes utilisent la **même condition**.
 
Remarque : le paiement du 30 novembre à 08:20 n'est pas archivé, car `'2026-11-30'` signifie `2026-11-30 00:00:00`.
 
</details>
---
 
## Exercice 11 : annuler, et comprendre une transaction avortée
 
*Niveau : moyen.*
 
**a.** Écris la suite de commandes qui supprime **tous** les paiements, affiche la table pour le constater, puis **annule** la suppression et prouve que les paiements sont revenus.
 
**b.** Sans les exécuter d'abord, **prédis** le résultat final (statut des paiements 5 et 11) de cette transaction, puis exécute-la :
 
```sql
BEGIN;
UPDATE paiements SET statut = 'valide' WHERE id_paiement = 5;
UPDATE paiements SET montant = 0 WHERE id_paiement = 5;
UPDATE paiements SET statut = 'valide' WHERE id_paiement = 11;
COMMIT;
```
 
<details>
<summary>Solution</summary>
**a.**
 
```sql
BEGIN;
 
DELETE FROM paiements;
 
SELECT * FROM paiements;
 
ROLLBACK;
 
SELECT id_paiement, statut FROM paiements ORDER BY id_paiement;
```
 
```
BEGIN
DELETE 7
 
 id_paiement | id_marchand | montant | statut | date_paiement
-------------+-------------+---------+--------+---------------
(0 rows)
 
ROLLBACK
 
 id_paiement | statut
-------------+--------
           4 | valide
           5 | annule
           6 | valide
           7 | valide
           8 | valide
           9 | valide
          11 | annule
(7 rows)
```
 
À l'intérieur de la transaction, la table paraît vide. Après le `ROLLBACK`, les 7 paiements sont revenus intacts.
 
**b.** Aucune des trois commandes n'est conservée :
 
```
BEGIN
UPDATE 1
ERROR:  new row for relation "paiements" violates check constraint "paiements_montant_check"
DETAIL:  Failing row contains (5, 3, 0, valide, 2026-11-30 10:10:00).
ERROR:  current transaction is aborted, commands ignored until end of transaction block
ROLLBACK
```
 
- La 1<sup>re</sup> commande réussit (`UPDATE 1`), mais de façon **provisoire**.
- La 2<sup>e</sup> échoue : `montant = 0` viole le `CHECK (montant > 0)`. La transaction passe à l'état « avortée ».
- La 3<sup>e</sup> est **ignorée**, même si elle était valide.
- Le `COMMIT` se comporte comme un `ROLLBACK` (c'est le mot `ROLLBACK` qui s'affiche) et annule tout.
Résultat : les paiements 5 et 11 gardent leur statut `'annule'`, y compris le 5, dont la première commande avait pourtant réussi :
 
```sql
SELECT id_paiement, statut FROM paiements WHERE id_paiement IN (5, 11) ORDER BY id_paiement;
```
 
```
 id_paiement | statut
-------------+--------
           5 | annule
          11 | annule
(2 rows)
```
 
</details>
---
 
## Exercice 12 : `TRUNCATE` et clés étrangères
 
*Niveau : difficile.*
 
1. Essaie `TRUNCATE TABLE marchands;`. Que se passe-t-il, et pourquoi ?
2. Écris **une commande** qui vide `marchands` **et** `paiements`, en remettant leurs compteurs `SERIAL` à zéro, **sans** utiliser `CASCADE`.
3. Exécute-la **dans une transaction que tu annules**, pour ne rien perdre, et prouve que les marchands sont revenus.
4. Pourquoi cette solution est-elle préférable à `TRUNCATE TABLE marchands CASCADE;` ?
<details>
<summary>Solution</summary>
**1.**
 
```sql
TRUNCATE TABLE marchands;
```
 
```
ERROR:  cannot truncate a table referenced in a foreign key constraint
DETAIL:  Table "paiements" references "marchands".
HINT:  Truncate table "paiements" at the same time, or use TRUNCATE ... CASCADE.
```
 
`paiements` contient une clé étrangère vers `marchands` : vider `marchands` laisserait des paiements orphelins. PostgreSQL refuse et propose deux issues dans le `HINT`.
 
**2 et 3.**
 
```sql
BEGIN;
 
TRUNCATE TABLE paiements, marchands RESTART IDENTITY;
 
SELECT * FROM marchands;
 
SELECT * FROM paiements;
 
ROLLBACK;
 
SELECT * FROM marchands ORDER BY id_marchand;
```
 
```
BEGIN
TRUNCATE TABLE
 
 id_marchand | nom | ville | statut | date_inscription
-------------+-----+-------+--------+------------------
(0 rows)
 
 id_paiement | id_marchand | montant | statut | date_paiement
-------------+-------------+---------+--------+---------------
(0 rows)
 
ROLLBACK
 
 id_marchand |       nom        | ville  |  statut  | date_inscription
-------------+------------------+--------+----------+------------------
           1 | Boutique Teranga | Dakar  | actif    | 2026-12-01
           2 | Chez Fatou       | Thiès  | actif    | 2026-12-01
           3 | Mbour Market     | Saly   | suspendu | 2026-12-01
           5 | Kër Pharma       | Dakar  | actif    | 2026-12-01
           6 | Pikine Mobile    | Pikine | actif    | 2026-12-01
(5 rows)
```
 
En nommant **les deux tables dans la même commande**, PostgreSQL voit que la clé étrangère sera vidée en même temps que la table qu'elle référence : il n'y a plus de risque d'orphelins. Le `ROLLBACK` annule le `TRUNCATE` (dans PostgreSQL, c'est possible) : les marchands sont revenus.
 
**4.** Avec `CASCADE`, PostgreSQL vide **automatiquement** toutes les tables qui référencent `marchands`, et on ne voit pas toujours toutes celles qui existent (notamment dans une grosse base). En listant les tables **explicitement**, tu décides toi-même de ce qui part. Ici le résultat serait le même, mais la bonne habitude est de nommer ce qu'on vide.
 
</details>
---
 
## Exercice 13 (défi) : la clôture du mois
 
*Niveau : difficile.*
 
C'est la fin du mois. Dans **une seule transaction** :
 
1. copie dans `paiements_archive` tous les paiements `'valide'` restant dans `paiements` ;
2. supprime-les de `paiements` ;
3. avant de valider, **affiche les deux tables** pour vérifier ;
4. valide.
Puis écris les commandes qui **nettoient** tout ce que tu as créé dans ces exercices, sans toucher à `clients` ni à `transactions`.
 
<details>
<summary>Solution</summary>
```sql
BEGIN;
 
INSERT INTO paiements_archive (id_paiement, id_marchand, montant, statut, date_paiement)
SELECT id_paiement, id_marchand, montant, statut, date_paiement
FROM paiements
WHERE statut = 'valide';
 
DELETE FROM paiements
WHERE statut = 'valide';
 
SELECT * FROM paiements_archive ORDER BY id_paiement;
 
SELECT * FROM paiements ORDER BY id_paiement;
 
COMMIT;
```
 
```
BEGIN
INSERT 0 5
DELETE 5
 
 id_paiement | id_marchand | montant | statut |    date_paiement
-------------+-------------+---------+--------+---------------------
           1 |           1 |   15000 | valide | 2026-11-28 09:15:00
           2 |           1 |    3000 | valide | 2026-11-28 11:40:00
           4 |           3 |    7500 | valide | 2026-11-30 08:20:00
           6 |           5 |   30000 | valide | 2026-11-30 14:45:00
           7 |           2 |   18000 | valide | 2026-12-01 10:30:00
           8 |           5 |    4500 | valide | 2026-12-01 08:00:00
           9 |           5 |   22000 | valide | 2026-12-01 09:30:00
(7 rows)
 
 id_paiement | id_marchand | montant | statut |       date_paiement
-------------+-------------+---------+--------+----------------------------
           5 |           3 |   12000 | annule | 2026-11-30 10:10:00
          11 |           3 |    6000 | annule | 2026-12-01 21:08:45.493126
(2 rows)
 
COMMIT
```
 
La table d'archive contient les 2 paiements archivés à l'exercice 10, plus les 5 de cette transaction. `INSERT 0 5` et `DELETE 5` concordent. On a regardé le résultat **avant** le `COMMIT` : si quelque chose avait semblé faux, un `ROLLBACK` aurait tout annulé.
 
Nettoyage, dans l'ordre **inverse des dépendances** :
 
```sql
DROP TABLE IF EXISTS paiements_archive;
DROP TABLE IF EXISTS paiements;
DROP TABLE IF EXISTS marchands;
```
 
`paiements` référence `marchands` : elle doit donc partir **avant**. `paiements_archive` n'a aucune clé étrangère, son ordre n'a pas d'importance. `clients` et `transactions` ne sont pas touchées.
 
</details>
 