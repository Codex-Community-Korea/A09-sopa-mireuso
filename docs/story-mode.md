# 스토리 모드 통합

트럭과 첫 코너 뒤에 배송 코스 모델을 붙였습니다. 골목에서 행인과 자동문을 지나고, 두 사람이 발판 가운데에 서면 사다리차가 이동합니다. 건너편에서는 바람이 방향을 바꿉니다. 공사장의 표지판에서 넓은 우회로나 회전 팔과 낙하물이 있는 지름길을 선택할 수 있습니다. 두 길은 회전 기둥 앞에서 다시 합쳐집니다. 마지막 구간에는 카트와 강풍, 낙하물이 겹칩니다.

거실의 초록 구역에 소파를 정렬하면 자동으로 내려놓고 가격표가 무료 나눔 표지로 바뀝니다. 운반 시간은 내려놓는 동작이 끝날 때 기록됩니다. 유리 전망로를 지나 트럭으로 돌아온 두 플레이어가 고객 확인을 받아야 영수증과 드론 엔딩이 나옵니다.

## 구현과 조정

| 설정 위치 | 조정 항목 |
| --- | --- |
| `src25d/Contract.luau` | 충돌 속도 하한, 손상 배율·상한, ±8% 변동, 연속 접촉 간격, 기본 배송비, 기준 시간 |
| `srcstory/server/Gimmicks.luau` | 기믹별 위험도, 바람 배율, 사다리차 탑승 및 이동 |
| `srcstory/server/init.luau` | 시작 맵 연결, 진행 안내와 카메라 너비, 목적지·복귀 연결 |
| `srcstory/course/MapData.luau` | 코스 연결점, 벽과 바닥, 기믹 경로·주기, 검증용 기준 경로 |
| `srcstory/impact/DamageAppearance.luau` | 95·75·50·25%에서 추가되는 긁힘, 얼룩, 찢어짐, 충전재 노출 |

운반 중 고정 벽과 움직이는 부품은 같은 XZ 접촉 솔버를 사용합니다. 자동문, 행인, 회전 부품, 카트는 모델의 움직임과 상대 속도를 동기화합니다. 바람은 소파 중심에서 벗어난 지점에 평면 힘을 가합니다. 낙하물은 바닥에 도달할 때 충격을 전달합니다. 사다리차 이동 중에는 승강 플랫폼이 운반자와 소파를 함께 옮기며, 높이 변화는 표시 좌표에 적용됩니다. 손상 표면과 충돌 효과는 클라이언트에 그립니다.

배송비는 기본 ₩120,000에 남은 내구도의 비율을 곱합니다. 점수는 1,000점에서 손실 내구도 1%당 8점, 충돌 한 번당 5점, 180초를 초과한 1초당 2점을 차감하고 0점에서 멈춥니다. 고객 평가는 남은 내구도 90%와 50%를 기준으로 나뉩니다.

## 오디오 업로드

`assets/story/audio`에 제공된 WAV 33개가 있습니다. Studio의 **Asset Manager → Import**에서 팀 Roblox 계정 또는 그룹 소유로 업로드하세요. Roblox 검토가 완료되면 각 WAV의 확장자를 뺀 파일명을 키로 사용해 `srcstory/audio/AssetIds.luau`에 숫자 ID를 지정합니다. 제한된 오디오는 대상 경험에 사용 권한을 부여해야 합니다. [오디오 가져오기](https://create.roblox.com/docs/audio/assets) · [에셋 권한](https://create.roblox.com/docs/projects/assets/privacy)

```luau
return {
    sofa_bump_soft_a = "여기에 발급된 숫자 ID",
    bgm_couch_shuffle_loop = "여기에 발급된 숫자 ID",
}
```

현재 Studio의 Creator API는 계정에 `403 / User is moderated`를 반환했습니다. WAV 33개를 FFmpeg로 끝까지 디코딩했고 채널·샘플레이트·길이를 확인했습니다. 게임에서 실제로 들리는지 검사하려면 팀 소유 에셋 ID와 대상 경험 사용 권한이 필요합니다. ID가 비어 있거나 오디오를 불러오지 못해도 배송은 진행됩니다.

## 테스트 실행

```sh
luau tests/carry25d-physics.luau
luau tests/carry25d-contract.luau
rojo build tests/story.integration.project.json -o build/StoryIntegration.rbxl
```

Studio의 `RunScript` 작업에서 테스트 플레이스와 `tests/story/RouteAudit.luau`를 실행하면 고정 시간 간격으로 두 운반 경로를 확인합니다. `tests/story/LaunchSolo.luau`와 `LaunchDuo.luau`는 각각 별도 Studio 프로세스로 실행합니다. 테스트는 가상 키 입력으로 계약과 재시작을 제어하고, 전체 코스는 두 끝의 이동 의도를 자동으로 조정해 통과합니다. 복귀는 각 클라이언트의 Humanoid 보행을 사용합니다.

지름길의 첫 2인 자동 검사는 배송을 끝내지 못했습니다. 기믹의 실제 주기에 맞춰 팔이 멈췄을 때와 낙하물이 치워졌을 때 건너는 경로로 검증했고, 게임 안내에도 대기 시점을 반영했습니다. 이후 공간 검사에서 뒤쪽 운반자의 발을 막던 거실 측면 벽을 찾았습니다. 소파 배치가 끝나면 문턱과 양옆의 낮은 벽을 함께 열어 두 사람이 각자 빠져나올 수 있게 했습니다.
