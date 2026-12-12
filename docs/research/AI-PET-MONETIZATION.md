# AI 펫 변환 유료화 조사 (2026-12-13)

목표: 플래너는 계속 무료로 두고, "내 펫 사진을 고품질 AI로 변환해 플래너에 넣기"만 싸게 유료로 판다. 원가 대비 마진은 약 30%로 잡는다.

이 문서는 웹 검색으로 찾은 자료를 정리한 것이다. 숫자 대부분은 제3자 집계 사이트에서 가져왔고 서로 다른 경우도 있었다. 실제로 돈을 쓰기 전에 공식 가격표를 다시 확인한다. 환율은 1달러 = 1,450원으로 가정했다.

## 1. 어떤 AI(외부 API)가 이 일을 잘하나

방법은 크게 세 가지다.

| 방법 | 대표 API | 단가 (조사 시점) | 펫 1마리 원가 추정 | 장점 | 단점 |
|---|---|---|---|---|---|
| A. 이미지 편집: 지금의 스프라이트 동작 틀을 내 펫 모습으로 다시 그리게 함 | Google Nano Banana 2.1 (Gemini 이미지), OpenAI GPT Image, FLUX.2 | Nano Banana 2.1 1K 한 장에 약 $0.034~0.067, GPT Image 편집 평균 약 $0.22, FLUX.2 klein 약 $0.015 | 동작 여러 개를 한 장에 묶어 4~6번 호출하고 재시도를 포함하면 **약 $0.2~0.5 (300~700원)** | 지금 있는 15개 동작과 픽셀/소프트 그림체를 그대로 살린다. 가장 싸다 | 프레임마다 모습이 조금씩 달라질 수 있어 검수가 필요하다 |
| B. 영상 생성 후 프레임 추출: 사진을 짧은 영상으로 움직이고 배경을 지워 프레임으로 자름 | Kling 2.5 Turbo, Wan 2.5, Seedance 1.5 Pro, Veo 3.1 | Kling 2.5 Turbo 초당 $0.07, Wan 2.5(480p) 초당 $0.05, Seedance 1.5 Pro 초당 약 $0.052, Veo 3.1 초당 $0.20~0.40 | 15개 동작 × 5초 = 75초면 **약 $3.8~5 (5,500~7,500원)**. 걷기·쉬기·자기 3개만 하면 약 $0.8~1.1 | 사진에 가장 가깝고 움직임이 자연스럽다 | 비싸다. 반복 재생(루프)이 끊기거나 배경이 남는 문제가 생길 수 있다. 2,900원에는 맞지 않는다 |
| C. 픽셀아트 전용 API | PixelLab (참조 이미지로 애니메이션 생성, 참조 이미지는 256px까지) | 이미지 한 장 약 $0.007~0.013. 애니메이션 단가는 찾지 못함 | 확인 필요 | 픽셀 그림체에 특화돼 있다 | 소프트 그림체에는 맞지 않는다. 가격이 불투명하다 |

판단: 2,900원 정도 가격이라면 **A(이미지 편집)가 원가를 맞출 수 있는 유일한 방법**이다. 업계 글들의 공통된 조언은 세 가지다. 참조 이미지 1장으로 캐릭터를 먼저 고정하고, 한 장에는 동작 하나만 담고, 내보내기 전에 프레임을 검수한다. B(영상)는 4,900~9,900원짜리 "프리미엄" 상품으로만 고려할 만하다.

앱이 이미 하고 있는 일(Apple Vision으로 펫 오려내기, 털 색 읽기)은 기기 안에서 공짜로 처리되므로 그대로 쓴다. 유료 기능은 그 위에 "AI가 내 펫 얼굴과 무늬로 다시 그려 주기"를 얹는 것이다.

## 2. 비슷한 성공·실패 사례

"사진으로 데스크톱 펫 만들기"는 2026년 기준 **이미 붐비는 시장**이다.

| 제품 | 방식 | 가격 구조 | 시사점 |
|---|---|---|---|
| DeskSprite | 사진 1~3장, 이름과 종을 넣고 AI 커스텀 펫 크레딧을 1개 쓴다 | 앱과 무료 펫 2개는 무료. 연 $19.99 또는 평생 $39.99, 둘 다 커스텀 크레딧 1개 포함. 추가 크레딧은 따로 판다 | 무료 + 멤버십 + 크레딧 구조. 가장 명확하게 수익화한 사례 |
| Wallpets Custom Lab (Steam) | 외부 AI가 사진으로 초상화와 애니메이션을 만든다(사용자 동의 하에) | 카탈로그는 무료. **커스텀 펫 1마리당 1회 결제**, 구독 없음 | 원가가 한 번 생기니 결제도 한 번 받는 구조 |
| Peekoo | 사진 1장으로 약 1분 만에 마스코트를 만든다 | 무료로 시작(유료 플랜 정보는 찾지 못함) | |
| Furlo, DeskBub, Cheriby, PetPaw, Mocha Casa, Dockling | 사진으로 픽셀이나 애니메이션 펫을 만든다 | 대부분 가격을 찾지 못함. Dockling은 무료이고 기기 안에서 처리 | 경쟁자가 많다 |
| MacPet, OpenPets | 오픈소스, 무료, API 키 없이 동작 | 무료 | "사진으로 펫 만들기" 자체는 공짜 대안이 있다 |
| Finch (자기관리 + 펫) | 습관을 체크하면 펫이 자란다 | 핵심 기능은 무료. Finch Plus는 월 $9.99, 연 $34.99~39.99. 추정 매출 월 약 $1M (제3자 추정) | **"할 일 + 펫"은 돈이 된다는 가장 강한 근거**. 다만 Finch는 펫 생성이 아니라 꾸미기와 성장으로 돈을 번다 |
| Bongo Cat (Steam) | 무료, 모자(꾸미기)를 판다 | 월 순매출 $2,000~4,050 | 사용자는 많아도 꾸미기만으로는 매출이 작았다. 개발사는 다음 게임 홍보용으로 쓴다 |
| MicroJoyz (Mac 데스크톱 펫) | 맞춤 펫 없음 | 3일 체험 후 평생 $9.99 | 작은 Mac 앱은 평생 구매 가격을 낮게 잡는 편이다 |
| AI 펫 사진 앱들 (PTH Ai, PetAI, Pet Avatar AI) | 생성 1회당 크레딧 차감 | 크레딧당 약 $0.10~1.40. 예: 토큰 5개 $1.99 | 소액 크레딧 판매가 흔하다 |

정리:
- "사진 → 데스크톱 펫"만으로는 차별점이 약하다. 공짜 오픈소스도 있다.
- ani-plan만의 강점은 **플래너와 펫이 연결돼 있다**는 점이다. 할 일을 다 하면 내 펫이 잠든다. Finch가 보여 준 "할 일 + 펫"의 감정적 연결에 "그 펫이 진짜 우리 집 아이"라는 점을 더할 수 있다.

## 3. 수익 구조와 결제 수수료

### 결제 경로별 수수료

| 경로 | 수수료 | 2,900원짜리 결제 1건에서 | 비고 |
|---|---|---|---|
| Mac App Store 인앱결제 (Small Business Program) | 15%, 고정 수수료 없음 | 부가세 10%를 빼면 2,636원, 그 15%를 빼면 **약 2,241원** | 연 $99(약 14만 원) 개발자 등록이 필요하다. 등록하면 공증(notarize)도 돼서 "확인 없이 열기" 문제가 사라진다. 대신 앱을 샌드박스에 맞게 고쳐야 한다(GOALS.md 접근 권한, Claude Code 연동) |
| Lemon Squeezy, Paddle (해외 대행 판매) | 5% + $0.50, 해외 결제는 +1.5% | 약 $2 결제에서 약 $0.63이 수수료로 나간다(**약 31%**) | 소액 결제에는 고정 수수료가 치명적이다. Lemon Squeezy는 $10 미만 상품은 영업팀에 문의하라고 한다 |
| 한국 PG (토스페이먼츠 등) | 확인 필요 | 확인 필요 | 사업자등록이 필요할 가능성이 높다(확인 필요) |

### 마진 30%를 지키는 원가 상한 (App Store 기준, 근사치)

| 판매가 | 내 손에 들어오는 돈 | 원가 상한 (70%) | 1건당 이익 (30%) |
|---|---|---|---|
| 1,900원 | 약 1,468원 | 약 1,028원 ($0.71) | 약 440원 |
| 2,900원 | 약 2,241원 | 약 1,569원 ($1.08) | 약 672원 |
| 4,900원 | 약 3,787원 | 약 2,651원 ($1.83) | 약 1,136원 |

방법 A(원가 300~700원)는 1,900원에도 맞는다. 방법 B(전체 동작)는 4,900원에도 맞지 않는다.

### 구독인가, 1회 결제인가

- 펫 변환은 **한 번 만들면 끝나는 일**이다. 원가도 한 번만 생긴다. 월 구독으로 팔면 사용자는 만들고 바로 해지할 가능성이 크다. 구독을 유지시키려면 매달 줄 것이 있어야 한다(새 동작, 계절 옷, 펫 추가 등).
- 사례를 보면 1회 결제(Wallpets), 멤버십 + 크레딧(DeskSprite), 크레딧 팩(AI 사진 앱)이 주류다.
- 가설: **"펫 1마리 AI 변환 2,900원, 1회 결제"**가 원가 구조와 가장 잘 맞는다. 구독은 꾸미기 콘텐츠가 쌓인 뒤에 검토한다.

### 고정비와 손익분기 (정직한 계산)

- 연 $99 개발자 등록비(약 14만 원)를 2,900원짜리 1건당 이익 672원으로 메우려면 **약 214건**이 필요하다.
- 서버(결제 확인과 API 대리 호출)는 Cloudflare Workers 같은 무료 등급으로 시작할 수 있다. 무료 한도는 확인이 필요하다.
- 북극성 목표(2027-02-28까지 500만 원)에 이 기능만으로 닿으려면 2,900원 기준 약 7,400건을 팔아야 한다. 남은 2.5개월 안에는 현실적이지 않다. 이 기능은 **작은 실제 매출과 "결제 + AI + 마케팅"을 끝까지 해 본 경험**을 얻는 활동으로 보는 것이 맞다.

## 4. 만들기 전에 꼭 지킬 것

1. **API 키는 앱 안에 넣지 않는다.** 작은 서버가 키를 갖고 있고, 결제를 확인한 요청만 AI를 부른다. 같은 사람이 계속 호출하는 남용도 막는다.
2. **개인정보 약속을 바꿔야 한다.** 지금 앱과 랜딩 페이지는 "사진은 업로드하지 않는다", "Nothing leaves your Mac"이라고 약속한다. AI 변환은 사진을 외부로 보낸다. 그래서 켤 때마다 분명하게 동의를 받고, 생성이 끝나면 서버에서 사진을 지우고, 랜딩 문구도 그에 맞게 고친다.
3. **AGENTS.md 원칙: 만들기 전에 사람이 실제로 돈을 내는지 손으로 확인한다.** 결제와 서버를 만들기 전에 "수작업 대행"으로 먼저 시험할 수 있다. 5~10명에게 사진을 받아 사람이 직접 A 방식으로 변환하고, 간편송금으로 2,900원을 받는다. 그 결과로 가격과 품질을 검증한다.

## 5. 인터뷰 결정 (2026-12-13)

| 항목 | 결정 |
|---|---|
| 가격 구조 | 펫 1마리당 1회 결제. 플래너는 계속 전부 무료 |
| 품질 | 영상처럼 실사에 가까운 움직임 (방법 B: 영상 AI + 배경 제거) |
| 가격과 동작 | **$2.99, 핵심 동작 4개** (가만히 idle, 걷기 walk, 자기 sleep, 기뻐하기 cheer). 나머지 동작은 이 4개로 대신한다 |
| 첫 고객 | 해외 사용자 (영어) |
| 검증 방법 | 수작업 대행 먼저. 5~10명에게 사진을 받아 직접 변환해 주고 돈을 받는다. 보내고 받는 일은 사람이 한다 |
| 시험 예산 | API 시험 비용 상한 $20. 실제 결제는 할 때마다 사용자에게 먼저 묻는다 |
| 돈 받기 (수작업 대행) | **PayPal 추천**. 한국 계정은 국내 결제는 받을 수 없지만 해외 구매자 결제는 받을 수 있다. 수수료 4.4% + 고정 수수료(금액 확인 필요). Gumroad는 한국 은행 출금(최소 4만 원)을 지원하지만 수수료가 더 높은 편이다 |
| 폐기 기준 | 보여 준 20~30명 중 **2주 안에 결제가 3건 미만**이면 가격, 품질, 대상 중 하나를 바꾸거나 접는다 |

### $2.99 원가 계산 (근사치)
- App Store: 미국 가격에는 부가세가 없어 15%만 빠진다. 내 몫 $2.54, 원가 상한 $1.78.
- PayPal 수작업 대행: 4.4% + 고정 수수료(약 $0.30으로 가정)로 약 $0.43이 빠진다. 내 몫 약 $2.56.
- 영상 원가: 동작 4개 × 5초 = 20초. Wan 2.5(480p) 초당 $0.05, Seedance 1.5 Pro 초당 약 $0.052, Kling 2.5 Turbo 초당 $0.07이므로 약 $1.0~1.4. 배경 제거 비용은 따로 확인한다. 상한 $1.78 안에 들려면 재시도는 거의 1번까지만 가능하다. 같은 사진으로 모델을 비교할 때 가장 먼저 볼 숫자다.

### 다음 단계
1. 같은 펫 사진 1장으로 영상 모델 3~4개를 비교한다(예산 $20 이내). 사진은 사용자가 고른다. API 계정과 키는 사용자가 직접 만들고, 키는 코드나 문서에 적지 않는다.
2. 가장 좋은 모델로 동작 4개 → 배경 제거 → 앱 스프라이트 형식 변환까지 손으로 한 번 끝까지 해 본다.
3. 랜딩 페이지에 "Your own pet, $2.99" 수작업 대행 신청 안내를 넣고, 20~30명에게 사람이 직접 보낸다.

## 출처
- [fal.ai: 2026 이미지→영상 API 비교](https://fal.ai/learn/tools/best-image-to-video-apis-2026), [json2video: 영상 모델 초당 가격](https://json2video.com/video-models/), [invideo: 영상 모델 가격 2026-08](https://invideo.io/blog/ai-video-model-pricing), [devtk.ai: Seedance·Kling·Veo 가격](https://devtk.ai/en/blog/ai-video-generation-pricing-2026/)
- [invideo: 이미지 모델 가격 2026-08](https://invideo.io/blog/ai-image-model-pricing/), [activepieces: Nano Banana 가격](https://www.activepieces.com/blog/nano-banana-api-pricing-cost-per-image-in-2026.md), [anotherwrapper: 이미지 API 가격](https://anotherwrapper.com/tools/llm-pricing/image-models)
- [PixelLab API](https://pixellab.ai/pixellab-api), [PixelLab Animate with Text 문서](https://www.pixellab.ai/docs/tools/animate-with-text-new)
- [ComfyUI 스프라이트 시트 워크플로](https://comfy.org/workflows/use-cases/sprite-sheet-generator/), [Indie Hackers: GPT Image로 스프라이트 시트](https://www.indiehackers.com/post/gpt-image-2-5-a-full-sprite-sheet-from-one-reference-110562d19f), [Summer Engine 스프라이트 생성기](https://www.summerengine.com/ai-sprite-sheet-generator)
- [DeskSprite 정보 (similarlabs)](https://similarlabs.com/p/desksprite), [Wallpets Steam 페이지](https://store.steampowered.com/app/5443470/), [Peekoo (Product Hunt)](https://www.producthunt.com/products/peekoo), [MacPet (GitHub)](https://github.com/3v1lTwn/MacPet), [OpenPets](https://openpets.dev/desktop-dog), [Furlo](https://furlo.fun/), [DeskBub](https://deskbub.com/)
- [Finch 페이월 (Adapty)](https://adapty.io/paywall-library/finch/), [Finch 앱스토어](https://apps.apple.com/app/id1528595748)
- [Bongo Cat 수익 (PC Gamer)](https://www.pcgamer.com/gaming-industry/game-development/top-10-steam-game-bongo-cat-is-actually-losing-us-money-says-dev-which-is-fine-because-its-been-great-for-business-before-we-knocked-on-50-doors-now-they-are-coming-to-us), [Bongo Cat 매출 (wnhub)](https://wnhub.io/news/stores-and-publishing/item-48117)
- [AI 펫 사진 앱 예: PTH Ai](https://apps.apple.com/us/app/-/id6744935747), [PetAI](https://apps.apple.com/us/app/-/id6757497362), [Pet Avatar AI](https://apps.apple.com/us/app/-/id6761335152)
- [Apple Small Business Program (RevenueCat)](https://www.revenuecat.com/blog/engineering/app-store-fees), [Lemon Squeezy 수수료 문서](https://docs.lemonsqueezy.com/help/getting-started/fees), [Paddle vs Lemon Squeezy 5%+50¢](https://dodopayments.com/blogs/paddle-vs-lemon-squeezy/)
- [Gumroad 정산 국가 (공식 도움말)](https://gumroad.com/help/article/13-getting-paid), [PayPal 한국 판매자 수수료](https://www.paypal.com/kr/webapps/mpp/merchant-fees), [PayPal 한국 시스템 변경 FAQ](https://www.paypal.com/kr/webapps/mpp/system-enhancement-faq), [Ko-fi 수수료](https://help.ko-fi.com/hc/en-us/articles/360002506494)
