# VConv : vérification manuelle

À faire après `./build.sh`, avec une vraie vidéo (quelques minutes) et une petite
(moins de 720p). Cocher au fur et à mesure.

## Ouvrir un fichier

- [ ] Lancer VConv depuis `~/Applications` : la fenêtre « Glisser une vidéo ici » s'affiche.
- [ ] « Ouvrir… » : le dialogue ne propose que des vidéos ; le fichier choisi s'affiche
      avec sa ligne « durée · taille · codec · poids ».
- [ ] Glisser une vidéo dans la fenêtre : le cadre pointillé s'allume, le fichier se charge.
- [ ] Glisser deux vidéos : seule la première est retenue, avec un message discret.
- [ ] Glisser un dossier ou un fichier texte : message clair, retour à l'état vide.
- [ ] Glisser une vidéo sur l'icône de VConv dans le Dock : elle se charge.
- [ ] Finder, clic droit sur une vidéo, « Ouvrir avec » : VConv figure dans la liste
      (sans être devenue l'app par défaut) et charge le fichier.

## Langue

- [ ] Système en français : toute l'interface est en français (fenêtre, menus, dialogues).
- [ ] Ajouter l'anglais en tête des langues préférées (Réglages Système > Général >
      Langue et région), relancer VConv : tout est en anglais, y compris les tailles
      (« 2.1 GB ») et la vitesse (« 3.2× »).
- [ ] Remettre le français en tête.

## Options

- [ ] Chaque case se coche ; les choix sont conservés après avoir quitté et relancé VConv.
- [ ] Avec la petite vidéo, le menu « Résolution max » grise les valeurs égales ou
      supérieures à la sienne.
- [ ] Ouvrir une vidéo HDR d'iPhone (ou `calib/web/iphone-like-4k-hevc-dv84-hlg.mp4`) :
      la case H.265 est cochée et grisée, avec la mention « Vidéo HDR » ; le fichier
      produit garde les couleurs HDR dans QuickTime.

## Compresser

- [ ] « Compresser… » propose `<nom>_conv.mp4` dans le dossier de la source.
- [ ] Pendant l'encodage : barre, pourcentage, vitesse (« 3,2× ») et temps restant.
- [ ] Déposer une autre vidéo pendant l'encodage : refusé (bip).
- [ ] À la fin : « avant → après (n %) » ; « Afficher dans le Finder » sélectionne le fichier.
- [ ] Le fichier produit se lit dans QuickTime.
- [ ] Choisir un nom existant dans le dialogue : le dialogue demande de remplacer, puis
      l'encodage écrase bien le fichier.
- [ ] Laisser VConv en arrière-plan pendant un encodage : l'icône du Dock rebondit à la fin.

## Annuler et quitter

- [ ] « Annuler » pendant l'encodage : arrêt en moins de 2 s, aucun fichier `_conv.mp4`
      inachevé, retour à l'écran du fichier avec « Compression annulée ».
- [ ] Cmd-Q pendant l'encodage : demande de confirmation ; « Continuer la compression »
      la laisse tourner ; « Quitter » ferme l'app sans laisser de fichier inachevé.

## Échec

- [ ] Renommer un fichier texte en `.mp4` et l'ouvrir : message « n'est pas une vidéo lisible ».
