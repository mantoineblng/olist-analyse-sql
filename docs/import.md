# Import des données Olist dans SQL Server

Ce document décrit comment les neuf fichiers CSV du jeu de données Olist ont été chargés dans SQL Server, les difficultés rencontrées et les choix faits. Il sert à refaire l'import à l'identique.

## Environnement

- SQL Server 2025 Developer, instance par défaut `localhost`, authentification Windows.
- SQL Server Management Studio (SSMS) 22.
- Base de données cible : `olist`.

## Méthode

Chaque CSV est importé avec l'assistant **Importer un fichier plat** de SSMS (clic droit sur la base `olist` > Tâches > Importer des données, ou via l'assistant de fichier plat).

Réglages communs à tous les fichiers :

1. **Base de données de destination : `olist`.** L'assistant propose `master` par défaut. C'est l'erreur la plus fréquente : les tables se créent alors au mauvais endroit. Vérifier ce champ avant chaque import.
2. **Type de chaque colonne : `nvarchar`.** Toutes les colonnes sont importées en texte. Les types réels sont appliqués ensuite, dans une étape de conversion.
3. **« Autoriser les valeurs Null » coché.** Les cellules vides du CSV deviennent des `NULL`.
4. **Ligne d'en-tête.** L'assistant ne propose pas de case « colonnes en première ligne » sur la page de spécification. L'en-tête a donc été importé comme une ligne de données, puis supprimé avec une requête `DELETE` sur la valeur de l'en-tête (par exemple `product_category_name`).

## Difficultés rencontrées

| Problème | Cause | Solution |
|---|---|---|
| Échec de l'import sur les colonnes décimales (prix, frais de port, valeurs de paiement) : « Le format de la chaîne d'entrée est incorrect » | Paramètres régionaux français : la virgule est le séparateur décimal, le CSV utilise le point | Import en `nvarchar`, puis conversion en `float` après contrôle |
| Échec sur les codes postaux en `smallint`, puis `int` | Les préfixes vont jusqu'à 99990 (dépasse `smallint`), et `int` supprime les zéros initiaux | Codes postaux conservés en `nvarchar` |
| Tables créées dans `master` | Destination par défaut de l'assistant | Suppression des copies dans `master`, réimport vers `olist` |
| Table `customers` à refaire | Problème de conversion du code postal découvert après l'import | Table supprimée, puis réimportée |

## Contrôles après import

Nombre de lignes attendu, d'après les fichiers source :

| Table | Lignes |
|---|---|
| olist_customers_dataset | 99 441 |
| olist_geolocation_dataset | 1 000 163 |
| olist_orders_dataset | 99 441 |
| olist_order_items_dataset | 112 650 |
| olist_order_payments_dataset | 103 886 |
| olist_order_reviews_dataset | 99 224 |
| olist_products_dataset | 32 951 |
| olist_sellers_dataset | 3 095 |
| product_category_name_translation | 71 |

Les neuf tables affichent ces nombres exacts.

## Conversion des types

Après l'import en texte, les colonnes sont converties vers des types adaptés :

- Identifiants : `nvarchar(50)`.
- Codes postaux : `nvarchar`, pour garder les zéros initiaux.
- `order_item_id`, `payment_sequential`, `review_score` : `tinyint`.
- Dimensions des produits : `int` (certaines valeurs dépassent 255).
- Prix, frais de port et valeurs de paiement : `float`. À reconsidérer en `DECIMAL(10,2)`, plus adapté aux montants.
- Dates : `datetime2`.
- `review_comment_message` : `nvarchar(max)`.

Avant chaque conversion, on vérifie qu'aucune valeur ne bloque le changement de type (texte non numérique, cellules vides mal gérées).

## Clés

- Clé primaire simple : `customers(customer_id)`, `orders(order_id)`, `products(product_id)`, `sellers(seller_id)`, `product_category_name_translation(product_category_name)`.
- Clé composée : `items(order_id, order_item_id)`, `payments(order_id, payment_sequential)`, `reviews(review_id, order_id)`.
- Pas de clé pour la géolocalisation : plusieurs points GPS correspondent à un même code postal.

Méthode : passer d'abord la colonne en `NOT NULL`, puis ajouter la contrainte `PRIMARY KEY`. Avant, vérifier l'absence de valeurs vides et de doublons.

Sept clés étrangères relient les tables : commandes → clients, articles → commandes, articles → produits, articles → vendeurs, paiements → commandes, avis → commandes, produits → catégories. Chacune a été vérifiée par une recherche de lignes orphelines avant sa création.

## Catégories manquantes

Deux catégories présentes dans les produits n'existaient pas dans la table de traduction : `pc_gamer` et `portateis_cozinha_e_preparadores_de_alimentos`. Elles ont été ajoutées à la main, avec les traductions anglaises `pc_gamer` et `portable_kitchen_and_food_preparers`.

## Export du schéma

Le schéma (tables, types, clés) est exporté depuis SSMS (clic droit sur la base > Tâches > Générer des scripts) dans `sql/01_schema.sql`. Il contient neuf `CREATE TABLE` et sept clés étrangères.

## Ordre de reproduction

1. Importer les neuf CSV en `nvarchar`, vers `olist`, valeurs nulles autorisées.
2. Vérifier les nombres de lignes.
3. Exécuter `sql/01_schema.sql` pour les conversions de types et les clés.
4. Lancer les requêtes d'analyse.
