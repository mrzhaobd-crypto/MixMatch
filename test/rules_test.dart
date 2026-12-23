import 'dart:io';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mixmatch/model.dart';

void main() {
  final db = jsonDecode(File('server/db.seed.json').readAsStringSync());
  final all = <Recipe>[
    for (final row in db['recipes'])
      Recipe({
        ...row,
        ...db['flavorProfiles'].singleWhere(
          (p) => p['drinkId'] == row['drinkId'],
        ),
      }),
  ];
  test('보유 재료만, 제외 우선, 쓴맛', () {
    final t = Taste(onlyOwned: true, owned: all.first.ingredients.keys.toSet());
    expect(t.rank(all).single.id, 1);
    t.avoid.add('자몽');
    expect(t.rank(all), isEmpty);
    expect(Taste(bitter: 6).valid, false);
    expect(Taste(bitter: 5).distance(all.first), 3);
    expect(Taste.from(t.toJson()).onlyOwned, true);
  });
  test('100개 레시피와 로컬 그림', () {
    expect(all.map((r) => r.id).toSet().length, 100);
    expect(all.map((r) => r.drinkId).toSet(), hasLength(100));
    expect(all.map((r) => r.name).toSet(), hasLength(100));
    expect(all.map((r) => r.en.toLowerCase()).toSet(), hasLength(100));
    expect(all.map((r) => r.note).toSet(), hasLength(100));
    expect(all.where((r) => r.hasPhoto), hasLength(99));
    for (final r in all) {
      expect(r.ingredients.length, greaterThanOrEqualTo(2));
      expect(r.ingredients.values.every((v) => v.trim().isNotEmpty), isTrue);
      expect(r.steps.length, greaterThanOrEqualTo(2));
      expect([r.sweet, r.sour, r.bitter], everyElement(inInclusiveRange(1, 5)));
      expect(r.source, isNotEmpty);
      expect(DateTime.tryParse(r.reviewed), isNotNull);
      expect(File(r.art).existsSync(), true);
      expect(r.steps, isNotEmpty);
    }
  });
  test('민트 제외와 빈 결과', () {
    final t = Taste(avoid: {'민트'});
    expect(t.rank(all).any((r) => r.name == '모히토'), false);
    t.avoid.addAll(all.expand((r) => r.ingredients.keys));
    expect(t.rank(all), isEmpty);
  });
  test('동점은 선호 재료 우선, 상관없음 보존', () {
    final t = Taste(prefer: {'진'}, light: null);
    expect(t.rank(all).first.name, '톰 콜린스');
    expect(t.copy().light, isNull);
    expect(t.explain(all[1]).difference, contains('단맛 1단계 높음'));
  });
  test('범위와 재료 충돌 검증', () {
    expect(Taste(sweet: 6).valid, false);
    expect(Taste(avoid: {'럼'}, prefer: {'럼'}).valid, false);
  });

  test('기존 25개의 순위 유지와 새 후보의 재료 조건', () {
    final demo = Taste(avoid: {'민트'});
    expect(demo.rank(all.take(25).toList()).take(5).map((r) => r.id), [
      1,
      14,
      17,
      7,
      10,
    ]);
    expect(demo.rank(all).take(5).map((r) => r.id), [1, 14, 17, 28, 83]);
    for (final r in all.skip(25)) {
      final available = Taste(
        onlyOwned: true,
        owned: r.ingredients.keys.toSet(),
      );
      expect(available.rank(all), contains(r));
      available.avoid.add(r.ingredients.keys.first);
      expect(available.rank(all), isNot(contains(r)));
    }
  });

  test('민트리큐르는 명시적으로 추가한 경우에만 제외', () {
    final t = Taste(
      sweet: 5,
      sour: 1,
      bitter: 2,
      light: false,
      fizz: false,
      avoid: {'민트'},
    );
    final exact = t.rank(all);
    expect(exact, hasLength(96));
    expect(exact.take(5).map((r) => r.id), contains(98));
    t.avoid.add('민트리큐르');
    expect(
      t.rank(all).map((r) => r.id),
      exact.where((r) => r.id != 90 && r.id != 98).map((r) => r.id),
    );
  });
}
