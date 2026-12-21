# Atterrissage : un repère fondé sur la gravité réelle

Le repère projetait toutes les descentes avec la gravité globale du monde, même quand une force appliquée à l'avatar allongeait son saut lunaire. Il utilise maintenant cette force et la masse du personnage. Tant que la force lunaire n'a pas été reçue, le repère s'abstient plutôt que d'afficher un point sous les mauvaises hypothèses.

Pendant un changement de gravité vétéran, le client reçoit uniquement la cible de la transition sur la force existante. Il masque les atterrissages incertains si la variation peut faire dépasser le bord du palier. Le dernier rayon confirme la surface et son temps de contact. Tous les rayons voient le décor solide de l'arène : le repère ne traverse plus un obstacle pour indiquer le sol caché dessous. Il ne présente pas le décor comme un palier. Si un palier passe en alerte ou perd sa collision, le repère sûr est retiré. Le balancement artificiel de la caméra en suspension a été supprimé ; l'impact à la réception reste inchangé.

Quatre pièces et quatre rayons par échantillon de 0,10 s au maximum, comme avant. Aucune modification du saut, de la vitesse, des forces appliquées, des collisions ou des chronologies. Le repère reste une estimation locale et ne garantit pas une trajectoire : les instructions de danger du serveur font foi.

À contrôler dans Studio et sur téléphone : une réception identique en gravité normale et lunaire, un saut en diagonale près d'un bord pendant le changement vétéran, un prop solide au-dessus d'un palier, puis une interruption de manche et une reprise Android.
