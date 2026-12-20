# 크로노 블레이드: 시공의 각성 (v0.1.0)

《제노니아5》 도전기의 시스템(직업·스킬 계수·맵 동선·보스 패턴·장비 등급/제련/진화/강화석/세트·페어리·시공의 틈)을 **100% 오리지널 이름과 새로 제작한 2D 아트·사운드**로 구현한 Godot 4.8 순수 2D 액션 RPG입니다.

## 실행
- Android: 릴리즈 APK `chrono-action-v0.1.0.apk` (패키지 `com.siuju.zenoniarpg`) 설치
- PC/웹: Godot 4.8로 `project.godot` 열기 또는 Web 내보내기(`build/web/index.html`)

## 조작
- 이동: 좌하단 가상 조이스틱 (PC: WASD/방향키)
- 평타(4단 콤보): 우하단 큰 빨간 버튼 (PC: J/Space, 길게 누르면 연타)
- 스킬 4슬롯: 부채꼴 버튼 4개 (PC: 1~4)
- 무적 대시: 청록 버튼 (PC: K) · 물약: Q
- AUTO 사냥: 하단 가운데 AUTO (PC: T) · NPC 대화: 접근 또는 F

## 폴더
- `scripts/` — GameData(원작 수치 데이터)·Player·Monster·World·Fx·HUD·Menu·TitleScreen·ClassSelect·Game·Sfx
- `assets/` — 스프라이트 시트(4직업 6×5, 몹 50종, 보스 13종, 페어리 4속성), 타일 11테마, 아이콘, BGM 5곡·SFX 37종, 한글 폰트(Noto Sans/Serif KR)
- `art_src/` — AI 키아트·스프라이트·타일·오디오 생성 스크립트 및 원본
- `research/zenonia5_data.md` — 원작 위키/공략 기반 수집 데이터 및 오리지널 명칭 매핑
- `tests/TestRunner.gd` — 헤드리스 자동 테스트 165항목
- `tools/build_apk.sh` · `tools/web_shot.py` — APK 빌드 / 웹 화면 검수 스크린샷
- `docs/screenshots/` — 실제 플레이 스크린샷 24장

## 테스트
```bash
$GODOT --headless --path . tests/Test.tscn   # TESTS_DONE passes=165 fails=0
```

## 저작권
원작 《제노니아5》의 이미지·오디오·고유명사를 일절 사용하지 않았습니다. 모든 명칭·아트·사운드는 본 프로젝트의 오리지널 제작물입니다.
