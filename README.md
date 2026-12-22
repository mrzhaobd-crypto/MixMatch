# MixMatch · 내 취향으로 찾는 칵테일

## 1. 앱 소개

MixMatch는 칵테일을 즐기는 성인이 원하는 단맛과 신맛, 질감, 탄산을 고르고 16가지 레시피를 비교하는 개인용 Flutter 앱이다. 피하고 싶은 재료가 들어간 음료는 먼저 제외한다. 추천 카드에서 입맛에 맞는 부분과 예상과 다를 수 있는 부분을 확인하고 레시피를 저장할 수 있다. 직접 만들어 본 뒤 평가와 메모를 남기고 다음 탐색에 사용할 조건을 스스로 수정한다. 예상 풍미는 실측값이 아니다.

## 2. 문제와 목적

고객 여정의 저점은 바에서 주문한 음료를 처음 맛본 순간 기대와 실제 질감이 다름을 깨닫는 상황이다. 기획자가 설정한 가설로, 인터뷰 인용이 아니다.
검증 목표는 성인 사용자 2~3명이 3분 안에 조건을 설정하고 추천 근거를 설명한 뒤 저장하는 것이다. 실측 결과는 아직 없다. [기획](docs/goal.md) · [확장](docs/menu.md)

## 3. 사용 기술

| 기술 | 실제 코드와 책임 |
|---|---|
| Future, async/await | lib/data.dart · RecipeRepository가 UTF-8 JSON을 읽고 HTTP 상태와 시간 초과를 검사한다. |
| StatelessWidget / StatefulWidget | lib/home.dart · RecipeCard는 표시를, HomePage는 검색과 분류를 담당한다. |
| Form | lib/taste.dart · 재료 충돌과 1~5단계 범위 검사. lib/detail.dart · 평가 필수, 메모 공백 제거와 최대 300자. |
| FutureBuilder | lib/main.dart와 lib/taste.dart · 로딩, 오류 및 재시도, 빈 결과, 정상 데이터. |
| Provider | lib/data.dart · MixMatchViewModel이 취향, 저장 목록과 평가를 공유한다. |
| json-server | server/start.cjs · GET /recipes, GET·PATCH /profile, GET·POST /feedback. |
| Hero | lib/design.dart · 선택한 잔의 그림이 상세까지 이어져 어떤 레시피를 열었는지 알 수 있다. 동작 줄이기를 켜면 Hero와 페이지 전환 효과를 생략한다. |

## 4. 설계와 구현

### 시스템 아키텍처

```mermaid
flowchart TB
  A["탐색 · 취향 · 추천 · 상세 · 내 기록"] -->|사용자 입력| B["MixMatchViewModel · Provider"]
  B -->|notifyListeners| A
  B --> C["RecipeRepository · HTTP와 JSON"]
  B --> D["Taste.rank · 제외 및 정렬"]
  A --> E["Taste.explain · 조건 비교"]
  C <--> F["json-server · server/db.json"]
```

### 데이터 흐름

```mermaid
flowchart LR
  A[취향 설정] --> B{재료 충돌}
  B -->|있음| A
  B -->|없음| C[PATCH /profile]
  C --> D[GET /recipes]
  D --> E[Recipe 변환]
  E --> F[재료 제외와 거리 계산]
  F --> G[추천 최대 5개]
  G --> H[상세]
  H -->|저장| I[PATCH /profile]
  H -->|평가| J[POST /feedback]
  I --> K[Provider 갱신]
  J --> K
  K --> L[내 기록]
```

| 화면 | 입력과 결과 |
|---|---|
| 탐색 | 이름이나 재료 검색, 베이스와 풍미 분류, 취향으로 찾기 |
| 취향 | 단맛, 신맛, 질감, 탄산, 선호·제외 재료 선택 |
| 추천 | 맞는 점과 다른 점을 확인하고 조건 수정 |
| 상세 | 1잔 분량과 제조법 확인, 저장 및 평가 |
| 내 기록 | 저장 목록과 평가를 확인한 뒤 취향 수정 |

취향 거리 = 단맛 차이의 절댓값 + 신맛 차이의 절댓값 + 선택한 질감과 다르면 1 + 선택한 탄산과 다르면 1.
동점이면 선호 재료를 더 많이 포함한 칵테일, 이후에는 ID가 작은 순서다. 취향은 자동 학습하지 않는다.

저장 버튼 추적은 lib/detail.dart → lib/design.dart의 favorite → lib/data.dart의 toggle → patch 순서다.
성공 응답의 favorites만 반영하고 서버 오류가 나면 기존 선택을 보존한다. VS Code의 서버 터미널에서 요청을 확인할 수 있다.

## 5. 검증과 고찰

[테스트 안내 및 한계](docs/validation.md) · [개발 기록](docs/progress.md)

내 기록 → 다크패턴 예시에서 미리 체크된 알림 동의와 직접 선택하는 버전을 비교한다.
기본값이 동의이면 무심코 지나친 사람까지 동의하게 된다. 두 버전 모두 권한을 요청하지 않으며 선택값도 저장하지 않는다.

## 6. 실행 방법

Flutter 3.47.5 / Dart 3.13.4, Node 24, json-server 0.17.4에서 확인했다.
새로 복제한 환경에서는 아래 명령으로 준비한다.

```sh
flutter pub get
cd server
npm ci
cd ..
```

VS Code로 프로젝트 루트를 열고 F5로 **MixMatch · Chrome + json-server**를 선택한다. Chrome 디버그 포트는 4318, 서버는 4317이다.
릴리스 미리보기는 다음과 같다. 서버가 이미 실행 중이면 두 번째 명령을 생략한다.

```sh
flutter build web --no-web-resources-cdn
node server/start.cjs
```

[로컬 미리보기](http://127.0.0.1:4317/) · 테스트는 `./tool/check.sh`로 실행한다. 한글 경로에서 Flutter 분석 도구의 메시지 길이 오류가 있어 같은 SDK의 `dart analyze lib test`를 사용한다.

| 환경 | API 주소 |
|---|---|
| 빌드된 웹 | 웹 페이지와 같은 주소 |
| Android 에뮬레이터 | http://10.0.2.2:4317 |
| iOS 시뮬레이터 | http://127.0.0.1:4317 |
| 실기기 | 신뢰할 수 있는 개인 Wi-Fi에서만 서버를 별도로 실행해 Mac의 로컬 IP 지정 |

실기기 예시에서는 아래 주소를 Mac의 실제 IP로 바꾼다. Android SDK 또는 Xcode와 서명이 필요하다.
기본 서버는 로컬 전용이다. 아래처럼 별도 포트를 사용하면 같은 네트워크에서 데이터에 접근할 수 있으므로 시연 후 종료한다.

```sh
HOST=0.0.0.0 PORT=4320 node server/start.cjs
# 다른 터미널
flutter run --dart-define=API_BASE=http://192.168.0.10:4320
```

## 7. 참고 자료와 AI 사용 기록

- [Flutter](https://docs.flutter.dev/) · [Provider](https://pub.dev/packages/provider) · [json-server](https://github.com/typicode/json-server/tree/v0.17.4) · [수업 템플릿](https://github.com/hongsw/gai3008-final-starter)에서 실행 방식과 의존성 잠금 파일 참고.
- Fraunces 및 Noto Sans KR은 assets/fonts의 OFL 라이선스를 따른다. 삽화 소스는 tool/art.py에 있다. PNG는 앱에 포함되어 별도 생성할 필요가 없다.
- Codex가 구현, 테스트, 샘플 레시피와 풍미 설명, 일러스트 코드 및 문서 초안을 작성했다. 직접 계산하는 거리 규칙을 채택했고 평가 이력을 별도 POST로 분리했다. 실시간 외부 API와 근거 없는 일치율 표시는 제외했다. 앱 자체는 AI를 호출하지 않는다. 개발별 기록은 각 커밋 말미에 있다.
