# homestead-sync

Homestead 모드팩(1.20.1 Fabric)을 같이 하는 PC 끼리 **바뀐 파일만** 맞추는 저장소.

- `index.tsv` — 받는 쪽에 있어야 할 파일 목록과 지문(sha1)
- `files/<sha1>` — CurseForge · Modrinth 에 없는, 바뀐 파일만
- `update.sh` — 맥에서 목록과 내 파일을 비교해 다른 것만 받는다
- `install.sh` — 처음 한 번: 바탕화면에 「홈스테드 업데이트」 아이콘을 만든다

처음 한 번 (맥 터미널):

```
curl -fsSL https://raw.githubusercontent.com/chadolmin01/homestead-sync/main/install.sh | bash
```

그다음부터는 마인크래프트를 끈 뒤 바탕화면의 「홈스테드 업데이트」 를 두 번 누른다.
