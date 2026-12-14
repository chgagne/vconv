#!/bin/bash
# Tests de vconv. Usage : tests/test_vconv.sh [test_nom ...]
# Sans argument : lance toutes les fonctions test_*. Code ≠ 0 si un échec.

set -u
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"

# --- Comportement de base ---------------------------------------------------

test_default_output() {
  make_clip clip.mkv
  "$VCONV" -p ultrafast clip.mkv >/dev/null 2>&1; assert_eq $? 0 code
  assert_file clip_conv.mp4
  assert_eq "$(probe clip_conv.mp4 stream=codec_name)" h264 codec
  assert_eq "$(probe clip_conv.mp4 stream=codec_tag_string)" avc1 tag
  assert_eq "$(probe clip_conv.mp4 stream=codec_name a:0)" aac audio
}

test_hevc() {
  make_clip clip.mkv
  "$VCONV" -x -p ultrafast clip.mkv >/dev/null 2>&1; assert_eq $? 0 code
  assert_eq "$(probe clip_conv.mp4 stream=codec_name)" hevc codec
  assert_eq "$(probe clip_conv.mp4 stream=codec_tag_string)" hvc1 tag
}

test_tenbit_hevc() {
  make_clip clip.mkv --tenbit
  "$VCONV" -x -p ultrafast clip.mkv >/dev/null 2>&1; assert_eq $? 0 code
  assert_eq "$(probe clip_conv.mp4 stream=pix_fmt)" yuv420p10le pix_fmt
}

test_no_audio() {
  make_clip clip.mkv --no-audio
  "$VCONV" -p ultrafast clip.mkv >/dev/null 2>&1; assert_eq $? 0 code
  assert_file clip_conv.mp4
  assert_eq "$(probe clip_conv.mp4 stream=codec_type a)" "" "flux audio"
}

test_pcm_audio() {
  make_clip clip.mov --pcm
  assert_eq "$(probe clip.mov stream=codec_name a:0)" pcm_s16le "audio source"
  "$VCONV" -p ultrafast clip.mov >/dev/null 2>&1; assert_eq $? 0 code
  assert_eq "$(probe clip_conv.mp4 stream=codec_name a:0)" aac audio
}

test_exists_needs_force() {
  make_clip clip.mkv
  echo garde > clip_conv.mp4
  "$VCONV" -p ultrafast clip.mkv >/dev/null 2>err; assert_ne $? 0 code
  assert_contains "$(cat err)" "existe déjà"
  assert_eq "$(cat clip_conv.mp4)" garde "contenu préservé"
}

test_force_overwrites() {
  make_clip clip.mkv
  echo garde > clip_conv.mp4
  "$VCONV" -f -p ultrafast clip.mkv >/dev/null 2>&1; assert_eq $? 0 code
  assert_eq "$(probe clip_conv.mp4 stream=codec_name)" h264 codec
}

test_missing_input() {
  "$VCONV" absent.mkv >/dev/null 2>err; assert_ne $? 0 code
  assert_contains "$(cat err)" introuvable
}

# --- Sortie -o et lot (tâche 2) --------------------------------------------

test_output_option() {
  make_clip clip.mkv; mkdir x
  "$VCONV" -p ultrafast -o x/y.mp4 clip.mkv >/dev/null 2>&1; assert_eq $? 0 code
  assert_file x/y.mp4; assert_no_file clip_conv.mp4
  "$VCONV" -p ultrafast -o x/z clip.mkv >/dev/null 2>&1; assert_eq $? 0 "code sans extension"
  assert_file x/z.mp4
}

test_output_dir_batch() {
  make_clip a.mkv; make_clip b.mov; mkdir out
  "$VCONV" -p ultrafast -o out a.mkv b.mov >/dev/null 2>&1; assert_eq $? 0 code
  assert_file out/a_conv.mp4; assert_file out/b_conv.mp4
}

test_folder_input() {
  mkdir d; make_clip d/a.mov; make_clip d/b.MKV; echo x > d/notes.txt
  echo garde > d/a_conv.mp4
  "$VCONV" -p ultrafast d >out 2>&1; assert_eq $? 0 code
  assert_file d/b_conv.mp4
  assert_eq "$(cat d/a_conv.mp4)" garde "a sauté"
  assert_no_file d/notes_conv.mp4; assert_no_file d/a_conv_conv.mp4
  assert_contains "$(cat out)" "1 réussi"
  assert_contains "$(cat out)" "1 sauté"
}

test_batch_continues_after_failure() {
  make_clip good.mkv; echo "pas une vidéo" > bad.mp4
  "$VCONV" -p ultrafast bad.mp4 good.mkv >out 2>&1; assert_ne $? 0 code
  assert_file good_conv.mp4; assert_no_file bad_conv.mp4
  assert_contains "$(cat out)" "1 échoué"
}

test_output_file_with_many_inputs_fails() {
  make_clip a.mkv; make_clip b.mkv
  "$VCONV" -p ultrafast -o x.mp4 a.mkv b.mkv >/dev/null 2>&1; assert_ne $? 0 code
  assert_no_file x.mp4; assert_no_file a_conv.mp4
}

test_odd_names() {
  make_clip "l'été - copie.mov"; make_clip ./-clip.mp4
  "$VCONV" -p ultrafast -- "l'été - copie.mov" -clip.mp4 >/dev/null 2>&1; assert_eq $? 0 code
  assert_file "l'été - copie_conv.mp4"; assert_file ./-clip_conv.mp4
}

test_output_equals_input() {
  make_clip clip.mp4
  "$VCONV" -p ultrafast -f -o clip.mp4 clip.mp4 >/dev/null 2>err; assert_ne $? 0 code
  assert_contains "$(cat err)" "fichier d'entrée"
}

# --- Plafond de résolution (tâche 3) ----------------------------------------

test_maxres_landscape() {
  make_clip clip.mkv --size 1280x720
  "$VCONV" -p ultrafast -r 480 clip.mkv >/dev/null 2>&1; assert_eq $? 0 code
  local w h; w=$(probe clip_conv.mp4 stream=width); h=$(probe clip_conv.mp4 stream=height)
  assert_eq "$h" 480 hauteur
  assert_eq $((w % 2)) 0 "largeur paire"
  case "$w" in 852|854) ;; *) _fail "largeur $w" ;; esac
}

test_maxres_portrait() {
  make_clip clip.mkv --size 720x1280
  "$VCONV" -p ultrafast -r 480 clip.mkv >/dev/null 2>&1; assert_eq $? 0 code
  assert_eq "$(probe clip_conv.mp4 stream=width)" 480 largeur
  case "$(probe clip_conv.mp4 stream=height)" in 852|854) ;; *) _fail "hauteur" ;; esac
}

test_maxres_no_upscale() {
  make_clip clip.mkv
  "$VCONV" -p ultrafast -r 720 clip.mkv >/dev/null 2>&1; assert_eq $? 0 code
  assert_eq "$(probe clip_conv.mp4 stream=width)x$(probe clip_conv.mp4 stream=height)" 640x360 taille
}

test_maxres_invalid() {
  make_clip clip.mkv
  "$VCONV" -r 999 clip.mkv >/dev/null 2>&1; assert_ne $? 0 code
  assert_no_file clip_conv.mp4
}

# --- Encodage matériel (tâche 4) --------------------------------------------

test_hw_h264() {
  make_clip clip.mkv
  "$VCONV" -H clip.mkv >out 2>&1; assert_eq $? 0 code
  assert_eq "$(probe clip_conv.mp4 stream=codec_name)" h264 codec
  assert_eq "$(probe clip_conv.mp4 stream=codec_tag_string)" avc1 tag
  assert_contains "$(cat out)" matériel
}

test_hw_hevc() {
  make_clip clip.mkv
  "$VCONV" -H -x clip.mkv >/dev/null 2>&1; assert_eq $? 0 code
  assert_eq "$(probe clip_conv.mp4 stream=codec_name)" hevc codec
  assert_eq "$(probe clip_conv.mp4 stream=codec_tag_string)" hvc1 tag
}

test_hw_hevc_tenbit() {
  make_clip clip.mkv --tenbit
  "$VCONV" -H -x clip.mkv >/dev/null 2>&1; assert_eq $? 0 code
  assert_eq "$(probe clip_conv.mp4 stream=profile)" "Main 10" profil
  case "$(probe clip_conv.mp4 stream=pix_fmt)" in yuv420p10le|p010le) ;; *) _fail "pix_fmt" ;; esac
}

test_hw_preset_warns() {
  make_clip clip.mkv
  "$VCONV" -H -p fast clip.mkv >/dev/null 2>err; assert_eq $? 0 code
  assert_contains "$(cat err)" preset
}

test_hw_q_range() {
  make_clip clip.mkv
  "$VCONV" -H -q 0 clip.mkv >/dev/null 2>&1; assert_ne $? 0 "code q=0"
  "$VCONV" -H -q 101 clip.mkv >/dev/null 2>&1; assert_ne $? 0 "code q=101"
  assert_no_file clip_conv.mp4
}

# --- Mode --machine et SIGTERM (tâche 5) ------------------------------------

TAB=$'\t'
# Vérifie que chaque ligne de stdout a une forme connue du protocole.
check_machine_lines() {
  local bad
  bad=$(grep -v -E "^(BATCH${TAB}[0-9]+|START${TAB}[0-9]+${TAB}[^${TAB}]+${TAB}[^${TAB}]+${TAB}(-1|[0-9]+(\.[0-9]+)?)|PROG${TAB}[0-9]+${TAB}(-1|[0-9]+)${TAB}[^${TAB}]*${TAB}-?[0-9]+|DONE${TAB}[0-9]+${TAB}[0-9]+${TAB}[0-9]+${TAB}[0-9]+(\.[0-9]+)?|SKIP${TAB}[0-9]+${TAB}[^${TAB}]+${TAB}[^${TAB}]*|FAIL${TAB}[0-9]+${TAB}[^${TAB}]+${TAB}[^${TAB}]*|END${TAB}[0-9]+${TAB}[0-9]+${TAB}[0-9]+)$" "$1")
  [ -z "$bad" ] || _fail "lignes hors protocole : $bad"
}

test_machine_single() {
  make_clip clip.mkv
  "$VCONV" --machine -p ultrafast clip.mkv >out 2>/dev/null; assert_eq $? 0 code
  check_machine_lines out
  assert_eq "$(sed -n 1p out)" "BATCH${TAB}1" BATCH
  assert_contains "$(sed -n 2p out)" "START${TAB}1${TAB}clip.mkv${TAB}clip_conv.mp4${TAB}2"
  grep -q "^PROG${TAB}1${TAB}" out || _fail "aucune ligne PROG"
  grep -q "^DONE${TAB}1${TAB}" out || _fail "aucune ligne DONE"
  assert_eq "$(tail -1 out)" "END${TAB}1${TAB}0${TAB}0" END
}

test_machine_batch_skip_fail() {
  make_clip a.mkv; make_clip b.mkv; echo garde > b_conv.mp4; echo texte > c.mp4
  "$VCONV" --machine -p ultrafast a.mkv b.mkv c.mp4 >out 2>/dev/null; assert_ne $? 0 code
  check_machine_lines out
  grep -q "^SKIP${TAB}2${TAB}b.mkv${TAB}" out || _fail "SKIP 2"
  grep -q "^FAIL${TAB}3${TAB}c.mp4${TAB}" out || _fail "FAIL 3"
  assert_eq "$(tail -1 out)" "END${TAB}1${TAB}1${TAB}1" END
}

test_machine_unknown_duration() {
  make_clip clip.mp4
  ffmpeg -nostdin -v error -i clip.mp4 -an -c:v copy -bsf:v h264_mp4toannexb clip.h264
  assert_eq "$(ffprobe -v error -show_entries format=duration -of default=nw=1:nk=1 clip.h264)" N/A "durée source"
  "$VCONV" --machine -p ultrafast clip.h264 >out 2>/dev/null; assert_eq $? 0 code
  check_machine_lines out
  grep -q "^START${TAB}1${TAB}.*${TAB}-1$" out || _fail "START sans -1"
  grep -q "^PROG${TAB}1${TAB}-1${TAB}" out || _fail "PROG sans -1"
  grep -q "^DONE${TAB}1${TAB}" out || _fail "aucune ligne DONE"
}

test_sigterm_cleanup() {
  make_clip clip.mkv --size 1280x720 --secs 20
  "$VCONV" --machine -p veryslow "$PWD/clip.mkv" >out 2>/dev/null &
  local pid=$! k=0
  while ! grep -q '^PROG' out && [ $k -lt 300 ]; do sleep 0.1; k=$((k + 1)); done
  grep -q '^PROG' out || _fail "aucune progression avant SIGTERM"
  kill -TERM $pid
  k=0
  while kill -0 $pid 2>/dev/null && [ $k -lt 20 ]; do sleep 0.1; k=$((k + 1)); done
  kill -0 $pid 2>/dev/null && { _fail "toujours vivant 2 s après SIGTERM"; kill -9 $pid; }
  wait $pid; local code=$?
  case $code in 143|130) ;; *) _fail "code $code" ;; esac
  sleep 0.2
  assert_no_file clip_conv.mp4
  pgrep -f "$PWD/clip_conv.mp4" >/dev/null && { _fail "ffmpeg restant"; pkill -f "$PWD/clip_conv.mp4"; }
  return 0
}

# --- Corrections de la relecture finale -------------------------------------

test_sigterm_hevc_fast() {
  make_clip clip.mkv --size 3840x2160 --secs 10
  "$VCONV" --machine -x "$PWD/clip.mkv" >out 2>/dev/null &
  local pid=$! k=0
  while ! grep -q '^PROG' out && [ $k -lt 300 ]; do sleep 0.1; k=$((k + 1)); done
  sleep 2
  kill -TERM $pid
  k=0
  while kill -0 $pid 2>/dev/null && [ $k -lt 20 ]; do sleep 0.1; k=$((k + 1)); done
  kill -0 $pid 2>/dev/null && { _fail "toujours vivant 2 s après SIGTERM"; wait $pid; }
  wait $pid 2>/dev/null
  sleep 0.2
  assert_no_file clip_conv.mp4
  return 0
}

test_mixed_audio_tracks() {
  make_clip base.mkv
  ffmpeg -nostdin -v error -i base.mkv -f lavfi -i "sine=frequency=880:duration=2" \
    -map 0:v -map 0:a -map 1:a -c:v copy -c:a:0 copy -c:a:1 pcm_s16le mixed.mov
  assert_eq "$(probe mixed.mov stream=codec_name a:1)" pcm_s16le "piste 2 source"
  "$VCONV" -p ultrafast mixed.mov >/dev/null 2>&1; assert_eq $? 0 code
  assert_eq "$(probe mixed_conv.mp4 stream=codec_name a:0)" aac "piste 1"
  assert_eq "$(probe mixed_conv.mp4 stream=codec_name a:1)" aac "piste 2"
}

# --- Entrelacé, HDR, Ogg (essais sur vraies vidéos) -------------------------

# Nombre d'images jugées entrelacées par idet (détection sur plusieurs images).
interlaced_frames() {
  ffmpeg -nostdin -hide_banner -i "$1" -vf idet -an -f null - 2>&1 \
    | awk '/Multi frame detection/ { for (i = 1; i <= NF; i++) { if ($i == "TFF:") t = $(i+1); if ($i == "BFF:") b = $(i+1) } } END { print t + b }'
}

test_deinterlace() {
  # Vrai contenu entrelacé : deux instants par image (champs tissés), marqué TFF.
  ffmpeg -nostdin -v error -f lavfi -i "testsrc2=size=720x576:rate=50:duration=2" \
    -vf "tinterlace=interleave_top,setfield=tff" -flags +ildct+ilme \
    -c:v libx264 -x264-params interlaced=1:tff=1 -preset ultrafast -crf 10 clip.mkv
  case "$(probe clip.mkv stream=field_order)" in tt|bb|tb|bt) ;; *) _fail "source non marquée entrelacée" ;; esac
  local before; before=$(interlaced_frames clip.mkv)
  [ "${before:-0}" -gt 20 ] || _fail "idet ne voit pas la source comme entrelacée ($before)"
  "$VCONV" -p ultrafast clip.mkv >out 2>&1; assert_eq $? 0 code
  assert_contains "$(cat out)" "désentrelacé"
  local after; after=$(interlaced_frames clip_conv.mp4)
  [ "${after:-99}" -lt 5 ] || _fail "sortie encore entrelacée ($after images)"
}

test_progressive_not_deinterlaced() {
  make_clip clip.mkv
  "$VCONV" -p ultrafast clip.mkv >out 2>&1; assert_eq $? 0 code
  case "$(cat out)" in *désentrelacé*) _fail "désentrelacement inutile" ;; esac
}

make_hdr_clip() {  # make_hdr_clip <fichier> : 10 bits, PQ, BT.2020
  ffmpeg -nostdin -v error -f lavfi -i "testsrc2=size=640x360:rate=25:duration=2" \
    -vf "format=yuv420p10le,setparams=color_primaries=bt2020:color_trc=smpte2084:colorspace=bt2020nc" \
    -c:v libx265 -x265-params log-level=error -preset ultrafast "$1"
  [ "$(probe "$1" stream=color_transfer)" = smpte2084 ] || _fail "clip HDR sans étiquette PQ"
}

test_hdr_keeps_hevc_10bit() {
  make_hdr_clip clip.mkv
  "$VCONV" -p ultrafast clip.mkv >/dev/null 2>err; assert_eq $? 0 code
  assert_contains "$(cat err)" HDR
  assert_eq "$(probe clip_conv.mp4 stream=codec_name)" hevc codec
  assert_eq "$(probe clip_conv.mp4 stream=pix_fmt)" yuv420p10le pix_fmt
  assert_eq "$(probe clip_conv.mp4 stream=color_transfer)" smpte2084 transfert
  assert_eq "$(probe clip_conv.mp4 stream=codec_tag_string)" hvc1 tag
}

test_hdr_hw_keeps_hevc_10bit() {
  make_hdr_clip clip.mkv
  "$VCONV" -H clip.mkv >/dev/null 2>&1; assert_eq $? 0 code
  assert_eq "$(probe clip_conv.mp4 stream=codec_name)" hevc codec
  assert_eq "$(probe clip_conv.mp4 stream=profile)" "Main 10" profil
  assert_eq "$(probe clip_conv.mp4 stream=color_transfer)" smpte2084 transfert
}

test_sdr_tenbit_stays_h264() {
  make_clip clip.mkv --tenbit
  "$VCONV" -p ultrafast clip.mkv >/dev/null 2>&1; assert_eq $? 0 code
  assert_eq "$(probe clip_conv.mp4 stream=codec_name)" h264 "codec (10 bits SDR)"
}

test_folder_takes_ogg() {
  mkdir d
  ffmpeg -nostdin -v error -f lavfi -i "testsrc2=size=320x240:rate=25:duration=1" -c:v libvpx d/a.ogv
  ffmpeg -nostdin -v error -f lavfi -i "testsrc2=size=320x240:rate=25:duration=1" -c:v libvpx d/b.ogg
  "$VCONV" -p ultrafast d >/dev/null 2>&1; assert_eq $? 0 code
  assert_file d/a_conv.mp4; assert_file d/b_conv.mp4
}

# --- Lanceur ----------------------------------------------------------------

if [ $# -gt 0 ]; then tests=("$@")
else tests=($(declare -F | awk '{print $3}' | grep '^test_')); fi

pass=0 fail=0 failed_names=''
root=$(mktemp -d -t vconv-tests)
for t in "${tests[@]}"; do
  d="$root/$t"; mkdir -p "$d"
  if ( cd "$d" && FAILED=0 && { "$t"; [ "$FAILED" -eq 0 ]; } ); then
    pass=$((pass + 1)); printf 'ok    %s\n' "$t"
  else
    fail=$((fail + 1)); failed_names="$failed_names $t"; printf 'ÉCHEC %s\n' "$t"
  fi
done
rm -rf "$root"
printf '\n%d réussis, %d échoués%s\n' "$pass" "$fail" "${failed_names:+ :$failed_names}"
[ "$fail" -eq 0 ]
