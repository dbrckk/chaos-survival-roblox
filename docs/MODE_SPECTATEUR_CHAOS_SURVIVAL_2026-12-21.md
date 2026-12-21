# Mode spectateur : suivi des survivants

Le nom suivi, les informations de manche et l’état de santé ont chacun leur ligne. La jauge affiche un pourcentage en texte, même en mouvements réduits. Le bouton « Suivant » indique la position dans la liste des survivants chargés. Si une seule personne est visible, aucun bouton inactif ne prend la place du texte.

La caméra garde la même personne entre deux actualisations. À sa mort, à son départ ou au déchargement de son avatar, elle rejoint le prochain survivant disponible selon l’ordre des places ; elle ne se décale pas d’un cran supplémentaire lorsque plusieurs signaux arrivent ensemble. L’ordre ne dépend pas du nombre de places déjà supprimées. Les rigs absents ou sans racine ne sont pas pris comme cibles. Le passage à l’entraînement reste réservé aux arrivées tardives qui n’ont pas participé.

La caméra native est reprise seulement si le sujet courant est le joueur local, le sujet suivi ou un sujet libre. Une cinématique ou un autre contrôleur n’est pas écrasé par le rafraîchissement du mode spectateur. Les écoutes de santé et de disparition ne suivent que le rig sélectionné et sont relâchées à la sortie. Aucun nouveau contrôle par image, événement réseau, droit de rejouer ou changement de roster.

Recette : compilation Luau, build Rojo et simulation des changements de cible, de santé et de caméra. Rendu et contrôles sur appareil non validés ; pas de publication.
