# 2.5D 평면 물리 모델

## 구현 선택

| 방식 | 비교 |
| --- | --- |
| Roblox 강체와 제약 | `PlaneConstraint`와 `AlignOrientation`으로 자유도를 줄이고, 개별 힘과 충돌을 엔진의 접촉·마찰 계산에 맡길 수 있습니다. 두 아바타가 한 물체를 제어하는 구조에서는 모터 강도, 감쇠, 네트워크 소유권을 함께 조정해야 합니다. [Roblox 2D 물리](https://create.roblox.com/docs/physics/2d-physics), [모터 제약](https://create.roblox.com/docs/physics/mover-constraints), [네트워크 소유권](https://create.roblox.com/docs/physics/network-ownership) |
| 서버 평면 강체 계산 · 채택 | 두 사람의 거리와 발 위치, 소파와 벽의 접촉을 한 서버 풀이에서 계산할 수 있습니다. Roblox의 3D 모델과 손 IK는 계산 결과를 표시합니다. 상태는 XZ 좌표, 각도, 평면 속도와 각속도로 구성하며, 평면 충격과 각속도에 상한을 둡니다. |

기존 3D판에서 고정된 조립체 질량이 무한대일 때 무게 보조 계산에 `NaN`이 생겼습니다. 이번 운반 계산은 유한한 질량과 관성으로 수행하고, 높이는 연출에만 사용합니다. [3D판 문제 기록](./carry3d.md)

## 이동과 접촉

1. 각 입력을 캐릭터별 희망 이동으로 바꿉니다. 두 예상 발 위치를 일정한 거리로 투영한 뒤, 그 중점과 두 발을 잇는 각도에서 소파 변위를 구합니다. 한 캐릭터가 정지하면 그 발의 보정 가중치가 0이 되어, 열린 공간에서 다른 쪽이 고정된 발을 중심으로 돕니다.
2. 소파는 회전 사각형, 두 캐릭터는 원으로 충돌을 검사합니다. 접촉마다 벽을 향하는 상대 법선 속도를 제한합니다. 접촉점이 중심에서 벗어나면 반작용에 회전 성분도 생깁니다. 접선 방향에는 마찰을 적용하지 않아 벽을 따라 밀 수 있습니다.
3. 최대 1/120초씩 진행하고, 회전에 대한 선형 접촉 계산에서 벽과 겹치는 자세가 제안되면 겹치기 전까지 전진합니다. 외부 속도는 감쇠시키고 제한합니다. 두 캐릭터의 발을 축으로 회전할 수 있도록 첫 코너 바깥 여유를 1.05스터드 넓혔습니다.

`CarryPhysics.applyImpulse`는 XZ 충격과 선택적인 월드 적용점을 받습니다. `applyForce`는 한 프레임의 힘을 충격으로 적분합니다. 실제 서버에서는 `ServerScriptService.Carry25Server.ApplyPlanarImpulse`에 `Vector2(X, Z)`와 선택적인 적용점 `Vector2(X, Z)`를 보낼 수 있습니다. 움직이는 사각 장애물은 위치와 XZ 속도를 `CarryPhysics.step`의 선택 인자로 주면 접촉면의 상대 속도가 계산에 포함됩니다. 기존 복도는 정적 벽 데이터를 사용합니다.

## 재현

Studio 0.751의 1인·2인 세션에서 실제 키 바인딩으로 혼합 이동·회전, 벽을 따라 이동과 복귀, 열린 공간의 고정 발 회전, 배송과 재시작을 통과했습니다. 서버에서 손잡이 바깥에 충격을 주자 올바른 XZ 이동과 회전이 발생했고 높이가 유지됐습니다. Luau에서는 이동 접촉면, 코너 탈출, 반복되는 큰 충격, 긴 프레임, 두 캐릭터의 거리 보존도 확인했습니다.

```sh
luau tests/carry25d-physics.luau
luau-analyze tests/carry25d-physics.luau src25d/CarryPhysics.luau src25d/PlanarContacts.luau src25d/Route.luau
rojo build carry25d.project.json -o SopaMireuso25D-Physics.rbxl
rojo build tests/carry25d.integration.project.json -o build/Carry25DPhysicsIntegration.rbxl
```

Studio 통합 테스트는 `tests/carry25d-e2e/LaunchSolo.luau`와 `LaunchDuo.luau`를 별도 실행에서 사용합니다. 가상 키보드로 혼합 입력, 벽 따라 이동, 한 사람 발 회전, 완주와 재시작을 검증하고 서버 충격으로 이동과 회전이 발생하는지 확인합니다. 실행 인자는 [기존 Studio 테스트 명령](./carry25d.md#검증-명령)과 같으며, 이 브랜치에서는 `Carry25DPhysicsIntegration.rbxl`을 엽니다.
