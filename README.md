# SQL pour la data et l'IA

Un livre gratuit et ouvert, en français, pour maîtriser SQL de zéro au niveau d'un professionnel de la data. Il est écrit pas à pas, en apprenant : tu suis un parcours réel, avec ses erreurs corrigées.

## À qui s'adresse-t-il ?

Aux étudiants et débutants qui veulent travailler dans la data ou l'IA. Aucun prérequis en programmation : un ordinateur et de la curiosité suffisent.

## Ce que tu vas utiliser

- **SGBD** : PostgreSQL (gratuit, très utilisé en entreprise).
- **Fil rouge** : une base fictive de transactions de paiement mobile. Toutes les données sont inventées.

## Par où commencer ?

Lis l'[introduction](chapitres/00-introduction.md), puis suis les chapitres dans l'ordre.

## Sommaire


| Chapitre | Titre | Statut |
|---|---|---|
| 0 | [Introduction](chapitres/00-introduction.md) | Publié |
| 1 | [Pourquoi les bases de données, et pourquoi SQL ?](chapitres/01-pourquoi-sql.md) | Publié |
| 2 | [Installer son environnement et lire des données avec `SELECT`](chapitres/02-select.md) | Publié |
| 3 | [Définir la structure : le DDL (`CREATE`, `ALTER`, `DROP`), types, clés, contraintes](chapitres/03-ddl.md) | Publié |
| 4 | [Modifier les données : le DML (`INSERT`, `UPDATE`, `DELETE`) et les transactions](chapitres/04-dml-data-manipulate-language.md) | Publié |
| 5 | [Filtrer les données (`AND`, `OR`, `IN`, `BETWEEN`, `LIKE`, `NULL`)](chapitres/05-filtrage.md) | Publié |
| 6 | [Combiner les données : jointures et opérations ensemblistes](chapitres/06-jointures.md) | Publié |
| 7 | [Fonctions de ligne : texte, nombres, dates, `NULL`, `CASE`](chapitres/07-fonctions-row-level.md) | Publié |
| 8 | [Agrégation et fonctions de fenêtrage](chapitres/08-agregration-fonctions-fenetrage.md) | Publié |
| 9 | [Techniques avancées : sous-requêtes, CTE, vues, tables temporaires](chapitres/09-techniques-avancees.md) | Publié |
| 10 | Performance : index et lecture d'un plan d'exécution | À venir |
| 11 | SQL pour la data et l'IA : Python, qualité des données, features | À venir |
| 12 | Projet de bout en bout | À venir |
| Annexes | Aide-mémoire, questions d'entretien, bibliographie | À venir |
 
Le plan peut évoluer au fil de l'écriture.

## Structure du dépôt

```
chapitres/              le texte du livre
data/                   scripts de création et de chargement des données (à venir)
exercices_solutions/    énoncés et corrigés des exercices (à venir)
```

## Inspirations

La progression s'inspire du cours de Baraa (*Data with Baraa*) et du livre *Learning SQL* d'Alan Beaulieu. Les explications, les exemples et les données sont originaux.

## Contribuer

Une erreur, une suggestion ? Ouvre une *issue*.

## Licence

- Texte du livre : [CC BY-NC-SA 4.0](LICENSE-CONTENU.md)
- Code : [MIT](LICENSE)