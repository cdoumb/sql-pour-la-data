# Exercices du chapitre 2 : `SELECT`
 
Base : le jeu de données [`data/transactions.sql`](../data/transactions.sql). Essaie chaque exercice avant d'ouvrir la solution.
 
## Énoncés
 
1. Affiche le nom et la ville des clients inscrits à partir du 1er janvier 2026.
2. Affiche la liste des types de transaction, sans doublons, triés par ordre alphabétique.
3. Affiche les 5 plus petits montants parmi les transactions réussies (colonnes `id_transaction` et `montant`).
4. Pour chaque client (`id_client`), compte ses transactions et trie du plus actif au moins actif.
5. Affiche le nom des clients ayant fait au moins 4 transactions, avec leur nombre de transactions.
6. Affiche, par ville, le total des montants de toutes les transactions, du plus grand au plus petit.
## Solutions
 
<details>
<summary>Exercice 1</summary>
```sql
SELECT nom, ville
FROM clients
WHERE date_inscription >= '2026-01-01';
```
 
Résultat : Aminata Keita (Bamako), Cheikh Fall (Dakar), Mariam Coulibaly (Abidjan), Ousmane Ba (Dakar).
</details>
<details>
<summary>Exercice 2</summary>
```sql
SELECT DISTINCT type_transaction
FROM transactions
ORDER BY type_transaction;
```
 
Résultat : depot, paiement, retrait, transfert.
</details>
<details>
<summary>Exercice 3</summary>
```sql
SELECT id_transaction, montant
FROM transactions
WHERE statut = 'reussi'
ORDER BY montant ASC
LIMIT 5;
```
 
Résultat : montants 5000, 7000, 8500, 9500, 10000.
</details>
<details>
<summary>Exercice 4</summary>
```sql
SELECT id_client, COUNT(*) AS nb_transactions
FROM transactions
GROUP BY id_client
ORDER BY nb_transactions DESC;
```
 
Résultat : les clients 1 et 2 en ont 4 chacun ; les clients 3, 4, 5 et 6 en ont 3 ; les clients 7 et 8 en ont 2 (l'ordre entre clients à égalité peut varier).
</details>
<details>
<summary>Exercice 5</summary>
```sql
SELECT c.nom, COUNT(*) AS nb_transactions
FROM transactions AS t
JOIN clients AS c ON c.id_client = t.id_client
GROUP BY c.nom
HAVING COUNT(*) >= 4
ORDER BY nb_transactions DESC;
```
 
Résultat : Awa Diop (4) et Moussa Traoré (4) (dans un ordre quelconque, car ils sont à égalité).
</details>
<details>
<summary>Exercice 6</summary>
```sql
SELECT c.ville, SUM(t.montant) AS total_fcfa
FROM transactions AS t
JOIN clients AS c ON c.id_client = t.id_client
GROUP BY c.ville
ORDER BY total_fcfa DESC;
```
 
Résultat : Dakar 333 500 ; Bamako 237 000 ; Mbour 160 000 ; Abidjan 84 500 ; Thiès 32 000.
</details>
 