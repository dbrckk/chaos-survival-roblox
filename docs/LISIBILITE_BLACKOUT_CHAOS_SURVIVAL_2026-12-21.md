# Blackout : garder ses appuis dans le noir

Les quatre anciennes balises verticales clignotaient aux coins du terrain, loin du chemin emprunté. Elles sont remplacées par quatre segments bas, bleu pâle et sans flash, limités au support sur lequel le joueur se trouve. Ils éclairent visuellement les bords sous les pieds, pas un trajet vers une destination. Le HUD demande de repérer les bords avant de sauter, sans promettre une « route sûre ».

- **Sur un palier ou un pont :** les repères suivent les bords intérieurs du vrai collider, y compris si le terrain bouge ou se contracte. Un pont qui se ferme et un palier qui s'effondre ne sont pas marqués. Pas de repère dans le vide, sur un décor non solide ou sur une pente.
- **Au sol :** le bord est marqué seulement si le joueur s'en approche à 18 studs ou moins. Les segments se calent tous les huit studs. Dans un Blackout combiné au rétrécissement, le marquage du sol s'efface au profit du périmètre magenta du serveur.
- **Phase vétéran :** les segments s'atténuent pendant le retour d'éclairage confirmé par le serveur. L'obscurité, le chrono, la collision et l'équilibrage restent inchangés. Hors manche ou en spectateur, aucun repère personnel n'est visible.
- **Coût :** quatre pièces locales comme avant, aucun projecteur, aucun effet plein écran, une seule requête au sol toutes les 0,18 s au plus (0,24 s en Low), uniquement dans un Blackout pour un participant au sol. Le contrôleur décoratif ne tourne plus au repos.

Contrôles en moteur à prévoir : regarder sous les pieds sur un pont de Tower Run puis sur un sol de grand format ; franchir un bord et retomber ; attendre la fermeture d'un pont ou un effondrement ; vérifier le retour de l'éclairage et la fusion avec le rétrécissement. Mesurer la lisibilité et la fluidité sur mobile : ni le build ni les vérifications hors moteur ne mesurent le rendu réel.
