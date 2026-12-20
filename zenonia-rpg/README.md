# 크로노 블레이드: 시공의 각성 (v0.2.0)

《제노니아5》 도전기의 시스템(직업·스킬 계수·맵 동선·보스 패턴·장비 등급/제련/진화/강화석/세트·페어리·시공의 틈·헬 모드)을 **100% 오리지널 이름과 새로 제작한 AI SD 아트·사운드**로 구현한 Godot 4.8 순수 2D 액션 RPG입니다.

## v0.2.0 변경 요약
- **인게임 SD 그래픽 전면 교체**: 4직업·NPC 7종·보스 13종(쿰가르 전용)·몬스터 50종·페어리 4속성 AI SD 일러스트 + 11테마 AI seamless 타일 배경 + 필드 오브젝트 16종 + 타원 그림자·공격 잔상.
- **밸런스 정밀 재현**: Lv.1~120 사냥/보스/시공의 틈 시뮬레이션(`scripts/Balance.gd`)으로 4직업 정체성·TTK·헬 난이도 점프·드랍률·제련 곡선 조율. 최대 레벨 120.
- **신규 시스템**: 메인 18 + 서브 8 퀘스트, 대장장이 조합서(제작) 8종, 비동기 PvP 아레나(투장/성전·랭킹), 암상인(Lv.90+ 랜덤 장비·세트).
- **UI 겹침 수정**: 월드맵 TEST↔X, 지역명 잘림, 스킬 라벨 겹침, 마을 타이틀↔NPC 라벨.
- 자세한 내용은 `RELEASE_NOTES_v0.2.0.md`, 수치·시뮬레이션 표는 `research/zenonia5_data.md`.

## 실행
- Android: 릴리즈 APK `chrono-action-v0.2.0.apk` (패키지 `com.siuju.zenoniarpg`, versionCode 2 / versionName 0.2.0) 설치
- PC/웹: Godot 4.8로 `project.godot` 열기 또는 Web 내보내기(`build/web/index.html`)

## 조작
- 이동: 좌하단 가상 조이스틱 (PC: WASD/방향키)
- 평타(4단 콤보): 우하단 큰 빨간 버튼 (PC: J/Space, 길게 누르면 연타)
- 스킬 4슬롯: 부채꼴 버튼 4개 (PC: 1~4) — 라벨은 버튼 바깥 부채꼴에 표시
- 무적 대시: 청록 버튼 (PC: K) · 물약: Q
- AUTO 사냥: 하단 가운데 AUTO (PC: T) · NPC 대화: 접근 또는 F
- 상단 메뉴(8): 지도 · 가방 · 스킬 · 제련 · 상점 · 퀘스트 · 아레나 · TEST

## 폴더
- `scripts/` — GameData(원작 수치·퀘스트·레시피)·Balance(밸런스 시뮬)·Arena(비동기 PvP)·Player·Monster·World·Fx·HUD·Menu·TitleScreen·ClassSelect·Game·Sfx
- `assets/` — AI SD 스프라이트(player/npc/boss/mon/fairy), 타일 텍스처·월드 배경(bg_*.jpg), 오브젝트 PNG 16종, 아이콘, BGM 5곡·SFX 37종, 한글 폰트(Noto Sans/Serif KR)
- `art_src/` — AI 키아트·스프라이트·타일·오디오 생성 스크립트(`gen_ai_v2.py`, `gen_v2_assets.py`) 및 원본
- `research/zenonia5_data.md` — 원작 데이터 수집·오리지널 명칭 매핑·Lv.1~120 밸런스 시뮬레이션 표
- `tests/TestRunner.gd` — 헤드리스 자동 테스트 250항목
- `tools/build_apk.sh` · `tools/web_shot.py` — APK 빌드 / 웹 화면 검수 스크린샷(3세션)
- `docs/screenshots/` — WebGL2 Playwright 실제 화면 스크린샷 33장

## 테스트
```bash
$GODOT --headless --path . tests/Test.tscn   # TESTS_DONE passes=250 fails=0
```

## 저작권
원작 《제노니아5》의 이미지·오디오·고유명사를 일절 사용하지 않았습니다. 모든 명칭·아트·사운드는 본 프로젝트의 오리지널 제작물입니다.
