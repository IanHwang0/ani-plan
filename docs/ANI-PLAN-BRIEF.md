# ani-plan 브리프 (v1, 2026-12-11)

ani-plan = **ani**mal **plan**. 화면 오른쪽 가장자리에서 고양이나 강아지가 얼굴만 내밀고 기다린다.
누르면 플래너가 열리고, 그 위에서 동물이 논다. 할 일을 다 끝내야 동물이 잠들 수 있다.

## 1시간 30분 축소판 (2026-12-11 확정, 위 내용보다 우선)

- **시간:** 개발 1시간 30분. Claude Code와 Antigravity가 폴더를 나눠 동시에 작업한다.
  - **Claude Code:** `Sources/`, `Tests/`, `Package.swift`, `scripts/bundle.sh`
  - **Antigravity:** `Assets/Sprites/`, `scripts/make-placeholder-sprites.swift`, `README.md`
- **이번에 하는 것:**
  - 가장자리에서 얼굴 내밀기(peek). 누르면 플래너가 열린다.
  - 플래너 아래 줄을 따라 걷기(walk)와 가만히 있기(idle).
  - 마감 1시간 전 졸림(drowsy + zZz).
  - 다 끝내면 몸 말고 자기(sleep).
  - 첫 실행 때 고양이/강아지 선택. 푸터의 톱니에서 바꾸기.
  - 앱 이름을 AniPlan.app으로 바꾼다.
- **미루는 것:** 윗변 매달리기, 그루밍, 꾹꾹이, 빙글 돌기, 하트, 마우스 반응.
- **화면 크기:** 32×32 그림을 2배(64pt)로 키운다. 3배는 패널에 비해 너무 크다.
- **이름 바꾸기 범위:** 앱 이름과 표시 이름만 바꾼다. bundle id(io.github.streakwidget)와 저장 폴더는 그대로 둬서 기존 기록과 설정이 끊기지 않게 한다. 저장소 이름 변경은 개발이 끝난 뒤 사용자에게 묻는다.
- **그림 경로:** `Assets/Sprites/<cat|dog>/<peek|walk|idle|drowsy|sleep>.png`. 가로 띠 형식이고 한 프레임은 32×32다. 프레임 수 = 그림 너비 ÷ 32. 그림이 없으면 🐱/🐶 이모지로 대신한다.

## 디렉팅 7항목

| # | 항목 | 이번 답 |
|---|---|---|
| 1 | 상위 목표 | 많은 사람이 써 보고 GitHub 스타를 받는 것. 수익은 부차적이다(아래 수익화 플랜 참고). 500만 원 목표에는 **간접**적이다: 포트폴리오와 숏폼(M3) 소재. |
| 2 | 결과 1개 | 고양이가 오른쪽 가장자리에서 얼굴을 내밀고, 누르면 플래너가 열리고, 다 끝내면 걸어 들어가 몸을 말고 자는 장면을 15초 영상 하나로 찍을 수 있다. |
| 3 | 답안지 | 없음. 공개 뒤 스타 수, 게시 채널별 반응을 아래 표에 적는다. |
| 4 | 핵심 변수(가설) | **동물이 얼마나 귀여운가.** 그림과 동작의 귀여움이 스타 수를 가장 크게 움직일 것이다. 기능 수는 덜 중요하다. |
| 5 | 선 | 아래 "하면 안 되는 것" 참고. |
| 6 | 확인 | 아래 "완료 기준" 참고. |
| 7 | 폐기 | 공개 후 2주 안에 스타 100개를 못 채우면, 앱은 그대로 두고 홍보 방식(숏폼, 문구, 게시 채널)만 바꿔 2주 더 시도한다. 그래도 안 되면 기능 추가를 멈추고 시간을 과외와 RECO로 돌린다. |

## 정해진 것

- **이름:** ani-plan. GitHub 저장소 `streak-widget`을 `ani-plan`으로 이름을 바꾼다(커밋과 스타 유지, 옛 주소는 자동 이동). 앱 이름 AniPlan.app.
- **기존 기능 유지:** 매일 체크리스트, 연속 기록, GOALS.md 양방향 동기화, 이번 주 목록, 월간 기록, 저녁 알림, 글래스 패널.
- **대기 위치:** 오른쪽 가장자리. 패널이 숨어 있을 때 동물 얼굴만 가장자리에서 보인다. **동물을 누르면** 플래너가 열린다.
- **플래너 위 동물:** 패널 밖 테두리를 따라 움직이고 버튼과 글자를 가리지 않는다. 동물이 있는 곳 말고는 클릭이 그대로 통과한다.
- **동물 선택:** 첫 실행 때 "고양이? 강아지?"를 고르고, 이후에는 푸터의 작은 톱니에서 바꾼다. 톱니 창은 나중에 알림·리셋 시간 설정도 모을 자리다.
- **졸림:** 마감 1시간 전(지금 빨간 경고와 같은 때)에만 할 일이 남아 있으면 졸려한다. 눈이 반쯤 감기고 zZz가 뜨며, 꾸벅 졸다가 놀라서 깬다. 잠들지는 못한다.
- **잠:** 할 일을 다 끝내면 동물이 가장자리로 걸어 들어가 몸을 동그랗게 말고 잔다. 그 상태로 다음 리셋(새벽 4시)까지 자고, 가장자리에는 잠든 동그란 등만 보인다.
- **그림:** 사용자가 픽셀아트와 AI로 완성본을 만든다. 그동안 개발은 코드로 그린 임시 픽셀 동물로 진행하고, 완성 그림은 파일만 넣으면 바뀌게 한다(아래 규격).

## 동작 목록 (버튼을 가리지 않는 것만)

| 위치 | 고양이 | 강아지 |
|---|---|---|
| 가장자리 (패널 숨김) | 얼굴 내밀기, 눈 깜빡, 귀 쫑긋 | 얼굴 내밀기, 혀 내밀고 헥헥, 고개 갸웃 |
| 윗변에 매달림 | 앞발 두 개 걸치고 매달리기, 다리 버둥 | 앞발 걸치고 매달려 꼬리 흔들기 |
| 아랫변 걷기 | 좌우로 걷기, 기지개, 식빵 자세, 앞발 핥기(그루밍), 꾹꾹이 | 좌우로 걷기, 앉기, 제자리 빙글 돌기, 엎드려 놀자 자세(플레이 바우) |
| 반응 | 누르면 하트 하나, 마우스가 가까우면 귀 쫑긋 | 누르면 하트와 꼬리 세게 흔들기 |
| 졸림 (마감 1시간 전) | 꾸벅꾸벅 + zZz, 놀라서 깸 | 꾸벅꾸벅 + zZz, 놀라서 깸 |
| 잠 (다 끝냄) | 가장자리로 걸어가 몸 말고 자기 | 가장자리로 걸어가 몸 말고 자기 |

행동은 몇 초마다 무작위로 바뀐다. 같은 행동이 연달아 나오지 않게 한다.

## 그림 규격 (사용자가 만들 파일)

- 한 프레임 **32×32 px**, 투명 배경 PNG. 화면에는 3배(96pt)로 픽셀이 뭉개지지 않게(최근접 보간) 키운다.
- 동작 하나 = 가로로 프레임을 이어 붙인 띠 1장. 초당 8프레임.
- 경로: `Sources/AniPlan/Resources/Sprites/<cat|dog>/<동작>.png`
- 동작 이름: `peek`, `hang`, `walk`, `idle`, `groom`(고양이)/`spin`(강아지), `stretch`, `loaf`(고양이)/`sit`(강아지), `pet`, `drowsy`, `curl`, `sleep`
- 파일이 없으면 임시 그림을 쓴다. 그래서 그림을 하나씩 넣어 가며 바로 확인할 수 있다.

## 완료 기준 (4시간 안)

1. 앱, 저장소, README가 ani-plan 이름으로 바뀌고, 기존 기록(history, 설정)이 새 이름으로 그대로 넘어온다.
2. 패널이 숨었을 때 오른쪽 가장자리에 동물 얼굴이 보이고, 누르면 플래너가 열린다.
3. 플래너가 열려 있을 때 동물이 윗변 매달리기, 아랫변 걷기, 그 밖의 행동 2개 이상을 번갈아 한다. 버튼은 전부 그대로 눌린다.
4. 마감 1시간 전에 할 일이 남으면 졸림 동작과 zZz가 나온다.
5. 다 끝내면 가장자리로 걸어가 몸 말고 자고, 다음 날 리셋까지 잔다.
6. 첫 실행 때 고양이/강아지를 고르고, 톱니에서 바꿀 수 있다.
7. 위 동작 이름의 PNG를 넣으면 임시 그림 대신 그 그림이 나온다.

**확인 방법:** 테스트 상태 폴더로 각 상태(평소, 졸림, 잠)를 띄워 화면 캡처로 본다. 버튼은 합성 클릭으로 하나씩 눌러 본다. 상태를 고르는 로직(언제 졸리고 언제 자는지, 행동 순서)은 단위 테스트로 확인한다. 기존 테스트 60개는 계속 통과해야 한다.

**4시간이 모자라면 미루는 순서:** 강아지 전용 동작 → 마우스 반응 → 하트 → 윗변 매달리기. 고양이 기본 흐름(내밀기 → 열기 → 걷기 → 졸림 → 잠)은 줄이지 않는다.

## 하면 안 되는 것

- 동물이 할 일 버튼, 체크, 푸터 버튼을 가리거나 클릭을 가로채면 안 된다.
- 동물이 계속 움직여서 CPU를 많이 먹으면 안 된다. 패널이 숨어 있을 때는 낮은 프레임으로 돌리고, 잘 때는 거의 멈춘다.
- 써드파티 코드나 에셋을 허락 없이 넣지 않는다.
- 저장소 이름 변경, 푸시, 홍보 글 게시는 각각 사용자에게 먼저 묻는다. 홍보 글은 사용자가 직접 올린다.
- 기존 사용자의 GOALS.md와 기록을 잃으면 안 된다.

## 수익화 플랜 (스타가 먼저, 돈은 그 다음)

솔직한 판단: 이런 위젯을 앱 자체로 팔아 큰돈을 벌기는 어렵다. 그래도 아래 순서라면 가능성은 있다.

1. **지금:** 무료 오픈소스로 공개하고 README에 GitHub Sponsors나 Buy Me a Coffee 링크를 둔다. 비용 0원.
2. **스타 100개를 넘으면:** 추가 동물 팩(햄스터, 토끼, 펭귄 등)이나 계절 의상을 Gumroad에서 판다. 가격은 "원하는 만큼 내기", 최소 3,000원. 앱은 무료로 두고 그림만 판다.
3. **스타 500개를 넘으면:** 서명과 공증을 거친 설치판을 Mac App Store나 Gumroad에서 판다(예: 4,900원). 애플 개발자 계정이 1년 99달러(약 14만 원) 들기 때문에, 이 단계에서만 검토한다.
4. **덤:** "내 동물이 자러 가는" 장면 숏폼이 M3 계정을 키우고, 그 계정이 나중에 RECO 홍보 통로가 된다.

| 날짜 | 어디에 올렸나 | 무엇을 올렸나 | 스타 변화 | 추정 이유 |
|---|---|---|---|---|

## 에이전트용 지시문

```
Higher goal (why): Get many people to try ani-plan and earn GitHub stars (target 100 in 2 weeks after launch). Indirect to the KRW 5M goal: portfolio and short-form video material.
Result I want: A cat or dog peeks from the right screen edge; clicking it opens the planner; it walks and plays around the panel edges without blocking any control; it gets drowsy (zZz) in the last hour before reset if items are open; when all items are done it walks to the edge, curls up and sleeps until the next reset.
Data I have (wins and losses): None yet. Log launch channels and star counts in the table in docs/ANI-PLAN-BRIEF.md.
My guess at the key lever: How cute the animal and its behaviors are, more than feature count.
Context (time, budget, tools): 4 hours of development. Swift 6.3.3 Command Line Tools only, no Xcode, no Homebrew. KRW 0 budget. Final pixel art comes from the user later; build with code-drawn placeholder sprites and load PNG strips (32x32 frames, 8 fps) from Resources/Sprites/<cat|dog>/<action>.png when present.
Hard limits: Never block or intercept clicks on planner controls. Keep CPU low when hidden or asleep. No third-party code or assets without asking. Ask before renaming the GitHub repo, pushing, or posting anything. Do not lose existing GOALS.md sync, history or settings during the rename.
Done when: The 7 done criteria in docs/ANI-PLAN-BRIEF.md pass, verified with screenshots per state, synthetic clicks on every control, unit tests for the behavior/state logic, and all existing tests passing.
Kill rule: If launch gets under 100 stars in 2 weeks, change only the promotion (video, copy, channels) and retry 2 more weeks; if still under, stop adding features.
Check whether this task actually serves the higher goal; propose a better route if not.
Interview me about anything missing before you start.
```
