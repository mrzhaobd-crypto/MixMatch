# 검증 범위 · 2026-12-22~23

## 자동 검증

원본 v2.0의 실기기 기록과 구분한다. 야간 메뉴는 iPhone 16 Pro 시뮬레이터와 위젯 테스트에서 검증했다. 폭 320에서 글자 140%, 폭 340에서 135%, 폭 1024에서 마지막 추천까지 스크롤해 확인했다. 사진과 그림 전환, 검색 결과 없음, 필터, 저장 취소도 검사했다.

야간 메뉴 브랜치 · Flutter 테스트 22건, 서버 테스트 3건 통과. 외부 검색·상세·재료·풍미 조회 200, 사진 24건 성공. 이 결과는 테스트 시점의 응답에 한한다.

테스트에서 생성한 화면이다. 실제 사용자 평가나 휴대폰 설치 증빙으로 쓰지 않는다.
대상 크기는 390 × 844이며, 좁은 화면은 340 × 844로 검증한다.

| 탐색 | 취향 | 추천 |
|---|---|---|
| ![탐색](screenshots/01-home.png) | ![취향](screenshots/02-taste.png) | ![추천](screenshots/03-results.png) |

| 상세 | 내 기록 | 비교 실험 |
|---|---|---|
| ![상세](screenshots/04-detail.png) | ![기록](screenshots/05-journal.png) | ![비교](screenshots/06-ethics.png) |

### 입력과 저장 결과

| 필수 평가 누락 | 선호·제외 충돌 | POST 후 평가 목록 | PATCH 후 평가 변경 |
|---|---|---|---|
| ![필수 입력](screenshots/form.png) | ![충돌](screenshots/conflict.png) | ![평가 추가](screenshots/feedback-added.png) | ![평가 수정](screenshots/review-changed.png) |

‘너무 달아요’ 평가 후 직접 단맛을 2에서 1로 낮췄다. [새 추천](screenshots/preference-changed.png)에서 민트 제외가 유지되고 즐겨찾기와 평가도 남았다. 저장 실패 시 입력한 메모를 유지하고 재시도 한 번으로 평가 한 건만 등록하는지 검사했다.

[직접 선택](screenshots/honest.png)에서 [사전 선택](screenshots/06-ethics.png)으로 전환한 뒤 다시 돌아오면 체크가 풀린다. 두 화면을 오가도 서버 데이터가 그대로임을 비교했다.

### 추천 결과의 네 가지 비동기 상태

추천 요청 지연과 503 응답, 재시도 후 빈 목록, 조건 수정 후 정상 목록을 같은 화면에서 검사했다. 시작 화면에서는 빈 레시피 목록과 잘못 연결된 풍미를 구별했다. 빠른 실패가 화면보다 먼저 도착하는 문제는 FutureBuilder가 연결되는 시점에 요청을 한 번 시작하고 재시도 때만 다시 만들도록 고쳤다.

| 로딩 | 오류 | 결과 없음 | 데이터 |
|---|---|---|---|
| ![로딩](screenshots/results-loading.png) | ![오류](screenshots/results-error.png) | ![빈 결과](screenshots/empty.png) | ![데이터](screenshots/03-results.png) |

- test/rules_test.dart · 25개 그림과 레시피 연결, 민트 제외, 후보가 없을 때 임의로 조건을 풀지 않기, 선호 재료 동점 처리, 허용 범위와 재료 충돌을 검증했다.
- test/app_test.dart · MockClient를 이용해 5개 화면을 연결했다. 상세에서 저장한 뒤 내 기록에서 확인했다. 필수 평가 누락을 차단하고 공백 메모를 빈 값으로 보냈다. 사전 체크 버전으로 바꿨을 때에만 알림 체크가 기본 활성화됐다.
- 서버 장애를 모사한 첫 실행에서 재시도 콜백이 Future를 반환하는 문제를 발견했다. 두 재시도 핸들러를 수정했고 첫 화면 재시도, 저장 실패 후 조건 유지 및 재시도, 저장 전 상태 보존을 다시 확인했다.
- 작은 화면에서 재료 중복을 막고 동작 줄이기를 켜면 Hero 위젯이 사라지는지 확인했다.
- server/check.cjs · 실제 json-server를 임시 DB에서 기동해 GET, PATCH, POST와 서버 재기동 후 읽기를 검사했다. [서버 실행 결과](server-test.txt)

### 저장 검증

[POST·PATCH 요청 및 응답 화면](screenshots/api.png)은 [서버 테스트 로그](server-test.txt)를 읽은 화면이다. 테스트 DB에서 쓴맛을 4로 변경하고 평가를 등록한 뒤 ‘너무 달아요’로 수정했다. 재시작 후 같은 값을 읽었다. 화면 변화는 별도 위젯 테스트의 [취향 수정 후 추천](screenshots/03-results.png)과 [평가 등록 후 내 기록](screenshots/05-journal.png)에서 확인한다.

- test/http_test.dart에서는 실제 앱의 RecipeRepository와 MixMatchViewModel이 별도의 Node 프로세스와 HTTP로 통신한다. 민트를 제외하고 팔로마를 저장했다. 서버와 클라이언트를 모두 재시작해 취향·즐겨찾기·제작·평가가 유지되는지, 수정과 삭제가 반영되는지 확인했다. 실제 휴대폰에는 테스트 값을 쓰지 않았다.
- 화면 폭 340에서 글자 크기를 135%로 설정하자 로고와 상세 동작 버튼이 넘쳤다. 로고 크기와 버튼 줄바꿈을 수정해 재검사했다. 영문 재료명 재시도와 원문이 없는 경우도 검사했다.
- 서버 테스트에 외부 API 실패 → 재시도 → 캐시 재사용과 ID 누락 사례를 추가했다. 실제 API도 검색, 상세, 영문 재료 목록과 사진 24건을 별도로 조회했다.

화면 재생성은 웹 빌드 이후 프로젝트 루트에서 다음과 같이 실행한다.

```sh
node --test server/check.cjs > docs/server-test.txt
flutter test --no-pub --dart-define=CAPTURE=true test/app_test.dart tool/api_proof.dart
flutter test --no-pub tool/store_page.dart
```

### iOS 실행 및 설치

- iPhone 16 Pro 시뮬레이터, iOS 18.3.1에서 설치 및 실행. json-server의 레시피·태그·취향·즐겨찾기·평가·제작 조회와 사진 24건의 성공 응답을 확인했다. [시뮬레이터 캡처](screenshots/ios-simulator.png)
- 12/23 iPhone 16 Pro Max, iOS 27.2.1에서 Xcode 기기 목록을 다시 조회해 MixMatch 2.0.0 (3) 설치 확인. 최초 설치 후 전용 서버에서 여섯 종류의 데이터와 사진 24건에 200 응답을 보냈다. 잠금 해제 후 빌드 3의 실행에 성공했다. 취향 변경 7회, 즐겨찾기 등록과 삭제 각 1회의 성공 응답을 확인했다. [설치 및 실행 기록](ios-install.txt)
- 평가 수정·삭제와 독립 제작 기록, 보유 재료 한정, 쓴맛, 구 DB 보존과 QR 페어링을 검사했다. [제작 화면](screenshots/07-made.png)

## 시연 순서

1. 탐색 → 취향으로 찾기. 단맛 2, 신맛 4, 산뜻하게, 탄산 있음, 제외 재료를 펼쳐 민트 선택.
2. 추천 보기. 모히토가 빠지고 팔로마가 맨 앞에 나오는지 확인한다.
3. 팔로마를 열어 재료와 만드는 법을 확인하고 저장한다.
4. 평가 쓰기 → 실제 느낀 점 선택 → 평가 저장 → 내 기록 보기. 평가 탭을 확인한다.
5. 새로고침 후 저장한 레시피와 평가, 취향이 유지되는지 확인한다.
6. 내 기록 → 다크패턴 예시. 미리 체크된 버전과 정직한 버전을 비교한다.

## 확인이 더 필요한 항목

- 실기기 설치는 확인했다. 설치 사진과 30초 시연 녹화는 별도로 남긴다. 시뮬레이터와 테스트 이미지는 실기기 사진을 대체하지 않는다.
- 기획 목표는 성인 5명 중 4명 성공이다. 수업용으로 성인 2~3명에게 동의를 받고 익명으로 과제, 소요 시간, 막힌 지점, 실제 의견, 반영 여부와 이유를 기록한다. 실명과 연락처는 기록하지 않는다.
- 25개의 풍미 수치는 비교용 예시다. 재료 이름의 정확한 일치만 확인하므로 복합 재료의 성분이나 알레르기 안전을 보장하지 않는다.
- 인증 없는 개인 실습 서버다. 여러 기기가 접속하면 같은 기록을 공유한다. 공개 인터넷에 노출하지 않는다.

## 30초 백업 녹화

iPhone 16 Pro 시뮬레이터에서 도구가 실제 Flutter 화면을 조작한 무음 녹화다. 길이는 30.8초이며 별도 파일로 보관한다. 임시 서버가 민트 제외, 팔로마 저장, 제작 및 '너무 달아요' 평가 저장을 확인했다. 평가 내용은 테스트 입력이다. 실제 기기 시연이나 사용자 연구 결과로 제출하지 않는다. [1초 탐색](screenshots/simulator-1.png) · [4초 취향](screenshots/simulator-4.png) · [11초 결과](screenshots/simulator-11.png)는 녹화에서 가져온 가상 스토어의 화면이다.

같은 동작을 재현할 때는 사용하지 않는 전용 iOS 시뮬레이터의 UDID를 SIM 변수에 설정한다. 아래 명령은 시뮬레이터에 설치한 MixMatch를 교체한다. 시작 전에 다른 앱이나 개인정보가 화면에 없음을 확인한다. 녹화용 서버는 루프백 4391에서만 동작하며 종료 시 임시 DB를 삭제한다.

```sh
flutter build ios --simulator --debug --dart-define=SIMULATOR_DEMO=true -t tool/simulator_demo.dart
./tool/record.zsh "$SIM" ../simulator-backup.mov
flutter build ios --simulator --debug -t lib/main.dart
xcrun simctl install "$SIM" build/ios/iphonesimulator/Runner.app
```
