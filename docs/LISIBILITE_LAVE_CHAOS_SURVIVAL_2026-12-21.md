# Lave : réagir avant d'être submergé

L'écran indique « Prends de la hauteur », puis « Monte vite ! » lorsque la lave se rapproche réellement du joueur. Le conseil tient compte de la hauteur du personnage et des limites de la surface ; il ne s'affiche pas au-dessus du niveau final confirmé. Il n'invente ni compte à rebours ni itinéraire, et les consignes immédiates d'impact gardent leur priorité.

Les repères « Point haut » n'apparaissent que pour un participant et lorsqu'un palier reste au-dessus du **niveau final** calculé par le serveur. Le bord le plus bas du palier doit disposer d'une marge. Un effondrement, une fermeture, une perte de collision ou une alerte de danger au point marqué peut retirer le repère. Ce marqueur identifie un point, pas un trajet garanti. L'étiquette est plus compacte.

La croûte visible se rapproche du niveau physique. Le rouge plus marqué pendant la vraie poussée est stable en mouvements réduits. Pas d'ajout de géométrie, de lumière, de particule ni de canal réseau ; les effets décoratifs ne se réveillent plus au repos. La vitesse, le niveau final, la zone létale et la collision ne changent pas.

À contrôler dans Studio : montée normale et poussée vétéran, joueur sur un palier temporaire, avatar hors de la zone, effondrement et impact en fusion, arrivée tardive, retour au lobby et caméra mobile. La simulation et le build ne valident pas le rendu sur téléphone.
