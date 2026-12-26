# Analyse des ventes Olist (SQL Server)

Projet SQL sur le jeu de données public Olist : environ 100 000 commandes de e-commerce brésilien, de 2016 à 2018.

## Objectif

Répondre à des questions métier : évolution du chiffre d'affaires, délais de livraison et satisfaction client, réachat, modes de paiement.

## Données

Neuf fichiers CSV importés dans la base `olist` de SQL Server.

| Table | Lignes | Clé primaire |
|---|---|---|
| olist_customers_dataset | 99 441 | customer_id |
| olist_geolocation_dataset | 1 000 163 | aucune |
| olist_orders_dataset | 99 441 | order_id |
| olist_order_items_dataset | 112 650 | (order_id, order_item_id) |
| olist_order_payments_dataset | 103 886 | (order_id, payment_sequential) |
| olist_order_reviews_dataset | 99 224 | (review_id, order_id) |
| olist_products_dataset | 32 951 | product_id |
| olist_sellers_dataset | 3 095 | seller_id |
| product_category_name_translation | 71 | product_category_name |

## Clés étrangères

- commandes → clients (`customer_id`)
- articles → commandes (`order_id`)
- articles → produits (`product_id`)
- articles → vendeurs (`seller_id`)
- paiements → commandes (`order_id`)
- avis → commandes (`order_id`)
- produits → catégories (`product_category_name`)

## Décisions de nettoyage

- Import en texte, puis conversion des colonnes vers des types adaptés, après contrôle des valeurs invalides.
- Codes postaux en texte (`nvarchar`) pour conserver les zéros initiaux.
- Dimensions des produits en `INT` : certaines valeurs dépassent 255.
- Avis : `review_id` seul n'est pas unique, car un même avis peut être rattaché à plusieurs commandes. La clé est donc composée.
- 610 produits n'ont pas de catégorie. Ils sont conservés, avec une catégorie `NULL`.
- Deux catégories présentes dans les produits étaient absentes de la table de traduction : `pc_gamer` et `portateis_cozinha_e_preparadores_de_alimentos`. Elles ont été ajoutées à la main, avec une traduction anglaise.
- Géolocalisation : 1 000 163 lignes pour 19 015 codes postaux, soit environ 53 points par code. Pas de clé primaire, car un même code postal a plusieurs points GPS. Pas de nettoyage : aucune analyse n'utilise cette table, et les doublons ne gênent donc rien ici.
- Chiffre d'affaires : calculé à partir des prix dans la table des articles (prix plus frais de port), et non à partir des paiements. Les paiements servent à l'analyse des modes de paiement. Les deux totaux ne sont pas identiques : un écart est attendu (arrondis, bons de réduction, mensualités).
- Périmètre des analyses de ventes : les commandes sans article sont exclues, et le filtre est fait sur le statut `delivered` pour les indicateurs de chiffre d'affaires.

## Choix d'analyse

- Date du chiffre d'affaires : date d'achat (`order_purchase_timestamp`), et non la date d'approbation. L'approbation peut arriver plus tard, par exemple avec un paiement différé, et décaler la commande d'un mois à l'autre.
- Panier moyen : le total de chaque commande (prix plus frais de port) est calculé d'abord, puis moyenné par mois. Moyenner les lignes d'articles compterait une commande autant de fois qu'elle a d'articles.
- Évolution d'une année à l'autre : comparaison de 2017 et 2018, sur les mêmes mois, de janvier à août. Septembre 2018 n'a aucune commande livrée : sa comparaison donnerait une baisse de 100 % artificielle, donc il est exclu. Évolution en % : (CA 2018 − CA 2017) / CA 2017 × 100. La dernière commande du jeu de données date du 17 octobre 2018 (résultat de `SELECT MAX(order_purchase_timestamp)`). Octobre 2018 est donc coupé en cours de mois, et il est exclu de la comparaison. Le début de la période reste à confirmer avec le `MIN` sur la même colonne.

## Anomalies relevées

- 610 produits sans catégorie. Conservés, avec une catégorie `NULL`.
- 775 commandes sans aucun article :
  - 603 au statut `unavailable`, 164 `cancelled` : cas attendus, la commande n'a jamais abouti côté vente.
  - 5 au statut `created` : des commandes enregistrées sans article, qui ont pourtant au moins un paiement enregistré. La cause est inconnue.
  - 1 au statut `shipped` et 2 au statut `invoiced` : une commande expédiée ou facturée sans aucun article n'a pas de sens. Identifiants : `a68ce1686d536ca72bd2dadc4b8671e5` (`shipped`), `2ce9683175cdab7d1c95bcbb3e36f478` et `e04f1da1f48bf2bbffcf57b9824f76e1` (`invoiced`).
- 1 commande livrée sans aucun paiement (`order_id` : `bfbd0f9bdef84302105ad712db648a6c`). Elle a des articles, donc elle compte dans le chiffre d'affaires, calculé sur les articles, mais pas dans le montant payé, calculé sur les paiements.
- Dates incohérentes dans la table des commandes :
  - 0 commande approuvée avant son achat, et 0 livrée avant son achat.
  - 1 300 commandes remises au transporteur avant leur approbation, probablement des paiements différés (boleto).
  - 23 commandes livrées au client avant leur remise au transporteur, probablement des erreurs de saisie.

Toutes ces anomalies sont conservées et documentées, sans correction.

## Contrôles qualité

- Comptes de lignes par table, comparés aux fichiers source.
- Valeurs vides et doublons sur chaque clé primaire.
- Lignes orphelines pour chaque clé étrangère, dans le sens enfant → parent.
- Commandes sans paiement, et commandes sans article.
- Cohérence des dates de la table des commandes, dans l'ordre achat → approbation → remise au transporteur → livraison.

## Reproduire le projet

1. Importer chaque CSV avec l'assistant « Importer un fichier plat » de SSMS, dans la base `olist`, colonnes en texte et valeurs nulles autorisées.
2. Exécuter `sql/01_schema.sql` pour les conversions de types et les clés.
3. Lancer les requêtes d'analyse dans `sql/`.

Les réglages d'import et les problèmes rencontrés sont détaillés dans [docs/import.md](docs/import.md).

## Analyses

- [x] Chiffre d'affaires et évolution par mois, 2017 et 2018, commandes livrées, prix plus frais de port, janvier à août (valeurs copiées depuis SSMS). Évolution (%) = (CA 2018 − CA 2017) / CA 2017 × 100.

  | Mois | CA 2017 (R$) | CA 2018 (R$) | Évolution (%) |
  |---|---|---|---|
  | Janvier | 127 482,37 | 1 077 887,46 | +745,52 |
  | Février | 271 239,32 | 966 168,41 | +256,21 |
  | Mars | 414 330,95 | 1 120 598,24 | +170,46 |
  | Avril | 390 812,40 | 1 132 878,93 | +189,88 |
  | Mai | 566 851,40 | 1 128 774,52 | +99,13 |
  | Juin | 490 050,37 | 1 011 978,29 | +106,50 |
  | Juillet | 566 299,08 | 1 027 807,28 | +81,50 |
  | Août | 645 832,36 | 985 491,64 | +52,59 |

  - Les mois les plus faibles sont février (966 168 R$), puis août (985 492 R$).
  - Les mois les plus forts sont avril (1 132 879 R$), mars (1 120 598 R$) et mai (1 128 775 R$).
  - Septembre 2018 n'apparaît pas : aucune commande livrée ce mois-là dans les données. À vérifier avec le nombre de commandes par statut.
  - Octobre 2018 est exclu, car la dernière commande date du 17 octobre.
  - Hypothèse non vérifiée : février est un mois plus court, ce qui pourrait expliquer le creux.
  - Le chiffre d'affaires 2018 est supérieur à celui de 2017 chaque mois de janvier à août. L'écart se réduit au fil de l'année : +745,52 % en janvier, +52,59 % en août.
  - En 2018, les mois restent entre 966 000 et 1 133 000 R$. En 2017, le chiffre d'affaires monte de 127 000 R$ en janvier à 646 000 R$ en août.
  - Hypothèse non vérifiée : les hausses sont très fortes parce que la base de 2017 est petite. Cette croissance correspondrait à l'arrivée de nouveaux clients, visible dans le tableau des cohortes, et aux débuts de l'activité de la plateforme. Le jeu de données ne donne pas la date de création de l'entreprise, donc on ne peut pas le confirmer.
- [x] Panier moyen par mois et évolution 2017/2018, commandes livrées, janvier à août, en reais.

  | Mois | Panier 2017 (R$) | Panier 2018 (R$) | Évolution (%) |
  |---|---|---|---|
  | Janvier | 169,98 | 152,48 | -10,29 |
  | Février | 164,09 | 147,39 | -10,17 |
  | Mars | 162,74 | 160,02 | -1,67 |
  | Avril | 169,70 | 166,65 | -1,80 |
  | Mai | 159,86 | 167,25 | +4,63 |
  | Juin | 156,32 | 165,93 | +6,15 |
  | Juillet | 146,25 | 166,88 | +14,10 |
  | Août | 154,03 | 155,17 | +0,74 |

  - Le panier moyen de 2018 est plus bas que celui de 2017 de janvier à avril, puis plus haut de mai à juillet. Août est presque stable.
  - Pas de tendance nette sur l'année : la plus forte baisse est en janvier (-10,29 %), la plus forte hausse en juillet (+14,10 %).
  - Le panier moyen est calculé par commande (prix plus frais de port), puis moyenné par mois.
  - Hypothèse non vérifiée : sur les mois où le panier baisse, le nombre de commandes a pu augmenter plus vite que le chiffre d'affaires. À vérifier en comptant les commandes et les articles par commande, par mois.
- [x] Top 10 des catégories par chiffre d'affaires, 2018, janvier à août, commandes livrées (valeurs copiées depuis SSMS) :

  | Rang | Catégorie | CA 2018 (R$) |
  |---|---|---|
  | 1 | health_beauty | 866 810 |
  | 2 | watches_gifts | 749 738 |
  | 3 | bed_bath_table | 643 653 |
  | 4 | sports_leisure | 604 394 |
  | 5 | computers_accessories | 583 989 |
  | 6 | housewares | 481 661 |
  | 7 | furniture_decor | 470 024 |
  | 8 | auto | 399 005 |
  | 9 | baby | 291 738 |
  | 10 | cool_stuff | 260 160 |

  - Constat : health_beauty est en tête, devant watches_gifts et bed_bath_table. C'est la catégorie qui rapporte le plus, pas celle qui se vend le plus en nombre d'articles.
  - Hypothèse non vérifiée : health_beauty se vend toute l'année. À vérifier mois par mois.
  - Les 610 produits sans catégorie sont gardés dans la base. Ils n'apparaissent pas dans le top 10.
- [x] Prix moyen et poids moyen par catégorie, 2018, janvier à août, commandes livrées. Prix par article, poids en grammes, nombre d'articles vendus.

  | Catégorie | Prix moyen (R$) | Poids moyen (g) | Articles |
  |---|---|---|---|
  | computers | 866,71 | 11 342 | 72 |
  | small_appliances_home_oven_and_coffee | 655,07 | 5 128 | 70 |
  | home_appliances_2 | 587,18 | 8 896 | 148 |
  | agro_industry_and_commerce | 285,43 | 3 703 | 145 |
  | portable_kitchen_and_food_preparers | 280,97 | 2 996 | 14 |
  | fixed_telephony | 270,05 | 713 | 100 |
  | musical_instruments | 269,28 | 3 109 | 393 |
  | small_appliances | 246,88 | 2 032 | 348 |
  | construction_tools_safety | 216,27 | 789 | 143 |
  | pc_gamer | 196,75 | 1 197 | 4 |
  | la_cuisine | 195,25 | 4 787 | 4 |
  | watches_gifts | 189,60 | 552 | 3 628 |
  | furniture_bedroom | 174,41 | 9 939 | 62 |
  | kitchen_dining_laundry_garden_furniture | 174,26 | 9 250 | 155 |
  | audio | 169,03 | 1 276 | 195 |
  | music | 165,78 | 2 157 | 27 |
  | office_furniture | 161,58 | 11 477 | 870 |
  | air_conditioning | 159,39 | 4 374 | 155 |
  | cool_stuff | 157,39 | 2 598 | 1 447 |
  | construction_tools_construction | 156,15 | 2 731 | 787 |
  | consoles_games | 152,98 | 385 | 402 |
  | costruction_tools_tools | 145,88 | 1 211 | 81 |
  | baby | 144,78 | 3 311 | 1 731 |
  | furniture_living_room | 140,03 | 7 915 | 239 |
  | home_confort | 134,66 | 3 090 | 154 |
  | auto | 133,06 | 2 200 | 2 580 |
  | luggage_accessories | 130,62 | 4 264 | 487 |
  | industry_commerce_and_business | 129,88 | 6 993 | 227 |
  | health_beauty | 129,38 | 945 | 5 841 |
  | home_construction | 127,02 | 2 854 | 454 |
  | construction_tools_lights | 126,87 | 3 032 | 283 |
  | fashion_shoes | 118,53 | 1 192 | 70 |
  | sports_leisure | 116,58 | 1 597 | 4 436 |
  | toys | 115,63 | 1 916 | 1 454 |
  | garden_tools | 114,76 | 2 611 | 1 849 |
  | signaling_and_security | 111,54 | 3 828 | 153 |
  | pet_shop | 110,69 | 2 867 | 1 146 |
  | perfumery | 108,58 | 475 | 1 606 |
  | home_appliances | 107,44 | 1 752 | 519 |
  | computers_accessories | 107,37 | 898 | 4 622 |
  | sans catégorie (NULL) | 106,96 | 1 242 | 660 |
  | costruction_tools_garden | 104,90 | 2 658 | 156 |
  | housewares | 98,72 | 3 425 | 3 969 |
  | cine_photo | 96,44 | 669 | 62 |
  | furniture_decor | 94,21 | 2 751 | 4 051 |
  | furniture_mattress_and_upholstery | 93,43 | 3 313 | 19 |
  | bed_bath_table | 91,63 | 1 954 | 5 810 |
  | art | 88,95 | 1 404 | 165 |
  | fashion_male_clothing | 88,53 | 670 | 26 |
  | stationery | 88,15 | 2 318 | 1 501 |
  | books_general_interest | 87,20 | 613 | 308 |
  | party_supplies | 81,93 | 2 146 | 32 |
  | books_imported | 80,72 | 575 | 43 |
  | fashion_bags_accessories | 80,18 | 415 | 868 |
  | telephony | 75,94 | 266 | 2 293 |
  | arts_and_craftmanship | 75,55 | 1 428 | 22 |
  | fashion_sport | 73,90 | 200 | 5 |
  | market_place | 70,71 | 929 | 107 |
  | christmas_supplies | 66,41 | 2 156 | 89 |
  | cds_dvds_musicals | 65,00 | 550 | 1 |
  | drinks | 60,51 | 930 | 279 |
  | books_technical | 59,09 | 928 | 219 |
  | tablets_printing_image | 57,63 | 304 | 22 |
  | fashion_underwear_beach | 57,36 | 222 | 42 |
  | fashion_childrens_clothes | 56,66 | 166 | 3 |
  | electronics | 54,29 | 687 | 1 837 |
  | food | 53,57 | 451 | 379 |
  | food_drink | 52,80 | 1 356 | 145 |
  | dvds_blu_ray | 45,31 | 619 | 25 |
  | fashio_female_clothing | 38,54 | 434 | 16 |
  | diapers_and_hygiene | 37,94 | 702 | 34 |
  | flowers | 33,58 | 1 994 | 25 |
  | home_comfort_2 | 15,11 | 672 | 10 |

  - Les catégories les plus chères sont l'informatique et l'électroménager. Les moins chères sont des produits du quotidien : fleurs, nourriture, boissons, hygiène.
  - Plusieurs moyennes reposent sur très peu d'articles : cds_dvds_musicals (1), fashion_childrens_clothes (3), pc_gamer (4), la_cuisine (4), fashion_sport (5), home_comfort_2 (10). Elles ne sont pas fiables pour une comparaison.
  - computers, la catégorie la plus chère, ne compte que 72 articles. Sa moyenne est à prendre avec prudence.
  - Les produits sans catégorie (660 articles, 106,96 R$ en moyenne) apparaissent dans la liste complète, mais pas dans le top 10. Le classement du top 10 n'est donc pas faussé.

- [x] Délai de livraison et note des avis, 2018, janvier à août, commandes livrées.
  - Écart en jours par commande : `DATEDIFF(DAY, date de livraison estimée, date de livraison au client)`. Un écart positif veut dire livré en retard, un écart négatif livré en avance.
  - Filtre : commandes livrées, achetées en 2018, de janvier à août.
  - Six commandes livrées n'ont pas de date de livraison au client. Elles sont exclues, car leur écart ne peut pas être calculé.
  - Part des commandes, sur janvier à août 2018 : 7,73 % livrées en retard, 90,63 % livrées en avance, 1,64 % livrées le jour même. Le total fait 100 %.
  - Sur plus de 50 000 commandes livrées de janvier à août, la date promise est respectée dans plus de 92 % des cas (en avance ou le jour même). Les retards représentent 7,73 %.
  - La date promise est estimée par Olist. Plus elle est large, plus il est facile d'arriver en avance, donc ce chiffre ne suffit pas à lui seul à juger la qualité des livraisons.
  - Pour la note des avis, je calcule d'abord une note moyenne par commande, car une commande peut avoir plusieurs avis. Sur les 52 462 commandes qui ont un avis, la note moyenne est de 4,30 quand la livraison est en avance (47 609 commandes), 4,12 le jour même (859 commandes) et 2,24 en retard (3 994 commandes).
  - La note est donc la plus haute quand la livraison arrive avant la date promise, et elle chute nettement quand la livraison est en retard. On peut penser que les clients sont agréablement surpris par une livraison en avance, mais les données montrent seulement le lien, pas la raison.
  - Ces notes portent sur les commandes qui ont un avis. Les 315 commandes livrées sans avis sont écartées par la jointure, d'où un léger écart avec les pourcentages ci-dessus.

- [x] Réachat (`customer_unique_id`) : taux global et taux par cohorte mensuelle, commandes livrées, sur toute la période.

  Sur toute la période du jeu de données, commandes livrées, sans filtre d'année. Le client est identifié par `customer_unique_id`, car `customer_id` change à chaque commande :

  | Clients | Nombre |
  |---|---|
  | Une seule commande livrée | 90 557 |
  | Deux commandes livrées ou plus | 2 801 |
  | Total | 93 358 |

  - Environ 3 % des clients ont passé au moins deux commandes livrées (2 801 sur 93 358, soit 3,00 %).
  - Hypothèse non vérifiée : le jeu de données ne couvre qu'environ deux ans, donc un client peut ne pas avoir eu le temps de revenir.

  Une cohorte regroupe les clients selon le mois de leur première commande livrée. Le taux de réachat d'une cohorte est la part de ses clients qui ont passé au moins une autre commande livrée. Les colonnes sont : clients de la cohorte, clients récurrents, clients à une seule commande, taux.

  | Mois de première commande | Clients | Récurrents | Une commande | Taux (%) |
  |---|---|---|---|---|
  | 2016-09 | 1 | 0 | 1 | 0,00 |
  | 2016-10 | 262 | 12 | 250 | 4,58 |
  | 2016-12 | 1 | 1 | 0 | 100,00 |
  | 2017-01 | 717 | 52 | 665 | 7,25 |
  | 2017-02 | 1 628 | 66 | 1 562 | 4,05 |
  | 2017-03 | 2 503 | 121 | 2 382 | 4,83 |
  | 2017-04 | 2 256 | 102 | 2 154 | 4,52 |
  | 2017-05 | 3 451 | 182 | 3 269 | 5,27 |
  | 2017-06 | 3 037 | 161 | 2 876 | 5,30 |
  | 2017-07 | 3 752 | 175 | 3 577 | 4,66 |
  | 2017-08 | 4 057 | 191 | 3 866 | 4,71 |
  | 2017-09 | 4 004 | 180 | 3 824 | 4,50 |
  | 2017-10 | 4 328 | 160 | 4 168 | 3,70 |
  | 2017-11 | 7 060 | 223 | 6 837 | 3,16 |
  | 2017-12 | 5 338 | 139 | 5 199 | 2,60 |
  | 2018-01 | 6 842 | 208 | 6 634 | 3,04 |
  | 2018-02 | 6 288 | 236 | 6 052 | 3,75 |
  | 2018-03 | 6 774 | 162 | 6 612 | 2,39 |
  | 2018-04 | 6 582 | 129 | 6 453 | 1,96 |
  | 2018-05 | 6 506 | 109 | 6 397 | 1,68 |
  | 2018-06 | 5 878 | 70 | 5 808 | 1,19 |
  | 2018-07 | 5 949 | 88 | 5 861 | 1,48 |
  | 2018-08 | 6 144 | 34 | 6 110 | 0,55 |

  - Les récurrents de toutes les cohortes donnent 2 801, soit le même total que le taux global.
  - Aucune cohorte de plus de 1 000 clients ne dépasse 6 %. Les cohortes de 2017 vont de 2,60 % à 5,30 %, hors janvier 2017 (7,25 %, sur 717 clients).
  - Les taux baissent en 2018 : de 3,04 % en janvier à 0,55 % en août. Hypothèse non vérifiée : les clients arrivés récemment ont eu moins de temps pour revenir. Ce n'est pas une lecture définitive.
  - Décembre 2016 (100 %) repose sur un seul client. Septembre 2016 (0 %) aussi. Ils ne sont pas à interpréter.
  - Septembre 2018 n'apparaît pas dans le tableau : aucune commande livrée ce mois-là.

- [x] Modes de paiement et mensualités : résultat sur les paiements des commandes livrées de janvier à août 2018. Les comptes portent sur les paiements, pas sur les commandes : une commande payée en deux fois compte deux fois.

  Comptage des paiements sur les commandes livrées de janvier à août 2018 (`YEAR` = 2018 et `MONTH` < 9), soit 54 748 paiements :

  | Mode | Paiements | Part (%) |
  |---|---|---|
  | credit_card | 41 071 | 75,02 |
  | boleto | 9 998 | 18,26 |
  | voucher | 2 601 | 4,75 |
  | debit_card | 1 078 | 1,97 |

  - Les paiements sans type n'apparaissent pas sur ce périmètre.

  Mensualités, cartes de crédit seulement, janvier à août 2018 (`YEAR` = 2018 et `MONTH` < 9), soit 41 071 paiements :

  | Mensualités | Paiements | Part (%) |
  |---|---|---|
  | 1 | 14 786 | 36,00 |
  | 2 | 6 866 | 16,72 |
  | 3 | 5 382 | 13,10 |
  | 4 | 3 620 | 8,81 |
  | 5 | 2 598 | 6,33 |
  | 6 | 1 970 | 4,80 |
  | 7 | 752 | 1,83 |
  | 8 | 2 475 | 6,03 |
  | 9 | 256 | 0,62 |
  | 10 | 2 210 | 5,38 |
  | 11 et plus | 154 | 0,37 |
  | 0 | 2 | 0,00 |

  - Le paiement en une fois reste le plus fréquent, à 36,00 %.
  - Sur 2018, dix mensualités (5,38 %) passent derrière cinq (6,33 %) et huit (6,03 %). L'hypothèse sur les paiements en dix fois reste donc à vérifier, et elle ne tient pas sur ce périmètre.
  - Anomalie : 2 paiements par carte de crédit ont zéro mensualité sur ce périmètre. Elle est conservée et documentée.

  Part de chaque mode dans le montant payé. Le calcul se fait avec la somme de `payment_value` par mode, c'est-à-dire le montant payé, frais de port compris. Ce total n'est pas le chiffre d'affaires : il peut différer un peu de celui calculé à partir des articles. Périmètre : commandes livrées de janvier à août 2018 (`YEAR` = 2018 et `MONTH` < 9).

  | Mode | Montant payé (R$) | Part (%) |
  |---|---|---|
  | credit_card | 6 676 846,60 | 78,99 |
  | boleto | 1 432 274,41 | 16,94 |
  | voucher | 177 632,79 | 2,10 |
  | debit_card | 166 221,40 | 1,97 |

  Total du montant payé : 8 452 975,20 R$. Aucun paiement sans type sur ce périmètre.

  - La carte de débit pèse 1,97 % sur ce périmètre. Hypothèse non vérifiée : son usage a pu augmenter en 2018, mais les données ne disent pas pourquoi.

- [x] Vendeurs : top 10 par chiffre d'affaires, 2018, janvier à août, commandes livrées. Nombre de commandes compté en `COUNT(DISTINCT order_id)`, car une commande peut contenir plusieurs articles du même vendeur. Délai d'expédition moyen en jours (date d'achat → remise au transporteur).

  | Rang | Vendeur (`seller_id`) | CA (R$) | Commandes | Délai d'expédition moyen (jours) |
  |---|---|---|---|---|
  | 1 | 4869f7a5dfa277a7dca6462dcf3b52b2 | 148 906,43 | 716 | 2,55 |
  | 2 | 955fee9216a65b617aa5c0531780ce60 | 135 344,66 | 1 082 | 2,11 |
  | 3 | 1025f0e2d44d7041d6cf58b6550e0bfa | 130 288,87 | 677 | 3,66 |
  | 4 | 7d13fca15225358621be4086e1eb0964 | 120 934,47 | 558 | 3,84 |
  | 5 | 7c67e1448b00f6e969d365cea6b010ab | 119 248,66 | 478 | 14,43 |
  | 6 | da8622b14eb17ae2831f4ac5b9dab84a | 103 120,39 | 774 | 2,31 |
  | 7 | fa1c13f2614d7b5c4749cbc52fecda94 | 99 050,45 | 293 | 2,65 |
  | 8 | 4a3ca9315b744ce9f8e9374361493884 | 86 126,21 | 675 | 2,00 |
  | 9 | 6560211a19b47992c3666cc44a7e94c0 | 82 172,01 | 983 | 1,47 |
  | 10 | a1043bafd471dff536d0c462352beb48 | 78 062,99 | 412 | 1,81 |

  - Le vendeur 2 a le plus de commandes (1 082), mais il n'est que deuxième en chiffre d'affaires : ses commandes sont plus petites que celles du vendeur 1.
  - Le vendeur 5 a un délai moyen de 14,43 jours, alors que les neuf autres sont entre 1,47 et 3,84 jours. Sur ses 478 commandes, 384 (environ 80 %) dépassent 10 jours : ce n'est donc pas quelques commandes isolées qui tirent la moyenne, mais un délai long habituel.
  - Hypothèse non vérifiée : ce vendeur pourrait expédier des produits venant d'un autre pays. Le jeu de données ne donne pas l'origine des produits, donc on ne peut pas la tester.

## Lecture des résultats

Sur janvier à août 2018, en commandes livrées :

- Le chiffre d'affaires est le plus faible en février, puis en août. Il est le plus fort en avril, mars et mai.
- Le panier moyen est plus bas en 2018 qu'en 2017 de janvier à avril. Il est plus haut de mai à juillet, et août est presque stable. Je n'ai pas d'explication vérifiée pour ces écarts.
- La catégorie qui rapporte le plus est health_beauty, avec environ 867 000 R$. Je pense qu'elle se vend toute l'année, mais je ne l'ai pas vérifié mois par mois.
- Les catégories les plus chères sont l'informatique et l'électroménager. Les moins chères sont des produits du quotidien : fleurs, nourriture, boissons.
- Les moyennes sont fiables pour les grosses catégories, qui ont des milliers d'articles. Elles sont à prendre avec prudence pour celles qui ont moins d'une vingtaine d'articles, comme pc_gamer (4) ou la_cuisine (4).
- Les produits sans catégorie (660 articles) ont un prix moyen de 106,96 R$ et un poids moyen d'environ 1,2 kg. Ils ne sont pas dans le top 10, mais ils restent dans les calculs.

Projet réalisé avec l'aide d'une IA, pour la mise en forme et pour apprendre les requêtes. Les analyses, les choix et les conclusions sont les miens, et je peux les expliquer ligne par ligne.

## Pistes pour aller plus loin

- Compter les commandes et les articles par commande, par mois, pour tester l'hypothèse sur le panier moyen.
- Chercher pourquoi février et août sont les mois les plus faibles.
- Compter les articles vendus par catégorie, et pas seulement le chiffre d'affaires.
- Regarder la saisonnalité des catégories, par exemple les accessoires informatiques en fin d'année.
- Regarder health_beauty mois par mois, pour tester l'hypothèse qu'elle se vend toute l'année.
- Vérifier le début de la période avec le `MIN` sur la date d'achat, et septembre 2018 avec le nombre de commandes par statut.
- Tester l'hypothèse sur les mensualités à dix : calculer le montant moyen d'un paiement (`AVG` de `payment_value`) par nombre de mensualités. Si dix fois correspond à des paiements plus gros, l'hypothèse tient.
