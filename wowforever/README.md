# 와우 포에버 세팅 (장현규)

다른 PC에서는 PowerShell에서 아래 한 줄이면 됩니다. 애드온 목록·버전, 드루이드 매크로, 단축키까지 같게 설치됩니다.

```powershell
irm https://raw.githubusercontent.com/JangHyunGyu/JangHyunGyu/main/wowforever/setup.ps1 | iex
```

- 게임 폴더 `_forever_`를 찾고, 작업내역서의 애드온을 **그날 최신**으로 설치합니다. ClearHorizons(안개·날씨, `/ch`, `/ch weather 0`)도 포함됩니다.
- 2026-12-25부터 설치를 빠르게 했습니다. 버전 확인과 다운로드를 동시에(병렬로) 하고, 미리 패치까지 해 둔 묶음 파일(GitHub 릴리스 `wowforever-bundle`의 `wowforever-bundle.zip`, 목록은 `bundle.json`)을 기본으로 씁니다. 묶음보다 새 버전이 나온 애드온만 따로 받고, 패치는 그 뒤에도 전부 다시 적용하므로 결과는 예전과 같습니다. 묶음을 못 받으면 모든 애드온을 병렬로 따로 받습니다. 설치 명령은 그대로입니다.
- `DruidMacros`는 이 저장소 파일만 씁니다(현재 **6.0**, 2026-12-25 필드 PvP 배치. 키 표는 작업내역서 4-8절. 5.17부터 단축바에 남은 낮은 등급 스킬을 로그인·새 등급 습득 때 최고 등급으로 자동 교체). 매크로와 키 바인딩은 로그인 때 애드온이 적용합니다. 게임이 켜져 있으면 SavedVariables는 건드리지 않습니다.
- ForeverVisibility의 Weather(weatherDensity)는 ClearHorizons와 겹치므로, 설치 때 Store.lua를 패치해 그 항목을 관리하지 않게 합니다. 2026-12-17부터 ForeverVisibility 0.26.6의 컴파일된 Store.lua(`ns.IsManaged = function(entry)`)에도 같은 패치(밝기·대비·감마는 Iris에 맡기기 포함)를 넣도록 setup.ps1 6b·6c를 보강했습니다. 게임을 끈 뒤 스크립트를 다시 실행하면 SavedVariables에도 반영합니다.
- 레벨업 가이드는 Polestar입니다(0.5.1, 언어 팩은 koKR만 설치). 2026-12-25 기준 최신: Polestar 0.5.1, Questie 12.22.0 + QuestieDB 1.1.16, ShortestPathForever 1.59.5, 갓존슨 6.333, LayerSwap 1.14.91, GatherMate2 1.52.8 + Data v43.0, FasterLoot 20261216, ForeverVisibility 0.26.7, ClearHorizons v1.1.3, Iris 0.1.0, Deathskip 0.4.33. 0.4.5의 새 기능 중 지면 길잡이(`/polestar trail`)는 사용자 요청으로 **기본 켜짐**입니다(setup.ps1 6d가 `Polestar\Nav\WorldTrail.lua`의 기본값을 패치). 파티 찾기는 Polestar 기본값대로 꺼진 채로 설치됩니다. 장비·업그레이드 능력치 가중치는 Polestar 새 기본값(던전) 대신 **퀘스트**로 맞춥니다(setup.ps1 9단계가 `PolestarDB.settings.gear.mode.DRUID = "questing"`을 씀, 게임을 끈 뒤 실행). 2026-12-12부터 Polestar의 **Shortest Path Forever에 안내 맡기기**(설정 > 연동)를 **켜 둡니다**. 그러면 길안내는 항상 ShortestPathForever가 맡고, Polestar의 화살표·경로선·지면 길잡이는 그동안 숨겨져 경로가 두 개 보이지 않습니다(setup.ps1 9단계가 `PolestarDB.settings.nav.spfHandoff = true`를 씀).
- 2026-12-11: **Deathskip 0.4.33**(CurseForge 1809217, 폴더 이름 `UnstuckSkipsForever`) 추가. 세계 지도에서 세부 지역별로 죽었을 때 어느 무덤(영혼의 치유사)에서 부활하는지 보여 주고, 화면에 작은 안내 상자를 띄웁니다. 미니맵 버튼 왼쪽 클릭은 안내 상자 켜기/끄기, 오른쪽 클릭은 옵션입니다(`/usf`도 옵션).
- 설치 금지: MovementSpeed / WidgetTools, ElvUI / Bartender4 / Dominos, Combo Points Forever / ForeverComboBar, QuestieTrace, DruidResources / Deno Nameplate / The Forever Era, 가방 UI 애드온(Baganator, Syndicator, Bagnon, AdiBags 등). 가방 애드온은 갓존슨의 퀘스트 아이템 표시를 가립니다.

자세한 키 표·버전 이력은 `작업내역서_와우포에버_애드온.md` 4-8절(6.0 필드 PvP 키 배치)을 보세요.

## 필드 PvP 애드온 (2026-12-25)

- Spy Forever 0.1.36(폴더 Spy): 근처 적 플레이어 목록과 경고음. 설정은 /spy config
- Forever Simple DR 0.29.9(폴더 ForeverDR): 내 기절·뿌리 점감 표시. 위치 조절은 /fdr unlock, 끝나면 /fdr lock
- MiniAuras 5.50.0: 적 생존기·중요 버프 알림만 켬(나머지는 GodJohnson·기본 이름표와 겹쳐 끔)
- Deathskip은 UnstuckSkipsForever 폴더입니다(이미 포함).
- setup.ps1의 6f가 기본값을 넣습니다. 접속 후 비전투 상태에서 한 번 입력: `/run local s=C_CVar.SetCVar;s("nameplateShowAll","1");s("doNotFlashLowHealthWarning","0");print("PvP",GetCVar("nameplateShowAll"),GetCVar("doNotFlashLowHealthWarning"))`

## DruidMacros 6.0 키 (필드 PvP, 2026-12-25)

| 키 | 은신 | 표범 | 곰 | 사람 |
|---|---|---|---|---|
| 1 | 암습 | 할퀴기 | 후려치기 | 달빛섬광 |
| Shift+1, Z | 찢어발기기 | 칼날 발톱 | 휘둘러치기 | 별빛섬광 |
| 2 | 찢어발기기 | 갈퀴 발톱 | 가르기 | 천벌 |
| 3 | 칼날 발톱 | 흉포한 이빨 (Shift 도려내기) | 위협의 포효 | 휘감는 뿌리 |
| 4 | 인간형 추적 | 요정의 불꽃 | 요정의 불꽃 | 요정의 불꽃 |
| 5 | 야성의 돌진 | 야성의 돌진 | 야성의 돌진(끊기) | 겨울잠 |
| Shift+5 | 곰 변신 | 곰 변신 | 야성의 돌진 | 곰 변신 |
| G | 엘룬의 빛 | 힘의 전환 | 포효 | - |
| R | 곰 변신 | 곰 변신 | 강타 | 곰 변신 |
| F / Shift+F / Ctrl+F | 질주 / 나무 껍질 / 정신 자극 | 같음 | 격노 / 광포한 재생력 / 나무 껍질 | 나무 껍질 / 나무 껍질 / 정신 자극 |

공통: Q 표범, E 곰(이미 그 폼이면 풀고 다시), Shift+Q 날쌘 동물·수중 생물, F1 변신 해제, 휠 클릭 숨기, Shift+휠 그림자 숨기, Shift+R 자연의 손아귀, Ctrl+3 폼 풀고 휘감는 뿌리, Shift+E 장신구, V 치유 물약(Shift 자유 의지의 물약), Shift+G 엉겅퀴 차, Shift+Z 엘룬의 빛, T 회복(Shift 재생, Ctrl 치유의 손길), X 저주 해제(Shift 독 해제), Ctrl+Z 야생의 징표, Ctrl+Shift+Z 가시, Shift+Tab 가까운 적 플레이어, C 캐릭터 창.

lua MD5 `6ec582051642dc8cc6ae4550aa4f518a` / toc MD5 `45892ab4d9c9d89ef892bf97550f7e85`
