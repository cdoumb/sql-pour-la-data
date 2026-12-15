# Chapitre 09 : exercices et solutions

> Charge d'abord les données : voir la section 0 du [chapitre 09](../chapitres/09-techniques-avancees.md).
>
> **Méthode :** lis l'énoncé, écris ta requête, compare avec le **résultat attendu**, et seulement ensuite ouvre la solution. Plusieurs requêtes différentes peuvent donner le bon résultat.

---

### Exercice 1 : Au-dessus de la moyenne

Affiche les transactions réussies dont le montant dépasse la moyenne des transactions réussies, de la plus grosse à la plus petite.

**Résultat attendu**

| id_transaction | montant |
|---|---|
| 5 | 100000 |
| 22 | 90000 |
| 19 | 80000 |
| 8 | 75000 |
| 11 | 60000 |
| 21 | 55000 |
| 1 | 50000 |
| 7 | 45000 |
| 14 | 40000 |

<details>
<summary>Solution</summary>

```sql
SELECT id_transaction, montant
FROM transactions
WHERE statut = 'reussi'
  AND montant > (SELECT AVG(montant) FROM transactions WHERE statut = 'reussi')
ORDER BY montant DESC;
```

Le filtre `statut = 'reussi'` doit apparaître **dans les deux** requêtes.

</details>

### Exercice 2 : Les clients de Dakar (`IN`)

Sans jointure, affiche toutes les transactions des clients de Dakar.

**Résultat attendu**

9 transactions, numéros : 1, 4, 7, 10, 11, 16, 18, 19, 23.

<details>
<summary>Solution</summary>

```sql
SELECT *
FROM transactions
WHERE id_client IN (SELECT id_client FROM clients WHERE ville = 'Dakar')
ORDER BY id_transaction;
```

</details>

### Exercice 3 : Au moins un échec (`EXISTS`)

Quels clients ont au moins une transaction échouée ?

**Résultat attendu**

| nom |
|---|
| Aminata Keita |
| Cheikh Fall |

<details>
<summary>Solution</summary>

```sql
SELECT nom
FROM clients c
WHERE EXISTS (SELECT 1 FROM transactions t
              WHERE t.id_client = c.id_client AND t.statut = 'echoue')
ORDER BY nom;
```

</details>

### Exercice 4 : Jamais de paiement (`NOT EXISTS`)

Quels clients n'ont aucune transaction de type `paiement` ?

**Résultat attendu**

| nom |
|---|
| Aminata Keita |
| Ousmane Ba |

<details>
<summary>Solution</summary>

```sql
SELECT nom
FROM clients c
WHERE NOT EXISTS (SELECT 1 FROM transactions t
                  WHERE t.id_client = c.id_client AND t.type_transaction = 'paiement')
ORDER BY nom;
```

</details>

### Exercice 5 : Total moyen par client

Calcule la moyenne des totaux par client (transactions réussies), arrondie à 2 décimales.

**Résultat attendu**

| total_moyen |
|---|
| 99875.00 |

<details>
<summary>Solution</summary>

```sql
SELECT ROUND(AVG(total), 2) AS total_moyen
FROM (SELECT SUM(montant) AS total
      FROM transactions
      WHERE statut = 'reussi'
      GROUP BY id_client) AS t;
```

</details>

### Exercice 6 : La plus grosse transaction de chacun (corrélée)

Pour chaque client, affiche sa transaction la plus élevée (tous statuts).

**Résultat attendu**

| id_client | id_transaction | montant |
|---|---|---|
| 1 | 11 | 60000 |
| 2 | 22 | 90000 |
| 3 | 3 | 15000 |
| 4 | 5 | 100000 |
| 5 | 6 | 30000 |
| 6 | 7 | 45000 |
| 7 | 8 | 75000 |
| 8 | 19 | 80000 |

<details>
<summary>Solution</summary>

```sql
SELECT id_client, id_transaction, montant
FROM transactions t
WHERE montant = (SELECT MAX(montant) FROM transactions t2
                 WHERE t2.id_client = t.id_client)
ORDER BY id_client;
```

La transaction 6 du client 5 a échoué : si la question portait sur les réussies, le résultat changerait.

</details>

### Exercice 7 : Part de chaque client (CTE)

Avec une CTE, affiche le total réussi de chaque client et sa part en % du total général.

**Résultat attendu**

| nom | total | part_pct |
|---|---|---|
| Moussa Traoré | 162000 | 20.28 |
| Ibrahima Ndiaye | 160000 | 20.03 |
| Awa Diop | 153500 | 19.21 |
| Ousmane Ba | 102000 | 12.77 |
| Mariam Coulibaly | 84500 | 10.58 |
| Cheikh Fall | 60000 | 7.51 |
| Aminata Keita | 45000 | 5.63 |
| Fatou Sow | 32000 | 4.01 |

<details>
<summary>Solution</summary>

```sql
WITH totaux AS (
    SELECT id_client, SUM(montant) AS total
    FROM transactions
    WHERE statut = 'reussi'
    GROUP BY id_client
)
SELECT c.nom, t.total,
       ROUND(100.0 * t.total / (SELECT SUM(total) FROM totaux), 2) AS part_pct
FROM totaux t
JOIN clients c USING (id_client)
ORDER BY t.total DESC;
```

</details>

### Exercice 8 : Le meilleur client par ville (CTE enchaînées)

Pour chaque ville, affiche le client au plus gros total réussi.

**Résultat attendu**

| ville | nom | total |
|---|---|---|
| Bamako | Moussa Traoré | 162000 |
| Mbour | Ibrahima Ndiaye | 160000 |
| Dakar | Awa Diop | 153500 |
| Abidjan | Mariam Coulibaly | 84500 |
| Thiès | Fatou Sow | 32000 |

<details>
<summary>Solution</summary>

```sql
WITH totaux AS (
    SELECT c.id_client, c.ville, c.nom, SUM(t.montant) AS total
    FROM clients c
    JOIN transactions t USING (id_client)
    WHERE t.statut = 'reussi'
    GROUP BY c.id_client, c.ville, c.nom
),
classement AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY ville ORDER BY total DESC) AS rn
    FROM totaux
)
SELECT ville, nom, total
FROM classement
WHERE rn = 1
ORDER BY total DESC;
```

</details>

### Exercice 9 : Évolution mensuelle

Affiche le total réussi par mois, l'écart avec le mois précédent et la variation en %.

**Résultat attendu**

| mois | total | ecart | variation_pct |
|---|---|---|---|
| 2026-10-01 | 347500 | NULL | NULL |
| 2026-11-01 | 451500 | 104000 | 29.93 |

<details>
<summary>Solution</summary>

```sql
WITH mensuel AS (
    SELECT date_trunc('month', date_transaction)::date AS mois,
           SUM(montant) AS total
    FROM transactions
    WHERE statut = 'reussi'
    GROUP BY 1
)
SELECT mois, total,
       total - LAG(total) OVER (ORDER BY mois) AS ecart,
       ROUND(100.0 * (total - LAG(total) OVER (ORDER BY mois))
             / NULLIF(LAG(total) OVER (ORDER BY mois), 0), 2) AS variation_pct
FROM mensuel
ORDER BY mois;
```

</details>

### Exercice 10 : L'équipe de Modou (CTE récursive)

Affiche Modou Gueye (agent 2) et tous ses subordonnés, directs ou indirects, avec leur niveau (Modou = 1).

**Résultat attendu**

| id_agent | nom | niveau |
|---|---|---|
| 2 | Modou Gueye | 1 |
| 4 | Pape Faye | 2 |
| 5 | Nafi Cissé | 2 |
| 7 | Adja Mbaye | 3 |

<details>
<summary>Solution</summary>

```sql
WITH RECURSIVE equipe AS (
    SELECT id_agent, nom, 1 AS niveau
    FROM agents
    WHERE id_agent = 2
    UNION ALL
    SELECT a.id_agent, a.nom, e.niveau + 1
    FROM agents a
    JOIN equipe e ON a.id_superviseur = e.id_agent
)
SELECT * FROM equipe
ORDER BY niveau, id_agent;
```

</details>

### Exercice 11 : Le piège du `NOT IN`

Quels agents ne supervisent personne ? Teste d'abord avec `NOT IN`, puis explique le résultat.

**Résultat attendu**

| nom |
|---|
| Nafi Cissé |
| Boubacar Sidibé |
| Adja Mbaye |

<details>
<summary>Solution</summary>

```sql
SELECT nom
FROM agents
WHERE id_agent NOT IN (SELECT id_superviseur
                       FROM agents
                       WHERE id_superviseur IS NOT NULL)
ORDER BY id_agent;
```

Sans `WHERE id_superviseur IS NOT NULL`, le `NULL` de Khady fait renvoyer **0 ligne**. `NOT EXISTS` évite aussi le piège.

</details>

### Exercice 12 : Créer une vue

Crée la vue `ex_v_detail` (transactions + nom et ville), puis calcule par ville le nombre et le total des transactions réussies.

**Résultat attendu**

| ville | nb | total |
|---|---|---|
| Dakar | 8 | 315500 |
| Bamako | 6 | 207000 |
| Mbour | 3 | 160000 |
| Abidjan | 2 | 84500 |
| Thiès | 3 | 32000 |

<details>
<summary>Solution</summary>

```sql
CREATE OR REPLACE VIEW ex_v_detail AS
SELECT t.*, c.nom, c.ville
FROM transactions t
JOIN clients c USING (id_client);

SELECT ville, COUNT(*) AS nb, SUM(montant) AS total
FROM ex_v_detail
WHERE statut = 'reussi'
GROUP BY ville
ORDER BY total DESC;
```

</details>

### Exercice 13 : Vue, CTAS et vue matérialisée

Crée les trois objets sur les transactions réussies. Ajoute une transaction réussie dans un `BEGIN`, compte les lignes de chacun, rafraîchis la vue matérialisée, puis annule avec `ROLLBACK`.

**Résultat attendu**

| objet | après INSERT | après REFRESH |
|---|---|---|
| vue | 23 | 23 |
| table CTAS | 22 | 22 |
| vue matérialisée | 22 | 23 |

<details>
<summary>Solution</summary>

```sql
CREATE VIEW ex_v_ok AS SELECT * FROM transactions WHERE statut = 'reussi';
CREATE TABLE ex_t_ok AS SELECT * FROM transactions WHERE statut = 'reussi';
CREATE MATERIALIZED VIEW ex_mv_ok AS SELECT * FROM transactions WHERE statut = 'reussi';

BEGIN;
INSERT INTO transactions (id_client, type_transaction, montant, date_transaction, statut)
VALUES (1, 'depot', 10000, '2026-11-30', 'reussi');

SELECT (SELECT COUNT(*) FROM ex_v_ok)  AS vue,
       (SELECT COUNT(*) FROM ex_t_ok)  AS ctas,
       (SELECT COUNT(*) FROM ex_mv_ok) AS materialisee;

REFRESH MATERIALIZED VIEW ex_mv_ok;
SELECT COUNT(*) FROM ex_mv_ok;
ROLLBACK;
```

Le `ROLLBACK` annule aussi le `REFRESH`. Le numéro `SERIAL` consommé, lui, n'est pas rendu.

</details>

### Exercice 14 : Table temporaire

Copie `transactions` dans une table temporaire, supprime les échecs dans la copie et compare les deux nombres de lignes.

**Résultat attendu**

| copie | originale |
|---|---|
| 22 | 24 |

<details>
<summary>Solution</summary>

```sql
CREATE TEMP TABLE ex_tmp AS SELECT * FROM transactions;
DELETE FROM ex_tmp WHERE statut = 'echoue';

SELECT (SELECT COUNT(*) FROM ex_tmp)       AS copie,
       (SELECT COUNT(*) FROM transactions) AS originale;
```

</details>

---

## Nettoyage

```sql
DROP VIEW IF EXISTS ex_v_detail, ex_v_ok;
DROP MATERIALIZED VIEW IF EXISTS ex_mv_ok;
DROP TABLE IF EXISTS ex_t_ok, ex_tmp;
```

Si tu as aussi créé les objets du cours, supprime-les avant de relancer un ancien script de données :

```sql
DROP VIEW IF EXISTS v_dakar_anonyme, v_transactions_detail;
DROP MATERIALIZED VIEW IF EXISTS mv_ventes_mensuelles;
```

[Retour au chapitre 09](../chapitres/09-techniques-avancees.md)