# Helpers pour les tests de vconv (sourcé par test_vconv.sh). bash 3.2.

TESTS_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
VCONV="$TESTS_DIR/../vconv"

# make_clip <fichier> [--size WxH] [--secs N] [--no-audio] [--pcm] [--tenbit]
make_clip() {
  local f=$1; shift
  local size=640x360 secs=2 audio=aac pixfmt=yuv420p vcodec=libx264
  while [ $# -gt 0 ]; do
    case "$1" in
      --size) size=$2; shift ;;
      --secs) secs=$2; shift ;;
      --no-audio) audio=none ;;
      --pcm) audio=pcm ;;
      --tenbit) pixfmt=yuv420p10le; vcodec=libx265 ;;
    esac
    shift
  done
  local a=()
  case "$audio" in
    aac) a=(-f lavfi -i "sine=frequency=440:duration=$secs") ;;
    pcm) a=(-f lavfi -i "sine=frequency=440:duration=$secs") ;;
  esac
  local ac=()
  case "$audio" in
    aac) ac=(-c:a aac -b:a 96k) ;;
    pcm) ac=(-c:a pcm_s16le) ;;
  esac
  local vx=()
  [ "$vcodec" = libx265 ] && vx=(-x265-params log-level=error)
  ffmpeg -nostdin -hide_banner -loglevel error -y \
    -f lavfi -i "testsrc2=size=$size:rate=25:duration=$secs" ${a[@]+"${a[@]}"} \
    -c:v "$vcodec" ${vx[@]+"${vx[@]}"} -preset ultrafast -pix_fmt "$pixfmt" ${ac[@]+"${ac[@]}"} \
    -shortest "$f" || { _fail "make_clip : $f"; return 1; }
}

# probe <fichier> <entrée> [flux, défaut v:0]   ex. probe out.mp4 stream=codec_name
probe() {
  local sel=${3:-v:0}
  ffprobe -v error -select_streams "$sel" -show_entries "$2" \
    -of default=nw=1:nk=1 "$1" 2>/dev/null | head -1
}

_fail() { printf '    échec : %s\n' "$*" >&2; FAILED=1; }
assert_eq() { [ "$1" = "$2" ] || _fail "${3:-valeur} : attendu «$2», obtenu «$1»"; }
assert_file() { [ -f "$1" ] || _fail "fichier absent : $1"; }
assert_no_file() { [ ! -e "$1" ] || _fail "fichier présent : $1"; }
assert_contains() { case "$1" in *"$2"*) ;; *) _fail "«$2» absent de : $1" ;; esac; }
assert_ne() { [ "$1" != "$2" ] || _fail "${3:-valeur} : ne devait pas valoir «$2»"; }
