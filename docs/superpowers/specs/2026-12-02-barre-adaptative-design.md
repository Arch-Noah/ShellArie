# Barre adaptative — design

## Intention
Sur un écran étroit (écran vertical de 1080 px), les groupes de la barre se chevauchent : le groupe de droite (~520 px) déborde sur le tiers central. L'utilisateur veut que des éléments disparaissent automatiquement quand la place manque, pour que la barre reste propre.

## Ordre de masquage (validé par l'utilisateur)
Niveau de compaction 0 à 4, cumulatif :
1. débit réseau (↑↓) masqué ;
2. pourcentages de la batterie, du volume et de la luminosité masqués (icônes conservées) ;
3. moniteur de ressources et Tailscale masqués ;
4. lecteur de musique masqué.

Restent toujours visibles : bureaux, horloge, mise en veille, cloche, Wi-Fi, Bluetooth, Ethernet, icônes batterie / volume / luminosité.

## Approches envisagées
- **Seuils fixes par largeur d'écran** : simple et stable, mais ignore les titres de musique longs et le nombre de bureaux. Écartée.
- **Mesure de la place réelle (retenue)** : on mesure la largeur des trois groupes et l'on choisit le plus petit niveau où le groupe central, centré, ne touche ni la gauche ni la droite. S'adapte à tout contenu.
- **Défilement / compression continue** : hors sujet, l'utilisateur veut masquer.

## Règles de calcul (choix de l'implémenteur)
- Le groupe central reste centré sur la barre ; il « tient » au niveau L si `(largeurBarre − centre(L)) / 2 ≥ max(gauche, droite(L)) + marge` (marge 12 px).
- Les largeurs au niveau L se déduisent des largeurs actuelles et de la largeur de chaque élément masquable (texte et widgets gardent leur largeur implicite même cachés).
- Pas de calcul pendant le survol de la barre (les révélateurs s'élargissent au survol) : le niveau est figé et recalculé à la sortie de la souris.
- Recalcul différé (150 ms) pour éviter les boucles de liaison ; pour revenir à un niveau plus faible, il faut 24 px de marge supplémentaire (évite l'oscillation quand le débit réseau change de nombre de chiffres).
- Calcul isolé dans `bar/components/BarCompaction.qml`, une instance par écran.

## Hors périmètre
Pas de réglage utilisateur, pas de changement du design des widgets, pas de modification des panneaux déroulants.
