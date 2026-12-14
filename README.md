# vconv

Convertit vos vidéos en MP4 compact et lisible partout, sans perte visible.
Une petite alternative à HandBrake pour macOS, sans jargon : un script pour le
terminal et une application qui se contente de quelques cases à cocher.

*English summary at the end.*

- **Entrée** : à peu près tout ce que lit ffmpeg (MP4, MOV, MKV, AVI, WMV, FLV,
  WebM, Ogg, MTS/M2TS, MPEG, 3GP…), y compris les vidéos HDR d'iPhone et les
  vidéos entrelacées de caméscope.
- **Sortie** : MP4 en H.264 (le plus compatible) ou H.265 (plus compact), son
  AAC, prêt pour la lecture en ligne (`faststart`).
- **Qualité** : réglages « sans perte visible » par défaut. L'encodage matériel
  d'Apple, plus rapide, a été calibré par mesure VMAF pour garder la même
  qualité (voir [docs/calibration.md](docs/calibration.md)).

## Installation

Il faut un Mac Apple Silicon sous macOS 26, et ffmpeg :

```sh
brew install ffmpeg
```

Puis cloner le dépôt :

```sh
git clone https://github.com/chgagne/vconv.git
cd vconv
```

**Le script** n'a rien d'autre à installer. Pour l'avoir dans le terminal :

```sh
ln -s "$PWD/vconv" ~/bin/vconv    # ou tout autre dossier de votre PATH
```

**L'application** se compile avec Xcode (sa chaîne d'outils Swift ; les seuls
Command Line Tools ne suffisent pas) :

```sh
./build.sh               # compile, signe et installe ~/Applications/VConv.app
./build.sh --no-install  # produit seulement build/VConv.app
```

L'application est signée localement (signature ad hoc), sans notarisation : elle
est faite pour la machine qui la compile.

## L'application VConv

1. Ouvrir une vidéo : la glisser dans la fenêtre ou sur l'icône du Dock, utiliser
   « Ouvrir… », ou « Ouvrir avec » dans le Finder.
2. Cocher au besoin :
   - **H.265** : fichier plus compact, mais moins compatible avec les vieux appareils ;
   - **Encodage rapide** : encodeur matériel, 4 à 15 fois plus rapide, fichier plus gros ;
   - **Résolution max** : réduit l'image (jamais d'agrandissement).
3. « Compresser… » demande où enregistrer (par défaut `nom_conv.mp4` à côté de
   l'original), puis affiche la progression. « Annuler » arrête tout et ne
   laisse aucun fichier inachevé.

Une vidéo à la fois ; pour traiter un dossier entier, utiliser le script.
L'interface est en français ou en anglais selon la langue du système (anglais si
aucune des deux n'est dans les préférences).

## Le script `vconv`

```sh
vconv video.mkv                 # → video_conv.mp4 à côté de l'original
vconv -x video.mkv              # H.265
vconv -H video.mkv              # encodeur matériel : bien plus rapide
vconv -r 1080 video.mov         # plafonne à 1080p
vconv -o sorties/ dossier/      # tout un dossier, résultats dans sorties/
vconv -h                        # aide complète
```

| Option | Effet |
|---|---|
| `-x`, `--hevc` | H.265 au lieu de H.264 (30 à 40 % plus petit) |
| `-H`, `--hw` | encodeur matériel Apple (VideoToolbox) |
| `-r N`, `--max-res N` | plafonne le côté court de l'image : 2160, 1440, 1080, 720 ou 480 |
| `-q N`, `--crf N` | qualité ; logiciel : CRF (défaut 20 en H.264, 22 en H.265, plus bas = meilleur) ; matériel : 1 à 100 (défaut 70, plus haut = meilleur) |
| `-p P`, `--preset P` | vitesse x264/x265, de `ultrafast` à `veryslow` (défaut `slow`) |
| `-o CHEMIN` | fichier de sortie (une entrée) ou dossier de sortie (plusieurs) |
| `-f`, `--force` | écrase une sortie existante |
| `--machine` | progression lisible par programme (utilisée par l'application) |

Le script s'occupe seul des cas délicats :

- **Lot** : un dossier est parcouru sans récursion, et les fichiers `*_conv.mp4`
  sont ignorés. Une sortie qui existe déjà est sautée, un échec n'arrête pas la
  suite, et un bilan s'affiche à la fin.
- **Vidéos entrelacées** (DV, AVCHD, MPEG-2) : désentrelacées automatiquement.
- **Vidéos HDR** (iPhone, HDR10) : gardées en H.265 10 bits pour conserver le
  HDR, même sans `-x`.
- **Son** : les pistes déjà en AAC sont copiées, les autres converties en AAC.
- **Interruption** (Ctrl-C) : arrêt immédiat, le fichier en cours est supprimé.

Les messages du script sont en français.

## Encodage logiciel ou matériel ?

Mesures sur un Mac M3 Pro, 63 s de vidéo 1080p (détails dans
[docs/calibration.md](docs/calibration.md)) :

| | logiciel | matériel (`-H`) | taille du fichier matériel |
|---|---|---|---|
| H.264 | 23 s | 6 s | +7 % |
| H.265 | 98 s | 7 s | +32 % |

À qualité égale (VMAF), le matériel produit des fichiers en moyenne 1,5 fois
plus gros. Pour les captures d'écran, il est nettement moins bon (fichiers 2 à
3 fois plus gros) : préférer le mode logiciel.

## Tests

```sh
tests/test_vconv.sh              # script (clips synthétiques de quelques secondes)
tests/test_vconv.sh test_hevc    # un seul test
app/test.sh                      # bibliothèque Swift de l'application
```

`tools/calibrate.sh DOSSIER` refait la calibration de l'encodage matériel sur vos
propres vidéos. `docs/verification-manuelle.md` liste les vérifications de
l'application à faire à la main.

## Organisation

```
vconv                 le script (bash)
app/                  l'application (Swift, SwiftUI)
  Sources/VConvCore/  logique testée : options, protocole --machine, ffprobe, textes fr/en
  Sources/VConv/      interface
build.sh              compile et installe VConv.app
tests/                tests du script
tools/                calibration VMAF, génération de l'icône
docs/                 calibration, vérification manuelle
```

Les réglages d'encodage n'existent qu'à un seul endroit, le script ;
l'application en embarque une copie et le pilote par son mode `--machine`.

## English summary

**vconv** turns videos into compact, widely playable MP4 files (H.264 or H.265,
AAC audio) with no visible quality loss, on Apple Silicon Macs. It is a bash
script (French messages) plus **VConv.app**, a minimal SwiftUI front end whose
interface follows the system language (English or French, English by default).

- Requirements: macOS 26, `brew install ffmpeg`; Xcode to build the app.
- Script: `vconv video.mkv` → `video_conv.mp4`; `-x` H.265, `-H` Apple
  hardware encoder, `-r 1080` resolution cap, `-o dir/ folder/` batch mode.
- App: `./build.sh` installs `~/Applications/VConv.app`; drop a video, tick
  options, choose where to save.
- Interlaced sources are deinterlaced, HDR sources are kept as 10-bit H.265,
  and cancelling never leaves a partial file behind.
- Hardware quality defaults were calibrated with VMAF
  ([docs/calibration.md](docs/calibration.md)).

## Licence

MIT, voir [LICENSE](LICENSE).
