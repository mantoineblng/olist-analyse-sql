--#CLE PRIMAIRE#

-- Customers
-- on teste quelles colonnes peuvent être clé primaire

SELECT COUNT(*) AS nb_null 
FROM olist_customers_dataset 
WHERE customer_id is NULL OR LTRIM(RTRIM(customer_id)) = ''  

SELECT customer_id, 
       COUNT(*) AS nb_lignes
FROM olist_customers_dataset 
GROUP BY customer_id 
HAVING COUNT(*) >1

-- Rendre la colonne non nulle : une clé primaire ne peut pas contenir de valeur NULL

ALTER TABLE olist_customers_dataset
ALTER COLUMN customer_id NVARCHAR(50) NOT NULL;

-- Ajout clé primaire

ALTER TABLE olist_customers_dataset ADD CONSTRAINT PK_customers PRIMARY KEY (customer_id)

-- Pas de clé primaire : un même code postal a plusieurs points GPS, donc le code postal seul ne suffit pas à identifier une ligne

-- Orders
-- On teste quelles colonnes peuvent être clé primaire

SELECT COUNT(*) AS nb_null 
FROM olist_orders_dataset 
WHERE order_id is NULL OR LTRIM(RTRIM(customer_id)) = '' 

SELECT order_id, COUNT(*) AS nb_lignes 
FROM olist_orders_dataset  
GROUP BY order_id 
HAVING COUNT(*) >1

-- rendre la colonne non nulle : une clé primaire ne peut pas contenir de valeur NULL

ALTER TABLE olist_orders_dataset
ALTER COLUMN order_id NVARCHAR(50) NOT NULL;

-- Ajout clé primaire

ALTER TABLE olist_orders_dataset ADD CONSTRAINT PK_orders PRIMARY KEY (order_id)

-- Order_items
-- A première vue, il n'y a pas de clé primaire seule : order_id et order_item_id ont des doublons, mais leur couple forme une clé primaire
SELECT COUNT(*) AS nb_null 
FROM olist_order_items_dataset 
WHERE order_id is NULL OR LTRIM(RTRIM(order_id)) = '' 

SELECT COUNT(*) AS nb_null 
FROM olist_order_items_dataset 
WHERE order_item_id is NULL OR LTRIM(RTRIM(order_item_id)) = '' 

SELECT order_id,order_item_id,
       count(*) AS nb_lignes 
FROM olist_order_items_dataset  
GROUP BY order_id,order_item_id 
HAVING COUNT(*) >1

ALTER TABLE olist.dbo.olist_order_items_dataset
ALTER COLUMN order_id NVARCHAR(50) NOT NULL;

ALTER TABLE olist.dbo.olist_order_items_dataset
ALTER COLUMN order_item_id TINYINT NOT NULL;

SELECT order_id,order_item_id,
       COUNT(*) 
FROM olist_order_items_dataset 
GROUP BY order_id,order_item_id 
HAVING COUNT(*) >1

ALTER TABLE olist.dbo.olist_order_items_dataset
ADD CONSTRAINT PK_order_items PRIMARY KEY (order_id, order_item_id);

-- Payments
-- Clé primaire composée de order_id et payment_sequential

SELECT COUNT(*) AS nb_null 
FROM olist_order_payments_dataset 
WHERE order_id is NULL OR LTRIM(RTRIM(order_id)) = '' 

SELECT COUNT(*) AS nb_null 
FROM olist_order_payments_dataset 
WHERE payment_sequential is NULL OR LTRIM(RTRIM(payment_sequential)) = '' 

SELECT order_id,payment_sequential,
       COUNT(*) 
FROM olist_order_payments_dataset 
GROUP BY order_id,payment_sequential 
HAVING COUNT(*) >1

ALTER TABLE olist_order_payments_dataset
ALTER COLUMN order_id NVARCHAR(50) NOT NULL;

ALTER TABLE olist_order_payments_dataset
ALTER COLUMN payment_sequential TINYINT NOT NULL;
SELECT order_id,payment_sequential, COUNT(*) from olist_order_payments_dataset group by order_id,payment_sequential having count(*) >1

ALTER TABLE olist_order_payments_dataset
ADD CONSTRAINT PK_order_payments PRIMARY KEY (order_id, payment_sequential);

-- Reviews

SELECT COUNT(*) AS nb_vides
FROM olist_order_reviews_dataset
WHERE review_id IS NULL OR LTRIM(RTRIM(review_id)) = '';

SELECT COUNT(*) AS nb_vides
FROM olist_order_reviews_dataset
WHERE order_id IS NULL OR LTRIM(RTRIM(order_id)) = '';


SELECT review_id, COUNT(*) AS nb
FROM olist.dbo.olist_order_reviews_dataset
GROUP BY review_id
HAVING COUNT(*) > 1;

SELECT review_id, order_id, COUNT(*) AS nb
FROM olist_order_reviews_dataset
GROUP BY review_id, order_id
HAVING COUNT(*) > 1;


ALTER TABLE olist.dbo.olist_order_reviews_dataset
ALTER COLUMN review_id NVARCHAR(50) NOT NULL;

ALTER TABLE olist_order_reviews_dataset
ALTER COLUMN order_id NVARCHAR(50) NOT NULL;

ALTER TABLE olist_order_reviews_dataset
ADD CONSTRAINT PK_order_reviews PRIMARY KEY (review_id, order_id);

-- Products
-- On teste quelles colonnes peuvent être clé primaire

SELECT COUNT(*) AS nb_vides
FROM olist_products_dataset
WHERE product_id IS NULL OR LTRIM(RTRIM(product_id)) = '';

SELECT product_id, COUNT(*) AS nb
FROM olist_products_dataset
GROUP BY product_id
HAVING COUNT(*) > 1;

ALTER TABLE olist_products_dataset
ALTER COLUMN product_id NVARCHAR(50) NOT NULL;

ALTER TABLE olist_products_dataset
ADD CONSTRAINT PK_products PRIMARY KEY (product_id);

-- Sellers

SELECT COUNT(*) AS nb_vides
FROM olist_sellers_dataset
WHERE seller_id IS NULL OR LTRIM(RTRIM(seller_id)) = '';

SELECT seller_id, COUNT(*) AS nb
FROM olist_sellers_dataset
GROUP BY seller_id
HAVING COUNT(*) > 1;

ALTER TABLE olist_sellers_dataset
ALTER COLUMN seller_id nvarchar(50) NOT NULL;

ALTER TABLE olist_sellers_dataset
ADD CONSTRAINT PK_sellers PRIMARY KEY (seller_id);

-- Product category

SELECT COUNT(*) AS nb_vides
FROM product_category_name_translation 
WHERE product_category_name IS NULL OR LTRIM(RTRIM(product_category_name)) = '';

SELECT product_category_name, COUNT(*) AS nb
FROM olist.dbo.product_category_name_translation
GROUP BY product_category_name
HAVING COUNT(*) > 1;

ALTER TABLE olist.dbo.product_category_name_translation
ALTER COLUMN product_category_name NVARCHAR(50) NOT NULL;

ALTER TABLE olist.dbo.product_category_name_translation
ADD CONSTRAINT PK_category_translation PRIMARY KEY (product_category_name);

-- On regarde nos clé primaire

SELECT
    tc.TABLE_NAME,
    kcu.COLUMN_NAME,
    kcu.ORDINAL_POSITION,
    tc.CONSTRAINT_NAME
FROM olist.INFORMATION_SCHEMA.TABLE_CONSTRAINTS AS tc
JOIN olist.INFORMATION_SCHEMA.KEY_COLUMN_USAGE AS kcu ON kcu.CONSTRAINT_NAME = tc.CONSTRAINT_NAME
WHERE tc.CONSTRAINT_TYPE = 'PRIMARY KEY'
ORDER BY tc.TABLE_NAME, kcu.ORDINAL_POSITION;

SELECT TOP 5 * from olist_order_reviews_dataset

-- Clé étrangère product_category_name : on vérifie que chaque catégorie de produit existe bien dans la table de traduction, qui possède la clé primaire

SELECT COUNT(*) 
FROM olist_products_dataset 
WHERE product_category_name IS NULL

SELECT COUNT(*) 
FROM olist_products_dataset 
WHERE  LTRIM(RTRIM(product_category_name)) =''

SELECT COUNT(*) AS nb_categories_absentes
FROM olist_products_dataset AS p
LEFT JOIN product_category_name_translation AS t ON p.product_category_name = t.product_category_name
WHERE p.product_category_name IS NOT NULL
  AND t.product_category_name IS NULL;

  SELECT p.*
FROM olist_products_dataset AS p
LEFT JOIN product_category_name_translation AS t ON p.product_category_name = t.product_category_name
WHERE p.product_category_name IS NOT NULL
  AND t.product_category_name IS NULL;

-- Deux catégories manquantes dans la table de traduction : on les ajoute à la main

  INSERT INTO product_category_name_translation
    (product_category_name, product_category_name_english)
VALUES
    ('pc_gamer', 'pc_gamer'),
    ('portateis_cozinha_e_preparadores_de_alimentos', 'portable_kitchen_and_food_preparers');

ALTER TABLE olist_products_dataset
ADD CONSTRAINT FK_produits_categories
FOREIGN KEY (product_category_name)
REFERENCES product_category_name_translation (product_category_name);

-- Même vérification : chaque customer_id de la table des commandes doit exister dans la table des clients

SELECT COUNT(*) AS nb_commandes_sans_client
FROM olist_orders_dataset AS o
LEFT JOIN olist_customers_dataset AS c ON o.customer_id = c.customer_id
WHERE o.customer_id IS NOT NULL
  AND c.customer_id IS NULL;

ALTER TABLE olist_orders_dataset
ADD CONSTRAINT FK_commandes_clients
FOREIGN KEY (customer_id)
REFERENCES olist_customers_dataset (customer_id);


-- Même vérification : chaque product_id de la table des articles doit exister dans la table des produits

SELECT COUNT(*) AS nb_articles_sans_produit
FROM olist_order_items_dataset AS i
LEFT JOIN olist_products_dataset AS p ON i.product_id = p.product_id
WHERE i.product_id IS NOT NULL
  AND p.product_id IS NULL;

  ALTER TABLE olist_order_items_dataset
ADD CONSTRAINT FK_articles_produits
FOREIGN KEY (product_id)
REFERENCES olist_products_dataset (product_id);


-- Même vérification : chaque seller_id de la table des articles doit exister dans la table des vendeurs

SELECT COUNT(*) AS nb_articles_sans_vendeur
FROM olist_order_items_dataset AS i
LEFT JOIN olist_sellers_dataset AS s ON i.seller_id = s.seller_id
WHERE i.seller_id IS NOT NULL
  AND s.seller_id IS NULL;

  ALTER TABLE olist_order_items_dataset
ADD CONSTRAINT FK_articles_vendeurs
FOREIGN KEY (seller_id)
REFERENCES olist_sellers_dataset (seller_id);

-- Même vérification : chaque order_id de la table des avis doit exister dans la table des commandes

SELECT COUNT(*) AS nb_avis_sans_commande
FROM olist_order_reviews_dataset AS r
LEFT JOIN olist_orders_dataset AS o ON r.order_id = o.order_id
WHERE r.order_id IS NOT NULL
  AND o.order_id IS NULL;

  ALTER TABLE olist_order_reviews_dataset
ADD CONSTRAINT FK_avis_commandes
FOREIGN KEY (order_id)
REFERENCES olist_orders_dataset (order_id);

-- Même vérification : chaque order_id de la table des paiements doit exister dans la table des commandes

SELECT COUNT(*) AS nb_paiements_sans_commande
FROM olist_order_payments_dataset AS pa
LEFT JOIN olist_orders_dataset AS o ON pa.order_id = o.order_id
WHERE pa.order_id IS NOT NULL
  AND o.order_id IS NULL;

  ALTER TABLE olist_order_payments_dataset
ADD CONSTRAINT FK_paiements_commandes
FOREIGN KEY (order_id)
REFERENCES olist_orders_dataset (order_id);

-- Même vérification : chaque order_id de la table des articles doit exister dans la table des commandes

SELECT COUNT(*) AS nb_articles_sans_commande
FROM olist_order_items_dataset AS i
LEFT JOIN olist_orders_dataset AS o ON i.order_id = o.order_id
WHERE i.order_id IS NOT NULL
  AND o.order_id IS NULL;

  ALTER TABLE olist_order_items_dataset
ADD CONSTRAINT FK_articles_commandes
FOREIGN KEY (order_id)
REFERENCES olist_orders_dataset (order_id);


-- On test si tout les order_id sont dans les order_id de paiment

SELECT COUNT(*) AS nb_commandes_sans_paiement
FROM olist_orders_dataset AS o
LEFT JOIN olist_order_payments_dataset AS pa ON o.order_id = pa.order_id
WHERE pa.order_id IS NULL;

-- Commandes sans aucun article, par statut
SELECT o.order_status AS status
FROM olist_orders_dataset AS o
LEFT JOIN olist_order_payments_dataset AS pa ON o.order_id = pa.order_id
WHERE pa.order_id IS NULL;

SELECT o.* 
FROM olist_orders_dataset AS o
LEFT JOIN olist_order_payments_dataset AS pa ON o.order_id = pa.order_id
WHERE pa.order_id IS NULL;

-- Commandes sans aucun article, par statut

SELECT COUNT(*) AS nb_commandes_sans_article,o.order_status
FROM olist_orders_dataset AS o
LEFT JOIN olist_order_items_dataset AS i ON o.order_id = i.order_id
WHERE i.order_id IS NULL
group by o.order_status

-- Commandes au statut created sans article, on regarde si elles ont quand même un paiement

SELECT 
    o.order_id,
    o.order_status,
    COUNT(p.order_id) AS nb_paiements
FROM olist_orders_dataset AS o
LEFT JOIN olist_order_items_dataset AS i ON o.order_id = i.order_id
LEFT JOIN olist_order_payments_dataset AS p ON o.order_id = p.order_id
WHERE i.order_id IS NULL
  AND o.order_status = 'created'
GROUP BY o.order_id, o.order_status;

-- Commandes expédiées ou facturées sans article, cas anormaux à documenter ».

SELECT o.order_id, o.order_status
FROM olist_orders_dataset AS o
LEFT JOIN olist_order_items_dataset AS i ON o.order_id = i.order_id
WHERE i.order_id IS NULL
  AND o.order_status IN ('shipped', 'invoiced');

 -- Dates incohérentes dans la table des commandes : on vérifie l'ordre achat → approbation → remise au transporteur → livraison

SELECT
    SUM(CASE WHEN order_approved_at < order_purchase_timestamp THEN 1 ELSE 0 END) AS approbation_avant_achat,
    SUM(CASE WHEN order_delivered_carrier_date < order_approved_at THEN 1 ELSE 0 END) AS transporteur_avant_approbation,
    SUM(CASE WHEN order_delivered_customer_date < order_delivered_carrier_date THEN 1 ELSE 0 END) AS livraison_avant_transporteur,
    SUM(CASE WHEN order_delivered_customer_date < order_purchase_timestamp THEN 1 ELSE 0 END) AS livraison_avant_achat
FROM olist_orders_dataset;


