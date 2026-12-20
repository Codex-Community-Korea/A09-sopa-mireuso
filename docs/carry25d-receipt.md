# 운반 모션과 배송 영수증

## 운반과 복귀

운반자의 이동 속도와 회전량을 서버가 실제 발 위치와 몸 방향의 변화로 측정합니다. 클라이언트는 몸 기준 전후·좌우 속도로 보폭과 무릎 굽힘을 조정하고, 제자리에서 도는 경우에는 회전량에 맞춰 발을 옮기는 자세를 적용합니다. 정지하면 발동작이 잦아들고 손잡이를 든 자세로 이어집니다. R15는 손 IK로 손잡이를 따라가고 R6는 어깨 관절로 드는 자세를 적용합니다. 보행 모션은 `Motor6D`와 `AnimationConstraint`를 모두 지원합니다. [Roblox Motor6D](https://create.roblox.com/docs/reference/engine/classes/Motor6D), [AnimationConstraint](https://create.roblox.com/docs/reference/engine/classes/AnimationConstraint), [IKControl](https://create.roblox.com/docs/reference/engine/classes/IKControl)

소파가 목적지에 들어오면 약 0.46초 동안 내려놓은 뒤, 캐릭터를 양끝에서 조금 물러나게 해 배치된 소파의 충돌체와 겹치지 않게 합니다. 손 IK와 운반 고정이 해제되면 기본 Roblox 보행으로 각자 기존 복도를 돌아갑니다. 트럭 앞 초록 표식에서 두 사람이 모여 `E`로 고객 확인을 받습니다. Studio 1인 모드의 테스트 파트너는 소파를 내려놓을 때 사라집니다.

## 정산

계약 수락부터 고객 확인까지의 시간을 기록하고, 배치 시점의 충돌 횟수를 사용합니다. 확인 후 영수증과 고객 평가, 사장의 드론 대사를 표시합니다. 성공한 계약의 기본 배송비는 ₩120,000입니다.

| 항목 | 계산 |
| --- | --- |
| 지급 배송비 | 기본 배송비에 `1 − 파손률 / 100`을 곱해 원 단위로 반올림합니다. |
| 점수 | `1,000 − 파손률 × 12 − 충돌 횟수 × 12 − 25초 초과 시간(초) × 5`를 정수로 내리고, 최솟값은 0점으로 둡니다. 계산에는 완성된 초를 사용합니다. |
| 고객 평가 | 900점 이상, 750점 이상, 나머지 세 구간의 대사를 사용합니다. 확인 뒤 가격표가 무료 나눔 표지로 바뀝니다. |

## 맵 연결

`src25d/Route.luau`의 `goal`·`goalAngle`은 소파 배치 영역과 방향을, `checkout`은 고객 확인 영역의 좌표와 크기를 정의합니다. 배치 위치에서 확인 영역까지 아바타가 기본 보행으로 돌아올 수 있는 길을 맵에 연결합니다. `Contract.luau`는 정산 상태와 계산만 관리하고, 서버가 실제 캐릭터의 확인 영역 진입을 검사합니다. 이 빌드는 기존 복도를 복귀 통로로 사용합니다.

## 테스트 실행

Luau 컴파일·정적 분석, 기존 물리·파손 규칙과 영수증 계산 테스트를 통과했습니다. Studio 0.751의 1인 및 두 클라이언트 세션에서 움직이는 캐릭터의 보행 관절과 제자리 회전 입력, 내려놓기, 독립 이동, 복귀 전 확인 차단, 정산과 엔딩 UI를 검증했습니다. 파손 한도 초과, 재도전과 기존 평면 충격도 같은 테스트에서 통과했습니다.

```sh
luau tests/carry25d-contract.luau
luau tests/carry25d-physics.luau
rojo build carry25d.project.json -o SopaMireuso25D-Receipt.rbxl
rojo build tests/carry25d.integration.project.json -o build/Carry25DReceiptIntegration.rbxl
```

[기존 Studio 테스트 절차](./carry25d.md#검증-명령)에 따라 테스트 플레이스 `Carry25DReceiptIntegration.rbxl`을 `LaunchSolo.luau`와 `LaunchDuo.luau`로 각각 실행합니다. 가상 키 입력으로 보행 자세, 코너 회전, 내려놓기, 독립 복귀, 고객 확인과 영수증을 확인합니다.
