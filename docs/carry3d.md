# 3D 물리 협동 프로토타입

한 키보드 버전은 `prototype/couch-coop` 브랜치의 `b7aae99`와 `SopaMireuso.rbxl`로 보존했습니다. 새 플레이스는 `carry3d.project.json`에서 별도로 빌드합니다.

## 구현

| 결정 | 이유와 동작 |
| --- | --- |
| Roblox 기본 `Humanoid`와 3인칭 카메라 | 두 플레이어가 익숙한 `WASD`와 점프로 자기 몸을 직접 제어합니다. 이동 속도는 손잡이를 잡았을 때 조금 낮아집니다. |
| 서버 소유 강체 한 개와 양쪽 손잡이 | 천·쿠션·손잡이를 실제 충돌체에 용접했습니다. 각 캐릭터의 몸통과 소파를 스프링과 로프로 연결해 양쪽에 힘이 전달되게 했습니다. R15에서는 연결된 손잡이로 오른손 IK를 적용합니다. |
| 점프하면 해당 손잡이 위치에 상향 충격 | 한쪽 점프는 기울기를 만들고 약 0.3초 이내에 동료도 점프하면 두 번째 들어올림이 추가됩니다. 서버가 손잡이 보유, 최근 지면 접촉이나 상승 상태, 연속 입력 간격을 검사합니다. 약한 자세 보정과 부분적인 무게 보조를 적용해 뒤집히기 쉬운 상황에서도 다시 잡을 수 있게 했습니다. |
| 문턱, 상자와 낮은 팔레트, 경사로 | 문턱에서는 함께 점프하는 타이밍을 연습합니다. 뒤쪽에서는 진행 방향을 틀거나 낮은 장애물을 뛰어넘을 수 있고, 경사로에서 한 사람이 멈추면 소파가 뒤로 밀릴 수 있습니다. |
| 양손을 놓고 러그에서 멈추면 완료 | 서버가 소파의 높이, 자세, 방향과 러그 안쪽 배치 여부를 확인합니다. 완료 후 `R`로 처음부터 다시 시험할 수 있습니다. |

`src3d/shared`에는 배송 경로와 점프 판정, `src3d/server`에는 물리 연결·장면·라운드, `src3d/client`에는 조작과 상태 표시를 둡니다. 통합 테스트용 플레이스는 `tests/carry3d.integration.project.json`에서 생성합니다.

첫 두 클라이언트 테스트에서 배송 완료 후 재시작할 때 소파 좌표가 `NaN`이 됐습니다. 소파가 고정된 동안 엔진이 무한대 질량을 반환하는데, 무게 보조 계산에서 그 값에 0을 곱한 것이 원인이었습니다. 소파가 고정됐거나 잡은 사람이 없으면 보조 힘을 명시적으로 0으로 설정했습니다.

## 테스트

Roblox Studio 0.751과 Rojo 7.8.1로 플레이스를 빌드했습니다. Luau 규칙 테스트와 정적 분석이 통과했습니다. Studio 두 클라이언트 통합 테스트는 실제 키 바인딩, 양끝 잡기, 이동, 한쪽 점프와 동시 점프, 문턱 충돌 및 소파 전체 통과, 거실 배치, 재시작까지 통과했습니다. 경사로는 물리 경사면을 확인했습니다. 코스 전체의 사람 두 명 플레이는 후속 확인 항목입니다.

```sh
luau tests/carry3d.luau
luau-analyze tests/carry3d.luau src3d/shared/CarryMotion.luau src3d/shared/Route.luau
rojo build tests/carry3d.integration.project.json -o build/Carry3DIntegration.rbxl
```

Studio CLI에서 테스트 플레이스와 `tests/carry3d-e2e/Launch.luau`를 실행하면 두 클라이언트가 연결됩니다. 테스트는 `E`, `Space`, `R`을 Roblox 가상 키보드로 보내고, 이동에는 월드 방향을 지정합니다. 소파의 이동·회전·상승, 문턱 충돌과 통과, 거실 배치와 재시작을 검사합니다. 러그 배치 검사는 완료 조건을 재현할 수 있도록 소파를 목표 위치에 옮겨 시작합니다. [Studio CLI](https://create.roblox.com/docs/studio/cli), [StudioTestService](https://create.roblox.com/docs/reference/engine/classes/StudioTestService#ExecuteMultiplayerTestAsync), [VirtualInput](https://create.roblox.com/docs/reference/engine/classes/VirtualInput)

```powershell
& $studio --task RunScript `
  --localPlaceFile (Resolve-Path .\build\Carry3DIntegration.rbxl).Path `
  --runScriptFile (Resolve-Path .\tests\carry3d-e2e\Launch.luau).Path `
  --outputFile (Join-Path (Get-Location) 'build\carry3d-two-client.log') `
  --quitAfterExecution
```

실제 두 사람이 한 번은 서로 반대로 걸어 보고, 또 한 번은 한 박자 어긋나게 점프한 뒤 다시 박자를 맞춰 보세요. 문턱을 몇 번 만에 넘는지, 끌려가는 상황에서 조작을 회복할 수 있는지, 경사로에서 둘이 어떤 말을 주고받는지가 다음 조정의 기준입니다.
