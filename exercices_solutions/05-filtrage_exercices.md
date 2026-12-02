## 11. Exercices

Utilisez la table `customers` créée dans la section 2 du [chapitre 05](../chapitres/05-filtrage.md)  Essayez de résoudre chaque exercice avant de consulter la solution.
1. Afficher tous les clients dont le pays est `'Mali'`.
2. Afficher les clients dont le score est supérieur ou égal à 600.
3. Afficher les clients qui ne sont pas du Sénégal (`'Senegal'`).
4. Afficher les clients du Mali **et** dont le score dépasse 800.
5. Afficher les clients du Mali **ou** dont le score dépasse 600.
6. Afficher les clients dont le score est entre 400 et 700 (bornes incluses).
7. Afficher les clients dont le pays est le Mali, le Sénégal ou la Guinée, avec `IN`.
8. Afficher les clients dont le prénom commence par `'M'`.
9. Afficher les clients dont le prénom se termine par `'a'`.
10. Afficher les clients dont le prénom contient `'ar'`.
11. Afficher les clients dont le prénom a exactement 4 lettres et commence par `'Mar'`.
12. Afficher les clients dont le score est inconnu.
13. Afficher les clients dont le score est connu **et** inférieur à 500.
14. Afficher les clients du Mali ou du Sénégal dont le score est supérieur à 500 (attention aux parenthèses).
15. **Défi** : réécrire l'exercice 6 sans `BETWEEN`, puis l'exercice 7 sans `IN`.

 
<details>
<summary>Solution</summary>

```sql
-- 1
SELECT * FROM customers WHERE country = 'Mali';
-- 2
SELECT * FROM customers WHERE score >= 600;
-- 3
SELECT * FROM customers WHERE country <> 'Senegal';
-- 4
SELECT * FROM customers WHERE country = 'Mali' AND score > 800;
-- 5
SELECT * FROM customers WHERE country = 'Mali' OR score > 600;
-- 6
SELECT * FROM customers WHERE score BETWEEN 400 AND 700;
-- 7
SELECT * FROM customers WHERE country IN ('Mali', 'Senegal', 'Guinee');
-- 8
SELECT * FROM customers WHERE first_name LIKE 'M%';
-- 9
SELECT * FROM customers WHERE first_name LIKE '%a';
-- 10
SELECT * FROM customers WHERE first_name LIKE '%ar%';
-- 11
SELECT * FROM customers WHERE first_name LIKE 'Mar_';
-- 12
SELECT * FROM customers WHERE score IS NULL;
-- 13
SELECT * FROM customers WHERE score IS NOT NULL AND score < 500;
-- 14
SELECT * FROM customers
WHERE (country = 'Mali' OR country = 'Senegal') AND score > 500;
-- 15
SELECT * FROM customers WHERE score >= 400 AND score <= 700;
SELECT * FROM customers
WHERE country = 'Mali' OR country = 'Senegal' OR country = 'Guinee';
```
 
</details>
