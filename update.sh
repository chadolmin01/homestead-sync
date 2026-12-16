#!/bin/bash
# 홈스테드 업데이트 — 받는 사람(맥) PC 에서 돈다. 바탕화면의 「홈스테드 업데이트」 아이콘이 이것을 받아 실행한다.
#
# 하는 일
#   1) CurseForge 의 Homestead 프로필 폴더를 찾는다 (가장 최근에 실행한 것)
#   2) 올려 둔 목록(index.tsv)과 내 파일의 지문(sha1)을 한 번에 비교한다
#   3) 없거나 다른 파일만 받는다. 받은 파일도 지문을 다시 확인한 뒤에 바꾼다
#   4) 바꾸거나 지우는 파일은 .homestead-sync/backup/<날짜> 에 먼저 옮겨 둔다
#
# 내 설정은 건드리지 않는다: 설정 파일(soft)은 「예전에 받은 그대로일 때만」 새 판으로 바꾸고,
# 내가 게임에서 바꾼 설정은 그대로 둔다. 모드(strict)는 방 여는 쪽과 꼭 같아야 해서 늘 맞춘다.
#
# macOS 기본 bash 3.2 · curl · shasum · awk 만 쓴다 (설치할 것 없음).

OWNER="chadolmin01"
REPO="homestead-sync"
REF="${1:-}"

say() { printf '%s\n' "$*"; }
die() { say ""; say "⚠️  $*"; exit 1; }

if [ -z "$REF" ]; then
  REF=$(curl -fsSL "https://api.github.com/repos/$OWNER/$REPO/commits/main" 2>/dev/null | grep -m1 '"sha"' | sed -E 's/.*"sha": *"([0-9a-f]+)".*/\1/')
fi
[ -z "$REF" ] && REF="main"
RAW="${HOMESTEAD_RAW:-https://raw.githubusercontent.com/$OWNER/$REPO/$REF}"   # HOMESTEAD_RAW: 시험용

if command -v shasum >/dev/null 2>&1; then HASH="shasum -a 1"; else HASH="sha1sum"; fi

# ── 1. 프로필 폴더 찾기 ────────────────────────────────────────
INST="${HOMESTEAD_DIR:-}"
if [ -z "$INST" ]; then
  best=""; bestt=0
  for root in "$HOME/Documents/curseforge/minecraft/Instances" "$HOME/curseforge/minecraft/Instances"; do
    [ -d "$root" ] || continue
    for d in "$root"/*; do
      [ -f "$d/minecraftinstance.json" ] || continue
      case "$(basename "$d")" in Homestead*|homestead*) ;; *) continue ;; esac
      t=$(stat -f %m "$d/minecraftinstance.json" 2>/dev/null || stat -c %Y "$d/minecraftinstance.json" 2>/dev/null || echo 0)
      case "$t" in ""|*[!0-9]*) t=0 ;; esac
      if [ "$t" -gt "$bestt" ]; then best="$d"; bestt="$t"; fi
    done
  done
  INST="$best"
fi
[ -n "$INST" ] && [ -d "$INST" ] || die "CurseForge 에서 Homestead 프로필을 찾지 못했어요. (찾아본 곳: ~/Documents/curseforge/minecraft/Instances)"

say "🏡 홈스테드 업데이트"
say "   프로필: $(basename "$INST")"

# 게임이 켜져 있으면 모드 파일을 바꾸면 안 된다
if ps -axo command 2>/dev/null | grep -v grep | grep -i java | grep -qF -- "$INST"; then
  die "게임이 켜져 있어요. 마인크래프트를 끈 뒤 다시 눌러 주세요."
fi

# ── 2. 목록 받기 ─────────────────────────────────────────────
WORK=$(mktemp -d "${TMPDIR:-/tmp}/homestead-sync.XXXXXX") || die "임시 폴더를 만들지 못했어요."
trap 'rm -rf "$WORK"' EXIT
curl -fsSL --retry 2 "$RAW/index.tsv" -o "$WORK/index.tsv" || die "업데이트 목록을 받지 못했어요. 인터넷 연결을 확인해 주세요."
VER=$(head -1 "$WORK/index.tsv" | awk -F'\t' '{print $2}')
say "   올라온 판: ${VER:-?}"
say ""
say "📋 내 파일과 비교하는 중… (처음엔 30초쯤 걸려요)"

# ── 3. 내 파일 지문을 한 번에 ─────────────────────────────────
cd "$INST" || die "프로필 폴더에 들어가지 못했어요."
awk -F'\t' 'NR>1 && $1!="" && substr($1,1,1)!="#" {print $5}' "$WORK/index.tsv" | while IFS= read -r p; do
  [ -f "$p" ] && printf '%s\0' "$p"
done > "$WORK/have.lst"
: > "$WORK/local.txt"
if [ -s "$WORK/have.lst" ]; then
  xargs -0 $HASH < "$WORK/have.lst" > "$WORK/local.txt" 2>/dev/null
fi

# 어떤 파일을 받을지 · 지울지 · 건너뛸지 정한다
awk -F'\t' '
  FNR==NR { h=substr($0,1,40); p=substr($0,43); L[p]=h; next }
  FNR==1 { next }
  {
    mode=$1; sha=$2; url=$3; old=","$4","; path=$5
    if (mode=="" || substr(mode,1,1)=="#") next
    has=(path in L); h=L[path]
    if (mode=="remove") { if (has && index(old, ","h",")) print "rm\t-\t-\t"path; next }
    if (has && h==sha) next
    if (has && mode=="soft" && !index(old, ","h",")) { print "keep\t-\t-\t"path; next }
    if (url=="-") { print "miss\t-\t-\t"path; next }
    print "get\t"sha"\t"url"\t"path
  }' "$WORK/local.txt" "$WORK/index.tsv" > "$WORK/plan.tsv"

n_get=$(grep -c '^get' "$WORK/plan.tsv"); n_rm=$(grep -c '^rm' "$WORK/plan.tsv")
n_keep=$(grep -c '^keep' "$WORK/plan.tsv"); n_miss=$(grep -c '^miss' "$WORK/plan.tsv")

if [ "$n_get" = 0 ] && [ "$n_rm" = 0 ] && [ "$n_miss" = 0 ]; then
  say ""
  say "✅ 이미 최신이에요. 바꿀 파일이 없어요."
  [ "$n_keep" != 0 ] && say "   (게임에서 직접 바꾼 설정 $n_keep 개는 그대로 뒀어요)"
  exit 0
fi

# ── 4. 받기 · 지우기 ─────────────────────────────────────────
BK="$INST/.homestead-sync/backup/$(date +%Y%m%d-%H%M%S)"
backup() { mkdir -p "$BK/$(dirname "$1")" && mv -f "$1" "$BK/$1"; }

ok=0; fail=0; removed=0
say ""
[ "$n_get" != 0 ] && say "⬇️  받을 파일 $n_get 개"
while IFS="$(printf '\t')" read -r act sha url path; do
  case "$act" in
    rm)
      backup "$path" && removed=$((removed+1)) && say "   − 뺌: $path" ;;
    get)
      case "$url" in @*) u="$RAW/${url#@}" ;; *) u="$url" ;; esac
      mkdir -p "$(dirname "$path")"
      tmp="$path.homestead-download"
      if curl -fsSL --retry 2 "$u" -o "$tmp" && [ "$($HASH "$tmp" | cut -c1-40)" = "$sha" ]; then
        [ -f "$path" ] && backup "$path"
        mv -f "$tmp" "$path" && ok=$((ok+1)) && say "   + $path"
      else
        rm -f "$tmp"; fail=$((fail+1)); say "   ✗ 받지 못함: $path"
      fi ;;
  esac
done < "$WORK/plan.tsv"

say ""
say "✅ 끝났어요. 받은 파일 $ok 개 · 뺀 파일 $removed 개"
[ "$n_keep" != 0 ] && say "   게임에서 직접 바꾼 설정 $n_keep 개는 그대로 뒀어요."
[ -d "$BK" ] && say "   바뀌기 전 파일은 프로필 폴더의 .homestead-sync/backup 에 있어요."
if [ "$n_miss" != 0 ]; then
  say ""
  say "⚠️  이 파일 $n_miss 개는 업데이트로 받을 수 없어요 (처음 설치 zip 에만 있음):"
  grep '^miss' "$WORK/plan.tsv" | cut -f4 | head -5 | sed 's/^/     /'
  say "   게임이 잘 되면 괜찮고, 안 되면 전체 zip 을 다시 받아 주세요."
fi
[ "$fail" != 0 ] && die "$fail 개를 받지 못했어요. 잠시 뒤 다시 눌러 주세요."
exit 0
