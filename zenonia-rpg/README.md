# 크로노 블레이드: 시공의 각성 (v0.3.0)

《제노니아5》 도전기의 시스템(직업·스킬 계수·맵 동선·보스 패턴·장비 등급/제련/진화/강화석/세트·페어리·시공의 틈·헬 모드)을 **100% 오리지널 이름과 새로 제작한 AI SD 아트·사운드**로 구현한 Godot 4.8 순수 2D 액션 RPG입니다.

## v0.3.0 변경 요약
- **탄막·스킬 이펙트 2차 업그레이드**: 투사체 8스타일(화염·암흑·번개·얼음·신성·독·기공·총탄) 코어+3중 후광+트레일, 초승달 검기 궤적(강타 확장), 스킬 발동 이중 회전 룬 오라, 피격 넉백 강화(220)+백색 플래시+반동 스쿼치+충격 링/스파크.
- **AI 엠블럼 아이콘 44종**: 스킬 20·패시브 6·장비 9·아이템 7·평타·대시 아이콘을 128×128 AI 엠블럼으로 전면 교체(`art_src/gen_v3_icons.py`).
- **NPC 라벨 정리**: 마을 NPC 7명 라벨 위치/오프셋 + 가독성 배경 플레이트 — HUD 패널·토스트·건물과 겹침 없음.
- **가방 대량 정리(실플레이 피드백)**: 등급 선택 칩(노멀~레전드) + [선택 등급 일괄 판매] + [선택 등급 일괄 합성] + [최고 장비 자동착용].
- **고층 밸런스**: 헬 모드 묘지 몹·모르그, 시공의 틈 31~50층(Lv.120 상한+층별 스케일), 아레나 심층(최상위 3연전) 4직업 검증·튜닝.
- 자세한 내용은 `RELEASE_NOTES_v0.3.0.md`, 수치·시뮬레이션 표는 `research/zenonia5_data.md`.

## 실행
- Android: 릴리즈 APK `chrono-action-v0.3.0.apk` (패키지 `com.siuju.zenoniarpg`, versionCode 3 / versionName 0.3.0) 설치
- PC/웹: Godot 4.8로 `project.godot` 열기 또는 Web 내보내기(`build/web/index.html`)

## 조작
- 이동: 좌하단 가상 조이스틱 (PC: WASD/방향키)
- 평타(4단 콤보): 우하단 큰 빨간 버튼 (PC: J/Space, 길게 누르면 연타)
- 스킬 4슬롯: 부채꼴 버튼 4개 (PC: 1~4) — 라벨은 버튼 바깥 부채꼴에 표시
- 무적 대시: 청록 버튼 (PC: K) · 물약: Q
- AUTO 사냥: 하단 가운데 AUTO (PC: T) · NPC 대화: 접근 또는 F
- 상단 메뉴(8): 지도 · 가방 · 스킬 · 제련 · 상점 · 퀘스트 · 아레나 · TEST
- 가방 상단: 등급 칩 토글 → 선택 등급 일괄 판매/일괄 합성 · 최고 장비 자동착용

## 폴더
- `scripts/` — GameData(원작 수치·퀘스트·레시피)·Balance(밸런스 시뮬)·Arena(비동기 PvP)·Player·Monster·World·Fx·HUD·Menu·TitleScreen·ClassSelect·Game·Sfx
- `assets/` — AI SD 스프라이트(player/npc/boss/mon/fairy), 타일 텍스처·월드 배경(bg_*.jpg), 오브젝트 PNG 16종, AI 엠블럼 아이콘 44종(128px), BGM 5곡·SFX 37종, 한글 폰트(Noto Sans/Serif KR)
- `art_src/` — AI 키아트·스프라이트·타일·아이콘·오디오 생성 스크립트(`gen_ai_v2.py`, `gen_v2_assets.py`, `gen_v3_icons.py`) 및 시트 원본
- `research/zenonia5_data.md` — 원작 데이터 수집·오리지널 명칭 매핑·Lv.1~120 밸런스 시뮬레이션 표
- `tests/TestRunner.gd` — 헤드리스 자동 테스트 326항목
- `tools/build_apk.sh` · `tools/web_shot.py` · `tools/web_shot_v3.py` — APK 빌드 / 웹 화면 검수 스크린샷
- `docs/screenshots/` — WebGL2 Playwright 실제 화면 스크린샷 57장

## 테스트
```bash
$GODOT --headless --path . tests/Test.tscn   # TESTS_DONE passes=326 fails=0
```

## 저작권
원작 《제노니아5》의 이미지·오디오·고유명사를 일절 사용하지 않았습니다. 모든 명칭·아트·사운드는 본 프로젝트의 오리지널 제작물입니다.
