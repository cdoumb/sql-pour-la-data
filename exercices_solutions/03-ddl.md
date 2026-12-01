# Exercices : chapitre 3 (DDL)
 
> **Avant de commencer**
> - Tu as exécuté le script du chapitre 2 (tables `clients` et `transactions`).
> - Ces exercices créent leurs **propres** tables (`agences`, `employes`, `comptes`) : ils ne touchent ni à `clients` ni à `transactions`, dont tu auras besoin dans les chapitres suivants.
> - Fais les exercices **dans l'ordre** : certains réutilisent les tables des exercices précédents.
> - Essaie toujours de répondre avant d'ouvrir la solution.
 
---
 
## Exercice 1 : créer une table
 
*Niveau : facile.*
 
Crée la table `agences` avec les colonnes suivantes :
 
- `id_agence` : numéro attribué automatiquement, clé primaire ;
- `nom` : texte de 50 caractères maximum, obligatoire ;
- `ville` : texte de 50 caractères maximum, obligatoire ;
- `date_ouverture` : une date, facultative.
Vérifie ensuite avec un `SELECT` que la table existe et qu'elle est vide.
 
<details>
<summary>Solution</summary>
```sql
CREATE TABLE agences (
    id_agence      SERIAL PRIMARY KEY,
    nom            VARCHAR(50) NOT NULL,
    ville          VARCHAR(50) NOT NULL,
    date_ouverture DATE
);
 
SELECT * FROM agences;
```
 
```
 id_agence | nom | ville | date_ouverture
-----------+-----+-------+----------------
(0 rows)
```
 
La colonne `date_ouverture` n'a pas `NOT NULL` : elle est donc facultative.
 
</details>
---
 
## Exercice 2 : choisir les types
 
*Niveau : facile.*
 
Pour chaque colonne, choisis le type PostgreSQL le plus adapté.
 
| Colonne | Exemple de valeur | Ton type |
|---|---|---|
| `numero_telephone` | `+221 77 123 45 67` | ? |
| `solde` | `125000` (en FCFA) | ? |
| `date_naissance` | `1999-04-12` | ? |
| `est_actif` | vrai ou faux | ? |
| `code_pays` | `SN` (toujours 2 lettres) | ? |
| `commentaire` | un texte libre, parfois très long | ? |
| `derniere_connexion` | `2026-11-25 14:30:00` | ? |
 
<details>
<summary>Solution</summary>
| Colonne | Type | Pourquoi |
|---|---|---|
| `numero_telephone` | `VARCHAR(20)` | Un numéro est du **texte** : on garde le `+` et les zéros initiaux, et on ne fait pas de calculs dessus |
| `solde` | `NUMERIC(12,0)` | Montant **exact** en FCFA, sans décimales |
| `date_naissance` | `DATE` | Un jour, sans heure |
| `est_actif` | `BOOLEAN` | Deux états : `TRUE` ou `FALSE` |
| `code_pays` | `CHAR(2)` | Longueur **fixe** de 2 caractères |
| `commentaire` | `TEXT` | Texte long, sans limite |
| `derniere_connexion` | `TIMESTAMP` | Un jour **et** une heure |
 
</details>
---
 
## Exercice 3 : poser des contraintes
 
*Niveau : moyen.*
 
Crée la table `comptes` :
 
- `id_compte` : numéro automatique, clé primaire ;
- `numero` : texte de 20 caractères maximum, obligatoire, **sans doublon** ;
- `solde` : montant en FCFA sans décimales, obligatoire, **0 par défaut**, qui ne peut **jamais être négatif** ;
- `date_ouverture` : date, obligatoire.
<details>
<summary>Solution</summary>
```sql
CREATE TABLE comptes (
    id_compte      SERIAL PRIMARY KEY,
    numero         VARCHAR(20)   NOT NULL UNIQUE,
    solde          NUMERIC(12,0) NOT NULL DEFAULT 0 CHECK (solde >= 0),
    date_ouverture DATE          NOT NULL
);
```
 
- `UNIQUE` interdit deux comptes avec le même numéro.
- `DEFAULT 0` donne un solde de 0 si on n'en précise pas.
- `CHECK (solde >= 0)` refuse tout solde négatif.
- Plusieurs contraintes peuvent s'enchaîner sur une même colonne.
</details>
---
 
## Exercice 4 : relier deux tables
 
*Niveau : moyen.*
 
Crée la table `employes` :
 
- `id_employe` : numéro automatique, clé primaire ;
- `nom` : texte de 50 caractères maximum, obligatoire ;
- `poste` : texte de 30 caractères maximum, facultatif ;
- `id_agence` : l'agence où travaille l'employé. Elle doit **exister** dans la table `agences`, et chaque employé doit en avoir une.
Question : pourquoi `id_agence` est-elle de type `INT` et non `SERIAL` ?
 
<details>
<summary>Solution</summary>
```sql
CREATE TABLE employes (
    id_employe SERIAL PRIMARY KEY,
    nom        VARCHAR(50) NOT NULL,
    poste      VARCHAR(30),
    id_agence  INT         NOT NULL REFERENCES agences (id_agence)
);
```
 
`id_agence` est de type `INT` parce qu'on y **recopie** le numéro d'une agence existante, on n'en fabrique pas un nouveau. Avec `SERIAL`, PostgreSQL attribuerait lui-même des numéros qui ne correspondraient à aucune agence, et les insertions échoueraient à cause de la clé étrangère.
 
La table `agences` doit exister **avant** `employes` : c'est pour ça qu'on a fait l'exercice 1 d'abord.
 
</details>
---
 
## Exercice 5 : modifier une table avec `ALTER`
 
*Niveau : moyen.*
 
Sur la table `agences`, écris les cinq commandes suivantes, dans l'ordre :
 
1. ajouter une colonne `telephone` (texte de 20 caractères maximum) ;
2. renommer `telephone` en `tel` ;
3. agrandir `tel` à 30 caractères ;
4. ajouter une colonne `statut` (texte de 10 caractères maximum), **obligatoire**, avec la valeur par défaut `'active'` ;
5. supprimer la colonne `tel`.
<details>
<summary>Solution</summary>
```sql
ALTER TABLE agences ADD COLUMN telephone VARCHAR(20);
 
ALTER TABLE agences RENAME COLUMN telephone TO tel;
 
ALTER TABLE agences ALTER COLUMN tel TYPE VARCHAR(30);
 
ALTER TABLE agences ADD COLUMN statut VARCHAR(10) NOT NULL DEFAULT 'active';
 
ALTER TABLE agences DROP COLUMN tel;
```
 
Chaque commande répond `ALTER TABLE`.
 
Pour la commande 4 : ajouter une colonne `NOT NULL` à une table qui contient déjà des lignes n'est possible que si on fournit un `DEFAULT`, sinon les lignes existantes n'auraient pas de valeur. Ici la table est vide, mais c'est une bonne habitude.
 
</details>
---
 
## Exercice 6 : vérifier la structure
 
*Niveau : facile.*
 
Écris la requête qui affiche, pour la table `agences`, le nom de chaque colonne, son type et si elle accepte `NULL`, dans l'ordre de création des colonnes. Que doit-elle afficher après l'exercice 5 ?
 
<details>
<summary>Solution</summary>
```sql
SELECT column_name, data_type, is_nullable
FROM information_schema.columns
WHERE table_name = 'agences'
ORDER BY ordinal_position;
```
 
```
  column_name   |     data_type     | is_nullable
----------------+-------------------+-------------
 id_agence      | integer           | NO
 nom            | character varying | NO
 ville          | character varying | NO
 date_ouverture | date              | YES
 statut         | character varying | NO
(5 rows)
```
 
La colonne `tel` a bien disparu, et `statut` est en dernière position : une colonne ajoutée se place toujours à la fin.
 
</details>
---
 
## Exercice 7 : repérer les erreurs
 
*Niveau : moyen.*
 
Chacune de ces commandes échoue ou contient un piège. Explique pourquoi et corrige.
 
**a.**
 
```sql
CREATE TABLE produits (
    id_produit SERIAL PRIMARY KEY;
    nom        VARCHAR(50) NOT NULL;
);
```
 
**b.**
 
```sql
CREATE TABLE evenements (
    id_evenement   SERIAL PRIMARY KEY,
    date_evenement DATETIME NOT NULL
);
```
 
**c.**
 
```sql
DROP TABLE clients;
```
 
**d.** Cette commande ne produit pas d'erreur, mais elle contient une **erreur de conception**. Laquelle ?
 
```sql
CREATE TABLE sanctions (
    id_sanction SERIAL PRIMARY KEY,
    id_employe  SERIAL REFERENCES employes (id_employe)
);
```
 
<details>
<summary>Solution</summary>
**a.** Les colonnes sont séparées par des `;` au lieu de **virgules**. PostgreSQL signale une erreur de syntaxe. Le `;` n'apparaît qu'à la fin de la requête :
 
```sql
CREATE TABLE produits (
    id_produit SERIAL PRIMARY KEY,
    nom        VARCHAR(50) NOT NULL
);
```
 
**b.** `DATETIME` n'existe pas en PostgreSQL :
 
```
ERROR:  type "datetime" does not exist
```
 
On écrit `TIMESTAMP` :
 
```sql
CREATE TABLE evenements (
    id_evenement   SERIAL PRIMARY KEY,
    date_evenement TIMESTAMP NOT NULL
);
```
 
**c.** La table `clients` est référencée par `transactions` (clé étrangère). PostgreSQL refuse :
 
```
ERROR:  cannot drop table clients because other objects depend on it
DETAIL:  constraint transactions_id_client_fkey on table transactions depends on table clients
HINT:  Use DROP ... CASCADE to drop the dependent objects too.
```
 
Heureusement, l'erreur te protège : rien n'a été supprimé. Il faudrait d'abord supprimer `transactions`.
 
**d.** `id_employe` est déclarée `SERIAL` alors qu'une clé étrangère doit être un simple `INT`. Avec `SERIAL`, si on oublie de fournir l'employé, PostgreSQL génère un numéro à lui qui ne correspond à aucun employé, et la clé étrangère refuse la ligne. La bonne version :
 
```sql
CREATE TABLE sanctions (
    id_sanction SERIAL PRIMARY KEY,
    id_employe  INT NOT NULL REFERENCES employes (id_employe)
);
```
 
</details>
---
 
## Exercice 8 : annuler un `DROP`
 
*Niveau : moyen.*
 
Écris la suite de commandes qui supprime la table `comptes` puis **annule** la suppression, et prouve avec un `SELECT` que la table existe toujours. Que se passerait-il sans le `BEGIN` ?
 
<details>
<summary>Solution</summary>
```sql
BEGIN;
DROP TABLE comptes;
ROLLBACK;
SELECT * FROM comptes;
```
 
```
 id_compte | numero | solde | date_ouverture
-----------+--------+-------+----------------
(0 rows)
```
 
La table est revenue intacte : le `ROLLBACK` a annulé le `DROP`.
 
Sans le `BEGIN`, le `DROP TABLE` serait validé **immédiatement** et définitivement, et le `SELECT` afficherait `ERROR:  relation "comptes" does not exist`.
 
</details>
---
 
## Exercice 9 : vrai ou faux ?
 
*Niveau : facile.*
 
Réponds par vrai ou faux, et corrige quand c'est faux.
 
1. `ALTER TABLE agences DROP COLUMN ville WHERE ville = 'Dakar';` supprime la colonne seulement pour les agences de Dakar.
2. Une table peut avoir deux clés primaires.
3. Une colonne `UNIQUE` peut contenir `NULL`.
4. `TRUNCATE TABLE agences` supprime aussi la structure de la table.
5. Après un `DROP TABLE` hors transaction, on peut le récupérer avec `ROLLBACK`.
6. `SERIAL` réutilise le numéro d'une ligne supprimée.
7. `DATETIME` est un type valide en PostgreSQL.
<details>
<summary>Solution</summary>
1. **Faux.** Le `WHERE` n'existe pas en DDL : cette commande est une erreur de syntaxe. Et `DROP COLUMN` supprime toujours la colonne **entière**, pour toutes les lignes.
2. **Faux.** Une seule clé primaire par table (elle peut toutefois porter sur plusieurs colonnes à la fois).
3. **Vrai.** Contrairement à `PRIMARY KEY`, `UNIQUE` accepte `NULL`.
4. **Faux.** `TRUNCATE` vide la table mais garde sa structure. C'est `DROP TABLE` qui supprime tout.
5. **Faux.** Hors transaction, la commande est validée tout de suite. Il faut avoir ouvert un `BEGIN` avant.
6. **Faux.** Les numéros ne sont jamais réutilisés.
7. **Faux.** En PostgreSQL, on écrit `TIMESTAMP`. `DATETIME` appartient à MySQL et SQL Server.
</details>
---
 
## Exercice 10 : l'ordre des `DROP`
 
*Niveau : difficile.*
 
Dans le script du chapitre 2, on inverse l'ordre des deux premières lignes :
 
```sql
DROP TABLE IF EXISTS clients;
DROP TABLE IF EXISTS transactions;
```
 
1. Que se passe-t-il quand les deux tables existent déjà ?
2. Comment faire pour que ces deux lignes fonctionnent quand même, sans changer leur ordre ?
3. Pourquoi cette solution est-elle risquée ?
<details>
<summary>Solution</summary>
1. Le premier `DROP` échoue : `transactions` dépend encore de `clients` à cause de la clé étrangère. PostgreSQL affiche l'erreur `cannot drop table clients because other objects depend on it`, et la table `transactions` n'est pas supprimée.
2. En ajoutant `CASCADE` à la première ligne :
```sql
DROP TABLE IF EXISTS clients CASCADE;
DROP TABLE IF EXISTS transactions;
```
 
`CASCADE` supprime `clients` et **retire la contrainte** de clé étrangère qui en dépendait. La table `transactions`, elle, reste, et la ligne suivante peut la supprimer.
 
3. `CASCADE` agit sur les objets qui dépendent de la table, et on ne voit pas toujours tout ce qui est touché. Ici le résultat est inoffensif, mais la bonne habitude reste de supprimer les tables dans l'ordre inverse de leurs dépendances, comme le fait le script.
</details>
---
 
## Exercice 11 (défi) : modéliser les comptes des clients
 
*Niveau : difficile.*
 
Un client peut avoir **plusieurs comptes**, et chaque compte appartient à **un seul** client. Modifie la table `comptes` de l'exercice 3 pour la relier à `clients` :
 
1. Supprime l'ancienne table `comptes` (sans erreur si elle n'existe pas).
2. Recrée-la avec une colonne `id_client` qui référence `clients`, obligatoire, en gardant les autres colonnes et contraintes.
3. Écris ensuite les commandes qui **nettoient** tout ce que tu as créé dans ces exercices, sans toucher à `clients` ni à `transactions`.
<details>
<summary>Solution</summary>
```sql
DROP TABLE IF EXISTS comptes;
 
CREATE TABLE comptes (
    id_compte      SERIAL PRIMARY KEY,
    id_client      INT           NOT NULL REFERENCES clients (id_client),
    numero         VARCHAR(20)   NOT NULL UNIQUE,
    solde          NUMERIC(12,0) NOT NULL DEFAULT 0 CHECK (solde >= 0),
    date_ouverture DATE          NOT NULL
);
```
 
La relation est **un-à-plusieurs** : un client, plusieurs comptes. La clé étrangère se place donc du côté « plusieurs », dans `comptes`.
 
Nettoyage, dans l'ordre inverse des dépendances :
 
```sql
DROP TABLE IF EXISTS employes;
DROP TABLE IF EXISTS comptes;
DROP TABLE IF EXISTS agences;
```
 
`employes` référence `agences`, donc elle part en premier. `clients` et `transactions` ne sont pas touchées.
 
</details>
 