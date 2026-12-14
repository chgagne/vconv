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
