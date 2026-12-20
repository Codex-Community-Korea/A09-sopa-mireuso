# 소파 미르소

**Campus War: AI Game Build** · 2026년 12월 20일 · 서울대학교 39동

| 조 | 팀 번호 | 팀명 |
|---|---|---|
| A조 | A09 | 소파 미르소 |

이 저장소에 팀의 게임 소스를 올려 주세요.

## 최종 게임

[SopaMireuso-Final-Media.rbxl](./SopaMireuso-Final-Media.rbxl)을 Roblox Studio에서 엽니다. 시작 화면에서 **스토리 모드** 또는 **90도 면적 챌린지**를 선택하세요. 대기실에서 준비한 뒤 출발합니다. 챌린지는 프리셋과 0.10스터드 단위의 자유 치수를 지원하며, 성공한 면적과 완료 시간을 비교합니다. 에셋 연결 이전의 플레이스도 함께 보관합니다. [기존 최종 플레이스](./SopaMireuso-Final.rbxl)

- **1인 개발 테스트** `F5`. `WASD`로 내 손잡이, 방향키로 테스트 파트너를 조작합니다.
- **2인 테스트** **Server & Clients**에서 **2명**, `F7`. 두 사람이 준비하면 운반자 A가 출발을 누릅니다.
- **스토리** `E`로 계약 수락과 고객 확인, `F`로 집 안 쪽지 읽기. 계약이 취소되면 **주문 다시 받기**를 누릅니다.
- **모드 이동** 플레이 중 `M`은 A가 모드 선택 화면으로 돌아갈 때, 챌린지 `R`은 이번 시도를 포기할 때 사용합니다.

[최종 실행·빌드·검증 안내](./docs/final-game.md)

## 스토리 모드

[SopaMireuso-Story.rbxl](./SopaMireuso-Story.rbxl)을 Roblox Studio에서 엽니다. 고객의 계약을 수락하고 트럭에서 소파를 내려 골목, 사다리차, 강풍과 공사장을 지나 고객의 거실까지 운반하세요. 소파를 내려놓으면 각자 유리 전망로로 복귀합니다. 트럭 앞에 모여 `E`를 누르면 영수증이 나옵니다.

- **1인** `F5`를 누릅니다. `E`로 계약을 수락하고 `WASD`와 방향키로 양끝을 움직입니다.
- **2인** **Server & Clients**에서 **2명**을 선택하고 `F7`을 누릅니다. 두 사람이 각각 `E`로 수락하고 각자의 `WASD` 또는 방향키로 움직입니다.
- **재도전** 내구도가 0%에 도달하면 계약이 취소됩니다. `R`로 다시 시작합니다. 두 사람이 배송 중에 재시작하려면 5초 안에 각각 `R`을 누릅니다.

```sh
rojo build story.project.json -o SopaMireuso-Story.rbxl
```

[스토리 통합과 Studio 검증, 오디오 연결 안내](./docs/story-mode.md)

## 2.5D 배송 확인과 영수증

[배송 영수증판 소스와 빌드 방법](https://github.com/Codex-Community-Korea/A09-sopa-mireuso/tree/prototype/delivery-receipt)

[SopaMireuso25D-Receipt.rbxl](./SopaMireuso25D-Receipt.rbxl)을 Studio에서 엽니다. 소파를 초록 배송 구역에 맞추면 두 직원이 자동으로 내려놓습니다. 각자 걸어서 트럭 앞 **고객 확인** 표식으로 돌아온 뒤 `E`를 누르면 영수증, 고객 평가, 사장님의 드론 대사가 표시됩니다.

- **1인** `F5`에서는 운반 중 `WASD`와 방향키로 양끝을 각각 조작합니다. 내려놓은 다음에는 본인 캐릭터로 고객에게 돌아가면 됩니다.
- **2인** `Server & Clients`에서 **2명**을 선택하고 `F7`을 누릅니다. 복귀 후 두 사람 모두 표식에 도착하면 한 사람이 `E`로 서명을 받습니다.
- **재도전** `R`로 트럭으로 돌아갑니다. 파손 한도는 기존과 같은 **30%**입니다.

[모션·영수증·테스트 기록](./docs/carry25d-receipt.md) · [기존 시작 구간 브랜치](https://github.com/Codex-Community-Korea/A09-sopa-mireuso/tree/prototype/delivery-intro)

## 2.5D 시작 구간과 배송 계약

[SopaMireuso25D-Contract.rbxl](./SopaMireuso25D-Contract.rbxl)을 Roblox Studio에서 엽니다. 트럭 하차 구역에서 고객의 안내를 듣고 `E`를 눌러 계약을 수락하세요. 파손률이 **30%를 초과**하면 계약이 취소됩니다. `R`로 트럭에 돌아가 새 계약을 시작할 수 있습니다.

- **1인 개발 테스트** (`F5`)에서는 `WASD`가 내 손잡이, 방향키가 반대편 손잡이입니다.
- **2인 테스트** (**Server & Clients**, **2명**, `F7`)에서는 두 사람 모두 `E`로 수락한 뒤 각자의 `WASD` 또는 방향키로 운반합니다.
- 첫 코너에서 A가 키를 놓고 B만 위쪽으로 밀면 소파가 세로로 돕니다. 둘이 함께 위로 밀어 거실에 배치하세요.

[에셋 통합과 시작 구간 검증 기록](./docs/carry25d-contract.md) · [계약 빌드 소스와 빌드 방법](https://github.com/Codex-Community-Korea/A09-sopa-mireuso/tree/prototype/delivery-intro) · [기존 물리판 브랜치](https://github.com/Codex-Community-Korea/A09-sopa-mireuso/tree/prototype/topdown-physics)

## 2.5D 평면 물리 개선판

[SopaMireuso25D-Physics.rbxl](./SopaMireuso25D-Physics.rbxl)을 Roblox Studio에서 엽니다. 두 캐릭터가 낸 이동 의도를 일정한 간격 안에서 결합합니다. 서로 다른 방향으로 밀면서 소파를 돌릴 수 있고, 한 사람이 멈추면 그 캐릭터의 발 위치를 중심으로 회전합니다. 벽에 닿아도 통로 방향으로 밀면 움직임이 이어집니다.

- **1인 개발 테스트** (`F5`)에서는 `WASD`로 내 캐릭터, 방향키로 반대편 캐릭터를 조작합니다.
- **2인 테스트** (**Server & Clients**, **2명**, `F7`)에서는 각 클라이언트에서 `WASD` 또는 방향키를 사용합니다. `R`은 재시작입니다.
- 코너에서 한 사람이 키를 놓고 다른 사람이 위쪽으로 밀어 소파를 세로로 맞춘 뒤, 둘이 초록 배송 구역까지 이동하세요.

[물리 모델 비교·검증 기록](./docs/carry25d-physics.md) · [기존 물리판 소스와 빌드 방법](https://github.com/Codex-Community-Korea/A09-sopa-mireuso/tree/prototype/topdown-physics) · [기존 2.5D 브랜치](https://github.com/Codex-Community-Korea/A09-sopa-mireuso/tree/prototype/topdown-carry)

## 2.5D 협동 배송판

[SopaMireuso25D.rbxl](./SopaMireuso25D.rbxl)을 Roblox Studio에서 엽니다. 두 캐릭터가 배정된 손잡이를 잡은 상태에서 시작하며 같은 방향으로 함께 밀면 이동합니다. 한 사람만 움직이면 상대 손잡이를 축으로 돌고, 정확히 반대 방향이면 소파 중앙을 돌리거나 힘이 상쇄됩니다.

| 실행 방식 | 조작 |
| --- | --- |
| **Server & Clients**, 플레이어 **2명**, `F7` | 각 클라이언트에서 `WASD` 또는 방향키로 자기 손잡이를 조작합니다. |
| **Test** (`F5`), Studio 1인 개발 테스트 | `WASD`로 내 손잡이, 방향키로 반대쪽 테스트 캐릭터를 조작합니다. |
| 재시작 | `R`. 2인 배송 중에는 두 사람이 5초 안에 `R`을 눌러 요청을 맞춥니다. |

`D` / `→`로 회전 표시까지 함께 미세요. A가 입력을 놓고 B만 위로 밀어 소파를 세로로 돌린 뒤, 함께 위로 이동해 초록 배송 구역에 소파를 넣으세요. 배송이 완료되면 손잡이 연결이 풀립니다.

[기존 2.5D 소스와 빌드 방법](https://github.com/Codex-Community-Korea/A09-sopa-mireuso/tree/prototype/topdown-carry) · [Studio 테스트 모드](https://create.roblox.com/docs/studio/testing-modes) · [기존 2D판](https://github.com/Codex-Community-Korea/A09-sopa-mireuso/tree/prototype/couch-coop) · [기존 3D판](https://github.com/Codex-Community-Korea/A09-sopa-mireuso/tree/prototype/character-carry)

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
