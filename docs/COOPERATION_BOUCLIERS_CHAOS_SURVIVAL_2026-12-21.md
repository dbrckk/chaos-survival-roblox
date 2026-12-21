# Boucliers coopératifs : distinguer la protection du danger

Sur Météores ou Bombes, les quatre générateurs sont disponibles comme auparavant. Chaque machine a des montants inclinés et des conduits intégrés, avec une tête propre à la carte : antenne radar (Classic), navette (Towers), aiguillage (Crossroads), disque céramique (Orbital) ou flèche de grue (Harbor). Les conduits distinguent les états prêt, actif, recharge et hors service, sans clignotement.

## Ce que le joueur peut lire

- Les huit segments au sol sont entièrement à l'intérieur du rayon défensif. La paroi de verre est plus discrète pour laisser visibles les alertes d'impact. L'anneau du générateur revient à son diamètre de départ à chaque réactivation.
- La liaison se reconnaît aux deux rails fins et à trois traverses. Les petits traits hauts indiquent la proximité du vrai plafond de protection, sans tracer un faux plafond bas.
- Le panneau indique la durée restante de protection, de recharge ou de liaison à partir de l'heure du serveur. En cas de liaison, c'est bien la première des deux expirations. Aucun « 0 s », aucune fausse protection quand la lave coupe le réseau ou quand le sol se retire. Le texte des PV préservés garde sa ligne. Les panneaux en français et en anglais s'arrêtent à 45 studs ; le client cesse de mettre à jour les compteurs hors périodes utiles.
- Rien ne change pour les dégâts, les collisions, les distances d'interaction, les bots ni le nombre de pièces 3D. Deux objets d'interface par panneau existant (texte et arrondi), aucun RemoteEvent en plus.

## Recette de validation physique (à effectuer dans Roblox Studio)

1. Comparer les cinq arènes avec le même danger. Vérifier en qualité basse que le cœur, la consigne et les marqueurs météore/bombe restent séparés à hauteur d'avatar, avec et sans mouvements réduits.
2. À deux, activer des stations à quelques secondes d'écart : le couloir doit annoncer la première expiration et non le temps de la seconde station ; les PV préservés restent lisibles lors d'un impact.
3. Rejoindre en cours de manche et vérifier l'heure restante, puis déclencher une fermeture par lave ou contraction. Refaire une manche pour contrôler la disparition des anciens panneaux. Sur téléphone, vérifier la lecture en mouvement sans déplacer le regard loin des appuis.

## Vérifié sur le brouillon

Compilation Luau et assemblage Rojo réussis. Les deux versions ont été comparées en exécutant le constructeur avec des objets simulés : 19 pièces par machine sur Classic/Towers/Orbital et 20 sur Crossroads/Harbor, toutes non collidables et non requêtables. 11 520 coins de périmètre restent à l'intérieur du champ. Le contrôleur client passe 18 vérifications simulées (activation, liaison, déchargement, retour, expiration et arrêt de la boucle), complétées par 27 006 échantillons de délais. Ces résultats ne remplacent pas une validation dans Roblox Studio.
