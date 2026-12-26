--On regarde la dernière date enregistrée

SELECT max(order_purchase_timestamp)
from olist_orders_dataset

--CA par mois 2018

SELECT ROUND(SUM(t.price + freight_value),2) AS CA,
       MONTH(o.order_purchase_timestamp) AS mois
FROM olist_order_items_dataset AS t 
JOIN olist_orders_dataset AS o ON o.order_id = t.order_id
WHERE o.order_status = 'delivered' 
       AND YEAR(o.order_purchase_timestamp) = 2018 
       AND MONTH(o.order_purchase_timestamp) < 9 -- filtre sur les commandes livrées et avant septembre, car aucune commande livrée à partir de septembre 2018
GROUP BY MONTH(o.order_purchase_timestamp)
ORDER BY MONTH(o.order_purchase_timestamp)

--CA par mois, comparaison et évolution 2017 et 2018

WITH CA_mois as (SELECT MONTH(o.order_purchase_timestamp) AS mois,
                        ROUND(SUM(CASE WHEN YEAR(o.order_purchase_timestamp) = 2017 and MONTH(o.order_purchase_timestamp) < 9 THEN t.price + freight_value ELSE 0 END),2) AS CA_2017,
                        ROUND(SUM(CASE WHEN YEAR(o.order_purchase_timestamp) = 2018 and MONTH(o.order_purchase_timestamp) < 9 THEN t.price + freight_value ELSE 0 END),2) AS CA_2018
                 FROM olist_order_items_dataset AS t 
                 JOIN olist_orders_dataset AS o ON o.order_id = t.order_id
                 WHERE o.order_status = 'delivered' and MONTH(o.order_purchase_timestamp) <9 --commandes livrées, avant septembre
                 GROUP BY MONTH(o.order_purchase_timestamp)
)
SELECT mois, 
      CA_2017,
      CA_2018,
      ROUND(100.0*(CA_2018-CA_2017)/CA_2017,2) AS evolution
FROM CA_mois
ORDER BY mois

-- Une ligne par mois, avec le chiffre d'affaires de 2017, celui de 2018, et l'évolution.

-- Panier moyen par mois
WITH panier_commande AS (
    SELECT
        t.order_id,
        YEAR(o.order_purchase_timestamp) AS annee,
        MONTH(o.order_purchase_timestamp) AS mois,
        SUM(t.price + t.freight_value) AS panier_somme
    FROM olist_order_items_dataset AS t
    JOIN olist_orders_dataset AS o
        ON o.order_id = t.order_id
    WHERE o.order_status = 'delivered'-- on prend que les commandes livrées
      AND YEAR(o.order_purchase_timestamp) IN (2017, 2018) -- on va comparer le panier moyen entre 2017 et 2018 donc on filtre sur ces 2 années
      AND MONTH(o.order_purchase_timestamp) < 9 -- commandes livrées, avant septembre
    GROUP BY t.order_id, YEAR(o.order_purchase_timestamp), MONTH(o.order_purchase_timestamp)
)
SELECT
    mois,
    ROUND(AVG(CASE WHEN annee = 2017 THEN panier_somme END), 2) AS panier_moyen_2017,
    ROUND(AVG(CASE WHEN annee = 2018 THEN panier_somme END), 2) AS panier_moyen_2018,
    ROUND(100.0 * (AVG(CASE WHEN annee = 2018 THEN panier_somme END) - AVG(CASE WHEN annee = 2017 THEN panier_somme END)) / AVG(CASE WHEN annee = 2017 THEN panier_somme END), 2) AS evolution
FROM panier_commande
GROUP BY mois
ORDER BY mois;

--une ligne par mois, avec les deux paniers et l'évolution.


--Top 10 des catégories par chiffre d'affaires en 2018, commandes livrées, janvier à août.
SELECT TOP 10 tr.product_category_name_english, 
       ROUND(SUM(t.price + t.freight_value),2) AS CA_2018 
FROM olist_order_items_dataset AS t
JOIN olist_orders_dataset AS o ON o.order_id = t.order_id
JOIN olist_products_dataset AS p on p.product_id = t.product_id
LEFT JOIN product_category_name_translation AS tr ON tr.product_category_name = p.product_category_name -- Je joins la table de traduction pour avoir les noms en anglais. Je la mets en left join, comme ça les produits sans catégorie ne disparaissent pas. 
WHERE o.order_status = 'delivered' 
      AND YEAR(o.order_purchase_timestamp) = 2018  
      AND MONTH(o.order_purchase_timestamp) < 9 -- on ne compte que les ventes abouties. En 2018 et mois complet donc de janvier à août parce que septembre 2018 n'a aucune commande livrée, et octobre est incomplet.
GROUP BY tr.product_category_name_english
ORDER BY CA_2018 DESC 

--prix moyen, poids moyen et nombre d'articles par catégorie pour l'année 2018 , commandes livrées, janvier à août. (le prix moyen est sans les frais de port, contrairement au chiffre d'affaires.)

SELECT  tr.product_category_name_english,
        ROUND(AVG(t.price),2) AS prix_moyen,
        AVG(p.product_weight_g) AS poids_moyen,
        COUNT(*) AS nb_articles
from olist_order_items_dataset AS t
JOIN olist_orders_dataset AS o ON o.order_id = t.order_id
JOIN olist_products_dataset AS p ON p.product_id = t.product_id
LEFT JOIN product_category_name_translation AS tr ON tr.product_category_name = p.product_category_name --Je joins la table de traduction pour avoir les noms en anglais. Je la mets en left join, comme ça les produits sans catégorie ne disparaissent pas.
WHERE o.order_status = 'delivered' 
      AND YEAR(o.order_purchase_timestamp) = 2018
      AND MONTH(o.order_purchase_timestamp) < 9
GROUP BY tr.product_category_name_english -- on ne compte que les ventes abouties. En 2018 et mois complet donc de janvier à août parce que septembre 2018 n'a aucune commande livrée, et octobre est incomplet.
ORDER BY prix_moyen DESC

-- les moyennes sont fragiles sur les catégories qui ont très peu d'articles, comme pc gamer avec quatre articles. 

-- Date de livraison réelle vs estimée
-- On regarde s'il y a des dates nulles pour les dates de livraison réelles et estimées

SELECT COUNT(*) AS nb_dates_vides
FROM olist_orders_dataset
WHERE order_status = 'delivered'
  AND YEAR(order_purchase_timestamp) = 2018
  AND MONTH(order_purchase_timestamp) < 9
  AND (order_delivered_customer_date IS NULL OR order_estimated_delivery_date IS NULL);

  
SELECT *
FROM olist_orders_dataset
WHERE order_status = 'delivered'
  AND YEAR(order_purchase_timestamp) = 2018
  AND MONTH(order_purchase_timestamp) < 9
  AND (order_delivered_customer_date IS NULL OR order_estimated_delivery_date IS NULL);

-- Six commandes livrées sans date de livraison, exclues de l'analyse.
-- CTE avec les dates estimées, les dates de livraison réelles, et la différence en jours entre les deux
WITH retard_livraison as (SELECT order_id,
                                 order_delivered_customer_date,
                                 order_estimated_delivery_date,
                                 DATEDIFF(DAY,order_estimated_delivery_date,order_delivered_customer_date) AS nb_jours_retard -- nb_jours_retard positif veut dire qu'il y a tant de jours de retard, négatif qu'il y a de l'avance
                           FROM olist_orders_dataset 
                           WHERE order_status = 'delivered' 
                           AND YEAR(order_purchase_timestamp) = 2018 
                           AND MONTH(order_purchase_timestamp) < 9 -- on ne compte que les ventes abouties. En 2018 et mois complet donc de janvier à août parce que septembre 2018 n'a aucune commande livrée, et octobre est incomplet.
                           AND (order_delivered_customer_date IS NOT NULL AND order_estimated_delivery_date IS NOT NULL)) -- on retire toutes les dates nulles pour éviter de fausser le résultat


SELECT CAST(ROUND(100.0 * AVG(CASE WHEN nb_jours_retard > 0 THEN 1.0 ELSE 0.0 END), 2) AS DECIMAL(5,2)) AS pourcentage_retard,-- 3 colonnes qui vont représenter la part en pourcentage selon si c'est en retard, en avance, ou livré le jour même.
       CAST(ROUND(100.0 * AVG(CASE WHEN nb_jours_retard < 0 THEN 1.0 ELSE 0.0 END), 2) AS DECIMAL(5,2)) AS pourcentage_avance,
       CAST(ROUND(100.0 * AVG(CASE WHEN nb_jours_retard = 0 THEN 1.0 ELSE 0.0 END), 2) AS DECIMAL(5,2)) AS pourcentage_jour_meme
FROM retard_livraison

--note moyenne des avis selon le délai

WITH avis_commande AS ( SELECT order_id, 
                               AVG(CAST(review_score AS DECIMAL(4,2))) AS note_moyenne 
                        FROM olist_order_reviews_dataset 
                        GROUP BY order_id), -- première CTE pour avoir la note moyenne par commande

avis_cate as ( SELECT a.order_id, 
                      a.note_moyenne, 
                      CASE WHEN DATEDIFF(DAY,o.order_estimated_delivery_date,o.order_delivered_customer_date) >0 THEN 'retard' 
                      WHEN DATEDIFF(DAY,o.order_estimated_delivery_date,o.order_delivered_customer_date) <0 THEN 'avance'
                      ELSE 'jour_meme' END AS Statut_livraison
               FROM avis_commande AS a
               JOIN olist_orders_dataset AS o ON o.order_id = a.order_id
               WHERE o.order_status = 'delivered' 
               AND YEAR(o.order_purchase_timestamp) = 2018
               AND MONTH(o.order_purchase_timestamp) < 9 --on ne compte que les ventes abouties. En 2018 et mois complet donc de janvier à août parce que septembre 2018 n'a aucune commande livrée, et octobre est incomplet.
               AND (o.order_delivered_customer_date IS NOT NULL AND order_estimated_delivery_date IS NOT NULL)) --on retire tous les dates nulles pour éviter de fausser le résultat

SELECT CAST(ROUND(AVG(note_moyenne), 2) AS DECIMAL(4,2)) AS note_moyenne_statut,
       Statut_livraison,
       COUNT(*) as nb_commandes
FROM avis_cate
GROUP BY Statut_livraison
--Note moyenne et nombre de commandes par statut de livraison : en retard, en avance, jour même. 

--Nombre de clients qui reviennent , pour cela on se base sur customer_unique_id car le customer_id change pour chaque commande malgré le fait que ce soit le le même client
--on fait une CTE afin de garder les customers qui ont au moins 2 commandes puis on fait un COUNT(*) pour avoir le nombre total de lignes donc le nombre de clients qui reviennent
WITH clients_commandes AS (
    -- nombre de commandes livrées par client, sur toute la période, sans filtre d'année
    SELECT
        c.customer_unique_id,
        COUNT(*) AS nb_commandes
    FROM olist_orders_dataset o
    JOIN olist_customers_dataset c ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
)
SELECT
    SUM(CASE WHEN nb_commandes = 1 THEN 1 ELSE 0 END) AS clients_une_commande,
    SUM(CASE WHEN nb_commandes > 1 THEN 1 ELSE 0 END) AS clients_recurrents,
    COUNT(*) AS total_clients
FROM clients_commandes;

-- taux de réachat
WITH clients_commandes AS (
    -- nombre de commandes livrées par client, sur toute la période, sans filtre d'année
    SELECT
        c.customer_unique_id,
        COUNT(*) AS nb_commandes,
        FORMAT(MIN(o.order_purchase_timestamp),'yyyy-MM') AS date_premiere_commande -- date de la première commande de chaque client, pour savoir dans quel mois il entre dans sa cohorte 
    FROM olist_orders_dataset o
    JOIN olist_customers_dataset c ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
)

SELECT date_premiere_commande AS mois_cohorte,
       COUNT(*) as nb_clients, 
       SUM(CASE WHEN nb_commandes >1 THEN 1 ELSE 0 END) AS nb_clients_recurrents,-- permet de compter le nombre de clients qui ont commandé au minimum une deuxième fois
       SUM(CASE WHEN nb_commandes =1 THEN 1 ELSE 0 END) AS nb_clients_une_commande,  -- permet de compter le nombre de clients qui ont commandé une fois au maximum
       CAST(ROUND(100.0*AVG(CASE WHEN nb_commandes >1 THEN 1.0 ELSE 0.0 END),2) AS DECIMAL(5,2)) AS taux_reachat -- taux de reachat = nombre de clients récurrents / nombre total de clients
FROM clients_commandes
GROUP BY date_premiere_commande
ORDER BY date_premiere_commande

-- Nombre de paiements par mode, commandes livrées de janvier à août 2018
SELECT
    p.payment_type,
    COUNT(*) AS nb_paiements,
    CAST(100.0 * COUNT(*) / SUM(COUNT(*)) OVER () AS DECIMAL(5,2)) AS part_pct -- SUM(COUNT(*)) OVER () : total de tous les modes, pour calculer la part de chacun
FROM olist_order_payments_dataset p
INNER JOIN olist_orders_dataset o ON o.order_id = p.order_id
WHERE o.order_status = 'delivered'
  AND YEAR(o.order_purchase_timestamp) = 2018
  AND MONTH(o.order_purchase_timestamp) < 9
GROUP BY p.payment_type
ORDER BY nb_paiements DESC;
-- Paiements par carte de crédit, répartition par nombre de mensualités 
-- On compte des paiements, pas des commandes
-- Nombre de paiements par carte de crédit selon les mensualités, commandes livrées de janvier à août 2018
SELECT
    p.payment_installments,
    COUNT(*) AS nb_paiements,
    CAST(100.0 * COUNT(*) / SUM(COUNT(*)) OVER () AS DECIMAL(5,2)) AS part_pct -- SUM(COUNT(*)) OVER () : total de tous les paiements par carte, pour calculer la part de chaque nombre de mensualités
FROM olist_order_payments_dataset p
INNER JOIN olist_orders_dataset o ON o.order_id = p.order_id
WHERE o.order_status = 'delivered'
  AND YEAR(o.order_purchase_timestamp) = 2018
  AND MONTH(o.order_purchase_timestamp) < 9
  AND p.payment_type = 'credit_card'
GROUP BY p.payment_installments
ORDER BY nb_paiements DESC;

-- Part de chaque mode dans le montant payé
-- Part de chaque mode de paiement dans le montant payé, commandes livrées de janvier à août 2018
SELECT
    p.payment_type,
    ROUND(SUM(p.payment_value), 2) AS ca,
    CAST(100.0 * SUM(p.payment_value) / SUM(SUM(p.payment_value)) OVER () AS DECIMAL(5,2)) AS part_pct -- SUM(SUM(payment_value)) OVER () : total de tous les modes, pour calculer la part de chacun dans le montant payé
FROM olist_order_payments_dataset p
JOIN olist_orders_dataset o ON o.order_id = p.order_id
WHERE o.order_status = 'delivered'
  AND YEAR(o.order_purchase_timestamp) = 2018
  AND MONTH(o.order_purchase_timestamp) < 9
GROUP BY p.payment_type
ORDER BY ca DESC;
--DOUBLONS DE GEOLOCALISATION
SELECT COUNT(*),
       COUNT(DISTINCT geolocation_zip_code_prefix)
FROM olist_geolocation_dataset

--CA PAR VENDEUR TOP 10

SELECT TOP 10 t.seller_id,
       ROUND(SUM(t.price + t.freight_value),2) AS CA
FROM olist_order_items_dataset AS t
JOIN olist_orders_dataset AS o ON t.order_id = o.order_id
WHERE o.order_status = 'delivered' 
       AND YEAR(o.order_purchase_timestamp) = 2018 
       AND MONTH (o.order_purchase_timestamp) < 9
GROUP BY t.seller_id
ORDER BY CA DESC

--CA par vendeur TOP 10, nb commande livrés et délai moyen d'expédition

-- Dix premiers vendeurs par CA, commandes livrées de janvier à août 2018, délai moyen entre achat et remise au transporteur
SELECT TOP 10
    t.seller_id,
    COUNT(DISTINCT t.order_id) AS nb_commandes,
    ROUND(SUM(t.price + t.freight_value), 2) AS CA,
    CAST(ROUND(AVG(CAST(DATEDIFF(DAY, o.order_purchase_timestamp, o.order_delivered_carrier_date) AS DECIMAL(10,2))), 2) AS DECIMAL(10,2)) AS delai_expedition_moyen_jours
FROM olist_order_items_dataset t
JOIN olist_orders_dataset o ON o.order_id = t.order_id
WHERE o.order_status = 'delivered'
  AND YEAR(o.order_purchase_timestamp) = 2018
  AND MONTH(o.order_purchase_timestamp) < 9
  AND o.order_delivered_carrier_date IS NOT NULL
GROUP BY t.seller_id
ORDER BY ca DESC;
--on remarque qu'un vendeur a un délai d'expédition moyen de 14 jours, on regarde donc si beaucoup de ses commandes dépassent 10 jours, ou seulement quelques-unes.

SELECT COUNT(DISTINCT o.order_id) AS nb_commandes_plus_de_10_jours
FROM olist_order_items_dataset AS t
JOIN olist_orders_dataset AS o ON t.order_id = o.order_id
WHERE o.order_status = 'delivered'
  AND YEAR(o.order_purchase_timestamp) = 2018
  AND MONTH(o.order_purchase_timestamp) < 9
  AND o.order_delivered_carrier_date IS NOT NULL
  AND t.seller_id = '7c67e1448b00f6e969d365cea6b010ab'
  AND DATEDIFF(DAY, o.order_purchase_timestamp, o.order_delivered_carrier_date) > 10;