# Chapitre 3 : Définir la structure avec le DDL

> **Objectifs du chapitre**
> - Comprendre ce que fait le DDL et en quoi il diffère de `SELECT`.
> - Créer des tables avec `CREATE TABLE` en choisissant les bons types de données.
> - Protéger les données avec des contraintes (`PRIMARY KEY`, `NOT NULL`, `UNIQUE`, `DEFAULT`, `CHECK`, clé étrangère).
> - Comprendre `SERIAL`, qui numérote les lignes automatiquement.
> - Modifier une table avec `ALTER TABLE` et la supprimer avec `DROP TABLE`.
> - Relire le script du chapitre 2 et comprendre enfin chacune de ses lignes.
>
> **Ici, on vise la structure.** Nous apprenons à construire les tables, pas encore à les remplir : l'ajout, la modification et la suppression de **lignes** (`INSERT`, `UPDATE`, `DELETE`) viennent au chapitre 4. Les encadrés **On y reviendra** te disent quoi ne pas approfondir pour l'instant.

---

## Partie A : Le DDL

### Structure et contenu

Une table ressemble à un tableau :

- les **colonnes** (leur nom et leur type) forment la **structure** ;
- les **lignes** forment le **contenu**.

Avant de pouvoir ranger la moindre donnée, il faut donc décider des colonnes. C'est le rôle du **DDL** (*Data Definition Language*, « langage de définition des données »). Ses commandes créent, modifient et suppriment les **objets** de la base : tables, colonnes, contraintes, et plus tard les vues et les index.

| Commande | Rôle |
|---|---|
| `CREATE` | Créer un objet (une table, par exemple) |
| `ALTER` | Modifier la structure d'un objet existant |
| `DROP` | Supprimer un objet (structure **et** données) |
| `TRUNCATE` | Vider une table de toutes ses lignes (la structure reste) |

### Où on en est

Les commandes SQL se rangent en familles :

| Famille | Commandes | Fait quoi ? | Chapitre |
|---|---|---|---|
| DQL | `SELECT` | **Lit** les données | 2 |
| DDL | `CREATE`, `ALTER`, `DROP` | **Définit** la structure | 3 (ici) |
| DML | `INSERT`, `UPDATE`, `DELETE` | **Modifie** le contenu | 4 |

> **Attention.** Contrairement à `SELECT`, une commande DDL **n'est pas sans risque** : un `DROP TABLE` efface une table avec toutes ses données. Nous verrons à la fin de la partie C comment s'entraîner sans danger.

### Conventions de nommage

Pour éviter les ennuis, on nomme les tables et les colonnes ainsi :

- en **minuscules**, avec des **underscores** (`type_transaction`, `date_inscription`) : c'est le style `snake_case` ;
- **sans espace ni accent** (`ville`, pas `Ville de résidence`) ;
- avec des noms clairs et cohérents d'une table à l'autre (`id_client` s'appelle pareil dans `clients` et dans `transactions`).

PostgreSQL met automatiquement en minuscules les noms qui ne sont pas entre guillemets : `Clients` et `clients` désignent la même table.

---

## Partie B : Créer une table

### `CREATE TABLE` : la syntaxe

```sql
CREATE TABLE nom_table (
    colonne1 type contraintes,
    colonne2 type contraintes,
    colonne3 type contraintes
);
```

Trois règles à retenir :

- chaque colonne s'écrit : **nom**, **type**, puis des **contraintes** facultatives ;
- les colonnes sont séparées par des **virgules** (pas de virgule après la dernière) ;
- le **point-virgule** n'apparaît qu'à la **fin** de la requête.

Créons une petite table pour les agences d'un opérateur de mobile money :

```sql
CREATE TABLE agences (
    id_agence INT PRIMARY KEY,
    nom       VARCHAR(50) NOT NULL,
    ville     VARCHAR(50)
);
```

```
CREATE TABLE
```

Regardons ce qu'elle contient :

```sql
SELECT * FROM agences;
```

```
 id_agence | nom | ville
-----------+-----+-------
(0 rows)
```

La table existe, avec ses trois colonnes, mais elle est **vide** : on a défini la structure, pas encore le contenu.

Si tu relances la même commande, PostgreSQL protège la table existante :

```
ERROR:  relation "agences" already exists
```

Pour créer une table seulement si elle n'existe pas, on écrit `CREATE TABLE IF NOT EXISTS agences (...)`.

### Les types de données

Chaque colonne a un **type** : il dit quelle sorte de valeur elle accepte. PostgreSQL refuse un texte dans une colonne numérique, ou une date impossible comme le 31 février.

| Famille | Type | Sert à | Exemple |
|---|---|---|---|
| Entier | `INT` | Nombres entiers | `42` |
| Entier | `BIGINT` | Très grands entiers | `9000000000` |
| Décimal | `NUMERIC(p,s)` (ou `DECIMAL`) | Nombres exacts, comme les montants | `12500.50` |
| Texte | `VARCHAR(n)` | Texte de longueur variable, jusqu'à `n` caractères | `'Dakar'` |
| Texte | `CHAR(n)` | Texte de longueur fixe | `'SN'` |
| Texte | `TEXT` | Texte long, sans limite | une description |
| Temps | `DATE` | Un jour | `'2026-11-25'` |
| Temps | `TIME` | Une heure | `'14:30:00'` |
| Temps | `TIMESTAMP` | Un jour **et** une heure | `'2026-11-25 14:30:00'` |
| Logique | `BOOLEAN` | Vrai ou faux | `TRUE` |

Quelques précisions :

- **`NUMERIC(p,s)`** : `p` est le nombre total de chiffres, `s` le nombre de chiffres après la virgule. `NUMERIC(12,0)` accepte jusqu'à 12 chiffres sans décimales : c'est ce que nous utilisons pour les montants en FCFA, qui n'ont pas de centimes en pratique. Pour des euros, on écrirait `NUMERIC(12,2)`. Pour l'argent, on évite `FLOAT` et `REAL` : ils font des **arrondis approximatifs** là où `NUMERIC` est exact.
- **`CHAR` ou `VARCHAR`** : `CHAR(n)` complète toujours avec des espaces pour atteindre `n` caractères, alors que `VARCHAR(n)` garde juste le texte saisi. On utilise presque toujours `VARCHAR`.
- **Les dates** s'écrivent au format `AAAA-MM-JJ`, entre apostrophes.
- **Un numéro de téléphone est du texte**, pas un nombre : on n'additionne pas des numéros, et un `+221` ou un `0` initial disparaîtrait dans une colonne numérique. On écrit donc `VARCHAR(20)`.

> **Différence entre SGBD**
>
> | Besoin | PostgreSQL | MySQL, SQL Server |
> |---|---|---|
> | Date + heure | `TIMESTAMP` | `DATETIME` |
> | Texte long | `TEXT` | `TEXT` (MySQL), `VARCHAR(MAX)` (SQL Server) |
>
> `DATETIME` n'existe pas en PostgreSQL : il faut écrire `TIMESTAMP`.

> **On y reviendra** : les types de dates et d'heures (fuseaux horaires, calculs) sont détaillés au chapitre 7 (Fonctions de ligne). Pour l'instant, retiens les trois types `DATE`, `TIME` et `TIMESTAMP`.

### Les contraintes

Une **contrainte** est une règle que la base fait respecter à chaque ajout ou modification. Si une ligne la viole, PostgreSQL refuse l'opération. Les données restent ainsi propres sans compter sur la vigilance de chacun.

| Contrainte | Effet | Exemple |
|---|---|---|
| `NOT NULL` | La colonne doit toujours avoir une valeur | `nom VARCHAR(50) NOT NULL` |
| `PRIMARY KEY` | Identifie chaque ligne : valeur **unique** et **jamais vide** | `id_client INT PRIMARY KEY` |
| `UNIQUE` | Interdit les doublons | `numero VARCHAR(20) UNIQUE` |
| `DEFAULT` | Valeur utilisée si rien n'est fourni | `statut VARCHAR(10) DEFAULT 'reussi'` |
| `CHECK` | Impose une condition | `montant NUMERIC(12,0) CHECK (montant > 0)` |

- **`NOT NULL`** : `NULL` signifie « pas de valeur » (ce n'est ni `0`, ni un texte vide). Avec `NOT NULL`, impossible de laisser la colonne sans valeur.
- **`PRIMARY KEY`** (clé primaire) : c'est la **carte d'identité** de la ligne. Elle combine `UNIQUE` et `NOT NULL`, et une table n'en a **qu'une seule**. Les autres tables s'en servent pour désigner une ligne précise (voir plus bas).
- **`UNIQUE`** : proche de la clé primaire, mais on peut en mettre **plusieurs** par table, et la colonne peut contenir `NULL`. Exemple : un numéro de compte ou un e-mail.
- **`CHECK`** : la condition s'écrit entre parenthèses, comme dans un `WHERE`. Un montant négatif est alors refusé.

> **On y reviendra** : une clé primaire peut aussi porter sur **plusieurs colonnes à la fois**, et les contraintes peuvent recevoir un nom ou être ajoutées plus tard avec `ALTER TABLE`. Nous y reviendrons quand le besoin se présentera. Pour l'instant, retiens les cinq contraintes du tableau.

### `SERIAL` : numéroter automatiquement

Dans le script du chapitre 2, on a vu :

```sql
id_client SERIAL PRIMARY KEY
```

Une clé primaire doit être unique pour chaque ligne. Plutôt que de choisir à la main `1`, `2`, `3`... et de risquer une erreur ou un doublon, on laisse PostgreSQL **numéroter automatiquement**. C'est le rôle de `SERIAL`.

**Ce que fait `SERIAL`.** Ce n'est pas un vrai type : c'est un **raccourci**. Quand tu écris `id_client SERIAL`, PostgreSQL fait trois choses :

1. il crée une colonne de type `INT`, avec `NOT NULL` ;
2. il crée un **compteur** (une *séquence*) qui retient le dernier numéro distribué ;
3. il règle la colonne pour qu'elle prenne par défaut **le numéro suivant** du compteur.

Au final, l'`INSERT` n'a pas besoin de fournir l'identifiant. C'est pourquoi, dans le script du chapitre 2, les lignes de `clients` s'ajoutent sans `id_client` : PostgreSQL attribue 1, 2, 3... dans l'ordre d'arrivée.

**Ce que `SERIAL` ne fait pas.** Il numérote, mais ne garantit pas l'unicité à lui seul : c'est `PRIMARY KEY` qui l'impose. On écrit donc toujours `SERIAL PRIMARY KEY`.

**À savoir** :

- Les numéros **ne sont jamais réutilisés** : si tu supprimes la ligne 5, le numéro 5 ne sera pas redonné.
- Il peut y avoir des **trous** (1, 2, 4...) : un `INSERT` qui échoue consomme quand même un numéro. C'est normal, un identifiant sert à **identifier** une ligne, pas à les compter.
- `SERIAL` couvre environ 2 milliards de valeurs. Au-delà, on utilise `BIGSERIAL`.

> **Différence entre SGBD**
>
> | SGBD | Numérotation automatique |
> |---|---|
> | PostgreSQL | `SERIAL` (ou, version moderne, `GENERATED ALWAYS AS IDENTITY`) |
> | MySQL | `INT AUTO_INCREMENT` |
> | SQL Server | `INT IDENTITY(1,1)` |
> | Oracle | `GENERATED ALWAYS AS IDENTITY` |
>
> `SERIAL` est très répandu dans les tutoriels PostgreSQL, c'est pourquoi nous l'utilisons ici. La forme `GENERATED ALWAYS AS IDENTITY` appartient au standard SQL et fonctionne de la même façon.

Reprenons notre table d'agences avec une numérotation automatique :

```sql
CREATE TABLE agences (
    id_agence SERIAL PRIMARY KEY,
    nom       VARCHAR(50) NOT NULL,
    ville     VARCHAR(50)
);
```

### Relier deux tables : la clé étrangère

**Pourquoi deux tables ?** On aurait pu tout mettre dans une seule table : chaque transaction avec le nom, la ville et la date d'inscription de son client. Mais le nom d'Awa Diop serait alors recopié à chaque transaction. Si elle change de ville, il faudrait corriger toutes ses lignes, avec le risque d'en oublier une. On range donc les clients **une seule fois** dans `clients`, et chaque transaction n'indique que **le numéro** du client.

Ce lien s'appelle une **clé étrangère** (*foreign key*) : c'est une colonne qui renvoie à la **clé primaire** d'une autre table.

```
  clients                         transactions
  -----------                     -----------------
  id_client  (clé primaire)  <──  id_client  (clé étrangère)
  nom                             id_transaction
  ville                           montant
  ...                             ...

  1 client  ────────────────────  plusieurs transactions
```

Dans le script du chapitre 2, elle s'écrit ainsi :

```sql
id_client INT NOT NULL REFERENCES clients (id_client)
```

- `REFERENCES clients (id_client)` signifie : « cette valeur doit exister dans la colonne `id_client` de la table `clients` ».
- La colonne est de type **`INT`**, pas `SERIAL` : on **recopie** le numéro d'un client existant, on n'en fabrique pas un nouveau. Un `SERIAL` serait ici une erreur.
- `NOT NULL` impose que chaque transaction ait un client.

On peut aussi l'écrire en fin de table :

```sql
FOREIGN KEY (id_client) REFERENCES clients (id_client)
```

Les deux écritures sont équivalentes.

**Ce que la clé étrangère change dans la vie de la base.**

1. **On crée d'abord la table référencée** (`clients`), puis celle qui la référence (`transactions`). Sinon la table `clients` n'existe pas encore au moment de la création de `transactions`.
2. **On ne peut pas insérer une transaction pour un client inexistant.** Une tentative avec `id_client = 99` produit :

```
ERROR:  insert or update on table "transactions" violates foreign key constraint "transactions_id_client_fkey"
DETAIL:  Key (id_client)=(99) is not present in table "clients".
```

3. **On ne peut pas supprimer une table encore référencée** :

```sql
DROP TABLE clients;
```

```
ERROR:  cannot drop table clients because other objects depend on it
DETAIL:  constraint transactions_id_client_fkey on table transactions depends on table clients
HINT:  Use DROP ... CASCADE to drop the dependent objects too.
```

Tu comprends maintenant l'ordre des `DROP` au début du script du chapitre 2 : `transactions` est supprimée **avant** `clients`.

> **On y reviendra** : on peut dire à PostgreSQL quoi faire des transactions quand un client est supprimé (`ON DELETE CASCADE`...). La conception d'un schéma (combien de tables, quelles clés) est un sujet à part entière, que nous approfondirons dans les chapitres suivants. Pour l'instant, retiens que `REFERENCES` garantit qu'un lien pointe toujours vers une ligne qui existe.

---

## Partie C : Modifier et supprimer

### `ALTER TABLE` : modifier une table existante

On ne recrée pas une table pour lui ajouter une colonne : `ALTER TABLE` change la structure **sans perdre les lignes** existantes.

Ajouter une colonne :

```sql
ALTER TABLE agences ADD COLUMN telephone VARCHAR(20);
```

Renommer une colonne :

```sql
ALTER TABLE agences RENAME COLUMN telephone TO tel;
```

Changer le type d'une colonne :

```sql
ALTER TABLE agences ALTER COLUMN tel TYPE VARCHAR(30);
```

Supprimer une colonne :

```sql
ALTER TABLE agences DROP COLUMN tel;
```

Chaque commande répond simplement `ALTER TABLE`. Les autres modifications courantes :

| Besoin | Commande |
|---|---|
| Ajouter une colonne | `ALTER TABLE t ADD COLUMN c type contraintes;` |
| Supprimer une colonne | `ALTER TABLE t DROP COLUMN c;` |
| Renommer une colonne | `ALTER TABLE t RENAME COLUMN ancien TO nouveau;` |
| Changer le type | `ALTER TABLE t ALTER COLUMN c TYPE nouveau_type;` |
| Imposer / retirer `NOT NULL` | `ALTER TABLE t ALTER COLUMN c SET NOT NULL;` / `DROP NOT NULL;` |
| Définir une valeur par défaut | `ALTER TABLE t ALTER COLUMN c SET DEFAULT valeur;` |
| Renommer la table | `ALTER TABLE t RENAME TO nouveau_nom;` |

**Les pièges.**

- `DROP COLUMN` **efface définitivement** les données de la colonne.
- Ajouter une colonne `NOT NULL` à une table qui contient déjà des lignes est refusé : les lignes existantes n'auraient pas de valeur. Il faut ajouter un `DEFAULT`, ou ajouter la colonne sans `NOT NULL`, puis la remplir.
- Changer un type peut échouer si les données existantes ne conviennent pas au nouveau type.

### `DROP TABLE` : supprimer une table

```sql
DROP TABLE agences;
```

```
DROP TABLE
```

La table disparaît **entièrement**, structure et données :

```sql
SELECT * FROM agences;
```

```
ERROR:  relation "agences" does not exist
```

Pour éviter cette erreur quand on n'est pas sûr que la table existe, on écrit `DROP TABLE IF EXISTS agences;` : PostgreSQL ne se plaint pas, il affiche juste un avertissement.

```
NOTICE:  table "agences" does not exist, skipping
```

C'est exactement ce que fait le script du chapitre 2 pour pouvoir être **relancé autant de fois qu'on veut**.

> **Attention à `CASCADE`.** `DROP TABLE clients CASCADE;` supprime la table **et** les contraintes qui en dépendent dans les autres tables. C'est pratique, mais dangereux : on ne l'utilise que si on sait exactement ce qui sera touché.

### `DROP`, `DELETE`, `TRUNCATE` : ne pas les confondre

Trois commandes « suppriment », mais pas la même chose :

| Commande | Famille | Efface | La table existe encore ? | `WHERE` possible ? |
|---|---|---|---|---|
| `DELETE FROM t WHERE ...` | DML (chapitre 4) | Les lignes choisies | Oui | **Oui** |
| `TRUNCATE TABLE t` | DDL | **Toutes** les lignes | Oui | Non |
| `DROP TABLE t` | DDL | Tout : lignes **et** structure | **Non** | Non |

Le `WHERE` appartient aux commandes qui travaillent sur des **lignes** (`SELECT`, `UPDATE`, `DELETE`). Les commandes DDL, elles, agissent sur la **structure** : `ALTER` et `DROP` n'ont pas de `WHERE`.

> **Le réflexe de prudence** (qui sert surtout au chapitre 4) : avant de supprimer des lignes avec `DELETE ... WHERE condition`, écris d'abord `SELECT * FROM t WHERE condition` pour **voir** exactement les lignes touchées. Ce n'est qu'ensuite que tu remplaces `SELECT *` par `DELETE`.

### S'entraîner sans risque : `BEGIN` et `ROLLBACK`

PostgreSQL permet d'**annuler** une commande DDL, à condition de l'avoir lancée à l'intérieur d'une **transaction**. On ouvre la transaction avec `BEGIN`, et on peut tout annuler avec `ROLLBACK` (ou tout valider avec `COMMIT`).

```sql
BEGIN;
DROP TABLE agences;
ROLLBACK;
SELECT * FROM agences;   -- la table existe toujours
```

Le `DROP` a bien été exécuté, puis annulé : la table est revenue intacte. Retiens ce réflexe avant toute opération destructrice sur des données importantes.

> **Différence entre SGBD**
> PostgreSQL permet d'annuler le DDL dans une transaction. MySQL et Oracle **valident automatiquement** chaque commande DDL : un `DROP TABLE` y est définitif, sans retour arrière possible.

> **On y reviendra** : les transactions (`BEGIN`, `COMMIT`, `ROLLBACK`) sont expliquées en détail au chapitre 4. Pour l'instant, retiens simplement `BEGIN ... ROLLBACK` comme un filet de sécurité.

### Vérifier la structure d'une table

Pour voir les colonnes d'une table, il existe deux méthodes. Dans `psql`, la commande `\d` affiche la structure :

```
\d clients
```

Ou, dans n'importe quel éditeur, on interroge le catalogue de PostgreSQL avec un simple `SELECT` :

```sql
SELECT column_name, data_type, is_nullable
FROM information_schema.columns
WHERE table_name = 'clients'
ORDER BY ordinal_position;
```

```
   column_name    |     data_type     | is_nullable
------------------+-------------------+-------------
 id_client        | integer           | NO
 nom              | character varying | NO
 ville            | character varying | NO
 date_inscription | date              | NO
(4 rows)
```

Tu reconnais `SELECT`, `FROM`, `WHERE` et `ORDER BY` du chapitre 2 : on lit ici une table qui décrit les autres tables. Remarque aussi que `SERIAL` est devenu `integer`, et que `VARCHAR` s'affiche `character varying`.

---

## Partie D : Relire le script du chapitre 2

Tu peux maintenant lire tout le script du jeu de données :

```sql
DROP TABLE IF EXISTS transactions;
DROP TABLE IF EXISTS clients;

CREATE TABLE clients (
    id_client        SERIAL PRIMARY KEY,
    nom              VARCHAR(50) NOT NULL,
    ville            VARCHAR(50) NOT NULL,
    date_inscription DATE        NOT NULL
);

CREATE TABLE transactions (
    id_transaction   SERIAL PRIMARY KEY,
    id_client        INT           NOT NULL REFERENCES clients (id_client),
    type_transaction VARCHAR(20)   NOT NULL,  -- depot, retrait, transfert, paiement
    montant          NUMERIC(12,0) NOT NULL,  -- en FCFA
    date_transaction DATE          NOT NULL,
    statut           VARCHAR(10)   NOT NULL   -- reussi, echoue
);
```

| Élément | Ce qu'il signifie |
|---|---|
| `-- depot, retrait...` | Un **commentaire** : tout ce qui suit `--` jusqu'à la fin de la ligne est ignoré par PostgreSQL |
| `DROP TABLE IF EXISTS transactions;` | Supprime l'ancienne version de la table, sans erreur si elle n'existe pas encore |
| `DROP TABLE IF EXISTS clients;` | Idem. Elle vient **après** `transactions`, qui en dépend |
| `id_client SERIAL PRIMARY KEY` | Identifiant numéroté automatiquement, unique et jamais vide |
| `nom VARCHAR(50) NOT NULL` | Texte de 50 caractères maximum, obligatoire |
| `date_inscription DATE NOT NULL` | Une date obligatoire |
| `id_client INT NOT NULL REFERENCES clients (id_client)` | Clé étrangère : le client doit exister dans `clients` |
| `montant NUMERIC(12,0) NOT NULL` | Montant exact en FCFA, sans décimales, obligatoire |

L'ordre est logique : on **supprime** les tables dans l'ordre inverse de leurs dépendances (`transactions` puis `clients`), et on les **crée** dans l'ordre de leurs dépendances (`clients` puis `transactions`). Grâce aux `DROP ... IF EXISTS`, le script remet la base à zéro à chaque exécution.

Reste la partie `INSERT INTO ... VALUES (...)`, qui remplit les tables : c'est l'objet du chapitre 4.

---

## À retenir

- Le DDL définit la **structure** (`CREATE`, `ALTER`, `DROP`) ; le DML modifie le **contenu** ; le DQL (`SELECT`) **lit**.
- Dans `CREATE TABLE`, les colonnes sont séparées par des **virgules** et la requête se termine par un `;`.
- Choisis le type le plus précis : `NUMERIC` pour l'argent, `VARCHAR` pour le texte (téléphone compris), `DATE` ou `TIMESTAMP` pour le temps. `DATETIME` n'existe pas en PostgreSQL.
- `PRIMARY KEY` = unique + non vide, une seule par table. `UNIQUE` autorise plusieurs colonnes et le `NULL`.
- `SERIAL` numérote automatiquement (compteur + valeur par défaut) ; il ne garantit pas l'unicité, c'est `PRIMARY KEY` qui le fait. Les numéros ne sont jamais réutilisés.
- Une clé étrangère (`REFERENCES`) est de type `INT`, pas `SERIAL`, et garantit qu'un lien pointe vers une ligne existante.
- On crée la table référencée **avant**, on la supprime **après**.
- `DROP COLUMN` et `DROP TABLE` effacent les données définitivement, sauf si on est dans une transaction qu'on annule avec `ROLLBACK`.
- `DELETE` efface des lignes (avec `WHERE`), `TRUNCATE` vide la table, `DROP` la supprime avec sa structure.
- Le `WHERE` n'existe pas en DDL : il sert aux commandes qui travaillent sur des lignes.

## Teste-toi

1. Que signifie DDL, et à quoi sert-il ?
2. Quelle est la différence entre une commande DDL et `SELECT` ?
3. Par quoi sépare-t-on les colonnes dans un `CREATE TABLE` ?
4. Pourquoi utilise-t-on `NUMERIC` plutôt que `FLOAT` pour des montants ?
5. Quelle est la différence entre `PRIMARY KEY` et `UNIQUE` ?
6. Que fait `SERIAL` ? Que ne garantit-il pas ?
7. Pourquoi la colonne `id_client` de `transactions` est-elle de type `INT` et non `SERIAL` ?
8. Pourquoi le script supprime-t-il `transactions` avant `clients` ?
9. Quelle est la différence entre `DELETE`, `TRUNCATE` et `DROP TABLE` ?
10. Comment annuler un `DROP TABLE` lancé par erreur en PostgreSQL ?

<details>
<summary>Réponses</summary>

1. *Data Definition Language* : les commandes qui définissent la structure de la base (`CREATE`, `ALTER`, `DROP`).
2. `SELECT` lit les données sans rien modifier ; une commande DDL change la structure et peut détruire des données.
3. Par des **virgules** (le `;` n'apparaît qu'à la fin de la requête).
4. `NUMERIC` est exact, alors que `FLOAT` fait des arrondis approximatifs.
5. `PRIMARY KEY` est unique **et** non vide, et il n'y en a qu'une par table. `UNIQUE` peut être posé sur plusieurs colonnes et accepte `NULL`.
6. Il crée un compteur et une valeur par défaut qui distribue le numéro suivant. Il ne garantit pas l'unicité : c'est `PRIMARY KEY` qui l'impose.
7. Cette colonne **recopie** le numéro d'un client existant ; elle ne doit pas générer de nouveaux numéros.
8. `transactions` dépend de `clients` (clé étrangère) : PostgreSQL refuse de supprimer `clients` tant que `transactions` existe.
9. `DELETE` efface des lignes choisies (avec `WHERE`), `TRUNCATE` efface toutes les lignes mais garde la table, `DROP TABLE` supprime tout, structure comprise.
10. En lançant la commande dans une transaction (`BEGIN; DROP TABLE ...;`) puis en tapant `ROLLBACK;` avant de valider. Hors transaction, c'est définitif.

</details>

## Exercices

Les exercices et leurs corrigés sont dans [`exercices_solutions/03-ddl.md`](../exercices_solutions/03-ddl.md). Essaie de les faire avant de regarder les solutions.

## Sources

- Documentation officielle de PostgreSQL : [CREATE TABLE](https://www.postgresql.org/docs/current/sql-createtable.html), [ALTER TABLE](https://www.postgresql.org/docs/current/sql-altertable.html), [types de données](https://www.postgresql.org/docs/current/datatype.html) (dont les [types numériques et `SERIAL`](https://www.postgresql.org/docs/current/datatype-numeric.html)) et [contraintes](https://www.postgresql.org/docs/current/ddl-constraints.html)
- Cours SQL de Baraa (YouTube)
- Alan Beaulieu, *Learning SQL*
