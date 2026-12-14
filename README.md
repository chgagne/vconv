# vconv

Convertit des vidéos (mkv, avi, mov, wmv, flv, webm, mts, mpg, mp4…) en MP4
compact et compatible, sans perte visible : H.264 par défaut, H.265 en option,
audio AAC. Deux façons de s'en servir :

- `vconv`, un script bash pour le terminal (fichiers ou dossiers entiers) ;
- `VConv.app`, une petite application macOS qui pilote ce même script : on
  dépose une vidéo, on coche deux cases au besoin, on choisit où enregistrer.

Les réglages d'encodage vivent uniquement dans le script ; l'application en
embarque une copie.

## Prérequis

macOS 26 (Apple Silicon) et ffmpeg :

```
brew install ffmpeg
```

Pour compiler l'application : Xcode (sa chaîne d'outils Swift ; les seuls
Command Line Tools n'ont pas les macros de SwiftUI).

## Le script

```
vconv video.mkv                 # → video_conv.mp4 à côté de la source
vconv -x video.mkv              # H.265 : plus compact, moins compatible
vconv -H video.mkv              # encodeur matériel Apple : bien plus rapide, fichier plus gros
vconv -r 720 video.mkv          # plafonne à 720p (côté court ; jamais d'agrandissement)
vconv -o sorties/ dossier/      # tout un dossier (sans récursion) vers sorties/
vconv -h                        # toutes les options
```

Les sources entrelacées (DV, AVCHD, MPEG-2) sont désentrelacées ; les sources
HDR (iPhone, HDR10) sont gardées en H.265 10 bits, même sans `-x`.

En lot, une sortie qui existe déjà est sautée (`-f` pour écraser), un échec
n'arrête pas les fichiers suivants, et un bilan s'affiche à la fin. Ctrl-C
arrête tout et supprime le fichier en cours.

`vconv --machine` remplace la barre de progression par des lignes lisibles par
programme (`BATCH`, `START`, `PROG`, `DONE`, `SKIP`, `FAIL`, `END`, champs
séparés par des tabulations) ; c'est ce qu'utilise l'application.

## L'application

```
./build.sh               # compile, signe (ad hoc) et installe ~/Applications/VConv.app
./build.sh --no-install  # seulement build/VConv.app
```

On ouvre une vidéo par « Ouvrir… », en la glissant dans la fenêtre ou sur
l'icône du Dock, ou par « Ouvrir avec » dans le Finder. Une vidéo à la fois ;
pour un lot, utiliser le script. `docs/verification-manuelle.md` liste les
vérifications à faire à la main.

L'interface est en anglais ou en français, selon la langue du système (anglais
si aucune des deux n'est dans les préférences). Le script, lui, reste en français.

## Tests

```
tests/test_vconv.sh              # script : tous les tests (clips synthétiques de 2 s)
tests/test_vconv.sh test_hevc    # un seul
app/test.sh                      # bibliothèque Swift VConvCore
```

## Qualité de l'encodage matériel

Les valeurs par défaut de l'encodeur matériel (`-q:v` 70)
ont été calibrées par VMAF sur huit extraits variés : voir `docs/calibration.md`.

## Licence

MIT, voir `LICENSE`.
