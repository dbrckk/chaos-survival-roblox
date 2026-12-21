# Chaos Survival · Lisibilité sous pression

## Trois signaux, trois fonctions

| Situation | Signal | Ce qu’il garantit |
|---|---|---|
| Dalle qui va céder | Croix stable et quatre barres ambre qui raccourcissent | Le compte à rebours suit l’horodatage du serveur. À zéro, le danger reste signalé tant que le serveur n’a pas basculé l’état. |
| Passerelle de Tower Run en panne | Deux traverses visibles et barres sur la longueur | Les traverses restent sur la passerelle, quelle que soit sa longueur. Pas de croix hors du tablier. |
| Arène qui rétrécit | Liseré magenta bas, sur le bord physique du sol | Le bord extérieur du liseré suit exactement la surface rétrécissante. Un joueur posé sur une plateforme surélevée ne reçoit plus le faux ordre de rentrer au centre. |
| Montée de lave | Croûte native plus mate, rebord incandescent, braises à la surface | Le contraste distingue la matière du danger. Le dessus de la lave côté serveur reste le seul niveau de contact. |

## Synchronisation et budgets

- Les deux systèmes de disparition utilisent la même horloge serveur pour le dessin, sans modifier leurs durées : 1,35 s pour les dalles, 2,6 s pour les passerelles. Le client qui arrive tard voit le temps restant, pas une animation qui redémarre. Si les données de temps sont absentes, les marques restent lisibles. En mouvements réduits, la géométrie reste fixe tant que la plateforme est praticable.
- À la perte de collision, au passage en Gone ou au retrait du décor, les six pièces locales sont détruites immédiatement. Aucun contour n’est recréé si le joueur reçoit pour la première fois une plateforme déjà absente. La transparence autoritaire interrompt également le signal. Les plateformes au repos n’ajoutent aucun écouteur de propriété à l’écouteur de phase déjà présent.
- La contraction réutilise quatre pièces existantes. Les côtés courts ne recouvrent plus les coins. Le rappel écran vérifie l’arène et le marqueur de base réel ; un seul rayon est possible par cadence, uniquement près du bord et au sol. Hors manche, le calcul se termine au lieu de tourner en veille. Le liseré et le calcul ne modifient pas le sol, les collisions ou les bots.
- La lave garde une seule surface locale, une lampe et un émetteur ; aucun ajout au quota de particules. La trame fissurée conserve une opacité stable et la braise naît juste au-dessus du volume réel.

## Vérification d’intégration

Compilation Luau et build Rojo de la place. Géométrie exécutée en Luau sur 26 112 combinaisons de formes, horloges et réglages de disparition ; 48 instantanés de phase, visibilité et propriété ; 5 600 placements de bord dans diverses tailles et phases de contraction. Ces vérifications n’évaluent ni le rendu Roblox, ni les performances du GPU, ni le streaming réel de deux clients.

Au prochain jalon de release, vérifier dans Roblox : départ simultané de deux plateformes, entrée tardive (y compris Gone), passerelles aux deux extrémités, ordre « Reviens au centre » au sol puis sur un toit, coupe de la lave à hauteur des pieds et fusion des catastrophes. Comparer Low et High avec mouvements réduits. Pas de publication dans ce lot.
