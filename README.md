# homestead-sync

Homestead 모드팩(1.20.1 Fabric)을 같이 하는 PC 끼리 **바뀐 파일만** 맞추는 저장소.

**받는 쪽은 크롬에서 https://homestead.up.railway.app 를 열고 버튼만 누른다.**
처음 한 번 문서 → curseforge 폴더를 고르면, 그다음부터는 「업데이트」 하나다. (사파리는 안 된다)

- `index.tsv` — 받는 쪽에 있어야 할 파일 목록과 지문(sha1)
- `files/<sha1>` — CurseForge · Modrinth 에 없는, 바뀐 파일만
- 웹페이지 — 목록과 내 파일을 비교해 다른 것만 받는다. CurseForge 파일은 그 판 목록에 있는 주소만 서버가 중계한다.

터미널을 쓸 수 있으면 (예비):

```
curl -fsSL https://raw.githubusercontent.com/chadolmin01/homestead-sync/main/install.sh | bash
```

바탕화면에 「홈스테드 업데이트」 아이콘이 생기고, 그다음부터는 그것을 두 번 누른다.
