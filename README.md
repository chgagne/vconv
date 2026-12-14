# vconv

Convertit une vidéo (mkv, avi, mov, wmv, flv, webm, mts, mpg, mp4…) en MP4
compact et compatible, sans perte visible : H.264 par défaut, H.265 en option,
audio AAC. Un script bash pour le terminal, et bientôt une petite application
macOS (`VConv.app`) qui le pilote.

## Prérequis

macOS, et ffmpeg/ffprobe :

```
brew install ffmpeg
```

## Usage

```
vconv video.mkv          # → video_conv.mp4 à côté de la source
vconv -x video.mkv       # H.265 : plus compact, moins compatible
vconv -h                 # toutes les options
```

## Tests

```
tests/test_vconv.sh              # tous les tests
tests/test_vconv.sh test_hevc    # un seul
```

Les tests génèrent des clips synthétiques de 2 s avec ffmpeg.

## Licence

MIT, voir `LICENSE`.
