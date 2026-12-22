# Exercices

Recharge d'abord `10-jeu-donnees.sql` pour repartir sans index ajoutés.

**Exercice 1.** Affiche le plan de la recherche des transactions du client 777. Quelle méthode de lecture est utilisée ?

**Exercice 2.** Crée l'index adapté, puis compare.

**Exercice 3.** Réécris cette condition pour qu'un index sur la date puisse servir :
`WHERE EXTRACT(YEAR FROM date_transaction) = 2025`

**Exercice 4.** La requête suivante est très fréquente. Quel index proposes-tu ?

```sql
SELECT * FROM transactions
WHERE id_client = 777 AND type_transaction = 'depot'
ORDER BY date_transaction DESC;
```

**Exercice 5.** On consulte souvent les transactions de plus de 200 000 FCFA. Crée un index partiel.

<details>
<summary>Solutions</summary>

**1.**

```sql
EXPLAIN ANALYZE SELECT * FROM transactions WHERE id_client = 777;
```

Un `Seq Scan` (parallèle) : aucun index sur `id_client`.

**2.**

```sql
CREATE INDEX idx_ex_client ON transactions (id_client);
EXPLAIN ANALYZE SELECT * FROM transactions WHERE id_client = 777;
```

Le plan utilise maintenant `idx_ex_client`, pour 10 lignes.

**3.**

```sql
WHERE date_transaction >= '2025-01-01'
  AND date_transaction <  '2026-01-01'
```

Une année représente environ un tiers de la table : PostgreSQL peut préférer un `Seq Scan` si tu fais `SELECT *`. La condition est bien écrite, c'est la quantité de lignes qui décide.

**4.**

```sql
CREATE INDEX idx_ex_client_type_date
ON transactions (id_client, type_transaction, date_transaction);
```

Deux égalités d'abord, puis la colonne du tri.

**5.**

```sql
CREATE INDEX idx_ex_gros ON transactions (montant)
WHERE montant > 200000;
```

</details>

---