# 2.5D 기본 배송 플레이

## 구현 구조

`prototype/topdown-carry`는 2D 배송판 커밋 `b7aae99`에서 시작했습니다. [기존 2D 배송판](https://github.com/Codex-Community-Korea/A09-sopa-mireuso/tree/prototype/couch-coop)과 [기존 3D 물리 지형판](https://github.com/Codex-Community-Korea/A09-sopa-mireuso/tree/prototype/character-carry)은 각각의 브랜치에서 실행할 수 있습니다.

| 영역 | 현재 방식 |
| --- | --- |
| 평면 이동 | 같은 방향은 평행 이동, 한쪽 입력은 상대 손잡이 회전, 정반대 입력은 중앙 회전 또는 상쇄입니다. 그 외 엇갈린 입력은 정지와 함께 화면에 표시됩니다. |
| 충돌 | 소파의 회전 사각형은 분리축, 두 캐릭터의 생활 공간은 원형 발자국으로 검사합니다. 기존 Luau 규칙에 2.5D에서만 사용하는 설정을 추가했습니다. |
| 3D 표시 | 서버가 Roblox 캐릭터를 자리마다 고정하고, R15 손 IK를 소파 손잡이에 연결합니다. 이동하면서 보폭을 표시하고 R6 캐릭터는 어깨 관절을 사용해 팔을 뻗습니다. 고정 방향 사선 탑뷰로 복도 전체를 볼 수 있습니다. |
| 멀티플레이 | 서버가 손잡이를 배정하고 각 클라이언트의 방향만 받아 판정합니다. 입력이 끊기면 해당 손잡이를 멈춥니다. 배송 중 재시작에는 두 사람의 요청이 필요합니다. |
| 1인 개발 테스트 | Studio에 한 명만 접속하면 그 캐릭터의 복제로 반대쪽을 채우고 방향키에 할당합니다. 같은 서버 이동·충돌·배송 코드를 사용합니다. |

`src25d/Route.luau`는 복도·목표·운반자 간격 데이터를 정의합니다. `src/shared/Simulation.luau`에서는 Roblox 객체 없이 상태와 충돌을 계산하며, `src25d/server`는 역할 배정·전송·시각 모델, `src25d/client`는 키보드·카메라·입력 표시를 담당합니다. 이번 테스트 코스는 첫 90도 코너와 거실 배치로 구성됩니다.

Studio 테스트에서 회전 중 고정 손잡이 표시가 약간 이동하는 문제가 드러났습니다. 소파 모델의 손잡이 중심을 평면 시뮬레이션의 회전축에 맞추고, 두 캐릭터와 손잡이의 간격이 유지되는지 통합 테스트에 추가했습니다.

## 검증 명령

Rojo 7.8.1 빌드, Luau 0.751 컴파일, 기존 2D 규칙 테스트 11개와 새 2.5D 규칙 테스트 3개 그룹, 공유 로직 정적 분석이 통과했습니다. Studio 0.751의 1인 및 실제 두 클라이언트 세션에서 고정 카메라, 손잡이 연결, 캐릭터 간격, 입력 상쇄, 벽 충돌, 회전, 코스 전체 완주, 연결 해제 및 재시작을 확인했습니다.

```sh
luau tests/simulation.luau
luau tests/carry25d.luau
luau-analyze tests/carry25d.luau src/shared/Simulation.luau src25d/Route.luau
rojo build tests/carry25d.integration.project.json -o build/Carry25DIntegration.rbxl
```

Studio CLI로 테스트 전용 플레이스를 열고 `LaunchSolo.luau`, `LaunchDuo.luau`를 각각의 Studio 실행에서 사용합니다. StudioTestService가 서버에 한 클라이언트를 연결해 1인 모드를, 두 클라이언트를 연결해 2인 모드를 확인합니다. Roblox 가상 키보드로 이동·회전·완주·재시작을 수행합니다. [Studio CLI](https://create.roblox.com/docs/studio/cli) · [StudioTestService](https://create.roblox.com/docs/reference/engine/classes/StudioTestService#ExecuteMultiplayerTestAsync)

```powershell
& $studio --task RunScript `
  --localPlaceFile (Resolve-Path .\build\Carry25DIntegration.rbxl).Path `
  --runScriptFile (Resolve-Path .\tests\carry25d-e2e\LaunchDuo.luau).Path `
  --outputFile (Join-Path (Get-Location) 'build\carry25d-duo.log') `
  --quitAfterExecution
```
