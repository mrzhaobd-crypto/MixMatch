# MixMatch · 내 취향으로 찾는 칵테일

**기말 제출본** · [v2.0](https://github.com/mrzhaobd-crypto/MixMatch/tree/v2.0)에는 레시피 100개와 각 레시피의 풍미 정보가 포함되어 있다. 같은 버전의 앱과 서버를 함께 사용한다. [실행 방법](#6-실행-방법)

[디자인 기준](docs/design-system.md) · [검증 결과](docs/validation.md) · [제출 항목 점검](docs/audit.md)

## 1. 앱 소개

MixMatch는 칵테일을 즐기는 성인이 원하는 단맛과 신맛, 쓴맛, 질감, 탄산을 고르고 100가지 레시피를 비교하는 개인용 Flutter 앱이다. 피하고 싶은 재료가 들어간 음료는 먼저 제외하고 보유 재료로만 만들 수 있는지 확인한다. 추천 카드에서 입맛에 맞는 부분과 예상과 다를 수 있는 부분을 확인하고 레시피를 저장할 수 있다. 직접 만들어 본 뒤 제작 일시, 평가와 메모를 남기고 다음 탐색에 사용할 조건을 스스로 수정한다. 예상 풍미는 실측값이 아니다.

<img src="docs/screenshots/simulator-1.png" width="220" alt="100개 레시피가 있는 iOS 시뮬레이터 홈 화면"/> <img src="docs/screenshots/02-taste.png" width="220" alt="취향 설정 테스트"/> <img src="docs/screenshots/03-results.png" width="220" alt="추천 테스트"/>

## 2. 문제와 목적

고객 여정의 저점은 바에서 주문한 음료를 처음 맛본 순간 기대와 실제 질감이 다름을 깨닫는 상황이다. 기획자가 설정한 가설로, 인터뷰 인용이 아니다.
검증 목표는 성인 사용자 5명 중 4명이 3분 안에 조건을 설정하고 추천 근거를 설명한 뒤 저장하는 것이다. 실측 결과는 아직 없다. [기획](docs/goal.md) · [확장](docs/menu.md)

## 3. 사용 기술

| 기술 | 실제 코드와 책임 |
|---|---|
| Future, async/await | [lib/data/recipe_repository.dart](lib/data/recipe_repository.dart) · RecipeRepository가 UTF-8 JSON을 읽고 HTTP 상태와 시간 초과를 검사한다. |
| StatelessWidget / StatefulWidget | lib/home.dart · RecipeCard는 표시를, HomePage는 검색과 분류를 담당한다. |
| Form | lib/taste.dart · 재료 충돌과 1~5단계 범위 검사. lib/detail.dart · 평가 필수, 메모 공백 제거와 최대 300자. |
| FutureBuilder | lib/main.dart와 lib/taste.dart · 로딩, 오류 및 재시도, 빈 결과, 정상 데이터. |
| Provider | [lib/viewmodels/mix_match_view_model.dart](lib/viewmodels/mix_match_view_model.dart) · MixMatchViewModel이 취향, 저장 목록과 평가를 공유한다. |
| json-server | server/start.cjs · GET /recipes 및 /flavorProfiles, GET·POST·PATCH /preferences, GET·POST·DELETE /favorites 및 /makes, GET·POST·PATCH·DELETE /feedback. |
| Hero | lib/main.dart, lib/design.dart · 선택한 잔의 사진이나 그림이 상세까지 이어져 어떤 레시피를 열었는지 알 수 있다. 동작 줄이기를 켜면 Hero와 페이지 전환 효과를 생략한다. |

## 4. 설계와 구현

### 시스템 아키텍처

```mermaid
flowchart TB
  A["탐색 · 취향 · 추천 · 상세 · 내 기록"] -->|사용자 입력| B["MixMatchViewModel · Provider"]
  B -->|notifyListeners| A
  B --> C["RecipeRepository · HTTP와 JSON"]
  B --> D["Taste.rank · 제외 및 정렬"]
  A --> E["Taste.explain · 조건 비교"]
  C <--> F["server/start.cjs · json-server · 기기별 로컬 DB"]
  F <--> P["server/catalog.cjs · 원문과 사진 캐시"]
  P <--> X["TheCocktailDB · search, lookup, list, 사진"]
```

### 데이터 흐름

```mermaid
flowchart LR
  A[취향 설정] --> B{재료 충돌}
  B -->|있음| A
  B -->|없음| C["최초 행이 없으면 POST, 기존 행은 PATCH /preferences/:id"]
  C --> D["GET /recipes + GET /flavorProfiles"]
  D --> E["drinkId로 결합 · Recipe 변환"]
  E --> F[재료 제외와 거리 계산]
  F --> G[추천 최대 5개]
  G --> H[상세]
  H -->|제작| M[POST /makes]
  M --> K
  H -->|저장| I[POST /favorites]
  H -->|평가| J[POST /feedback]
  I --> K[Provider 갱신]
  J --> K
  K --> L[내 기록]
```

| 화면 | 입력과 결과 |
|---|---|
| 탐색 | 이름이나 재료 검색, 베이스와 풍미 분류, 취향으로 찾기 |
| 취향 | 단맛, 신맛, 쓴맛, 질감, 탄산, 선호·제외·보유 재료 선택 |
| 추천 | 맞는 점과 다른 점을 확인하고 조건 수정 |
| 상세 | 1잔 분량과 제조법 확인, 저장 및 평가 |
| 내 기록 | 저장 목록과 평가를 확인한 뒤 취향 수정 |

취향 거리 = 단맛 차이의 절댓값 + 신맛 차이의 절댓값 + 쓴맛 차이의 절댓값 + 선택한 질감과 다르면 1 + 선택한 탄산과 다르면 1.
동점이면 선호 재료를 더 많이 포함한 칵테일, 부족한 재료가 적은 순서(보유 재료 입력 시), ID가 작은 순서로 정렬한다. 취향은 자동 학습하지 않는다.

저장 버튼 추적은 lib/detail.dart → lib/design.dart의 favorite → MixMatchViewModel.toggle → RecipeRepository.write 또는 remove 순서다.
성공 응답을 받은 뒤에만 변경을 반영하고 서버 오류가 나면 기존 선택을 보존한다. VS Code의 서버 터미널에서 요청을 확인할 수 있다.

### 데이터 출처

[TheCocktailDB](https://www.thecocktaildb.com/api.php)의 교육용 검색, 원문 조회와 사진을 server/catalog.cjs에서 중계한다.
앱의 검색 아이콘 → 영문명 입력 → 온라인 검색을 누르면 search.php 결과에서 선정한 ID만 표시한다. 상세에서 원문 보기를 펼치면 lookup.php로 확인할 수 있다.
취향 설정의 영문 재료명 확인은 list.php?i=list 응답과 앱의 한영 대조표에 공통으로 있는 항목만 보여 준다. 목록을 불러오지 못해도 한국어 재료 선택은 유지된다.
한국어 재료·분량은 MixMatch 변형이며 추천, 제외 및 보유 재료 판단은 이 버전을 기준으로 한다. 동일한 이름의 원문이라도 구성이 다를 수 있다.
원문이 없는 위스키 하이볼은 자체 레시피와 그림만 제공한다. 나머지 99개는 사진 요청 실패 시 그림으로 대체한다. 홈 팔레트 아이콘으로 전체 그림 모드를 선택할 수 있다.

서버가 처음 실행될 때 기존 v2 데이터 파일을 같은 폴더의 .bak 파일로 백업하고 레시피와 풍미표만 교체한다. 번호가 달라졌으면 실행을 중단한다. 사용자 기록은 Git에서 제외한다. 기존 서버를 먼저 종료하고 같은 버전의 앱과 서버를 실행한다. 데이터 파일의 버전 3은 Git 태그와 무관하다.

추가 예시 100번 피스코 사워는 [TheCocktailDB #13214](https://www.thecocktaildb.com/drink/13214)와 연결한다. 도수나 실제 시음 결과를 추정하지 않는다. 한국어 변형 레시피와 원문은 재료와 분량이 다를 수 있다.

풍미는 맛의 강도를 1(약함)~5(강함)로 추정한 수치다. 예를 들어 쓴맛은 과일 위주 1, 껍질·허브의 약한 여운 2, 토닉 3, 커피나 비터가 뚜렷하면 4, 캄파리의 쓴맛이 지배적이면 5로 정했다. 자료 대조일은 원문 ID와 샘플 정보를 확인한 날짜이며 관능검사 결과는 없다.

## 5. 검증과 고찰

[중간 과제와의 차이 및 19개 항목 점검](docs/audit.md) · [실제 HTTP 요청·응답 기록](docs/screenshots/api.png)

100개 레시피 버전을 웹과 iOS 시뮬레이터, iPhone 16 Pro Max에서 실행했다. [빌드 8 검증 기록](docs/ios-install.txt)에 따르면 별도 테스트 DB로 앱을 종료하고 다시 열었을 때 취향·즐겨찾기·평가·제작 기록이 복원됐다. 동작 줄이기를 켜면 상세 화면의 양방향 전환 시간이 500ms에서 0ms로 바뀐다. 기기 전체를 재부팅한 검사는 아니다. 실기기 사진과 영상은 별도 증빙이며 성인 사용자 관찰은 아직 진행하지 않았다.

Flutter 테스트 33건과 독립 서버 테스트 5건을 통과했다. [입력 오류](docs/screenshots/form.png) · [기본 미선택](docs/screenshots/honest.png) · [사전 선택](docs/screenshots/06-ethics.png)

[테스트 안내 및 한계](docs/validation.md) · [개발 기록](docs/progress.md)

내 기록 → 다크패턴 예시에서 미리 체크된 알림 동의와 직접 선택하는 버전을 비교한다.
기본값이 동의이면 무심코 지나친 사람까지 동의하게 된다. 두 버전 모두 권한을 요청하지 않으며 선택값도 저장하지 않는다.

## 6. 실행 방법

Flutter 3.47.5 / Dart 3.13.4, Node.js 24, npm 11, json-server 0.17.4에서 확인했다. [Node.js](https://nodejs.org/)와 npm을 설치한 뒤 새 터미널에서 아래 명령을 실행한다. macOS에서는 사용자 경로 `~/.local/bin`도 지원한다.
처음 실행하면 서버가 [초기 데이터](server/db.seed.json)를 복사해 로컬에 `server/db.json`을 만든다. 사용자의 취향과 기록이 저장되는 이 파일은 Git에서 제외한다.

새로 복제한 환경에서는 아래 명령으로 준비한다.

```sh
node --version
npm --version
flutter pub get
cd server
npm ci
# 서버만 시작할 때는 여기서 npm run mock 실행. VS Code 자동 시작과 중복 실행하지 않는다.
cd ..
```

VS Code로 프로젝트 루트를 열고 F5로 **MixMatch · Chrome + json-server**를 선택한다. Chrome 디버그 포트는 4318, 서버는 4317이다.
릴리스 미리보기는 다음과 같다. 서버가 이미 실행 중이면 두 번째 명령을 생략한다.

```sh
flutter build web --no-web-resources-cdn
node server/start.cjs
```

[로컬 미리보기](http://127.0.0.1:4317/) · 테스트는 `./tool/check.sh`로 실행한다. 비ASCII 경로에서 Flutter 분석기가 메시지를 읽지 못하는 경우가 있다. `node tool/analyze.cjs`는 이때 동일한 소스와 잠금 파일을 임시 영문 경로로 복사해 오프라인으로 의존성을 확인하고 `flutter analyze --no-pub`을 실행한다. 원래 경로에서 `dart analyze lib test tool`도 실행한다. 주소 설정은 [lib/config.dart](lib/config.dart)에 모았다.

| 환경 | API 주소 |
|---|---|
| 빌드된 웹 | 웹 페이지와 같은 주소 |
| Android 에뮬레이터 | http://10.0.2.2:4317 |
| iOS 시뮬레이터 | http://127.0.0.1:4317 |
| 실기기 | 신뢰할 수 있는 개인 Wi-Fi에서만 서버를 별도로 실행해 Mac의 로컬 IP 지정 |

### Mac에서 시연

- MixMatch.command는 빌드된 웹과 로컬 DB를 연다.
- MixMatch-iPhone.command는 개인 Wi-Fi에서 2시간 동안 iPhone Safari용 QR을 연다. 첫 접속 IP만 허용한다. 앱 설치와 다르다.
- MixMatch-Native.command는 서명한 iPhone 앱 전용 API를 연다. 빌드한 Mac과 같은 Wi-Fi와 같은 IP가 필요하다. 로컬 네트워크 사용을 허용한다.
- 웹, QR용 웹, 네이티브 기기는 서로 다른 테스트 DB를 사용한다. 필요할 때만 실행하며 시연이 끝나면 터미널에서 Control+C로 종료한다. 개인 정보나 민감한 메모를 저장하지 않는다.
- 서버 테스트는 `node --test server/check.cjs`, 외부 데이터 연동 확인은 `node server/live.cjs`로 실행한다.

## 7. 참고 자료와 AI 사용 기록

- [Flutter](https://docs.flutter.dev/) · [Provider](https://pub.dev/packages/provider) · [json-server](https://github.com/typicode/json-server/tree/v0.17.4) · [수업 템플릿](https://github.com/hongsw/gai3008-final-starter)에서 실행 방식과 의존성 잠금 파일 참고.
- Fraunces 및 Noto Sans KR은 assets/fonts의 OFL 라이선스를 따른다. 원본 사진은 TheCocktailDB에서 조회한다. [Drinkinn](https://apps.apple.com/cn/app/id6746773114)의 투명한 잔과 과일 표현을 참고해 [직접 작성한 벡터 렌더러](tool/art.py)로 100잔을 그렸다. 타사 앱 이미지는 포함하지 않는다. PNG는 앱에 포함되어 별도 생성할 필요가 없다.
- Codex가 구현, 테스트, 샘플 레시피와 풍미 설명, 일러스트 코드 및 문서 초안을 작성했다. 직접 계산하는 거리 규칙을 채택했고 평가 이력을 별도 POST로 분리했다. 원문·사진은 외부 API, 추천은 별도 기준으로 분리했다. 근거 없는 일치율 표시는 제외했다. 앱 자체는 AI를 호출하지 않는다. 개발별 기록은 각 커밋 말미에 있다.

[가상 스토어](docs/store.png) · [실기기 설치 확인](docs/ios-install.txt) · [익명 관찰 양식](docs/user-test.md) · [中文启动说明](docs/如何运行.md)

`./tool/check.sh`는 분석, 테스트와 웹 빌드를 실행한다. Git으로 전체 이력을 복제한 뒤 제출 태그를 확인하려면 `./tool/review.sh`를 실행한다. 이 검사는 커밋 작성자와 AI 기록을 저장소에서 직접 읽으므로 검토자의 Git 이름 설정이 필요 없다. 스토어 시안 재생성은 [검증 문서](docs/validation.md)를 따른다.
