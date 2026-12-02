# Journal des modifications

## 1.4.2 – décembre 2026
- Médaillon de la fenêtre principale agrandi (92 px), à la même taille que dans Shadsun Gold Lens et Shadsun Quest Export.
- Installation et mise à jour possibles depuis l'application Shadsun Gold Lens (page Photo Mode), qui affiche aussi les dernières photos avec leur légende tirée du carnet.

## 1.4.1 – décembre 2026
- Nouveau logo (Aurelia et Morgana, objectif d'appareil photo) : icône du bouton de minicarte et du bouton d'activation, icône dans la liste des add-ons (écran de sélection du personnage), grand médaillon en haut à gauche de la fenêtre principale (comme Gold Lens), logo dans Échap > Options > AddOns. Remplace l'icône de longue-vue du jeu.

## 1.4.0 – novembre 2026
- Tous les choix (profil de la touche principale, langue, format, qualité, profil modifié, météo, démarrage et vitesse de la rotation, côté de la vue par-dessus l'épaule) passent par des listes déroulantes au style Gold Lens : un seul clic pour choisir, choix actuel coché.

## 1.3.5 – novembre 2026
- Curseur : le jeu ignore la transparence des curseurs personnalisés (carré noir), méthode retirée. Le curseur est maintenant masqué par la vue à la souris pendant le mode photo (comme en maintenant le clic droit) ; il revient à la sortie.

## 1.3.4 – novembre 2026
- Taille standard unique pour tous les onglets (600 × 500), calée sur l'onglet Profils resserré ; carnet de nouveau sur 12 lignes.

## 1.3.3 – novembre 2026
- Fenêtre compacte : la hauteur s'adapte à chaque onglet (plus d'espace vide en bas) ; carnet sur 10 lignes.
- Le grand bouton « Activer le mode photo » devient une petite icône à côté de « Taille » (bordure verte quand le mode est actif).
- Contrôle de mise en page hors jeu : rendu de chaque onglet et détection des chevauchements et débordements.

## 1.3.2 – novembre 2026
- Curseur : image vide au format natif du jeu (BLP avec transparence) pour remplacer le carré noir.
- Fenêtre réorganisée : bouton du mode photo et état en haut ; diagnostic et scan des CVars dans un onglet « Diagnostic » (plus de fenêtre séparée) ; export du carnet affiché dans cet onglet.
- Corrigé : /spm diag et /spm scan pendant le mode photo.

## 1.3.1 – novembre 2026
- Fenêtre de rapport (scan des CVars, diagnostic, export) affichée par pages de 40 lignes avec « Précédent » / « Suivant » : un texte trop long restait invisible dans le jeu.
- Les valeurs « secrètes » du client (restrictions de Midnight) sont ignorées au lieu de bloquer l'affichage.

## 1.3.0 – novembre 2026
- Taille de la fenêtre : « - », « + » (pas de 10 %, de 70 à 150 %) et « 100 % », mémorisée (fenêtre principale et rapport).
- Style graphique aligné sur Shadsun Gold Lens : onglets plats avec repère doré.
- Carnet : bouton « Renommer » pour nommer chaque lieu ; le nom apparaît dans la liste, l'export et le repère TomTom.
- Scan des CVars et diagnostic : le texte ne s'affichait pas quand il contenait le caractère « | » ; corrigé (texte illimité, caractères doublés). Le nombre de réglages trouvés s'affiche sous la fenêtre.

## 1.2.1 – novembre 2026
- Boutons des raccourcis alignés sur le bord droit : plus rien ne dépasse de la fenêtre.
- Carnet : bouton « Supprimer » sur chaque photo ; « Vider » devient « Tout effacer » avec confirmation par un deuxième clic (au lieu de Maj+clic).
- Onglet Général : profil de la touche principale expliqué dans la fenêtre.

## 1.2.0 – novembre 2026
- Touche « Prendre la photo » : capture du jeu (sans Impr. écran ni outil Windows), puis tout revient.
- Profils préenregistrés et modifiables : Intégral (fonctionnement d'origine, touche principale), Balade, Cinéma, Paysage, Personnel 1 et 2, chacun avec sa touche.
- Effets : bandes cinéma, grille des tiers (retirée sur la photo), graphismes au maximum, météo réduite ou coupée, recul de caméra maximal, vue par-dessus l'épaule, rotation automatique.
- Repère du personnage masqué (cercle, surbrillance, icône, silhouette, contours).
- Curseur masqué quand la souris est immobile (expérimental).
- Sortie automatique au début d'un combat ; son discret.
- Vues de caméra enregistrables (4) avec raccourcis.
- Carnet de photos (date, zone, coordonnées, personnage) avec repère TomTom et export.
- Format et qualité de capture dans la fenêtre ; fenêtre à onglets.
- Libellés des raccourcis dans la langue choisie de l'add-on.

## 1.1.0 – novembre 2026
- Bouton de minicarte (clic gauche : configuration, clic droit : bascule) et entrée du compartiment d'add-ons.
- Fenêtre de configuration : choix de la touche par capture directe, 13 éléments à cocher (tout coché par défaut), Alt+Z, bouton de minicarte, langue, diagnostic et scan des CVars dans une fenêtre copiable.
- Le nom du PNJ en face de vous ne s'affiche plus : le ciblage doux (SoftTargetInteract, SoftTargetFriend, SoftTargetEnemy) est coupé pendant le mode photo, puis restauré.
- Modification des éléments pendant le mode photo appliquée aussitôt.
- Entrée dans Échap > Options > AddOns.
- Architecture et tests repris de Shadsun Gold Lens ; reprise automatique des réglages de la 1.0.0.

## 1.0.0 – novembre 2026
- Première version : mode photo intégral, sauvegarde et restauration des CVars, raccourci, effacement de la cible, gestion du combat, diagnostic.
