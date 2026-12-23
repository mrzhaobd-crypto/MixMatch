// Debug-only, scripted screen recording on the iOS simulator. Never uses a phone DB.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mixmatch/data.dart';
import 'package:mixmatch/main.dart';

Future<void> main() async {
  if (!const bool.fromEnvironment('dart.vm.product') &&
      const bool.fromEnvironment('SIMULATOR_DEMO')) {
    const base = 'http://127.0.0.1:4391';
    final driver = LiveWidgetController(
      WidgetsFlutterBinding.ensureInitialized(),
    );
    Future<void> wait(int ms) => Future.delayed(Duration(milliseconds: ms));
    Future<void> signal(String path) async {
      final response = await http.get(Uri.parse('$base/demo/$path'));
      if (response.statusCode != 200 || response.body != 'MixMatch-demo') {
        throw StateError('Run the temporary demo server first.');
      }
    }

    await signal('ready');
    runApp(MixMatch(repository: RecipeRepository(base: base)));
    Future<void> tap(String label, {bool last = false}) async {
      final hits = find.text(label);
      final target = last ? hits.last : hits.first;
      if (target.evaluate().isEmpty) throw StateError('Missing $label');
      await driver.tap(target);
      await driver.pump();
    }

    try {
      await wait(4000);
      await driver.tap(find.byTooltip('일러스트로 보기'));
      await driver.pump();
      await signal('start');
      final timer = Stopwatch()..start();
      Future<void> at(int ms) async {
        final left = ms - timer.elapsedMilliseconds;
        if (left > 0) await wait(left);
      }

      await at(1800);
      await tap('취향으로 찾기');
      await at(3650);
      await Scrollable.ensureVisible(
        find.text('제외 재료').first.evaluate().single,
        alignment: .37,
      );
      await tap('제외 재료');
      await at(4400);
      await Scrollable.ensureVisible(
        find.text('민트').last.evaluate().single,
        alignment: .53,
        duration: const Duration(milliseconds: 740),
        curve: Curves.easeInOut,
      );
      await at(5900);
      await tap('민트', last: true);
      await at(7700);
      await tap('추천 보기');
      await at(11900);
      await tap('팔로마');
      await at(14200);
      await driver.timedDrag(
        find.text('팔로마').first,
        const Offset(0, -300),
        const Duration(milliseconds: 750),
      );
      await at(16500);
      await tap('저장하기');
      await at(18200);
      await tap('제작 기록 추가');
      await at(19900);
      await tap('평가 쓰기');
      await at(21700);
      await tap('너무 달아요');
      await at(23100);
      await tap('평가 저장');
      await at(24900);
      await tap('내 기록 보기');
      await at(27100);
      await tap('평가 1');
      await at(30000);
      await signal('done');
    } catch (e) {
      debugPrint('Simulation stopped: $e');
      await signal('error');
      rethrow;
    }
  }
}
