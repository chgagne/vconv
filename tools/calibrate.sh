#!/bin/bash
# Calibre la qualité par défaut de l'encodeur matériel (vconv -H) contre le
# mode logiciel par défaut, au moyen de VMAF.
#
# Usage : tools/calibrate.sh [dossier=calib] > tableau.md
#   Variables : EXTRAIT_S (durée des extraits, défaut 20), QS (valeurs q:v,
#   défaut « 50 55 60 65 70 75 »), VMAF_SUB (sous-échantillonnage VMAF, défaut 3).
#
# Pour chaque vidéo du dossier (non récursif, sauf si on lui passe un sous-dossier) :
# extrait de EXTRAIT_S secondes pris au milieu (réencodé sans perte), encodé par vconv
# en logiciel (H.264, H.265, réglages par défaut) puis en matériel pour chaque q:v.
# Mesures : VMAF moyen contre l'extrait, taille, durée d'encodage.
# Écrit sur stdout un tableau Markdown par vidéo, puis un résumé par codec avec la
# valeur retenue : la plus petite q:v dont le VMAF moyen atteint celui du logiciel
# moins 1 point, et au moins 95.

set -u
here=$(cd "$(dirname "$0")" && pwd)
VCONV="$here/../vconv"
dir=${1:-"$here/../calib"}
EXTRAIT_S=${EXTRAIT_S:-20}
QS=${QS:-"50 55 60 65 70 75"}
VMAF_SUB=${VMAF_SUB:-3}
threads=$(sysctl -n hw.ncpu 2>/dev/null || echo 4)

work=$(mktemp -d -t vconv-calib)
trap 'rm -r "$work"' EXIT
results="$work/results.tsv"   # clip  codec  réglage  vmaf  octets  secondes
: > "$results"

now() { python3 -c 'import time; print(f"{time.time():.3f}")'; }
log() { printf '%s\n' "$*" >&2; }

# vmaf <distorted> <référence> : VMAF moyen (modèle par défaut). Les images sont
# appariées par leur rang, pas par horodatage : avec une cadence variable
# (vidéos de téléphone), l'appariement par horodatage décale des images et
# fait chuter le score (59 au lieu de 98 sur un extrait d'iPhone). La base de
# temps commune (settb) évite les doublons d'arrondi entre fichiers.
vmaf() {
  ffmpeg -nostdin -hide_banner -loglevel error -i "$1" -i "$2" -lavfi \
    "[0:v]settb=1/25,setpts=N,format=yuv420p[d];[1:v]settb=1/25,setpts=N,format=yuv420p[r];[d][r]libvmaf=n_threads=$threads:n_subsample=$VMAF_SUB:log_fmt=json:log_path=$work/vmaf.json" \
    -f null - 2>"$work/vmaf.err" || { cat "$work/vmaf.err" >&2; echo NA; return; }
  python3 -c 'import json,sys; print(round(json.load(open(sys.argv[1]))["pooled_metrics"]["vmaf"]["mean"], 2))' "$work/vmaf.json"
}

# encode <clip> <extrait> <codec h264|hevc> <réglage logiciel|q> <options vconv...>
encode() {
  local clip=$1 ref=$2 codec=$3 setting=$4; shift 4
  local out="$work/out.mp4" t0 t1 v bytes
  rm -f "$out"
  t0=$(now)
  "$VCONV" -f "$@" -o "$out" -- "$ref" >/dev/null 2>"$work/enc.err" \
    || { log "  échec ($codec $setting) : $(tail -1 "$work/enc.err")"; return; }
  t1=$(now)
  bytes=$(stat -f %z "$out")
  v=$(vmaf "$out" "$ref")
  printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$clip" "$codec" "$setting" "$v" "$bytes" \
    "$(awk -v a="$t0" -v b="$t1" 'BEGIN { printf "%.1f", b - a }')" >> "$results"
  log "  $codec $setting : VMAF $v, $bytes o, $(awk -v a="$t0" -v b="$t1" 'BEGIN { printf "%.1f", b - a }') s"
}

shopt -s nullglob nocaseglob
clips=("$dir"/*.{mp4,m4v,mov,mkv,avi,wmv,flv,webm,mts,m2ts,ts,mpg,mpeg,3gp,ogg,ogv})
shopt -u nocaseglob
[ ${#clips[@]} -gt 0 ] || { log "aucune vidéo dans $dir"; exit 1; }

for src in "${clips[@]}"; do
  name=$(basename -- "$src"); name=${name%.*}   # nommer les fichiers de façon neutre (camera, ecran…)
  dur=$(ffprobe -v error -show_entries format=duration -of default=nw=1:nk=1 "$src" 2>/dev/null)
  start=$(awk -v d="${dur:-0}" -v e="$EXTRAIT_S" 'BEGIN { s = (d > e) ? (d - e) / 2 : 0; printf "%.2f", s }')
  # Extrait réencodé sans perte (FFV1, toutes images clés) : un extrait copié
  # commence au milieu d'un groupe d'images et son décodage n'est pas
  # reproductible, ce qui fausse l'appariement des images pour VMAF.
  ref="$work/ref-$name.mkv"
  ffmpeg -nostdin -v error -y -ss "$start" -i "$src" -t "$EXTRAIT_S" -map 0:v:0 -map '0:a?' \
      -c:v ffv1 -level 3 -g 1 -c:a flac "$ref" \
    || { log "extrait impossible : $name"; continue; }
  info=$(ffprobe -v error -select_streams v:0 -show_entries stream=codec_name,width,height \
           -of csv=p=0 "$src" | head -1)
  printf '%s\t%s\n' "$name" "$info" >> "$work/clips.tsv"
  log "$name ($info) ← $(basename "$src")"
  encode "$name" "$ref" h264 logiciel
  encode "$name" "$ref" hevc logiciel -x
  for q in $QS; do
    encode "$name" "$ref" h264 "$q" -H -q "$q"
    encode "$name" "$ref" hevc "$q" -H -x -q "$q"
  done
done

# --- Rapport Markdown --------------------------------------------------------
python3 - "$results" "$work/clips.tsv" "$QS" <<'PY'
import sys, collections
rows = [l.rstrip("\n").split("\t") for l in open(sys.argv[1]) if l.strip()]
clips = dict(l.rstrip("\n").split("\t", 1) for l in open(sys.argv[2]) if l.strip())
qs = sys.argv[3].split()
data = collections.defaultdict(dict)   # (clip, codec) -> setting -> (vmaf, bytes, secs)
for clip, codec, setting, v, b, s in rows:
    data[(clip, codec)][setting] = (None if v == "NA" else float(v), int(b), float(s))

settings = ["logiciel"] + qs
for codec, label in (("h264", "H.264"), ("hevc", "H.265")):
    print(f"\n### {label}\n")
    print("| extrait | source | " + " | ".join(f"{s}" for s in settings) + " |")
    print("|---|---|" + "---|" * len(settings))
    for clip in clips:
        d = data.get((clip, codec), {})
        sw = d.get("logiciel")
        cells = []
        for s in settings:
            if s not in d or d[s][0] is None:
                cells.append("–"); continue
            v, b, t = d[s]
            rel = f"{100 * b / sw[1]:.0f} %" if sw else "?"
            cells.append(f"{v:.1f} · {rel} · {t:.0f} s")
        print(f"| {clip} | {clips[clip].replace(',', ' ')} | " + " | ".join(cells) + " |")

    # Moyennes et valeur retenue.
    def mean(xs): return sum(xs) / len(xs) if xs else float("nan")
    full = [c for c in clips if all(s in data.get((c, codec), {}) and data[(c, codec)][s][0] is not None for s in settings)]
    sw_mean = mean([data[(c, codec)]["logiciel"][0] for c in full])
    print(f"\nExtraits complets : {len(full)}. VMAF moyen du logiciel : {sw_mean:.2f}.\n")
    print("| q:v | VMAF moyen | taille / logiciel (moyenne) | vitesse / logiciel |")
    print("|---|---|---|---|")
    chosen = None
    for q in qs:
        vm = mean([data[(c, codec)][q][0] for c in full])
        size = mean([data[(c, codec)][q][1] / data[(c, codec)]["logiciel"][1] for c in full])
        speed = mean([data[(c, codec)]["logiciel"][2] / max(data[(c, codec)][q][2], 0.01) for c in full])
        ok = vm >= sw_mean - 1 and vm >= 95
        if ok and chosen is None: chosen = q
        print(f"| {q} | {vm:.2f}{' ✓' if ok else ''} | {100 * size:.0f} % | {speed:.1f}× |")
    print(f"\n**Valeur retenue ({label}) : {chosen if chosen else 'aucune (règle non atteinte)'}**")
PY
