# 소파 미르소

**Campus War: AI Game Build** · 2026년 12월 20일 · 서울대학교 39동

| 조 | 팀 번호 | 팀명 |
|---|---|---|
| A조 | A09 | 소파 미르소 |

이 저장소에 팀의 게임 소스를 올려 주세요.

## 3D 물리 협동 버전

[SopaMireuso3D.rbxl](./SopaMireuso3D.rbxl)을 Roblox Studio에서 열고, 테스트 모드를 **Server & Clients**, 플레이어 수를 **2**로 설정한 뒤 `F7`을 누릅니다. 각 클라이언트 창에서 자기 캐릭터를 조작합니다. 둘이 직접 점프 타이밍을 맞춰 보려면 두 기기에서 같은 비공개 테스트 경험에 접속하세요. [Studio 멀티 클라이언트 테스트 안내](https://create.roblox.com/docs/studio/testing-modes#multi-client-simulation)

| 조작 | 키 |
| --- | --- |
| 캐릭터 이동과 카메라 | `WASD`, 기본 Roblox 카메라 |
| 가까운 소파 손잡이 잡기·놓기 | `E` |
| 각자 점프 | `Space` |
| 트럭으로 돌아가기 | `R` |

각자 주황과 초록 손잡이 하나씩을 잡으세요. 한 사람이 앞서면 소파와 동료가 당겨집니다. 문턱에서 두 사람이 앞으로 걸으며 거의 동시에 점프하면 소파가 더 높이 뜹니다. 상자와 팔레트, 경사로를 넘어 소파를 거실 러그에 맞춘 뒤 손잡이를 모두 놓으세요.

```sh
rojo build carry3d.project.json -o SopaMireuso3D.rbxl
luau tests/carry3d.luau
```

[3D 구현과 테스트 기록](./docs/carry3d.md)

## 《소파 좀 돌려봐!》

한 키보드를 나눠 쓰는 2인 협동 배송 코미디입니다. 소파 미르소 이삿짐센터 직원이 되어 트럭에서 소파를 내리고, 상자 복도와 현관을 통과해 고객의 거실에 배치하세요.

### 실행

1. [SopaMireuso.rbxl](./SopaMireuso.rbxl)을 다운로드해 [Roblox Studio](https://create.roblox.com/docs/studio/setup)에서 엽니다.
2. **Test** (`F5`)를 누릅니다. 테스트가 열리면 게임 화면을 클릭해 키보드 포커스를 줍니다.

| 조작 | 키 |
| --- | --- |
| A · 주황 손잡이 | `W` `A` `S` `D` |
| B · 초록 손잡이 | `↑` `←` `↓` `→` |
| 재시작 | `R` 또는 화면의 재시작 버튼 |

두 사람이 같은 화면 방향을 누르면 소파가 이동합니다. 한 사람이 키를 놓으면 그 손잡이가 고정되고, 다른 사람이 소파 길이와 직각에 가까운 방향으로 밀어 회전시킵니다. 둘의 입력 방향이 다르면 소파가 멈춥니다. 충돌한 벽이나 상자는 주황색으로 표시되고, 이삿짐센터 직원들의 한마디와 함께 충돌 횟수가 기록됩니다.

| 배송 구간 | 조작 힌트 |
| --- | --- |
| 트럭과 첫 코너 | `D`와 `→`로 회전 표시까지 간 뒤, A가 키를 놓고 B만 `↑`를 눌러 소파를 세로로 돌립니다. |
| 상자 복도 | `W`와 `↑`로 전진합니다. 첫 상자는 오른쪽, 다음 상자는 왼쪽 통로로 지나갑니다. |
| 현관 | 두 번째 회전 표시에 맞춘 뒤, B가 키를 놓고 A만 `D`를 눌러 소파를 가로로 돌립니다. |
| 고객의 거실 | 두 사람이 오른쪽으로 밀어 초록 자리 안에 소파를 넣습니다. 소파가 TV를 향해야 배송이 끝납니다. |

### 소스와 검증

```sh
rojo build default.project.json -o SopaMireuso.rbxl
luau tests/simulation.luau
luau-analyze tests/simulation.luau src/shared/Simulation.luau src/shared/Corridor.luau
```

플레이스는 Rojo 7.8.1로 빌드했습니다. Luau CLI 0.751의 규칙 테스트는 입력 조합, 회전축, 충돌, 상자 우회, TV 방향, 완주 후 재시작을 검증합니다. [개발 기록과 Studio 테스트 절차](./docs/development.md)를 참고하세요.

| 경로 | 역할 |
| --- | --- |
| `src/shared/Simulation.luau` | 입력과 시간 간격을 받아 이동·회전·충돌·완주를 계산하는 순수 Luau 모듈 |
| `src/shared/Corridor.luau` | 복도 배치, 충돌 벽, 시작 자세, 배송 구역 데이터 |
| `src/client/` | 한 화면 키보드 입력, 카메라, 소파와 복도 표시, HUD |
| `src/server/` | 이 모드에 필요한 서버 초기화 |

현재 보드는 각 클라이언트에서 한 키보드로 실행됩니다. 온라인 협동을 추가할 때는 서버가 플레이어별 손잡이 입력을 받아 같은 시뮬레이션을 실행하고 그 결과를 각 클라이언트에 동기화할 수 있습니다. 스테이지는 복도 데이터 모듈을 추가해 확장할 수 있습니다.
