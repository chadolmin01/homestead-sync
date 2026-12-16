#!/bin/bash
# 처음 한 번만: 터미널에 아래 한 줄을 붙여 넣으면 바탕화면에 「홈스테드 업데이트」 아이콘을 만들고 바로 한 번 업데이트한다.
#   curl -fsSL https://raw.githubusercontent.com/chadolmin01/homestead-sync/main/install.sh | bash

OWNER="chadolmin01"
REPO="homestead-sync"
CMD="$HOME/Desktop/홈스테드 업데이트.command"

cat > "$CMD" <<'EOF'
#!/bin/bash
# 홈스테드 업데이트 — 마인크래프트를 끈 뒤 두 번 눌러 실행한다.
O="chadolmin01"; R="homestead-sync"
REF=$(curl -fsSL "https://api.github.com/repos/$O/$R/commits/main" 2>/dev/null | grep -m1 '"sha"' | sed -E 's/.*"sha": *"([0-9a-f]+)".*/\1/')
[ -z "$REF" ] && REF="main"
S="${TMPDIR:-/tmp}/homestead-update.sh"
if curl -fsSL "https://raw.githubusercontent.com/$O/$R/$REF/update.sh" -o "$S"; then
  bash "$S" "$REF"
else
  echo "⚠️  업데이트 프로그램을 받지 못했어요. 인터넷 연결을 확인해 주세요."
fi
echo
read -n 1 -s -r -p "아무 키나 누르면 끝나요. 이 창은 닫아도 돼요."
echo
EOF
chmod +x "$CMD"

echo "🏡 바탕화면에 「홈스테드 업데이트」 아이콘을 만들었어요."
echo "   다음부터는 마인크래프트를 끈 뒤 그 아이콘을 두 번 누르면 돼요."
echo
bash "$CMD" </dev/tty
