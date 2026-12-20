# 👹 도깨비전 : 여명록 (Dokkaebi Chronicle: Dawn Record)

**2.5D 하이브리드 K-판타지 도깨비 액션 RPG — v1.0.0 (스토리 1~3막 오프닝 · 보스 등장 대사 · 신기(神器) 6종 수집·공명 · AUTO 연계 우선순위 · 캐릭터 역동 모션)**

Godot **4.8** (GL Compatibility / GDScript)로 만든 안드로이드·웹용 2.5D(K-판타지) 액션 RPG입니다.
3D 한옥 마을·대나무숲·안개 고개·혈월 제단 위에 **2D 빌보드 스프라이트**(`Sprite3D`)로 캐릭터·요괴·보스·상자를 올린
**2.5D 하이브리드 비주얼**과, 무직업 4계열 도술 덱·각성비기(궁극기)·안개보 회피·후판정 보스전을 구현했습니다.
세계관·명칭·스토리·아트·사운드는 **100% 오리지널 제작물**이며 특정 상용 게임의 고유 명사·이미지를 사용하지 않습니다.

### 🏆 v1.0.0 — 스토리 1~3막 오프닝 · 보스 등장 대사 배너 · 태고의 유물 `신기(神器)` 6종 · AUTO 연계 우선순위 · 캐릭터 역동 모션

| 타이틀 (v1.0.0) | 오프닝 제1막 — 천 년 봉인의 균열 | 제2막 — 여명 도사의 각성 | 제3막 — 여명록의 서막 |
|---|---|---|---|
| ![t100](docs/screenshots_v1.0.0/01_title_v100.png) | ![s1](docs/screenshots_v1.0.0/02_story_act1_v100.png) | ![s2](docs/screenshots_v1.0.0/03_story_act2_v100.png) | ![s3](docs/screenshots_v1.0.0/04_story_act3_v100.png) |

| [신기] 6종 — 조각 보유(미수집) | 해금 ★1 → ★2 승급 | 6종 ★5 완성 — 고유 패시브·전투 공명 |
|---|---|---|
| ![r10](docs/screenshots_v1.0.0/10_relic_tab_shards_v100.png) | ![r11](docs/screenshots_v1.0.0/11_relic_unlocked_v100.png) | ![r13](docs/screenshots_v1.0.0/13_relic_tab_max_v100.png) |

| [성장] 탭 — 오프닝 스토리 다시 보기 버튼 | 상점 — 신기 조각 2개 (600 엽전) | TEST 패널 — 34버튼 (신기 조각·신기 6종) |
|---|---|---|
| ![rm100](docs/screenshots_v1.0.0/14_roadmap_story_btn_v100.png) | ![sh100](docs/screenshots_v1.0.0/15_shop_relic_shard_v100.png) | ![tm100](docs/screenshots_v1.0.0/06_test_modal_34_v100.png) |

| 보스 등장 대사 — 혈월 마궁주 | 원시 마룡 | 월광 구미호 요왕 | 철갑 도깨비 장군 |
|---|---|---|---|
| ![bd1](docs/screenshots_v1.0.0/21_bloodmoon_boss_dialogue_clean_v100.png) | ![bd2](docs/screenshots_v1.0.0/23_abyss_boss_dialogue_v100.png) | ![bd3](docs/screenshots_v1.0.0/25_gumiho_dialogue_v100.png) | ![bd4](docs/screenshots_v1.0.0/26_iron_dialogue_v100.png) |

| AUTO 전투 — 상태이상 연계 우선순위 | 연계 콤보 — 업화 폭발! | 각성비기 도약(Jump Arc) | 착지 충격파 + 잔상 |
|---|---|---|---|
| ![au100](docs/screenshots_v1.0.0/31_auto_battle_bamboo_v100.png) | ![cb100](docs/screenshots_v1.0.0/51_combo_upfire_v100.png) | ![uj100](docs/screenshots_v1.0.0/48_ult_jump_v100.png) | ![ul100](docs/screenshots_v1.0.0/49_ult_land_v100.png) |

| 탈것 질주 바운스 (구름 호랑이) | 도보 질주 — 전방 기울기·바운스 | 근접 도술 스윙 | 안개보(회피) 잔상 트레일 |
|---|---|---|---|
| ![ms100](docs/screenshots_v1.0.0/41_mount_sprint_v100.png) | ![rn100](docs/screenshots_v1.0.0/44_run_v100.png) | ![sm100](docs/screenshots_v1.0.0/46_skill_melee_v100.png) | ![dg100](docs/screenshots_v1.0.0/47_dodge_afterimage_v100.png) |

> v1.0.0 상세: `docs/RELEASE_NOTES_v1.0.0.md` · 자동 테스트 **1,036 통과 / 0 실패 (2회 연속)** · 웹 검수 40장 `docs/screenshots_v1.0.0/` · APK `dokkaebi-rpg-v1.0.0.apk` (`versionName=1.0.0`, `versionCode=11`, 저장 `v10`).

### 👑 v0.9.0 — 초월 사냥터 2구역(혈월 마궁·태고의 심연) · Lv.150 · 칭호 12종 · 도감 세트 · 영단 일괄 · 연속/자동 강화

| 타이틀 (v0.9.0) | 월드맵 10구역 완결 (9 혈월 마궁 · 10 태고의 심연) | Lv.150 달성 — 이름 위 빛나는 `[태고의 도사]` 칭호 |
|---|---|---|
| ![t090](docs/screenshots_v0.9.0/01_title_v090.png) | ![wm090](docs/screenshots_v0.9.0/04_worldmap_10_v090.png) | ![lv150](docs/screenshots_v0.9.0/03_level150_title_v090.png) |

| 9구역 혈월 마궁 (Lv.105~125 · 전투력 12만+) | 혈월 마궁 필드 보스 [혈월 마궁주] | 10구역 태고의 심연 (Lv.130~150+ · 전투력 35만+) |
|---|---|---|
| ![bm090](docs/screenshots_v0.9.0/05_bloodmoon_field_v090.png) | ![bmboss](docs/screenshots_v0.9.0/06_bloodmoon_boss_v090.png) | ![ab090](docs/screenshots_v0.9.0/50_abyss_field_v090.png) |

| 태고의 심연 필드 보스 [태고의 주인 · 원시 마룡] | 심연 AUTO 전투 (가속 · 천화폭렬 각성비기) | 혈월 마궁 AUTO 전투 — 보스 우선 타겟 |
|---|---|---|
| ![abboss](docs/screenshots_v0.9.0/51_abyss_boss_v090.png) | ![abauto](docs/screenshots_v0.9.0/52_abyss_auto_v090.png) | ![bmauto](docs/screenshots_v0.9.0/61_bloodmoon_auto_v090.png) |

| [도감] 화첩 서브탭 — 30종 · 구역 세트 완성 보너스 10구역 | [도감] 장비 도감 — 등급×6부위 세트 보너스 | [도감] 칭호 12종 — 보유 영구 보너스 · 장착 |
|---|---|---|
| ![cs090](docs/screenshots_v0.9.0/11_codex_sheet_v090.png) | ![cg090](docs/screenshots_v0.9.0/13_codex_gear_v090.png) | ![ct090](docs/screenshots_v0.9.0/14_codex_titles_v090.png) |

| 칭호 획득 배너 — [신화 계승자] | 장착 [칭호] 이름 위 표시 — [초입 수련자] | 영단 전체 일괄 개봉 — 1개/10개/전체 버튼 |
|---|---|---|
| ![tb090](docs/screenshots_v0.9.0/10_title_unlock_banner_v090.png) | ![nl090](docs/screenshots_v0.9.0/16_field_title_label_v090.png) | ![yd090](docs/screenshots_v0.9.0/20_yeongdan_modal_v090.png) |

| 영단 일괄 개봉 결과 요약 팝업 | 장비 8버튼 — +10 연속 · 자동 목표 강화 | 자동 목표 강화 — +0 → +50 (개방 게이트 중단) |
|---|---|---|
| ![ys090](docs/screenshots_v0.9.0/21_yeongdan_summary_low_v090.png) | ![gb090](docs/screenshots_v0.9.0/30_gear_buttons8_v090.png) | ![ga090](docs/screenshots_v0.9.0/32_gear_auto_enhance_v090.png) |

| [스킬 덱] 프리셋 A/B 이름·자동 타겟 3칩 | 프리셋 이름 편집 입력창 | 이름 편집 완료 — A · Abyss |
|---|---|---|
| ![dk090](docs/screenshots_v0.9.0/33_deck_preset_target_v090.png) | ![rn090](docs/screenshots_v0.9.0/34_preset_rename_edit_v090.png) | ![rn2090](docs/screenshots_v0.9.0/36_preset_renamed_v090.png) |

> v0.9.0 상세: `docs/RELEASE_NOTES_v0.9.0.md` · 자동 테스트 **917 통과 / 0 실패 (2회 연속)** · 웹 검수 33장 `docs/screenshots_v0.9.0/` · APK `dokkaebi-rpg-v0.9.0.apk` (`versionName=0.9.0`, `versionCode=10`, 저장 `v9`).

### 🌿 v0.8.0 — 미혹의 정원 로그라이트 · 신화 등급/승급 · 필드 정예 요괴 · 타격감 2차

| 타이틀 (v0.8.0) | 미혹의 정원 — 영험한 기운 3택1 | 테스트 패널 (4열 32버튼 — 신화·정예) |
|---|---|---|
| ![t080](docs/screenshots_v0.8.0/01_title_v080.png) | ![b080](docs/screenshots_v0.8.0/07_garden_blessing_3pick_v080.png) | ![test080](docs/screenshots_v0.8.0/02_test_modal_32_v080.png) |

| HUD 전장 모달 — 4전장 (미혹의 정원) | 정원 1스테이지 (천화폭렬) | 정원 4단계 — 기운 4중첩 · AUTO |
|---|---|---|
| ![am080](docs/screenshots_v0.8.0/03_arena_modal_4_v080.png) | ![g1080](docs/screenshots_v0.8.0/08_garden_stage1_ultimate_v080.png) | ![g4080](docs/screenshots_v0.8.0/13_garden_stage4_four_blessings_v080.png) |

| 대장간 — 전설 → 신화 승급 후보 | 신화 승급 완료 | 장비 — [신화] 천상 도검 (적금/보라빛 2중 프레임 · 고유 옵션) |
|---|---|---|
| ![fm080](docs/screenshots_v0.8.0/17_forge_myth_candidate_v080.png) | ![fp080](docs/screenshots_v0.8.0/18_forge_myth_promoted_v080.png) | ![gd080](docs/screenshots_v0.8.0/19_gear_myth_detail_v080.png) |

| 신화 6부위 장착 | 필드 정예 요괴 출현 (금빛 링 · HP ×4) | 정예 전용 스킬 예고 (삼연 폭발) |
|---|---|---|
| ![ge080](docs/screenshots_v0.8.0/20_gear_myth_equipped_v080.png) | ![es080](docs/screenshots_v0.8.0/22_field_elite_spawn_v080.png) | ![et080](docs/screenshots_v0.8.0/24_elite_telegraph_triple_v080.png) |

| 이면 사냥터 3단계 정예 | AUTO 전투 — 콤보 대미지 텍스트 | 메뉴 비경 — 문파 전장 4종 |
|---|---|---|
| ![me080](docs/screenshots_v0.8.0/33_mirror_elite_spawn_v080.png) | ![ac080](docs/screenshots_v0.8.0/25_auto_combat_combo_v080.png) | ![ml080](docs/screenshots_v0.8.0/29_menu_arena4_list_v080.png) |

> v0.8.0 상세: `docs/RELEASE_NOTES_v0.8.0.md` · 자동 테스트 **847 통과 / 0 실패** · 웹 검수 34장 `docs/screenshots_v0.8.0/`.

### 🔥 v0.7.0 — 상태이상 연계 콤보 · 월드 보스 · 외형 실제 반영 · 문파 창고/버프

| 타이틀 (v0.7.0) | 테스트 패널 (4열 29버튼 — 월드 보스·연계 콤보) | 연계 콤보 — 표식 + 화상 → **업화 폭발!** |
|---|---|---|
| ![title070](docs/screenshots_v0.7.0/01_title_v070.png) | ![test070](docs/screenshots_v0.7.0/03_test_modal_v070.png) | ![combo070](docs/screenshots_v0.7.0/04_combo_upfire_v070.png) |

| 안개 기슭 분위기 · 월드 보스 [구미호 요왕] 강림 | 구미호 요왕 전투 (월드 보스 전용 체력바·기여도) | 구름 제단 — [철갑 도깨비 장군] 강림 |
|---|---|---|
| ![wb1](docs/screenshots_v0.7.0/07_worldboss_gumiho_v070.png) | ![wb2](docs/screenshots_v0.7.0/08_worldboss_gumiho_battle_v070.png) | ![wb3](docs/screenshots_v0.7.0/25_worldboss_iron_v070.png) |

| 철갑 도깨비 장군 전투 — 기여도 35% S등급 | 메뉴 [외형] 탭 — 도포·갓·무기·염색·오라·탈것 31종 | 외형 선택 즉시 반영 (적월 도포·청야빛·흑립 갓·여명검·여명 오라·구름 호랑이) |
|---|---|---|
| ![wb4](docs/screenshots_v0.7.0/26_worldboss_iron_battle_v070.png) | ![outfit1](docs/screenshots_v0.7.0/09_outfit_tab_v070.png) | ![outfit2](docs/screenshots_v0.7.0/10_outfit_selected_v070.png) |

| 필드 — 구름 호랑이 탑승 | 탈것 질주 모션·흔적 | 필드 — 흑풍마 / 청학 |
|---|---|---|
| ![mount1](docs/screenshots_v0.7.0/11_field_cloudtiger_v070.png) | ![mount2](docs/screenshots_v0.7.0/12_field_mount_motion_v070.png) | ![mount3](docs/screenshots_v0.7.0/14_field_blackhorse_v070.png) |

| 메뉴 [문파] 탭 — 창고·공헌 버프 3종·전장·상점 | 문파 창고 보관 + 공헌 버프 3종 활성화 | 메뉴 14탭 컴팩트 정렬 (겹침 없음) — 스킬 덱 탭 |
|---|---|---|
| ![guild1](docs/screenshots_v0.7.0/16_guild_tab_v070.png) | ![guild2](docs/screenshots_v0.7.0/17_guild_buffs_v070.png) | ![deck](docs/screenshots_v0.7.0/23_deck_tab_v070.png) |

| 황무지 옛터 | 독기 동굴 | 귀문관 고갯마루 |
|---|---|---|
| ![waste](docs/screenshots_v0.7.0/27_waste_atmosphere_v070.png) | ![cave](docs/screenshots_v0.7.0/28_cave_atmosphere_v070.png) | ![pass](docs/screenshots_v0.7.0/30_pass_atmosphere_v070.png) |

> v0.7.0 상세: `docs/RELEASE_NOTES_v0.7.0.md` · 자동 테스트 **770 통과 / 0 실패** · 웹 검수 30장 `docs/screenshots_v0.7.0/`.

### 👹 v0.6.0 — 문파전 3종 대보강 · 가호(수호령) 5종 · 이면 사냥터 · 전투 BGM

| 타이틀 (v0.6.0) | 월드맵 — 구역별 `[고위험·보상감소]` 경고 · 이면 사냥터 버튼 | 이면 사냥터 모달 (1~20단계 · 추천 단계 · 보상 배율) |
|---|---|---|
| ![title060](docs/screenshots_v0.6.0/01_title_v060.png) | ![wm060](docs/screenshots_v0.6.0/03_worldmap_modal_v060.png) | ![mirror060](docs/screenshots_v0.6.0/04_mirror_modal_v060.png) |

| 이면 사냥터 1단계 필드 | 이면 사냥터 AUTO 전투 | HUD 보상 감소 경고 (`[고위험 · 보상감소 20%]`) |
|---|---|---|
| ![mirrorfield](docs/screenshots_v0.6.0/05_mirror_field_v060.png) | ![mirrorauto](docs/screenshots_v0.6.0/06_mirror_auto_battle_v060.png) | ![warn](docs/screenshots_v0.6.0/23_pass_highrisk_warning_v060.png) |

| 문파 전장 모달 — 실시간 3종 | 결계지 수호전 — 1~10단계 선택 | 결계지 수호전 1단계 — 동료 3명 · 성소 2곳 · 보호막 |
|---|---|---|
| ![arena3](docs/screenshots_v0.6.0/07_arena_modal_3_v060.png) | ![stages](docs/screenshots_v0.6.0/08_defense_stage_modal_v060.png) | ![defstart](docs/screenshots_v0.6.0/09_defense_battle_start_v060.png) |

| 결계지 수호전 — 웨이브 1 | 수호 버프 성소 발동 | 유물 쟁탈전 — 180초·7점·확장 전장 |
|---|---|---|
| ![defwave](docs/screenshots_v0.6.0/10_defense_battle_wave_v060.png) | ![sanctum](docs/screenshots_v0.6.0/11_defense_sanctum_buff_v060.png) | ![relic](docs/screenshots_v0.6.0/12_relic_start_v060.png) |

| 유물 쟁탈전 난전 | 요신 토벌령 — 거대 요신 · 동료 3명 | 요신 토벌령 전투 (보스 HP·예상 등급) |
|---|---|---|
| ![relic2](docs/screenshots_v0.6.0/13_relic_battle_v060.png) | ![trial](docs/screenshots_v0.6.0/14_trial_start_v060.png) | ![trial2](docs/screenshots_v0.6.0/15_trial_battle_v060.png) |

| 메뉴 [가호] 탭 — 5종 수집·장착·강화·각성 | 가호 강화 후 (TEST 가호 5종 수집) | 메뉴 [숙제] 탭 — 일일 5 · 주간 5 |
|---|---|---|
| ![guardian](docs/screenshots_v0.6.0/16_guardian_tab_v060.png) | ![guardian2](docs/screenshots_v0.6.0/22_guardian_enhanced_v060.png) | ![quest](docs/screenshots_v0.6.0/17_quest_tab_v060.png) |

| 상점 — 환전소 (금전 1 = 엽전 300) | 대장간 — 세트 특화 선택 (요귀/전장) | 비경 탭 — 이면 사냥터 1~20단계 |
|---|---|---|
| ![exchange](docs/screenshots_v0.6.0/18_shop_exchange_v060.png) | ![forge](docs/screenshots_v0.6.0/19_forge_set_v060.png) | ![dgm](docs/screenshots_v0.6.0/20_dungeon_mirror_tab_v060.png) |

| TEST 패널 (4열 27버튼 — 가호/곡옥 추가) | 월드맵 — 보상 감소 경고 뱃지 |
|---|---|
| ![test](docs/screenshots_v0.6.0/21_test_modal_v060.png) | ![wmwarn](docs/screenshots_v0.6.0/24_worldmap_warnings_v060.png) |

### 🌏 v0.5.0 — 한옥 마을·사냥터 대확장, NPC 8명, 스팟 몰이사냥, Lv.1~99 8구역

| 타이틀 (v0.5.0) | 한옥 마을 HUD — 좌측 드랍 미니 로그 · [월드맵] 버튼 | 월드맵 / 구역 선택 모달 (8구역 · [추천] 뱃지 · 1클릭 축지술) |
|---|---|---|
| ![title050](docs/screenshots_v0.5.0/01_title_v050.png) | ![hud050](docs/screenshots_v0.5.0/02_hud_village_v050.png) | ![wm](docs/screenshots_v0.5.0/03_worldmap_modal.png) |

| 망령의 폐허 — 스팟 표식(제1무리~제5무리) | AUTO 몰이사냥 + 좌측 드랍 미니 로그 | 성장 로드맵 (Lv.1~99) 탭 |
|---|---|---|
| ![ruins](docs/screenshots_v0.5.0/04_ruins_field_spots.png) | ![toast](docs/screenshots_v0.5.0/05_ruins_auto_battle_toastlog.png) | ![roadmap](docs/screenshots_v0.5.0/07_roadmap_tab.png) |

| 비경지기 미누 — `[대화] 비경지기 미누` | NPC 대화 → 비경 탭 바로 열림 | 촌장 달구 — `[대화] 촌장 달구` |
|---|---|---|
| ![npc1](docs/screenshots_v0.5.0/08_village_npc_context_keeper.png) | ![npc2](docs/screenshots_v0.5.0/09_npc_keeper_dungeon_tab.png) | ![npc3](docs/screenshots_v0.5.0/21_village_plaza_north.png) |

| 푸른 대숲 스팟 | 대숲 AUTO 몰이사냥 | 귀문관 고갯마루 — 귀문 대왕 |
|---|---|---|
| ![bamboo](docs/screenshots_v0.5.0/11_bamboo_spots_field.png) | ![bamboo2](docs/screenshots_v0.5.0/12_bamboo_auto_battle.png) | ![pass](docs/screenshots_v0.5.0/14_pass_field_boss_bar.png) |

| 황무지 옛터 | 독기 동굴 | TEST 패널 (4열 25버튼 · Lv.99 즉시 달성) |
|---|---|---|
| ![waste](docs/screenshots_v0.5.0/16_waste_field.png) | ![cave](docs/screenshots_v0.5.0/17_cave_field.png) | ![test](docs/screenshots_v0.5.0/10_test_modal_v050.png) |

| 상점 — 잡화상 복이(엽전) | 상점 — 금전상 금옥(금전) | 로드맵 (마을) |
|---|---|---|
| ![shop0](docs/screenshots_v0.5.0/22_menu_shop_yeopjeon.png) | ![shop1](docs/screenshots_v0.5.0/23_menu_shop_gold_geumok.png) | ![roadmap2](docs/screenshots_v0.5.0/24_roadmap_tab_village.png) |

### 🎵 v0.4.1 — 신규 K-판타지 BGM 교체 + HUD BGM ON/OFF 토글

| 타이틀 (v0.4.1) | HUD — BGM ON (금색) | BGM OFF 토스트 |
|---|---|---|
| ![title041](docs/screenshots_v0.4.1/01_title_v041.png) | ![bgmon](docs/screenshots_v0.4.1/02_hud_bgm_on.png) | ![bgmoff](docs/screenshots_v0.4.1/03_hud_bgm_off_toast.png) |

| BGM 다시 ON | 메뉴 헤더 (BGM OFF 상태) | |
|---|---|---|
| ![bgmon2](docs/screenshots_v0.4.1/04_hud_bgm_on_again.png) | ![menu](docs/screenshots_v0.4.1/05_menu_bgm_off.png) | |

## v0.4.0 스크린샷 (문파 전장·도술 돌파·기운 발현)

| 타이틀 (v0.4.0) | 한옥 마을 HUD (비경·전장·절전 버튼) | 문파 전장 선택 모달 |
|---|---|---|
| ![title](docs/screenshots_v0.4.0/01_title.png) | ![hud](docs/screenshots_v0.4.0/02_hud_village.png) | ![amodal](docs/screenshots_v0.4.0/04_arena_modal.png) |

| 결계지 수호전 (90초 디펜스 · 동료 AI 2명) | 수호전 전투 (석등 HP·웨이브) | 수호전 웨이브 2 |
|---|---|---|
| ![def1](docs/screenshots_v0.4.0/05_arena_defense_start.png) | ![def2](docs/screenshots_v0.4.0/06_arena_defense_battle.png) | ![def3](docs/screenshots_v0.4.0/07_arena_defense_wave2.png) |

| 유물 쟁탈전 (4파전 시작) | 여명 신기 획득·운반 | 4문파 난전 (점수판·신기) |
|---|---|---|
| ![relic1](docs/screenshots_v0.4.0/08_arena_relic_start.png) | ![relic2](docs/screenshots_v0.4.0/09_arena_relic_carry.png) | ![relic3](docs/screenshots_v0.4.0/10_arena_relic_battle.png) |

| 도술 탭 (20종 · 돌파 카드) | 도술 돌파 성공 | 도술 각성 (영구 스탯) |
|---|---|---|
| ![skill1](docs/screenshots_v0.4.0/11_menu_skill_tab.png) | ![skill2](docs/screenshots_v0.4.0/12_menu_skill_breakthrough.png) | ![skill3](docs/screenshots_v0.4.0/13_menu_skill_awaken.png) |

| 기운 발현 · 내면의 길 | 노드 해금 + 감정/잠금 | 잠금 제외 전체 리롤 (영웅 등장) |
|---|---|---|
| ![gi1](docs/screenshots_v0.4.0/14_menu_gi_tab.png) | ![gi2](docs/screenshots_v0.4.0/15_menu_gi_inner.png) | ![gi3](docs/screenshots_v0.4.0/16_menu_gi_reroll.png) |

| 문파 탭 v0.4 (전장 카드·상점 페이저) | 문파 상점 — 특수 도술 | 특수 도술 해금 |
|---|---|---|
| ![guild1](docs/screenshots_v0.4.0/17_menu_guild_v4.png) | ![guild2](docs/screenshots_v0.4.0/18_menu_guild_skill_shop.png) | ![guild3](docs/screenshots_v0.4.0/19_menu_guild_skill_unlocked.png) |

| 비경 탭 (비경 3종 / 전장 2종 칩) | 문파 전장 2종 탭 | TEST 패널 (4열 24버튼) |
|---|---|---|
| ![dn1](docs/screenshots_v0.4.0/21_menu_dungeon_v4.png) | ![dn2](docs/screenshots_v0.4.0/22_menu_arena_tab.png) | ![test](docs/screenshots_v0.4.0/03_test_modal_v4.png) |

| 스킬 덱 탭 (보유 20종) | 비경 모달 | 필드 전투 (v0.4 HUD) |
|---|---|---|
| ![deck](docs/screenshots_v0.4.0/27_menu_deck_v4.png) | ![modal](docs/screenshots_v0.4.0/25_dungeon_modal_v4.png) | ![field](docs/screenshots_v0.4.0/26_field_battle_v4.png) |

> v0.1.0 스크린샷은 `docs/screenshots/`, v0.2.0 21장은 `docs/screenshots_v0.2.0/`, v0.3.0 26장은 `docs/screenshots_v0.3.0/`, v0.4.0 29장은 `docs/screenshots_v0.4.0/`, v0.4.1 5장은 `docs/screenshots_v0.4.1/`, v0.5.0 18장은 `docs/screenshots_v0.5.0/`, v0.6.0 24장은 `docs/screenshots_v0.6.0/`, v0.7.0 30장은 `docs/screenshots_v0.7.0/`에 있습니다.

## 📲 설치

- 파일: **`dokkaebi-rpg-v0.7.0.apk`** (arm64-v8a, Android 7.0+ / targetSdk 36, versionCode 8)
- 패키지명: `com.siuju.dokkaebirpg` · 앱 이름: **도깨비전: 여명록** · 가로(landscape) 전용
- 서명: 자체 서명 릴리즈 키 (**APK Signature Scheme v2/v3** `apksigner verify` 통과)
- 크기: **56,154,268 bytes** (WebP 경량화 유지, 신규 탈것 3종·효과음 포함)
- SHA-256: `17fea92103c6eebc968ddbd3c248ae56d686540f0367e44b7cee1a8e8371e531`
- 설치: APK를 폰으로 받아 탭 → *출처를 알 수 없는 앱 설치* 허용.
  Play Protect가 "보안 위험" 경고를 띄우면 **"무시하고 설치(계속)"** 를 선택하세요. (자체 서명 APK라 정상)

## 🆕 v0.5.0 추가 고도화 (대확장)

- **드랍 토스트 시야 가림 해결**: 중앙(`y=168`) 토스트 → 퀘스트 패널 아래 좌측 컴팩트 미니 로그(최대 4줄·반투명·13px·중앙 반경 350px 밖).
- **한옥 마을 2.6배 확장(68×38)**: 기와집 8채·대문·연못+다리·장터 4채·석등·장승·벚나무·허수아비 + **NPC 8명**(촌장 달구·잡화상 복이·금전상 금옥·도술사부 라심·대장장이 쇠돌·외형상 청화·문파사부 백운·비경지기 미누). 근처에서 `[대화] 이름` → 기능 탭/상점 즉시 오픈. 금전 상점 8종·상점 모드 칩.
- **사냥터 2.3배 확장(60×33) + 스팟 몰이사냥**: 구역마다 4~5개 스팟(제1무리~) × 5~6마리 = 구역당 21~25마리, 3.5~4.5초 빠른 리젠, AUTO는 가장 가까운 살아있는 스팟 무리로 이동.
- **8개 구역 · Lv.1~99**: 황무지 옛터(40~55)·독기 동굴(55~72)·망령의 폐허(72~88)·귀문관 고갯마루(88~99+) 추가 — 신규 요괴·필드보스 16종, 숨은 상자 총 24개, 구역 올클리어 보상 8종. 성장 곡선(Lv.1~99) 재설계.
- **+100 초월 강화**: +51~+100(개방→돌파 1/2/3→각성 1/2 게이트 연계, +100 배율 2.75×).
- **[월드맵] 모달**: 8개 구역 카드(권장 레벨·전투력·상자 n/3·[추천] 뱃지) 1클릭 축지술 이동. **메뉴 [성장] 로드맵 탭**(Lv.1~99 마일스톤·추천 사냥터·1클릭 이동).
- 상세: `docs/RELEASE_NOTES_v0.5.0.md` · 자동 테스트 **589 통과 / 0 실패** · 저장 `v5`(v1~v4 호환).

## 🆕 v0.4.1 추가 고도화

- **신규 K-판타지 인스트루멘탈 메인 BGM** (`assets/sfx/bgm_field.mp3`, 90초, MP3) — 기존 합성음 `bgm.wav` 대신 재생. Godot 4.8 임포트 `loop=true` + 런타임 루프 보장, 볼륨 **-11.0 dB**.
- **HUD 상단 [BGM] 토글 버튼** — 절전 버튼과 지역 이동 버튼 사이의 작은 `BGM ON/OFF` 버튼으로 배경음악을 즉시 끄고 켤 수 있습니다(토스트 안내, `Sfx.set_music_on()`).
- 상세: `docs/RELEASE_NOTES_v0.4.1.md`

## 🆕 v0.4.0 추가 고도화

- **실시간 문파 전장 2종** (HUD [전장] · 메뉴 [문파] · 메뉴 [비경 → 문파 전장 2종]):
  - **결계지 수호전**: 3방향 결계 관문에서 13웨이브로 몰려오는 요괴로부터 중앙 **수호 석등**(HP 900+레벨×70)을 90초간 지켜내는 디펜스. 아군 문파 동료 AI 2명이 함께 싸우고(격파 시 7초 후 재합류), 요괴는 석등을 노립니다. 상단 바에 석등 HP·웨이브·처치·남은 요괴·동료 수.
  - **유물 쟁탈전**: 중앙 점령석의 **여명 신기**를 아군 제단에 반납해 점수를 얻는 4파전(여명·청람·적화·묵야 × 2명 AI = 8명). 신기 운반 중 **이속 72%**, **피격 시 드랍**(0.75초 픽업 잠금·14초 방치 시 귀환), 3초 후 재생성, 먼저 5점 또는 120초. 플레이어가 쓰러지면 아군 제단에서 부활. 상단 바에 4문파 점수판·신기 상태.
  - 보상: **문파 공헌도 · 금전 · 무용의 증표 · 강화석**(승리/순위별 차등, 패배도 참여 보상).
- **도술 6돌파 · 도술 각성 · 특수 도술 4종** (메뉴 [도술] 탭):
  - 특수 도술 **여명의 함성(수호·외침) · 번개 연쇄(주술·연쇄) · 생명의 샘(수호·장판) · 월식 진격(질풍·돌진)** 추가(총 20종). 문파 상점 **특수 도술 페이지**(공헌도 80 + 무용의 증표 2) 또는 도술 조각으로 해금.
  - 도술 조각으로 도술별 **최대 6돌파**(단계당 피해 +6%·쿨 -3%, 비용 1→2→2→3→3→4, 누적 15개) → **6돌파 완성 시 도술별 추가 효과**. 남는 조각으로 **도술 각성 Lv.1~10**(단계당 공격력 +1.5%·스킬 피해 +2%).
  - HUD 스킬 버튼에 돌파 뱃지(+n), 6돌파 금색 표시. 돌파/각성 성공 시 기둥·링·플래시·효과음.
- **기운 발현(별자리) · 내면의 길** (메뉴 [기운] 탭):
  - 신규 재화 **기운석** — 사냥(8%/정예 24%, 보스 2~3)·보물상자(2~7)·비경·문파 전장에서 획득.
  - 기운 발현 **5계열(공격·방어·생명·치명·명중) × 6노드 = 30노드** 해금(비용 1→2→2→3→3→4, 6노드 완성 시 계열 추가 보너스).
  - **내면의 길 잠재 옵션 4슬롯**: 일반→고급→희귀→영웅→전설(42/28/17/9/4%) 8종 옵션. **감정**(엽전 250·기운석 1) · **리롤**(엽전 200·기운석 1) · **슬롯 잠금** · **잠금 제외 전체 리롤**.
- **폴리싱**: 치명타 금빛 링·대형 팝업·이중 스파크·화면 진동, 유성낙하 등 장판 틱 구현, 전장 득점·6돌파·각성·영웅/전설 옵션 등장 배너/플래시/효과음, HUD [전장] 버튼, 메뉴 11탭(도술·기운 추가), 헤더에 무용의 증표·기운석 표시, TEST 4열 24버튼(도술 조각·기운석·무용의 증표 지급·전체 도술 6돌파).
- **저장 v4**: `sect_tokens`, `gi_stones`, `skill_bt`, `skill_awaken_lv`, `gi_nodes`, `inner_path`, `arena_clears`, `arena_best` 저장(구 버전 세이브 자동 호환).

## 🆕 v0.3.0 추가 고도화

- **비경 3종**: **화염의 비경**(120초·웨이브 5단계 → 강화석·돌파석 대량) · **영단의 소굴**(90초 몰이사냥 → 중·상급 영단·도술 조각) · **수련의 탑**(층별 정예/보스 → 최고층 기록·영구 보상·금전). HUD [비경] 버튼 또는 메뉴 [비경] 탭에서 입장, 입장 중에는 상단 비경 바(시간·웨이브/층·보스 체력·[나가기])를 표시합니다.
- **대장간(제작 도안)**: 희귀·영웅·**전설** 등급 × 9부위(무기 4유형 + 법의·투구·장갑·팔찌·허리띠) **제작 도안 27종**. 보스(확정)·정예·비경·문파·거래소에서 도안을 얻어 메뉴 [대장간]에서 제작합니다(제작 장비는 귀속).
- **금전 경제(Gold/Silver 이원화)**: **엽전**(필드 사냥 → 강화·상점·제작) / **금전**(보스·문파·비경·거래소). **거래소** 탭에서 매물 6건을 금전으로 구매하고, **비귀속(필드 드랍)·미강화 장비와 도안·돌파석·영단을 등록**해 12초 뒤 수수료 5%를 뺀 금전을 받습니다.
- **절전 모드 & 오프라인 정산**: HUD [절전] → 어두운 오버레이에 현재 구역·**분당 처치 수**·**시간당 영단 획득량**·누적 EXP/엽전을 실시간 표시(탭/슬라이드 해제). 재접속 시 `saved_at` 비교로 **최대 8시간 오프라인 자동사냥 보상** 정산 팝업(TEST 패널에 [오프라인 2시간 시뮬]).
- **모션 2차 폴리싱**: 8프레임 시트 보폭·팔 스윙·옷자락·공격 스윙 대비 강화, 질주 케이던스, 탈것 질주 시 먼지 링·**바람 선**·바람 입자 강화.
- **수정**: Ui StyleBox 캐시 상한(512)으로 퀘스트 글로우/토스트 페이드의 GPU 리소스 누수 차단. TEST 패널 4열 20버튼(금전·도안·오프라인 시뮬·매물 새로고침 추가), 금액 표기 엽전/금전 통일.

## 🆕 v0.2.0 추가 고도화 (이전 버전)

- **장비 성장 4단계 + 분해 환급**: 실패 없는 `+50 강화`(엽전+강화석) → `개방`(+10%, 돌파석) → `돌파 3단계` → `동일 장비 2개 각성 2단계`. 장비 **분해 시 투자 재료 100% 환급**.
- **장비 6부위 특화 스탯**: 무기 4유형(도검·지팡이·부채·활 = 치명/명중/사거리), 투구(치명), 장갑(명중), **팔찌(회피)**, **허리띠(체력 자연회복)** → 무물약 유지력 세팅.
- **도술 프리셋 A/B 원터치 전환** (HUD 버튼 + 메뉴 편집) · **물약 자동 %** (끄기/30/50/70%, HUD 칩 + AUTO 연동).
- **영단(하급/중급/상급) 개봉 모달**(순차 연출, 재화·도술 조각·장비·부적) · **도술 조각 3개 교환** · **구역 보물상자 n/3 + 올클리어 영구 보상**.
- **문파(여명 문파)**: 협력 수련 석등 3종(**통찰 Lv.5 → 도술 슬롯 +1칸**), **분신 토벌령**(주간 보스 딜 기록·3단계 보상), **문파 상점**.
- **이동·모션**: 관성 가속/감속, **8프레임 스프라이트 시트**(걷기 4 + 공격 2 + 대기 + 시전; 플레이어·탈것·요괴·NPC 전부), 발걸음 바운스·기울기·스쿼시&스트레치·먼지, 탈것 질주 바운스/발굽 먼지, 카메라 댐핑 + 진행 방향 look-ahead.
- **수정**: 상단 지역 토스트 `【 】` 네모 깨짐 → `◆` 지원 기호로 교체. TEST 패널 3열 + 강화석/돌파석/영단/문파 공헌도 지급.

## 🎮 게임 내용 (v0.1.0 기반 + v0.2.0 고도화)

### 1) 2.5D 하이브리드 비주얼 (원작 감성)
- **3D 월드**: `Node3D` 기반 바닥 지형(구역별 텍스처 3D 평면) + **3D 한옥 기와집·기단·대문 기둥·석등·장승·벚나무·허수아비·대나무·바위·핀나무·제단·토템·화로·포탈**을 프리미티브 메시로 구성.
- `DirectionalLight3D`(그림자) + `WorldEnvironment`(구역별 하늘·주변광·안개·톤) + 구역별 `OmniLight3D`로 K-판타지 공간감.
- **2D 빌보드 스프라이트**: 플레이어(여명 도사)·탈것·요괴 22종·NPC 8명·보물상자가 `Sprite3D`(Y축 빌보드, alpha cut, 발밑 그림자)로 배치.
- 투사체·참격·낙뢰·기둥·장판 경고·데미지 숫자는 3D 메시/`Label3D` 이펙트(`Fx.gd`).
- **카메라**: 쿼터뷰 `Camera3D` 추적 + **시점 회전 버튼(◀ ▶, 45° 단위)** 으로 360° 회전. 조이스틱 이동은 카메라 기준으로 자동 변환.
- 렌더러: `gl_compatibility` (GLES3 / WebGL2) — Android 폰과 Playwright Chromium(WebGL2) 모두에서 렌더링 확인.

### 2) 무직업 자유 도술 덱 (4계열 × 기본 16종 + 특수 4종 = 20종 + 각성비기 4종)
| 계열 | 색 | 성격 | 도술 |
|---|---|---|---|
| **화력** | 주황 | 불 · 폭발 ([화상]) | 화염구 · 불꽃폭발 · 화염참 · 유성낙하 |
| **질풍** | 초록 | 연타 · 이동 | 연풍연타 · 질풍돌진 · 광풍휘두르기 · 천풍난무 |
| **주술** | 보라 | 제어 · 번개 ([감전] [속박] [저주]) | 뇌전부 · 속박부 · 저주부 · 낙뢰 |
| **수호** | 금색 | 회복 · 방어 | 호신부 · 회생술 · 금강파 · 정화의 빛 |

- **v0.4.1**: 신규 K-판타지 메인 BGM(`bgm_field.mp3`, 90초 루프, -11 dB) 교체 + HUD [BGM ON/OFF] 토글 버튼.
- **v0.4.0**: 도술별 6돌파·각성, 특수 도술 4종(여명의 함성·번개 연쇄·생명의 샘·월식 진격), 기운 발현·내면의 길 추가.
- 보유 도술을 **5칸 덱**(문파 통찰 석등 Lv.5 해금 시 6칸)에 자유 조합, **프리셋 A(사냥)/B(보스)** 저장·원터치 전환. **같은 계열 3개 이상 장착 시 해당 계열 각성비기(궁극기: 천화폭렬·천풍난무·뇌제강림·금강결계)가 궁극기 슬롯에 자동 활성화**.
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
- **비경 3종**(화염의 비경·영단의 소굴·수련의 탑) · **대장간** · **거래소** · **절전/오프라인 정산**은 v0.3.0에서 추가되었습니다.

### 5) 탐험 · 수집 · 꾸미기
- **숨은 보물상자 12개**: 구석진 곳에 배치, 가까이 가면 자동 개봉. 금화·새 도술·화첩 조각·부적·**외형/탈것 해금**(마을: 청람 도포, 대나무숲: 산군 호랑이, 제단: 적월 도포·구름 해태).
- **요괴 도감 [화첩]**: 처치(첫·3·6회, 보스는 1·2·3회) 또는 상자에서 조각 획득 → 조각당 **영구 공격 +2% · 체력 +2% · 치명 +1%** (18조각).
- **장비(무기·법의) + 부적(가호) 5슬롯**: 등급 일반/고급/희귀/영웅. 부적 세트 5종(월토끼·연꽃·도깨비·나비·봉황) 2셋/3셋 효과. **최적 장착**·**일괄 판매**·목록 **드래그=스크롤 / 짧은 탭=장착** 분리(오클릭 방지).
- **외형·탈것**: 도포 염색 5종 + 탈것 3종(호랑이·해태) — **능력치 영향 없는 순수 꾸미기**.
- **상점(행상 도령)**: 체력/마나 물약, 도술서(미보유 도술 1종), 부적 봉투, 외형 염색약.

### 6) 원터치 가이드 퀘스트 + TEST 패널
- 좌측 **가이드 퀘스트 패널** 상시 표시: ①각성비기 발동 ②첫 승리 ③숨은 보물상자 ④대나무숲으로 ⑤요괴 도감 등록 ⑥안개 고개 정벌 ⑦적혈 도깨비왕 → ⑧여명 수호(무한 반복).
- 패널 **탭 → 목표 구역으로 이동 + AUTO 사냥**, 상자 퀘스트는 **상자로 자동 이동**, 달성 시 **보상 받기 ▶**.
- **TEST 패널**(우측 상단, 4열 20버튼): 엽전 +10,000 · 금전 +100 · +5 Lv · 전체 도술 16종 해금 · 전체 외형/탈것 해금 · 고등급 부적 5장 · 영웅 장비 6부위 · 제작 도안 4장 · 강화석/돌파석/영단/공헌도 지급 · **적혈 도깨비왕 즉시 소환** · **오프라인 2시간 시뮬** · 보물상자 초기화 · 도감 완성 · HP/MP 회복 · 퀘스트 달성 · 거래소 매물 새로고침.
- **로컬 자동 저장** `user://save.json` (8초마다·상자·장착·이동·퀘스트·종료 시, v3): 덱, 해금 도술, 도감, 상자 개봉, 장비/부적, 외형/탈것, 레벨, 퀘스트, 구역/위치, **금전·제작 도안·수련의 탑 최고층·비경 기록·거래소 매물/판매 대기·저장 시각(saved_at)**.

### 조작
- (모바일) 좌측 조이스틱 이동 · 우측 공격/도술 5칸/각성비기/안개보/물약 · 우측 상단 AUTO·메뉴·저장·TEST·영단 · **비경·절전 버튼** · 지역 버튼 · 시점 회전 ◀ ▶
- (데스크톱) `WASD/방향키` 이동 · `Space` 공격 · `1~5` 도술 · `R` 각성비기 · `Shift` 안개보 · `F/G` 물약 · `T` AUTO · `B` 메뉴 · `Q/E` 시점 회전 · `Esc` 메뉴

## 🛠 빌드 · 검증

```bash
# 1) 헤드리스 자동 테스트 (fails=0)
/workspace/work/toolchain/godot/Godot_v4.8-stable_linux.x86_64 --headless --path . res://tests/Test.tscn

# 2) 웹 export + Playwright Chromium(WebGL2) 스크린샷 검수
godot --headless --path . --export-release "Web" build/web/index.html
export LD_LIBRARY_PATH=/workspace/sysroot/usr/lib/x86_64-linux-gnu PLAYWRIGHT_BROWSERS_PATH=/workspace/.pw TMPDIR=/workspace/tmpbig
python3 tools/web_shot_v8.py A && python3 tools/web_shot_v8.py B && python3 tools/web_shot_v8.py C && python3 tools/web_shot_v8.py D

# 3) Android APK (릴리즈 키스토어는 저장소에 포함하지 않음)
tools/build_apk.sh build/dokkaebi-rpg-v0.7.0.apk
apksigner verify --verbose build/dokkaebi-rpg-v0.7.0.apk
```

### 자동 테스트 항목 (`tests/TestRunner.gd`, 367 checks · fails=0)
- 타이틀·새 게임 기동, 3D Camera3D/DirectionalLight3D(그림자)/WorldEnvironment/Sprite3D 빌보드/3D 메시 스테이지 확인
- 덱 시너지 규칙(3개→각성비기, 2개→불가), 16종 도술 + 4종 각성비기 시전, 빈 슬롯 시전 불가
- **안개보 무적 판정(후판정)**: 장판 폭발 시 무적→피해 0·회피 성공·게이지 보너스, 미회피→피해, 쿨다운 중 재사용 불가
- 4개 구역 이동·구역별 요괴 스폰·보스 자동 등장·포탈/NPC 컨텍스트·상점 열기
- 숨은 보물상자 개봉·중복 개봉 불가·퀘스트 진행, 도감 등록 및 영구 능력치 상승
- 부적 2셋(도깨비 +8% 공격) 효과, 최적 장착, 외형·탈것 능력치 무영향
- 메뉴 **드래그(스크롤)=장착 안 됨 / 짧은 탭=장착** 분리, 5개 탭 렌더, 상점 구매
- TEST 12개 액션 전부, AUTO 자동사냥·자동 회피, 원터치 길잡이(구역 이동/AUTO/상자 이동)
- 저장/이어하기(구역·엽전·레벨·덱·각성비기·외형·탈것·도감·상자 상태·해금 도술), 카메라 회전, 사망→부활
- **v0.3.0 신규 163 checks**: 전설 등급·제작 도안 27종·전설 장비, 비경 3종(화염 웨이브 풀 클리어 보상·영단의 소굴 몰이 정산·수련의 탑 3층 돌파/영구 보상/조기 나가기/사망 귀환), 대장간 제작·재료 소모·귀속, 거래소 매물 종류별 구매·판매 등록·귀속/강화 장비 등록 불가·수수료 5% 정산·새로고침, 분당 처치/시간당 영단 지표·절전 세션·오프라인 정산(60초 미만/2시간/8시간 상한/수령/중복 방지/TEST 시뮬), saved_at 기반 재접속 오프라인 팝업·중복 저장 방지, 질주 상태/바람 선/먼지/런지 모션, StyleBox 캐시 상한, 저장 v3 왕복

### 웹 검증 참고
- 웹 빌드는 GL Compatibility(WebGL2)로 렌더링됩니다.
- 텍스처는 `Ui.warmup()`으로 `_draw()` 밖에서 미리 로드합니다 (웹에서 draw 중 첫 `load()` 시 흰색으로 그려지는 문제 방지).
- 소프트웨어 렌더러(SwiftShader) 환경에서 장시간 자동 세션 중 WebGL 컨텍스트가 끊기는 경우가 있어(타이틀 화면에서도 ~90초 후 발생 확인), `tools/web_shot_v3.py`는 세션 A~D 4개로 나눠 한 세션을 60초 안에 끝내도록 캡처합니다.

## 📁 프로젝트 구조
```
project.godot             Godot 4.8 (1280x720, canvas_items/expand, 가로, gl_compatibility)
export_presets.cfg        Android(arm64-v8a, com.siuju.dokkaebirpg) + Web(thread_support=false) 프리셋
scenes/Main.tscn          루트 씬 (Game.gd)
scripts/
  Game.gd                 타이틀 ↔ 게임 전환, Ui.warmup, 저장 연결
  GameData.gd             계열·도술 16종·각성비기 4종·요괴 6종·도감·구역 4개·상자·부적·외형/탈것·퀘스트·제작 도안 27종·비경 3종·탑 영구보상·거래소·오프라인·밸런스
  World.gd                3D 스테이지 생성(한옥/대나무/안개/제단/비경)·전투·AUTO·보스 장판·구역 이동·상자·도감·퀘스트·비경 틱·대장간 제작·거래소·지표·절전/오프라인·TEST·저장
  Player.gd               스탯 재계산(장비+부적 세트+도감+탑 영구보상), 안개보 회피, 외형/탈것 빌보드, 질주/바람 연출
  Monster.gd              요괴 AI, 상태이상(화상·감전·저주·속박), 보스 패턴
  Projectile.gd Loot.gd Fx.gd Sfx.gd Ui.gd
  HUD.gd                  상태바·퀘스트·조이스틱·도술 5칸·각성비기·안개보·지역 버튼·비경/절전 버튼·비경 모달·비경 바·절전 오버레이·오프라인 모달·시점 회전·TEST 모달
  Menu.gd                 통합 메뉴 9탭(스킬 덱 / 장비·부적 / 도감 / 외형 / 상점 / 문파 / 대장간 / 거래소 / 비경) — 드래그/탭 분리
  TitleScreen.gd
shaders/flash.gdshader
assets/fonts/             Noto Sans KR / Noto Serif KR (한글 전체 음절 서브셋 내장)
assets/img/               오리지널 AI 생성 아트(3D 배경 텍스처·스프라이트·아이콘) + 유틸 텍스처
assets/sfx/               합성 효과음 21종 + K-판타지 메인 BGM(bgm_field.mp3, 90초 루프) + 폴백 bgm.wav
tests/                    헤드리스 자동 테스트 (367 checks)
tools/                    build_apk.sh, web_shot.py(세션 A/B), web_shot_v2.py, web_shot_v3.py(세션 A~D), shot_bamboo.py
docs/                     RELEASE_NOTES_v0.1.0~v0.4.1.md, RESEARCH_NOTES.md, screenshots/ · screenshots_v0.2.0/ · screenshots_v0.3.0/ · screenshots_v0.4.0/ · screenshots_v0.4.1/
```

## ⚖️ 라이선스 · 크레딧
- 게임 코드·세계관·스토리·캐릭터·아트·사운드 모두 **오리지널 제작물** (기존 상용 게임 IP와 무관).
- 아트: `images` 생성형 이미지 도구로 제작 후 배경 제거(u2net)/리터치, 3D 환경은 프리미티브 메시 절차 구성.
- 사운드: 효과음 Python/NumPy 절차 합성, 메인 BGM은 생성형 미디어 도구로 제작한 오리지널 K-판타지 인스트루멘탈.
- 폰트: Noto Sans CJK KR / Noto Serif CJK KR (SIL Open Font License 1.1).
- 엔진: Godot Engine 4.8 (MIT License).
