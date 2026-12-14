# Calibration de l'encodage matériel (`vconv -H`)

Date : 2026-12-14. Machine : Apple M3 Pro, macOS 26.6, ffmpeg 9.0.2 (Homebrew),
encodeurs `h264_videotoolbox` et `hevc_videotoolbox`.

## Méthode

`tools/calibrate.sh` sur huit extraits de 10 s pris au milieu de chaque vidéo,
réencodés sans perte (FFV1) pour servir de référence. Chaque extrait est encodé
par `vconv` en logiciel avec les réglages par défaut (CRF 20 en H.264, CRF 22 en
H.265, preset `slow`), puis en matériel pour q:v de 50 à 75. Mesure : VMAF moyen
(modèle par défaut, une image sur trois) contre la référence, taille, durée.

Règle (spec) : la plus petite q:v dont le VMAF moyen atteint celui du logiciel
moins 1 point, et au moins 95.

| extrait | nature |
|---|---|
| camera-a, camera-b, camera-c | vidéos de téléphone ou d'appareil photo (H.264, 540p–720p, cadence variable) |
| tears-of-steel-720p | prises de vue réelles et effets (Blender Foundation, CC BY) |
| sintel-1080p | animation, scènes sombres (Blender Foundation, CC BY) |
| bbb-480p-msmpeg4 | animation, ancienne source AVI MS-MPEG4 (Blender Foundation, CC BY) |
| ecran-2560x1600 | capture d'écran (Wikimedia Commons, CC BY-SA) |
| prelinger-mpeg2 | film ancien numérisé, grain, MPEG-2 entrelacé (domaine public) |

Cellules : VMAF · taille relative au logiciel · durée d'encodage (le script
compte environ 1 s de démarrage par fichier, ce qui écrase les écarts de vitesse
sur des extraits de 10 s).

### H.264

| extrait | source | logiciel | 50 | 55 | 60 | 65 | 70 | 75 |
|---|---|---|---|---|---|---|---|---|
| camera-a | h264 960 540 | 97.2 · 100 % · 3 s | 88.0 · 48 % · 1 s | 92.5 · 62 % · 1 s | 94.9 · 75 % · 1 s | 96.5 · 92 % · 1 s | 98.2 · 126 % · 1 s | 98.8 · 150 % · 1 s |
| camera-c | h264 1280 720 | 96.9 · 100 % · 3 s | 87.4 · 52 % · 1 s | 91.8 · 69 % · 1 s | 94.1 · 82 % · 1 s | 95.8 · 96 % · 1 s | 97.7 · 125 % · 1 s | 98.6 · 151 % · 1 s |
| camera-b | h264 1280 720 | 95.3 · 100 % · 3 s | 88.4 · 45 % · 1 s | 92.0 · 61 % · 1 s | 93.9 · 77 % · 1 s | 95.3 · 95 % · 1 s | 96.8 · 138 % · 1 s | 97.6 · 181 % · 1 s |
| tears-of-steel-720p | h264 1280 534 | 99.3 · 100 % · 2 s | 94.0 · 52 % · 1 s | 96.9 · 71 % · 2 s | 98.0 · 89 % · 1 s | 98.6 · 109 % · 1 s | 99.3 · 151 % · 1 s | 99.6 · 189 % · 2 s |
| sintel-1080p | h264 1920 818 | 99.5 · 100 % · 7 s | 94.7 · 37 % · 2 s | 97.5 · 51 % · 2 s | 98.7 · 63 % · 2 s | 99.2 · 78 % · 2 s | 99.6 · 110 % · 2 s | 99.7 · 139 % · 2 s |
| bbb-480p-msmpeg4 | msmpeg4v2 854 480 | 97.0 · 100 % · 2 s | 82.1 · 51 % · 1 s | 87.5 · 65 % · 1 s | 90.4 · 79 % · 1 s | 92.5 · 94 % · 1 s | 95.0 · 127 % · 1 s | 96.1 · 155 % · 1 s |
| ecran-2560x1600 | vp8 2560 1600 | 97.0 · 100 % · 2 s | 92.4 · 156 % · 2 s | 94.2 · 183 % · 4 s | 95.2 · 206 % · 3 s | 95.8 · 230 % · 2 s | 96.4 · 268 % · 2 s | 96.7 · 304 % · 2 s |
| prelinger-mpeg2 | mpeg2video 352 480  | 94.0 · 100 % · 2 s | 87.4 · 45 % · 2 s | 91.2 · 63 % · 2 s | 93.1 · 82 % · 2 s | 94.3 · 105 % · 1 s | 95.7 · 156 % · 1 s | 96.4 · 213 % · 1 s |

Extraits complets : 8. VMAF moyen du logiciel : 97.03.

| q:v | VMAF moyen | taille / logiciel (moyenne) | vitesse / logiciel |
|---|---|---|---|
| 50 | 89.29 | 61 % | 2.1× |
| 55 | 92.94 | 78 % | 2.0× |
| 60 | 94.78 | 94 % | 2.1× |
| 65 | 96.01 | 112 % | 2.1× |
| 70 | 97.33 ✓ | 150 % | 2.1× |
| 75 | 97.93 ✓ | 185 % | 2.3× |

**Valeur retenue (H.264) : 70**

### H.265

| extrait | source | logiciel | 50 | 55 | 60 | 65 | 70 | 75 |
|---|---|---|---|---|---|---|---|---|
| camera-a | h264 960 540 | 97.2 · 100 % · 12 s | 87.1 · 45 % · 1 s | 91.9 · 60 % · 1 s | 94.3 · 73 % · 1 s | 96.2 · 92 % · 1 s | 97.9 · 137 % · 1 s | 98.9 · 177 % · 1 s |
| camera-c | h264 1280 720 | 96.7 · 100 % · 12 s | 86.0 · 47 % · 1 s | 91.0 · 64 % · 1 s | 93.5 · 78 % · 1 s | 95.4 · 95 % · 1 s | 97.4 · 127 % · 1 s | 98.6 · 154 % · 1 s |
| camera-b | h264 1280 720 | 95.9 · 100 % · 10 s | 87.3 · 50 % · 1 s | 91.3 · 68 % · 1 s | 93.3 · 84 % · 1 s | 94.9 · 107 % · 1 s | 96.5 · 163 % · 1 s | 97.6 · 220 % · 1 s |
| tears-of-steel-720p | h264 1280 534 | 99.3 · 100 % · 7 s | 93.1 · 46 % · 1 s | 96.4 · 64 % · 1 s | 97.7 · 79 % · 1 s | 98.5 · 99 % · 1 s | 99.2 · 141 % · 1 s | 99.6 · 180 % · 2 s |
| sintel-1080p | h264 1920 818 | 99.5 · 100 % · 26 s | 94.0 · 40 % · 2 s | 97.4 · 56 % · 2 s | 98.5 · 70 % · 2 s | 99.1 · 88 % · 2 s | 99.6 · 127 % · 2 s | 99.7 · 164 % · 2 s |
| bbb-480p-msmpeg4 | msmpeg4v2 854 480 | 96.9 · 100 % · 4 s | 79.9 · 46 % · 1 s | 85.7 · 58 % · 1 s | 88.9 · 67 % · 1 s | 91.3 · 80 % · 1 s | 94.1 · 110 % · 1 s | 95.7 · 138 % · 1 s |
| ecran-2560x1600 | vp8 2560 1600 | 97.1 · 100 % · 4 s | 91.1 · 139 % · 3 s | 93.3 · 165 % · 4 s | 94.3 · 183 % · 3 s | 95.1 · 204 % · 2 s | 96.1 · 243 % · 2 s | 96.7 · 266 % · 4 s |
| prelinger-mpeg2 | mpeg2video 352 480  | 94.6 · 100 % · 6 s | 86.9 · 43 % · 2 s | 90.3 · 61 % · 2 s | 92.3 · 78 % · 1 s | 93.8 · 101 % · 1 s | 95.4 · 154 % · 1 s | 96.3 · 199 % · 1 s |

Extraits complets : 8. VMAF moyen du logiciel : 97.16.

| q:v | VMAF moyen | taille / logiciel (moyenne) | vitesse / logiciel |
|---|---|---|---|
| 50 | 88.18 | 57 % | 6.5× |
| 55 | 92.17 | 74 % | 6.5× |
| 60 | 94.09 | 89 % | 6.6× |
| 65 | 95.54 | 108 % | 6.8× |
| 70 | 97.02 ✓ | 150 % | 6.9× |
| 75 | 97.88 ✓ | 187 % | 6.6× |

**Valeur retenue (H.265) : 70**

## Valeurs retenues

**q:v = 70 en H.264 et en H.265** (auparavant 65 et 60, provisoires).

- À q:v 70, le VMAF moyen égale celui du logiciel (97,3 contre 97,0 en H.264 ;
  97,0 contre 97,2 en H.265), mais les fichiers sont environ 1,5 fois plus gros.
  À q:v 65, ils ont à peu près la taille du logiciel, mais le VMAF perd 1 à
  1,6 point, ce qui manque la règle de peu.
- La capture d'écran est le cas défavorable : l'encodeur matériel produit des
  fichiers 2,4 à 2,7 fois plus gros que le logiciel, pour un VMAF un peu
  inférieur (96,4 contre 97,0 en H.264). Pour des captures d'écran, le mode
  logiciel reste nettement préférable.
- Vitesse, mesurée à part sur 63 s de Sintel en 1080p (réglages par défaut,
  q:v 70) :

  | | logiciel | matériel | gain | taille matériel / logiciel |
  |---|---|---|---|---|
  | H.264 | 23,0 s | 6,1 s | 3,8× | 107 % |
  | H.265 | 97,8 s | 6,7 s | 14,6× | 132 % |

## Écueils de mesure rencontrés

- Apparier les images par horodatage décale les vidéos à cadence variable
  (téléphones) : 59 au lieu de 98.
- Un extrait copié sans réencodage commence au milieu d'un groupe d'images, et
  son décodage n'est pas reproductible.
- `setpts=N/(25*TB)` dépend de la base de temps de chaque fichier et crée des
  doublons par arrondi. Il faut une base commune (`settb=1/25,setpts=N`).
