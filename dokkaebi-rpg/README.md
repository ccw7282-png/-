# 👹 도깨비전 : 여명록 (Dokkaebi Chronicle: Dawn Record)

**2.5D 하이브리드 K-판타지 도깨비 액션 RPG — v0.1.0 (첫 번째 APK)**

Godot **4.8** (GL Compatibility / GDScript)로 만든 안드로이드·웹용 2.5D(K-판타지) 액션 RPG입니다.
3D 한옥 마을·대나무숲·안개 고개·혈월 제단 위에 **2D 빌보드 스프라이트**(`Sprite3D`)로 캐릭터·요괴·보스·상자를 올린
**2.5D 하이브리드 비주얼**과, 무직업 4계열 도술 덱·각성비기(궁극기)·안개보 회피·후판정 보스전을 구현했습니다.
세계관·명칭·스토리·아트·사운드는 **100% 오리지널 제작물**이며 특정 상용 게임의 고유 명사·이미지를 사용하지 않습니다.

| 타이틀 | 한옥 마을 (2.5D) | 각성비기 [천화폭렬] |
|---|---|---|
| ![title](docs/screenshots/01_title.png) | ![village](docs/screenshots/02_village_start.png) | ![ult](docs/screenshots/03_ult_fire.png) |

| AUTO 자동사냥 · 타겟 링 | 시점 회전 ◀ ▶ | 숨은 보물상자 |
|---|---|---|
| ![auto](docs/screenshots/04_auto_battle_village.png) | ![rot](docs/screenshots/05_camera_rotated.png) | ![chest](docs/screenshots/06_hidden_chest.png) |

| 스킬 덱 (시너지 각성비기) | 장비 · 부적 세트 | 요괴 도감 [화첩] |
|---|---|---|
| ![deck](docs/screenshots/07_menu_skill_deck.png) | ![gear](docs/screenshots/08_menu_gear_talisman.png) | ![codex](docs/screenshots/09_menu_codex.png) |

| 외형 · 탈것 (능력치 없음) | 상점 | 도깨비 대나무숲 |
|---|---|---|
| ![outfit](docs/screenshots/10_menu_outfit_mount.png) | ![shop](docs/screenshots/11_menu_shop.png) | ![bamboo](docs/screenshots/12_bamboo_forest.png) |

| 대나무숲 AUTO 전투 | 혈월 제단 · 적혈 도깨비왕 | 보스 붉은 장판 경고 |
|---|---|---|
| ![bauto](docs/screenshots/13_bamboo_auto_battle.png) | ![altar](docs/screenshots/14_altar_boss.png) | ![tele](docs/screenshots/15_boss_telegraph_evade.png) |

| 개발자 TEST 패널 |
|---|
| ![test](docs/screenshots/16_test_modal.png) |

## 📲 설치

- 파일: **`dokkaebi-rpg-v0.1.0.apk`** (arm64-v8a, Android 7.0+ / targetSdk 36)
- 패키지명: `com.siuju.dokkaebirpg` · 앱 이름: **도깨비전: 여명록** · 가로(landscape) 전용
- 서명: 자체 서명 릴리즈 키 (**APK Signature Scheme v2/v3** `apksigner verify` 통과)
- 설치: APK를 폰으로 받아 탭 → *출처를 알 수 없는 앱 설치* 허용.
  Play Protect가 "보안 위험" 경고를 띄우면 **"무시하고 설치(계속)"** 를 선택하세요. (자체 서명 APK라 정상)

## 🎮 게임 내용 (v0.1.0)

### 1) 2.5D 하이브리드 비주얼 (원작 감성)
- **3D 월드**: `Node3D` 기반 바닥 지형(구역별 텍스처 3D 평면) + **3D 한옥 기와집·기단·대문 기둥·석등·장승·벚나무·허수아비·대나무·바위·핀나무·제단·토템·화로·포탈**을 프리미티브 메시로 구성.
- `DirectionalLight3D`(그림자) + `WorldEnvironment`(구역별 하늘·주변광·안개·톤) + 구역별 `OmniLight3D`로 K-판타지 공간감.
- **2D 빌보드 스프라이트**: 플레이어(여명 도사)·탈것·요괴 6종·NPC 2종·보물상자가 `Sprite3D`(Y축 빌보드, alpha cut, 발밑 그림자)로 배치.
- 투사체·참격·낙뢰·기둥·장판 경고·데미지 숫자는 3D 메시/`Label3D` 이펙트(`Fx.gd`).
- **카메라**: 쿼터뷰 `Camera3D` 추적 + **시점 회전 버튼(◀ ▶, 45° 단위)** 으로 360° 회전. 조이스틱 이동은 카메라 기준으로 자동 변환.
- 렌더러: `gl_compatibility` (GLES3 / WebGL2) — Android 폰과 Playwright Chromium(WebGL2) 모두에서 렌더링 확인.

### 2) 무직업 자유 도술 덱 (4계열 × 16종 + 각성비기 4종)
| 계열 | 색 | 성격 | 도술 |
|---|---|---|---|
| **화력** | 주황 | 불 · 폭발 ([화상]) | 화염구 · 불꽃폭발 · 화염참 · 유성낙하 |
| **질풍** | 초록 | 연타 · 이동 | 연풍연타 · 질풍돌진 · 광풍휘두르기 · 천풍난무 |
| **주술** | 보라 | 제어 · 번개 ([감전] [속박] [저주]) | 뇌전부 · 속박부 · 저주부 · 낙뢰 |
| **수호** | 금색 | 회복 · 방어 | 호신부 · 회생술 · 금강파 · 정화의 빛 |

- 보유 도술을 **5칸 덱**에 자유 조합. **같은 계열 3개 이상 장착 시 해당 계열 각성비기(궁극기: 천화폭렬·천풍난무·뇌제강림·금강결계)가 궁극기 슬롯에 자동 활성화**.
- 상태이상 연계: [화상]·[감전]·[저주] 적에게 추가 피해, 궁극기 게이지(0~100%) 충전.
- 시작 덱 = 화력 3 + 질풍 1 + 수호 1 → **첫 화면에서 바로 각성비기 [천화폭렬] 사용 가능(게이지 100%)**.

### 3) 손맛 전투 + 안개보 회피 + AUTO
- 좌측 **가상 조이스틱** + 우측 **공격(3콤보)·도술 5칸·각성비기·안개보(회피)·물약**.
- **안개보(회피기)**: 2.2초 쿨타임, 0.55초 **무적 판정** + 짧은 도약. 보스의 빨간 장판 경고가 터지는 순간 무적이면 피해 0 + **"회피 성공!"** → 궁극 게이지 보너스(+25, 월토끼 3셋 +40)·안개보 쿨 절반.
- **후판정 보스전**: 적혈 도깨비왕 — 혈폭(원형 장판 0.95초 경고 후 폭발), 폭주(<40%) 시 속도·공격 증가 + **혈염 우박(3연속 장판)**.
- **AUTO 자동사냥**: 주변 요괴 자동 추적·평타·도술·각성비기, 물약 자동, **임박한 장판은 안개보로 자동 회피**. 조이스틱을 움직이면 즉시 수동 전환.
- **수동 자동 조준**: 수동 중에도 사거리 내 가장 가까운 적을 자동 조준. 타겟 링 + 상단 타겟/보스 체력바 + 데미지 팝업 + 카메라 쉐이크 + 효과음/BGM.

### 4) 멀티 구역 (4개) · 즉시 이동
| 구역 | 내용 |
|---|---|
| **한옥 마을** | 촌장 달구·행상 도령 NPC, 상점, 도깨비 새끼, 숨은 상자 3 |
| **도깨비 대나무숲** | 대나무 도깨비 · 이끼 두꺼비, 숨은 상자 3 |
| **안개 고개** | 안개 망령 · 혈월 사냥꾼(정예), 숨은 상자 3 |
| **혈월 제단** | 혈월 사냥꾼 · 안개 망령 + **필드 보스 적혈 도깨비왕**, 숨은 상자 3 |

- 상단 **지역 버튼(마을/대숲/안개/제단)** 으로 즉시 이동, 포탈 앞에서는 컨텍스트 버튼(포탈 이동), NPC 앞에서는 대화/상점 버튼.

### 5) 탐험 · 수집 · 꾸미기
- **숨은 보물상자 12개**: 구석진 곳에 배치, 가까이 가면 자동 개봉. 금화·새 도술·화첩 조각·부적·**외형/탈것 해금**(마을: 청람 도포, 대나무숲: 산군 호랑이, 제단: 적월 도포·구름 해태).
- **요괴 도감 [화첩]**: 처치(첫·3·6회, 보스는 1·2·3회) 또는 상자에서 조각 획득 → 조각당 **영구 공격 +2% · 체력 +2% · 치명 +1%** (18조각).
- **장비(무기·법의) + 부적(가호) 5슬롯**: 등급 일반/고급/희귀/영웅. 부적 세트 5종(월토끼·연꽃·도깨비·나비·봉황) 2셋/3셋 효과. **최적 장착**·**일괄 판매**·목록 **드래그=스크롤 / 짧은 탭=장착** 분리(오클릭 방지).
- **외형·탈것**: 도포 염색 5종 + 탈것 3종(호랑이·해태) — **능력치 영향 없는 순수 꾸미기**.
- **상점(행상 도령)**: 체력/마나 물약, 도술서(미보유 도술 1종), 부적 봉투, 외형 염색약.

### 6) 원터치 가이드 퀘스트 + TEST 패널
- 좌측 **가이드 퀘스트 패널** 상시 표시: ①각성비기 발동 ②첫 승리 ③숨은 보물상자 ④대나무숲으로 ⑤요괴 도감 등록 ⑥안개 고개 정벌 ⑦적혈 도깨비왕 → ⑧여명 수호(무한 반복).
- 패널 **탭 → 목표 구역으로 이동 + AUTO 사냥**, 상자 퀘스트는 **상자로 자동 이동**, 달성 시 **보상 받기 ▶**.
- **TEST 패널**(우측 상단): +10,000 G · +5 Lv · 전체 도술 16종 해금 · 전체 외형/탈것 해금 · 고등급 부적 5장 · 영웅 장비 2종 · **적혈 도깨비왕 즉시 소환** · 보물상자 초기화 · 도감 완성 · HP/MP 회복 · 퀘스트 달성.
- **로컬 자동 저장** `user://save.json` (8초마다·상자·장착·이동·퀘스트·종료 시): 덱, 해금 도술, 도감, 상자 개봉, 장비/부적, 외형/탈것, 레벨, 퀘스트, 구역/위치.

### 조작
- (모바일) 좌측 조이스틱 이동 · 우측 공격/도술 5칸/각성비기/안개보/물약 · 우측 상단 AUTO·메뉴·저장·TEST · 지역 버튼 · 시점 회전 ◀ ▶
- (데스크톱) `WASD/방향키` 이동 · `Space` 공격 · `1~5` 도술 · `R` 각성비기 · `Shift` 안개보 · `F/G` 물약 · `T` AUTO · `B` 메뉴 · `Q/E` 시점 회전 · `Esc` 메뉴

## 🛠 빌드 · 검증

```bash
# 1) 헤드리스 자동 테스트 (fails=0)
/workspace/work/toolchain/godot/Godot_v4.8-stable_linux.x86_64 --headless --path . res://tests/Test.tscn

# 2) 웹 export + Playwright Chromium(WebGL2) 스크린샷 검수
godot --headless --path . --export-release "Web" build/web/index.html
export LD_LIBRARY_PATH=/workspace/sysroot/usr/lib/x86_64-linux-gnu PLAYWRIGHT_BROWSERS_PATH=/workspace/.pw TMPDIR=/workspace/tmpbig
python3 tools/web_shot.py A && python3 tools/web_shot.py B

# 3) Android APK (릴리즈 키스토어는 저장소에 포함하지 않음)
tools/build_apk.sh build/dokkaebi-rpg-v0.1.0.apk
apksigner verify --verbose build/dokkaebi-rpg-v0.1.0.apk
```

### 자동 테스트 항목 (`tests/TestRunner.gd`, 104 checks · fails=0)
- 타이틀·새 게임 기동, 3D Camera3D/DirectionalLight3D(그림자)/WorldEnvironment/Sprite3D 빌보드/3D 메시 스테이지 확인
- 덱 시너지 규칙(3개→각성비기, 2개→불가), 16종 도술 + 4종 각성비기 시전, 빈 슬롯 시전 불가
- **안개보 무적 판정(후판정)**: 장판 폭발 시 무적→피해 0·회피 성공·게이지 보너스, 미회피→피해, 쿨다운 중 재사용 불가
- 4개 구역 이동·구역별 요괴 스폰·보스 자동 등장·포탈/NPC 컨텍스트·상점 열기
- 숨은 보물상자 개봉·중복 개봉 불가·퀘스트 진행, 도감 등록 및 영구 능력치 상승
- 부적 2셋(도깨비 +8% 공격) 효과, 최적 장착, 외형·탈것 능력치 무영향
- 메뉴 **드래그(스크롤)=장착 안 됨 / 짧은 탭=장착** 분리, 5개 탭 렌더, 상점 구매
- TEST 12개 액션 전부, AUTO 자동사냥·자동 회피, 원터치 길잡이(구역 이동/AUTO/상자 이동)
- 저장/이어하기(구역·금화·레벨·덱·각성비기·외형·탈것·도감·상자 상태·해금 도술), 카메라 회전, 사망→부활

### 웹 검증 참고
- 웹 빌드는 GL Compatibility(WebGL2)로 렌더링됩니다.
- 텍스처는 `Ui.warmup()`으로 `_draw()` 밖에서 미리 로드합니다 (웹에서 draw 중 첫 `load()` 시 흰색으로 그려지는 문제 방지).
- 소프트웨어 렌더러(SwiftShader) 환경에서 장시간 자동 세션 중 WebGL 컨텍스트가 끊기는 경우가 있어, `tools/web_shot.py`는 세션 A/B로 나눠 짧게 캡처합니다.

## 📁 프로젝트 구조
```
project.godot             Godot 4.8 (1280x720, canvas_items/expand, 가로, gl_compatibility)
export_presets.cfg        Android(arm64-v8a, com.siuju.dokkaebirpg) + Web(thread_support=false) 프리셋
scenes/Main.tscn          루트 씬 (Game.gd)
scripts/
  Game.gd                 타이틀 ↔ 게임 전환, Ui.warmup, 저장 연결
  GameData.gd             계열·도술 16종·각성비기 4종·요괴 6종·도감·구역 4개·상자·부적·외형/탈것·퀘스트·밸런스
  World.gd                3D 스테이지 생성(한옥/대나무/안개/제단)·전투·AUTO·보스 장판·구역 이동·상자·도감·퀘스트·TEST·저장
  Player.gd               스탯 재계산(장비+부적 세트+도감), 안개보 회피, 외형/탈것 빌보드
  Monster.gd              요괴 AI, 상태이상(화상·감전·저주·속박), 보스 패턴
  Projectile.gd Loot.gd Fx.gd Sfx.gd Ui.gd
  HUD.gd                  상태바·퀘스트·조이스틱·도술 5칸·각성비기·안개보·지역 버튼·시점 회전·TEST 모달
  Menu.gd                 통합 메뉴(스킬 덱 / 장비·부적 / 도감 / 외형 / 상점) — 드래그/탭 분리
  TitleScreen.gd
shaders/flash.gdshader
assets/fonts/             Noto Sans KR / Noto Serif KR (한글 전체 음절 서브셋 내장)
assets/img/               오리지널 AI 생성 아트(3D 배경 텍스처·스프라이트·아이콘) + 유틸 텍스처
assets/sfx/               합성 효과음 21종 + 배경음악(BGM) wav
tests/                    헤드리스 자동 테스트 (104 checks)
tools/                    build_apk.sh, web_shot.py(세션 A/B), shot_bamboo.py
docs/                     RELEASE_NOTES_v0.1.0.md, RESEARCH_NOTES.md, screenshots/
```

## ⚖️ 라이선스 · 크레딧
- 게임 코드·세계관·스토리·캐릭터·아트·사운드 모두 **오리지널 제작물** (기존 상용 게임 IP와 무관).
- 아트: `images` 생성형 이미지 도구로 제작 후 배경 제거(u2net)/리터치, 3D 환경은 프리미티브 메시 절차 구성.
- 사운드: Python/NumPy 절차 합성.
- 폰트: Noto Sans CJK KR / Noto Serif CJK KR (SIL Open Font License 1.1).
- 엔진: Godot Engine 4.8 (MIT License).
