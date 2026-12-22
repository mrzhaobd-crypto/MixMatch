import 'dart:io';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mixmatch/model.dart';

void main() {
  final rows =
      jsonDecode(File('server/db.seed.json').readAsStringSync())['recipes']
          as List;
  final all = rows.map((r) => Recipe(r)).toList();
  test('16개 레시피와 로컬 그림', () {
    expect(all.map((r) => r.id).toSet().length, 16);
    for (final r in all) {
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
}
