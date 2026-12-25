# 와우 포에버 세팅 (장현규)

다른 PC에서는 PowerShell에서 아래 한 줄이면 됩니다. 애드온 목록·버전, 드루이드 매크로, 단축키까지 같게 설치됩니다.

```powershell
irm https://raw.githubusercontent.com/JangHyunGyu/JangHyunGyu/main/wowforever/setup.ps1 | iex
```

- 게임 폴더 `_forever_`를 찾고, 작업내역서의 애드온을 **그날 최신**으로 설치합니다. ClearHorizons(안개·날씨, `/ch`, `/ch weather 0`)도 포함됩니다.
- 2026-12-25부터 설치를 빠르게 했습니다. 버전 확인과 다운로드를 동시에(병렬로) 하고, 미리 패치까지 해 둔 묶음 파일(GitHub 릴리스 `wowforever-bundle`의 `wowforever-bundle.zip`, 목록은 `bundle.json`)을 기본으로 씁니다. 묶음보다 새 버전이 나온 애드온만 따로 받고, 패치는 그 뒤에도 전부 다시 적용하므로 결과는 예전과 같습니다. 묶음을 못 받으면 모든 애드온을 병렬로 따로 받습니다. 설치 명령은 그대로입니다.
- `DruidMacros`는 이 저장소 파일만 씁니다(현재 **5.17**. 5.17부터 단축바에 남은 낮은 등급 스킬을 로그인·새 등급 습득 때 최고 등급으로 자동 교체). 매크로와 키 바인딩은 로그인 때 애드온이 적용합니다. 게임이 켜져 있으면 SavedVariables는 건드리지 않습니다.
- ForeverVisibility의 Weather(weatherDensity)는 ClearHorizons와 겹치므로, 설치 때 Store.lua를 패치해 그 항목을 관리하지 않게 합니다. 2026-12-17부터 ForeverVisibility 0.26.6의 컴파일된 Store.lua(`ns.IsManaged = function(entry)`)에도 같은 패치(밝기·대비·감마는 Iris에 맡기기 포함)를 넣도록 setup.ps1 6b·6c를 보강했습니다. 게임을 끈 뒤 스크립트를 다시 실행하면 SavedVariables에도 반영합니다.
- 레벨업 가이드는 Polestar입니다(0.5.1, 언어 팩은 koKR만 설치). 2026-12-25 기준 최신: Polestar 0.5.1, Questie 12.22.0 + QuestieDB 1.1.16, ShortestPathForever 1.59.5, 갓존슨 6.333, LayerSwap 1.14.91, GatherMate2 1.52.8 + Data v43.0, FasterLoot 20261216, ForeverVisibility 0.26.7, ClearHorizons v1.1.3, Iris 0.1.0, Deathskip 0.4.33. 0.4.5의 새 기능 중 지면 길잡이(`/polestar trail`)는 사용자 요청으로 **기본 켜짐**입니다(setup.ps1 6d가 `Polestar\Nav\WorldTrail.lua`의 기본값을 패치). 파티 찾기는 Polestar 기본값대로 꺼진 채로 설치됩니다. 장비·업그레이드 능력치 가중치는 Polestar 새 기본값(던전) 대신 **퀘스트**로 맞춥니다(setup.ps1 9단계가 `PolestarDB.settings.gear.mode.DRUID = "questing"`을 씀, 게임을 끈 뒤 실행). 2026-12-12부터 Polestar의 **Shortest Path Forever에 안내 맡기기**(설정 > 연동)를 **켜 둡니다**. 그러면 길안내는 항상 ShortestPathForever가 맡고, Polestar의 화살표·경로선·지면 길잡이는 그동안 숨겨져 경로가 두 개 보이지 않습니다(setup.ps1 9단계가 `PolestarDB.settings.nav.spfHandoff = true`를 씀).
- 2026-12-11: **Deathskip 0.4.33**(CurseForge 1809217, 폴더 이름 `UnstuckSkipsForever`) 추가. 세계 지도에서 세부 지역별로 죽었을 때 어느 무덤(영혼의 치유사)에서 부활하는지 보여 주고, 화면에 작은 안내 상자를 띄웁니다. 미니맵 버튼 왼쪽 클릭은 안내 상자 켜기/끄기, 오른쪽 클릭은 옵션입니다(`/usf`도 옵션).
- 설치 금지: MovementSpeed / WidgetTools, ElvUI / Bartender4 / Dominos, Combo Points Forever / ForeverComboBar, QuestieTrace, DruidResources / Deno Nameplate / The Forever Era, 가방 UI 애드온(Baganator, Syndicator, Bagnon, AdiBags 등). 가방 애드온은 갓존슨의 퀘스트 아이템 표시를 가립니다.

자세한 키 표·버전 이력은 `작업내역서_와우포에버_애드온.md` 4-7절(5.11 키 배치)을 보세요.

## DruidMacros 5.17 키 (요약, 5.14부터 같음; 5.13·5.14에 G 추가, 5.16은 전투 중 바 소실 수정, 5.17은 낮은 등급 스킬 자동 교체)

| 키 | 동작 |
|---|---|
| 표범 1 / 2 / 3 / 4 / 5 | 할퀴기 / 갈퀴 / 이빨(Shift 도려내기) / 요정불꽃 / 돌진→칼날 |
| 곰 1 / 2 / 3 / 5 / Z | 후려치기 / 휘둘러치기 / 위협의 포효 / 포효(Shift 돌진) / 가르기 |
| Z | 사람 별빛 섬광, 표범 칼날 발톱, 곰 가르기 |
| Ctrl+Z / Ctrl+Shift+Z | 야생의 징표 / 가시 |
| T | 회복 (Shift 재생, Ctrl 치유의 손길) |
| Q | 항상 표범(물속도). 이미 변신이면 풀고 다시 |
| Shift+Q | 수영 중 바다표범, 아니면 치타 |
| E R F F1 휠클릭 X V | 곰 / 강타·엘룬·손아귀 / 생존기 / 변신해제 / 숨기 / 해제 / 부활 |
| G | 표범·숨기 힘의 전환, 곰 원시의 이빨 |
| C | 캐릭터 창 |

lua MD5 `2f6d363d78c868b6225cdf45119ecd7e` / toc MD5 `dbaecd39c96690d7b4a2bb8b77237315`
