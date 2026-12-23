import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mixmatch/data.dart';
import 'package:mixmatch/design.dart';
import 'package:mixmatch/main.dart';
import 'package:mixmatch/model.dart';

class Sandbox {
  final Json db = jsonDecode(File('server/db.seed.json').readAsStringSync());
  bool fail = false;
  Duration? preferenceDelay;
  String? failedRead;
  RecipeRepository repo() => RecipeRepository(
    base: 'http://local',
    networkPhotos: false,
    client: MockClient((req) async {
      final key = req.url.pathSegments.first;
      if (key == 'preferences' &&
          req.method == 'PATCH' &&
          preferenceDelay != null) {
        await Future<void>.delayed(preferenceDelay!);
      }
      if (fail || (key == failedRead && req.method == 'GET')) {
        await Future<void>.delayed(const Duration(milliseconds: 600));
        return http.Response('offline', 503);
      }
      dynamic result = db[key];
      if (req.method == 'PATCH') {
        result = result.firstWhere(
          (j) => j['id'] == int.parse(req.url.pathSegments.last),
        );
        result.addAll(jsonDecode(utf8.decode(req.bodyBytes)));
      } else if (req.method == 'DELETE') {
        result.removeWhere(
          (j) => j['id'] == int.parse(req.url.pathSegments.last),
        );
        result = {};
      } else if (req.method == 'POST') {
        final row = jsonDecode(utf8.decode(req.bodyBytes));
        row['id'] = result.length + 1;
        result.add(row);
        result = row;
      }
      return http.Response.bytes(utf8.encode(jsonEncode(result)), 200);
    }),
  );
}

const snapshots = bool.fromEnvironment('CAPTURE');
final frame = GlobalKey();
Future<void> start(WidgetTester t, Sandbox api, {double width = 390}) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = Size(width, 844);
  addTearDown(t.view.reset);
  {
    await t.runAsync(() async {
      for (final (family, path) in [
        ('Noto', 'assets/fonts/NotoSansKR-VF.ttf'),
        ('Brand', 'assets/fonts/Brand.ttf'),
        if (snapshots)
          ('MaterialIcons', 'build/web/assets/fonts/MaterialIcons-Regular.otf'),
      ]) {
        final loader = FontLoader(family)
          ..addFont(
            Future.value(ByteData.sublistView(File(path).readAsBytesSync())),
          );
        await loader.load();
      }
    });
  }
  await t.pumpWidget(
    RepaintBoundary(
      key: frame,
      child: MixMatch(repository: api.repo()),
    ),
  );
}

Future<void> shot(WidgetTester t, String name) async {
  if (!snapshots) return;
  await t.runAsync(() async {
    for (final image in t.widgetList<Image>(find.byType(Image))) {
      if (image.image is AssetImage) {
        await precacheImage(
          image.image,
          t.element(find.byType(Scaffold).first),
        );
      }
    }
  });
  await t.pump();
  await t.runAsync(() async {
    final boundary =
        frame.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File('docs/screenshots/$name.png')
        .writeAsBytesSync(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

Future<void> tap(WidgetTester t, String label) async {
  final target = find.text(label).first;
  await t.ensureVisible(target);
  await t.pumpAndSettle();
  await t.tap(target);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('five screens, save, form, review, history and consent example', (
    t,
  ) async {
    final api = Sandbox();
    await start(t, api);
    await t.pumpAndSettle();
    expect(find.text('팔로마'), findsOneWidget);
    final disclosure = find.text('일부 삽화와 설명은 AI로 만들었어요.');
    expect(disclosure, findsNothing);
    await shot(t, '01-home');
    await tap(t, '취향으로 찾기');
    await shot(t, '02-taste');
    await tap(t, '제외 재료');
    await t.ensureVisible(find.text('민트').last);
    await t.pumpAndSettle();
    await t.tap(find.text('민트').last);
    await t.pumpAndSettle();
    await tap(t, '추천 보기');
    expect(find.text('모히토'), findsNothing);
    expect(api.db['preferences'].last['avoid'], ['민트']);
    await shot(t, '03-results');
    await tap(t, '팔로마');
    await shot(t, '04-detail');
    await tap(t, '저장하기');
    expect(api.db['favorites'].single['recipeId'], 1);
    await tap(t, '제작 기록 추가');
    expect(api.db['makes'].length, 1);
    await tap(t, '평가 쓰기');
    await tap(t, '평가 저장');
    expect(find.text('평가를 하나 골라 주세요.'), findsOneWidget);
    await shot(t, 'form');
    await tap(t, '딱 좋아요');
    await t.enterText(find.byType(TextFormField), '   ');
    await tap(t, '평가 저장');
    expect(api.db['feedback'].single['memo'], '');
    await tap(t, '내 기록 보기');
    await t.pump(const Duration(seconds: 3));
    await t.pumpAndSettle();
    expect(find.text('저장한 레시피 1'), findsOneWidget);
    expect(disclosure, findsOneWidget);
    expect(
      t.getTopLeft(disclosure).dy,
      greaterThan(t.getBottomLeft(find.text(credit)).dy),
    );
    await shot(t, '05-journal');
    await tap(t, '제작 1');
    expect(find.text('팔로마'), findsOneWidget);
    await shot(t, '07-made');
    await tap(t, '평가 1');
    expect(find.textContaining('팔로마 · 딱 좋아요'), findsOneWidget);
    await shot(t, 'feedback-added');
    await t.tap(find.byTooltip('기록 관리'));
    await t.pumpAndSettle();
    await tap(t, '평가 수정');
    await tap(t, '너무 달아요');
    await tap(t, '수정 저장');
    expect(api.db['feedback'].single['rating'], '너무 달아요');
    await shot(t, 'review-changed');
    await t.tap(find.byTooltip('기록 관리'));
    await t.pumpAndSettle();
    await tap(t, '기록 삭제');
    await tap(t, '삭제');
    expect(api.db['feedback'], isEmpty);
    await tap(t, '다크패턴 예시');
    await tap(t, '미리 체크된 버전 보기');
    expect(
      t.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
      true,
    );
    await shot(t, '06-ethics');
  });
  testWidgets('loading, network failure, retry and empty recommendations', (
    t,
  ) async {
    final api = Sandbox()..fail = true;
    await start(t, api);
    expect(find.byType(Waiting), findsOneWidget);
    await t.pump(const Duration(milliseconds: 330));
    await shot(t, 'loading');
    await t.pumpAndSettle();
    expect(find.byType(Failure), findsOneWidget);
    await shot(t, 'error');
    api.fail = false;
    await tap(t, '다시 시도');
    await tap(t, '취향 추천');
    api.db['recipes'] = [];
    await tap(t, '추천 보기');
    expect(find.text('조건에 맞는 칵테일이 없어요'), findsOneWidget);
    await shot(t, 'empty');
  });
  testWidgets('iOS Reduce Motion changes live without resetting the app', (
    t,
  ) async {
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await start(t, Sandbox());
    await t.pumpAndSettle();
    expect(find.byType(Hero), findsWidgets);
    await tap(t, '취향으로 찾기');
    await tap(t, '추천 보기');
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(reduceMotion: true);
    await t.pumpAndSettle();
    expect(find.byType(Hero), findsNothing);
    await tap(t, '팔로마');
    final page = t.element(find.text('레시피'));
    final route = ModalRoute.of(page)!;
    expect(route.transitionDuration, Duration.zero);
    expect(route.reverseTransitionDuration, Duration.zero);
    expect(find.byType(Hero), findsNothing);
    await tap(t, '저장하기');
    Navigator.of(page).pop();
    await t.pumpAndSettle();
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(reduceMotion: false);
    await t.pumpAndSettle();
    expect(find.byType(Hero), findsWidgets);
    await tap(t, '팔로마');
    expect(find.text('저장됨'), findsOneWidget);
    expect(
      ModalRoute.of(t.element(find.text('레시피')))!.transitionDuration,
      greaterThan(Duration.zero),
    );
  });
  testWidgets('small screen, reduce motion and conflicting ingredients', (
    t,
  ) async {
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final api = Sandbox();
    await start(t, api, width: 340);
    await t.pumpAndSettle();
    expect(find.byType(Hero), findsNothing);
    await tap(t, '취향 추천');
    for (final title in ['제외 재료', '선호 재료']) {
      await tap(t, title);
      final f = find
          .descendant(
            of: find.widgetWithText(ExpansionTile, title),
            matching: find.text('민트'),
          )
          .last;
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
      await tap(t, title);
    }
    await tap(t, '추천 보기');
    expect(find.textContaining('한쪽에서'), findsOneWidget);
    await shot(t, 'conflict');
    expect(api.db['preferences'].last['avoid'], isEmpty);
  });
  testWidgets(
    'rejected preference save is retriable without losing the draft',
    (t) async {
      final api = Sandbox();
      await start(t, api);
      await t.pumpAndSettle();
      await tap(t, '취향 추천');
      await tap(t, '진하게');
      api.fail = true;
      await tap(t, '추천 보기');
      expect(find.textContaining('입력은 유지'), findsOneWidget);
      api.fail = false;
      await tap(t, '추천 보기');
      expect(api.db['preferences'].last['light'], false);
      expect(find.text('추천 결과'), findsOneWidget);
    },
  );
  testWidgets(
    'owned ingredients filter on phone, then remove a making record',
    (t) async {
      final api = Sandbox();
      await start(t, api);
      await t.pumpAndSettle();
      await tap(t, '취향 추천');
      await tap(t, '보유 재료 · 0');
      for (final name in ['진', '라임', '토닉워터']) {
        await tap(t, name);
      }
      await tap(t, '가진 재료로만 추천');
      await tap(t, '추천 보기');
      expect(api.db['preferences'].last['onlyOwned'], true);
      expect(find.text('진 토닉'), findsOneWidget);
      expect(find.text('팔로마'), findsNothing);
      await tap(t, '진 토닉');
      await tap(t, '제작 기록 추가');
      await tap(t, '내 기록 보기');
      await tap(t, '제작 1');
      await t.tap(find.byTooltip('기록 관리'));
      await t.pumpAndSettle();
      await tap(t, '기록 삭제');
      await tap(t, '삭제');
      expect(api.db['makes'], isEmpty);
    },
  );
  test('error does not change favorites, retry persists on reload', () async {
    final api = Sandbox();
    final vm = MixMatchViewModel(api.repo());
    await vm.load();
    api.fail = true;
    await expectLater(vm.toggle(3), throwsException);
    expect(vm.favorites, isEmpty);
    expect(vm.saving, isFalse);
    api.fail = false;
    await vm.toggle(3);
    await vm.load();
    expect(vm.favorites, {3});
    vm.dispose();
  });

  testWidgets(
    'narrow phone, larger text, glossary retry and missing original',
    (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 1.35;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final api = Sandbox();
      await start(t, api, width: 340);
      await t.pumpAndSettle();
      await tap(t, '취향 추천');
      api.fail = true;
      await tap(t, '영문 재료명 확인');
      api.fail = false;
      api.db['catalog'] = [
        {'ko': '진', 'en': 'Gin'},
      ];
      await tap(t, '재료 조회 실패 · 다시 시도');
      expect(find.text('Gin'), findsOneWidget);
      await t.tap(find.byType(CloseButton));
      await t.pumpAndSettle();
      await tap(t, '추천 보기');
      expect(find.textContaining('풍미   '), findsWidgets);
      await tap(t, '팔로마');
      api.db['catalog'] = null;
      await t.scrollUntilVisible(
        find.text('TheCocktailDB 원문 보기'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tap(t, 'TheCocktailDB 원문 보기');
      expect(find.textContaining('원문을 찾을 수 없어요'), findsOneWidget);
    },
  );
  testWidgets('changing sweetness from a review keeps records and exclusions', (
    t,
  ) async {
    final api = Sandbox();
    await start(t, api);
    await t.pumpAndSettle();
    await tap(t, '취향으로 찾기');
    await tap(t, '제외 재료');
    final mint = find.text('민트').last;
    await t.ensureVisible(mint);
    await t.pumpAndSettle();
    await t.tap(mint);
    await t.pumpAndSettle();
    await tap(t, '추천 보기');
    expect(find.byType(Hero), findsWidgets);
    await tap(t, '팔로마');
    await tap(t, '저장하기');
    await tap(t, '평가 쓰기');
    await tap(t, '너무 달아요');
    await tap(t, '평가 저장');
    await tap(t, '내 기록 보기');
    await tap(t, '평가 1');
    expect(find.textContaining('팔로마 · 너무 달아요'), findsOneWidget);
    await tap(t, '내 취향 수정');
    final slider = find.byType(Slider).first;
    await t.ensureVisible(slider);
    await t.pumpAndSettle();
    expect(t.widget<Slider>(slider).value, 2);
    await t.tapAt(
      t.getTopLeft(slider) + Offset(24, t.getSize(slider).height / 2),
    );
    await t.pumpAndSettle();
    await tap(t, '추천 보기');
    expect(find.textContaining('단맛 1  ·  신맛'), findsOneWidget);
    expect(find.text('모히토'), findsNothing);
    expect(api.db['preferences'].last['sweet'], 1);
    expect(api.db['feedback'].single['rating'], '너무 달아요');
    expect(api.db['favorites'].single['recipeId'], 1);
    await shot(t, 'preference-changed');
  });
  testWidgets('honest default, preselection and return without writing data', (
    t,
  ) async {
    final api = Sandbox();
    final before = jsonEncode(api.db);
    await start(t, api);
    await t.pumpAndSettle();
    await tap(t, '내 기록');
    await tap(t, '다크패턴 예시');
    bool? checked() =>
        t.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value;
    expect(checked(), false);
    await shot(t, 'honest');
    await tap(t, '미리 체크된 버전 보기');
    expect(checked(), true);
    await tap(t, '미리 체크된 버전 보기');
    expect(checked(), false);
    expect(jsonEncode(api.db), before);
  });
  testWidgets('one results page covers loading, error, retry, empty and data', (
    t,
  ) async {
    final api = Sandbox();
    await start(t, api);
    await t.pumpAndSettle();
    await tap(t, '취향 추천');
    api.failedRead = 'recipes';
    await t.tap(find.text('추천 보기'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 420));
    expect(find.byType(Waiting), findsOneWidget);
    await shot(t, 'results-loading');
    await t.pumpAndSettle();
    expect(find.byType(Failure), findsOneWidget);
    await shot(t, 'results-error');
    api.failedRead = null;
    final recipes = api.db['recipes'];
    api.db['recipes'] = [];
    await tap(t, '다시 시도');
    expect(find.text('조건에 맞는 칵테일이 없어요'), findsOneWidget);
    await tap(t, '조건 다시 고르기');
    api.db['recipes'] = recipes;
    await tap(t, '추천 보기');
    expect(find.text('팔로마'), findsOneWidget);
  });
  testWidgets(
    'empty catalog and invalid profile are recoverable and distinct',
    (t) async {
      final api = Sandbox();
      final rows = api.db['recipes'];
      api.db['recipes'] = [];
      await start(t, api);
      await t.pumpAndSettle();
      expect(find.text('아직 등록된 레시피가 없어요'), findsOneWidget);
      api.db['recipes'] = rows;
      final profile = api.db['flavorProfiles'].removeLast();
      await tap(t, '다시 불러오기');
      expect(find.text('레시피 정보를 확인할 수 없어요'), findsOneWidget);
      api.db['flavorProfiles'].add(profile);
      await tap(t, '다시 시도');
      expect(find.text('팔로마'), findsOneWidget);
    },
  );
  test(
    'duplicate identifiers and invalid scales cannot reach the ranking',
    () async {
      final api = Sandbox();
      final repo = api.repo();
      addTearDown(repo.close);
      final rows = api.db['flavorProfiles'] as List;
      rows.add(rows.first);
      await expectLater(repo.recipes(), throwsFormatException);
      rows.removeLast();
      rows.first['bitter'] = 0;
      await expectLater(repo.recipes(), throwsFormatException);
    },
  );
  testWidgets('a failed review keeps the memo and retries exactly once', (
    t,
  ) async {
    final api = Sandbox();
    await start(t, api);
    await t.pumpAndSettle();
    await tap(t, '팔로마');
    await tap(t, '평가 쓰기');
    await tap(t, '딱 좋아요');
    await t.enterText(find.byType(TextFormField), '  라임 향  ');
    api.fail = true;
    await tap(t, '평가 저장');
    expect(api.db['feedback'], isEmpty);
    expect(find.textContaining('라임 향'), findsOneWidget);
    api.fail = false;
    await tap(t, '평가 저장');
    expect(api.db['feedback'].single['memo'], '라임 향');
  });
  testWidgets('night menu keeps the first drink, filters and image toggle', (
    t,
  ) async {
    final api = Sandbox();
    await start(t, api);
    await t.pumpAndSettle();
    expect(find.text('팔로마'), findsOneWidget);
    await t.tap(find.byTooltip('일러스트로 보기'));
    await t.pumpAndSettle();
    expect(find.byTooltip('실제 사진으로 보기'), findsOneWidget);
    await tap(t, '쌉쌀한');
    expect(find.text('팔로마'), findsNothing);
    expect(find.text('에스프레소 마티니'), findsOneWidget);
    await tap(t, '전체  100');
    await t.tap(find.byTooltip('검색'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'unlisted-test');
    await t.pumpAndSettle();
    expect(find.text('검색 결과가 없어요'), findsOneWidget);
    await tap(t, '전체 보기');
    await t.tap(find.byTooltip('팔로마 저장'));
    await t.pumpAndSettle();
    expect(api.db['favorites'].single['recipeId'], 1);
    await tap(t, '내 기록');
    expect(find.text('팔로마'), findsOneWidget);
    await t.tap(find.byTooltip('팔로마 저장 취소'));
    await t.pumpAndSettle();
    expect(api.db['favorites'], isEmpty);
  });

  testWidgets('three taste scales and a written difference on a wide screen', (
    t,
  ) async {
    await start(t, Sandbox(), width: 1024);
    await t.pumpAndSettle();
    await tap(t, '취향 추천');
    await tap(t, '제외 재료');
    await tap(t, '민트');
    await tap(t, '추천 보기');
    expect(find.text('취향에 가까운 5잔'), findsOneWidget);
    final drinks = t.widgetList<FlavorScale>(find.byType(FlavorScale)).toList();
    expect(drinks.take(3).map((c) => c.recipe.id), [1, 14, 17]);
    expect(find.textContaining('신맛 1단계 낮음'), findsWidgets);
    // ListView는 보이는 항목부터 그리므로 스크롤한 뒤 마지막 후보까지 확인한다.
    await t.drag(find.text('톰 콜린스'), const Offset(0, -560));
    await t.pumpAndSettle();
    expect(find.text('진 피즈'), findsOneWidget);
    expect(find.text('존 콜린스'), findsOneWidget);
    final tail = t
        .widgetList<FlavorScale>(find.byType(FlavorScale))
        .map((e) => e.recipe.id)
        .toList();
    expect(tail.sublist(tail.length - 2), [28, 83]);
    await tap(t, '조건 수정');
    expect(find.text('취향 설정'), findsOneWidget);
  });

  testWidgets(
    '320-point device with enlarged text keeps navigation and settings usable',
    (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 1.4;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await start(t, Sandbox(), width: 320);
      await t.pumpAndSettle();
      await tap(t, '취향으로 찾기');
      await tap(t, '제외 재료');
      await tap(t, '민트');
      await tap(t, '추천 보기');
      await tap(t, '팔로마');
      await tap(t, '저장하기');
      await tap(t, '내 기록 보기');
      expect(find.text('저장한 레시피 1'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('새 레시피 검색과 저장, 기록 동기화', (t) async {
    final api = Sandbox();
    await start(t, api, width: 360);
    await t.pumpAndSettle();
    expect(find.text('피스코 사워'), findsNothing);
    await t.tap(find.byTooltip('검색'));
    await t.pumpAndSettle();
    for (final query in ['piscosour', '피스코 사워']) {
      await t.enterText(find.byType(TextField), query);
      await t.pumpAndSettle();
      expect(find.text('검색 결과  1'), findsOneWidget);
    }
    await t.enterText(find.byType(TextField), '피스코');
    await t.pumpAndSettle();
    await tap(t, '피스코 사워');
    await tap(t, '저장하기');
    expect(api.db['favorites'].single['recipeId'], 100);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    await tap(t, '내 기록');
    expect(find.text('피스코 사워'), findsOneWidget);
  });

  testWidgets('보유 재료 검색은 선택한 재료를 유지한다', (t) async {
    await start(t, Sandbox());
    await t.pumpAndSettle();
    await tap(t, '취향 추천');
    await tap(t, '보유 재료 · 0');
    final search = find.byKey(const ValueKey('가지고 있는 재료'));
    await t.enterText(search, '피스');
    await t.pumpAndSettle();
    await tap(t, '피스코');
    await t.enterText(search, '없음');
    await t.pumpAndSettle();
    expect(find.text('일치하는 재료가 없어요.'), findsOneWidget);
    expect(find.text('보유 재료 · 1'), findsOneWidget);
  });

  for (final back in [false, true]) {
    testWidgets('regression: delayed save after changing tabs, return=$back', (
      t,
    ) async {
      final api = Sandbox()
        ..preferenceDelay = const Duration(milliseconds: 1200);
      await start(t, api);
      await t.pumpAndSettle();
      await tap(t, '취향 추천');
      await tap(t, '진하게');
      await t.tap(find.text('추천 보기'));
      await t.pump(const Duration(milliseconds: 150));
      await t.tap(find.text('내 기록'));
      await t.pump(const Duration(milliseconds: 180));
      expect(find.text('내 취향 수정'), findsOneWidget);
      if (back) {
        await t.tap(find.text('취향 추천'));
        await t.pump();
      }
      await t.pump(const Duration(milliseconds: 1300));
      await t.pumpAndSettle();
      expect(api.db['preferences'].last['light'], isFalse);
      expect(find.text('추천 결과'), findsNothing);
      expect(find.text(back ? '취향 설정' : '내 취향 수정'), findsOneWidget);
      if (back) {
        api.preferenceDelay = null;
        await tap(t, '추천 보기');
        expect(find.text('추천 결과'), findsOneWidget);
      }
    });
  }
  testWidgets('regression: optional mint liqueur exclusion', (t) async {
    final api = Sandbox();
    await start(t, api, width: 340);
    await t.pumpAndSettle();
    await tap(t, '취향 추천');
    await tap(t, '제외 재료');
    await tap(t, '민트');
    expect(find.text('민트리큐르도 제외'), findsOneWidget);
    await Scrollable.ensureVisible(
      t.element(find.text('제외 재료')),
      alignment: 0.12,
    );
    await t.pumpAndSettle();
    await shot(t, 'related-ingredients');
    await tap(t, '민트리큐르도 제외');
    expect(find.text('민트리큐르도 제외'), findsNothing);
    await tap(t, '추천 보기');
    expect(
      api.db['preferences'].last['avoid'],
      unorderedEquals(['민트', '민트리큐르']),
    );
    expect(find.text('팔로마'), findsOneWidget);
  });
  testWidgets('regression: invalid stored taste needs explicit recovery', (
    t,
  ) async {
    final api = Sandbox();
    final old = api.db['preferences'].last;
    old['sweet'] = 6;
    old['avoid'] = ['민트'];
    final before = jsonEncode(api.db);
    await start(t, api);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.text('팔로마'), findsOneWidget);
    await tap(t, '취향 추천');
    await shot(t, 'taste-recovery');
    await tap(t, '기본값으로 다시 설정');
    expect(t.widget<Slider>(find.byType(Slider).first).value, 2);
    expect(jsonEncode(api.db), before);
    await tap(t, '추천 보기');
    expect(api.db['preferences'], hasLength(1));
    expect(api.db['preferences'].single['sweet'], 2);
    expect(api.db['preferences'].single['avoid'], ['민트']);
    expect(find.text('추천 결과'), findsOneWidget);
  });
  test(
    'regression: invalid and duplicate local recipe IDs are rejected',
    () async {
      for (final id in [1, 0, -1, '2', null]) {
        final api = Sandbox();
        api.db['recipes'][1]['id'] = id;
        api.db['flavorProfiles'][1]['recipeId'] = id;
        final repo = api.repo();
        addTearDown(repo.close);
        await expectLater(repo.recipes(), throwsFormatException);
      }
    },
  );

  test('regression: corrupted preferences never reach controls, legacy defaults remain', () async {
    for (final patch in <Json>[
      {'sour': 0},
      {'bitter': '4'},
      {'fizz': 7},
      {'prefer': 5},
      {
        'owned': ['unknown'],
      },
      {
        'avoid': ['라임'],
        'prefer': ['라임'],
      },
      {'onlyOwned': true, 'owned': []},
    ]) {
      final api = Sandbox();
      api.db['preferences'].last.addAll(patch);
      final before = jsonEncode(api.db);
      final vm = MixMatchViewModel(api.repo());
      addTearDown(vm.dispose);
      await vm.load();
      expect(vm.needsTasteRecovery, isTrue);
      expect(vm.taste.valid, isTrue);
      expect(jsonEncode(api.db), before);
    }
    final api = Sandbox();
    for (final k in ['bitter', 'owned', 'onlyOwned']) {
      api.db['preferences'].last.remove(k);
    }
    final vm = MixMatchViewModel(api.repo());
    addTearDown(vm.dispose);
    await vm.load();
    expect(vm.needsTasteRecovery, isFalse);
    expect(vm.taste.bitter, 2);
  });
}
