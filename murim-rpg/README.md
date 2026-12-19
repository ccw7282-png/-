# ⚔️ 무림전기 : 혈풍 (Murim Chronicle: Bloodwind)

**2D 쿼터뷰 무협 액션 RPG — 1단계 체험판 (v0.2.0)**

Godot **4.8** (GL Compatibility / GDScript)로 만든 안드로이드용 2D 무협 RPG 첫 번째 APK입니다.
서비스 종료된 고전 모바일 무협 RPG의 감성(전사·술사·도사 3직업, 자동사냥, 파밍, 필드 보스, 장비 강화)을
**완전 오리지널 세계관 "무림전기: 혈풍"** 으로 재해석했습니다.

| 타이틀 | 직업 선택 | 전투 |
|---|---|---|
| ![title](docs/screenshots/01_title.png) | ![class](docs/screenshots/02_class_select.png) | ![battle](docs/screenshots/03_battle.png) |

| 가이드 퀘스트 · 타겟 링 | 가방(장비) | 퀘스트 보상 받기 |
|---|---|---|
| ![quest](docs/screenshots/06_quest_guide.png) | ![inv](docs/screenshots/04_inventory.png) | ![claim](docs/screenshots/05_field.png) |

| 개발자 TEST 패널 |
|---|
| ![test](docs/screenshots/07_test_panel.png) |

## 📲 설치

- 파일: **`murim-rpg-v0.2.0.apk`** (arm64-v8a, Android 7.0+ / targetSdk 36)
- 패키지명: `com.siuju.murimrpg` · 앱 이름: **무림전기: 혈풍** · 가로(landscape) 전용
- 서명: 자체 서명 릴리즈 키 (**APK Signature Scheme v2/v3** 검증 통과)
- 설치: APK를 폰으로 받아 탭 → *출처를 알 수 없는 앱 설치* 허용.
  삼성/구글플레이 보호 기능이 "보안 위험" 경고를 띄우면 **"무시하고 설치(또는 계속)"** 를 선택하세요.
  (스토어 배포용이 아닌 자체 서명 APK라 Play Protect 경고가 뜨는 것이 정상입니다.)

## 🎮 게임 내용 (1단계)

### 가이드 퀘스트 (v0.2.0)
- 화면 좌측(체력바 아래 · 조이스틱 위)에 반투명 무협풍 **가이드 퀘스트 패널** 상시 표시.
- 초반 1~20레벨 속행 루프: `초입 수련`(요괴 멧돼지 5) → `장비 갖추기`(장비 1개 장착) → `거미 소굴 정리`(독혈 거미 8)
  → `흑풍 산적 토벌`(흑풍 산적 10) → `고성의 위협`(혈마거인 1회) → `무림 정예 토벌`(아무 몬스터 15, 무한 반복).
- **원터치 동작**: 진행 중 패널을 탭하면 목표 몬스터 구역으로 **자동 이동 + AUTO 사냥** 시작 (장비 퀘스트는 가방 자동 오픈).
- 목표 달성 시 패널이 **금빛**으로 강조되는 `보상 받기 ▶` 버튼을 직접 탭해 보상을 수령 (토스트 + 효과음 + 금화·물약·장비·EXP 획득).
- 보상 예: `[고급] 청강도` · `[고급] 흑철 갑주` · `[희귀] 청옥 호반지` · `[영웅] 천마 참월도` (장비는 수령 시점 레벨에 맞춰 지급).
- `user://save.json`에 `quest_idx`·`quest_prog`를 저장해 이어하기 지원. v0.1.0/v0.1.1 세이브와 호환(기본값 0에서 시작).
- 경험치 곡선을 조율해 퀘스트를 따라가면 **5~10분 내 Lv.10 이상**에 막힘없이 성장 (헤드리스 시뮬레이션 약 4.5~5.1분).

### 전투 표준 UX (v0.2.0)
- 현재 공격·자동조준·자동사냥·추적 중인 몬스터 발밑에 **붉은 타겟 링**(은은한 펄스) 표시.
- 일반 몬스터 타겟 중에는 화면 상단 중앙에 **타겟 이름·레벨·체력바** 표시. 보스 혈마거인 등장 중에는 기존 보스 체력바 우선.

### 개발자 테스트 패널 (v0.2.0)
- 우측 상단 `저장` 왼쪽의 `TEST` 버튼 → 테스트 모달: `+1,000 G 지급`, `즉시 레벨업 (+1 Lv)`, `영웅 장비 3종 지급`,
  `보스 혈마거인 즉시 소환`, `HP/MP 완전 회복`, `물약 +10개` (모달 열림 중 게임 일시정지).

### 3직업 + 타이틀
| 직업 | 특징 | 스킬 |
|---|---|---|
| **무사** | 높은 체력·방어, 근접 3콤보 검격 | 3연참 · 회전참 · 무쌍돌진 |
| **술사** | 최고 공격력 원거리 화염·뇌전 | 화염구 · 낙뢰 · 천지폭염 |
| **도사** | 부적 추적 + 자가 치유 | 령부 · 회생술 · 영혼검진 |

- 타이틀 → 직업 선택 → 사냥터. 저장 데이터가 있으면 **이어하기 / 새로 시작** 지원.

### 조작 (모바일 최적화)
- **좌측 하단 가상 조이스틱** (플로팅 터치 드래그)
- **우측 하단**: 기본 공격 + 스킬 3개(쿨타임 숫자·원형 게이지·MP 표시) + 체력/마나 물약
- **AUTO 자동사냥**: 주변 몬스터 자동 탐색 → 추적 → 기본공격, 쿨타임 도는 스킬 자동 시전,
  HP 40% 이하 물약 자동 복용. 조이스틱을 움직이면 즉시 수동 전환.
- **수동 자동 조준**: 수동 조작 중 기본 공격·방향성 스킬을 쓰면 사거리 안(원거리 550px, 근거리 220px)의
  가장 가까운 적을 자동으로 바라보고 조준해 발사합니다. 범위 안에 적이 없을 때만 보던/입력한 방향으로 나갑니다.
- **가방 버튼**: 장착 장비 / 보유 장비의 전투력 증감(▲▼) 비교, 짧게 탭하면 장착·해제, 드래그하면 스크롤(드래그 중에는
  장착되지 않음), **최적 장착** 버튼으로 슬롯별 최고 전투력 장비를 한 번에 교체, 일괄 판매.
- **가이드 퀘스트 패널 탭**: 목표 구역 자동 이동 + AUTO 사냥 시작 / 장비 퀘스트는 가방 열기 / 달성 시 보상 받기.
- 데스크톱 테스트용 키보드: `WASD` 이동, `Space` 공격, `1·2·3` 스킬, `Q·E` 물약, `T` 자동사냥, `B` 가방, `Esc` 저장 후 타이틀.

### 전투 연출
- 데미지 숫자 팝업(일반 흰색 / 치명타 주황·대형 **!**), 히트 스파크·검기 아크·폭발·불기둥·낙뢰 이펙트
- 피격 플래시(셰이더), 미세 카메라 쉐이크, 레벨업 광휘
- 코드로 합성한 사운드 16종 + 무협 풍 배경음악(BGM) 내장

### 몬스터 · 보스
- 일반: **요괴 멧돼지**, **흑풍 산적**, **독혈 거미**(독 피해) — 구역별 리스폰
- 필드 보스: **혈마거인** — 처치 18마리 또는 75초마다 등장, 상단 보스 체력바, 광역 공격 "혈폭"(바닥 경고 원 후 폭발), HP 40% 이하 폭주

### 파밍 · 성장 · 저장
- 경험치/레벨업(스탯 상승 + 체력·마나 완전 회복), 금화, 체력·마나 물약, 장비 드랍(마그네틱 자동 획득)
- 장비 등급 **일반 / 고급 / 희귀 / 영웅** × 부위 **무기 / 갑옷 / 반지** (등급별 고유 이름·광선 연출)
- 가방 최대 40칸, 초과 시 자동 판매, 전투력 비교 및 일괄 판매
- **로컬 자동 저장** `user://save.json` (8초마다 + 가방 닫기·타이틀 복귀·앱 백그라운드 시)
  — 직업/레벨/경험치/금화/물약/장착 장비/가방/처치 수/위치/자동사냥 상태 + 퀘스트 진행(`quest_idx`, `quest_prog`)
- 사망 시 2.6초 후 성채 중앙에서 부활(체력 60%)

## 🛠 빌드 방법

### 요구 환경
- Godot 4.8 stable + **Android Export Templates** (`~/.local/share/godot/export_templates/4.8.stable/`)
- JDK 17, Android SDK (platform android-36, build-tools 36.1.0, apksigner)
- Godot 에디터 설정: `export/android/android_sdk_path`, `export/android/java_sdk_path`

### APK 빌드
```bash
# 릴리즈 키스토어는 저장소에 포함하지 않음 (환경변수 또는 기본 경로)
export MURIM_KEYSTORE=/path/to/murim-release.keystore
export MURIM_KEYSTORE_USER=murim
export MURIM_KEYSTORE_PASS=****
tools/build_apk.sh build/murim-rpg-v0.2.0.apk
apksigner verify --verbose build/murim-rpg-v0.2.0.apk
```
- 키스토어가 없으면 Godot 에디터 설정의 디버그 키로 `--export-debug` 를 사용할 수 있습니다.
- 첫 빌드 전 `godot --headless --path . --import` 로 리소스 임포트가 필요합니다.

### 자동 테스트 (헤드리스)
```bash
godot --headless --path . res://tests/Test.tscn
# 3직업 스킬/자동사냥 60초 시뮬레이션/보스/인벤토리/장착/판매/저장·이어하기/사망·부활 검증
# v0.2.0: 퀘스트 진행·보상 수령·원터치 길잡이 자동 이동/타겟 링·상단 타겟 정보/TEST 패널 지급 기능/세이브 호환·성장 곡선
```
### 웹 빌드 화면 검증 (선택)
`tools/web_shot.py` — 웹 export 후 Playwright Chromium으로 타이틀→직업선택→전투→가이드 퀘스트→가방→TEST 패널→
보스까지 스크린샷을 찍어 레이아웃을 확인합니다. (`docs/screenshots/`는 이 방법으로 캡처)

## 📁 프로젝트 구조
```
project.godot           Godot 4.8 프로젝트 설정 (1280x720, canvas_items, expand, 가로)
export_presets.cfg      Android 프리셋 (arm64-v8a, com.siuju.murimrpg)
scenes/Main.tscn        루트 씬 (Game.gd)
scripts/
  Game.gd               화면 전환(타이틀↔직업선택↔게임), 저장 연결
  GameData.gd           직업·스킬·몬스터·아이템·밸런스·월드 데이터
  World.gd              전투/자동사냥/보스/드랍/인벤토리 동작/저장/가이드 퀘스트/타겟/TEST 기능
  Player.gd Monster.gd Projectile.gd Loot.gd Fx.gd Sfx.gd
  HUD.gd                상태바·조이스틱·공격/스킬/물약·AUTO·가방·퀘스트 패널·타겟 바·TEST 모달·토스트
  Inventory.gd          가방 모달
  TitleScreen.gd ClassSelect.gd Ui.gd
shaders/flash.gdshader  피격 플래시
assets/fonts/           Noto Sans KR / Noto Serif KR (한글 서브셋 내장)
assets/img/              캐릭터·몬스터·스킬/장비 아이콘·배경 (AI 생성 후 배경 제거/가공)
assets/sfx/              합성 효과음 16종 + BGM wav
tests/                  헤드리스 자동 테스트
tools/                  APK 빌드 스크립트, 웹 스크린샷 검증
```

## ⚖️ 라이선스 · 크레딧
- 게임 코드·스토리·캐릭터·아트·사운드 모두 오리지널 제작물 (기존 IP 무관).
- 아트: 생성형 이미지 도구로 제작 후 리터치, 사운드: Python/NumPy 절차 합성.
- 폰트: Noto Sans CJK KR / Noto Serif CJK KR (SIL Open Font License 1.1).
- 엔진: Godot Engine 4.8 (MIT License).
