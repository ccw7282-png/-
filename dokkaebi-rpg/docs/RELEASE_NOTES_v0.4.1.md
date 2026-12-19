# 도깨비전: 여명록 — v0.4.1 릴리즈 노트

**v0.4.1 — 신규 K-판타지 인스트루멘탈 메인 BGM 교체 + HUD BGM ON/OFF 토글**

## 1. 신규 메인 BGM — `assets/sfx/bgm_field.mp3` (90초, 루프)
- 기존 단순 합성음 `bgm.wav` 대신 새로 만든 **K-판타지 인스트루멘탈 배경음**(90초, MP3 192 kbps)을 메인 BGM으로 교체했습니다.
- `scripts/Sfx.gd`가 `res://assets/sfx/bgm_field.mp3`를 로드하고, 임포트 설정(`bgm_field.mp3.import`: `loop=true`, Godot 4.8 `AudioStreamMP3`)과 런타임(`AudioStreamMP3.loop = true`) 양쪽에서 **끊김 없는 루프 재생**을 보장합니다. `finished` 시그널 폴백(재생)도 유지합니다.
- 볼륨은 효과음과 잘 어우러지도록 **`-11.0 dB`**(`Sfx.BGM_VOLUME_DB`, 기존 -13 dB에서 조정)로 설정했습니다.
- `bgm.wav`는 임포트 실패 시 폴백 경로로만 남겨 두었습니다.

## 2. BGM ON/OFF 토글 — HUD 상단 [BGM] 버튼
- HUD 상단 버튼 줄(절전 버튼과 지역 이동 버튼 사이)에 작은 **`BGM ON` / `BGM OFF` 토글 버튼**(36×42)을 추가했습니다.
  - 켜짐: 금색 테두리 + `BGM` 금색 + `ON` 초록, 꺼짐: 회색 테두리 + `OFF`.
  - 탭할 때마다 `Sfx.set_music_on(not Sfx.music_on)`이 호출되고, 클릭음과 함께 **"배경음악 켜짐/꺼짐"** 토스트가 표시됩니다.
- `Sfx.set_music_on(enabled: bool)` 신규 API: 켜면 BGM을 이어서 재생, 끄면 정지. `Sfx.music_on` 상태와 연동됩니다.
- 기존 HUD 버튼과 겹치지 않도록 배치를 검증했습니다(비경·전장·절전·지역 이동·메뉴·프리셋·영단 등과 비충돌).

## 검증
- Godot 4.8 headless 자동 테스트: **passes=523, fails=0** (`tests/Test.tscn`, 3회 연속 동일) — 기존 510개 + v0.4.1 신규 13개(BGM 플레이어/스트림 로드, `AudioStreamMP3` 임포트 확인, 볼륨 -11.0 dB, 루프 `loop=true`, 초기 `music_on=true`·재생 중, HUD BGM 버튼 렉트·비충돌, `set_music_on(false/true)` 정지·재생, HUD 버튼 탭으로 OFF→ON 전환·토스트·리드로우).
- WebGL2 Playwright(Chromium SwiftShader) 세션 A·B: 타이틀 → 인게임 → HUD BGM 토글 ON→OFF→ON → 메뉴 → 필드, **콘솔 오류 0건 / 요청 실패 0건, 오디오·리소스 오류 0건**. 스크린샷 5장(`docs/screenshots_v0.4.1/`: 타이틀 v0.4.1, HUD BGM ON, OFF 토스트, ON 복귀, 메뉴 헤더).
- APK: `dokkaebi-rpg-v0.4.1.apk` — `com.siuju.dokkaebirpg`, versionName **0.4.1**, versionCode **5**, targetSdk 36, arm64-v8a, 동일 키스토어(`/workspace/.android/dokkaebi-release.keystore`) 서명, `apksigner verify` v2/v3 통과.
