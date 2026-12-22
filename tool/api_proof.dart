// Capture a readable view of actual json-server test traffic, never the user's DB.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mixmatch/design.dart';

void main() {
  testWidgets('capture POST and PATCH from the isolated server run', (t) async {
    final lines = File('docs/server-test.txt').readAsLinesSync();
    final restored = jsonDecode(
      lines.firstWhere((l) => l.startsWith('RESTART ')).substring(8),
    );
    final frame = GlobalKey();
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(900, 830);
    addTearDown(t.view.reset);
    await t.runAsync(() async {
      final bytes = File('assets/fonts/NotoSansKR-VF.ttf').readAsBytesSync();
      await (FontLoader(
        'Noto',
      )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    });
    Widget record(String route) {
      final i = lines.indexOf(route);
      expect(i, greaterThan(0));
      final data = jsonDecode(lines[i + 1]);
      return Container(
        padding: const EdgeInsets.all(20),
        margin: const EdgeInsets.only(top: 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(route.replaceFirst(' ', ' /'), style: font(23, 800, pine)),
            for (final key in ['request', 'response']) ...[
              const SizedBox(height: 8),
              Text(key == 'request' ? '요청' : '응답', style: font(15, 700, muted)),
              Text(jsonEncode(data[key]), style: font(17, 500)),
            ],
          ],
        ),
      );
    }

    await t.pumpWidget(
      RepaintBoundary(
        key: frame,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: ColoredBox(
            color: paper,
            child: Padding(
              padding: const EdgeInsets.all(34),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('MixMatch   /   저장 요청과 응답', style: font(30, 800, pine)),
                  Text(
                    'json-server 임시 DB  ·  server/check.cjs 실행 로그  ·  테스트 값',
                    style: font(17, 500, muted),
                  ),
                  record('PATCH preferences/1 200'),
                  record('POST feedback 201'),
                  record('PATCH feedback/2 200'),
                  const SizedBox(height: 20),
                  Text('서버 재시작 후 다시 읽은 값', style: font(21, 800, pine)),
                  Text(
                    '쓴맛 ${restored["preferences"]["bitter"]}  ·  평가 ${restored["feedback"]["rating"]}  ·  메모 ${restored["feedback"]["memo"]}',
                    style: font(18, 500),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await t.runAsync(() async {
      final box =
          frame.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await box.toImage(pixelRatio: 1.5);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('docs/screenshots/api.png')
          .writeAsBytesSync(bytes!.buffer.asUint8List());
      image.dispose();
    });
  });
}
