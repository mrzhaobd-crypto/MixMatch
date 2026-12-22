// Generate the course's one-page store mockup from unmodified screen captures.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mixmatch/design.dart';

void main() {
  testWidgets('Render virtual listing', (t) async {
    await t.runAsync(() async {
      for (final (name, file) in [
        ('Noto', 'NotoSansKR-VF'),
        ('Brand', 'Brand'),
      ]) {
        await (FontLoader(name)..addFont(
              Future.value(
                ByteData.sublistView(
                  File('assets/fonts/$file.ttf').readAsBytesSync(),
                ),
              ),
            ))
            .load();
      }
      final rec = ui.PictureRecorder();
      final c = Canvas(rec);
      void label(String text, TextStyle style, double x, double y) {
        final painter = TextPainter(
          text: TextSpan(text: text, style: style),
          textDirection: TextDirection.ltr,
        )..layout();
        painter.paint(c, Offset(x, y));
        painter.dispose();
      }

      c.scale(1.5);
      c.drawColor(pine, BlendMode.src);
      const peach = Color(0xffffcb8d);
      label('MixMatch', brand(86, paper), 54, 33);
      label('취향으로 찾는 나만의 칵테일', font(34, 750, peach), 60, 155);
      label(
        '25가지 레시피에서 맛과 질감을 비교하고, 가진 재료로 만들 수 있는 한 잔을 골라 보세요.',
        font(24, 450, paper),
        60,
        220,
      );
      c.drawLine(
        const Offset(60, 296),
        const Offset(1140, 296),
        Paint()..color = const Color(0xff598077),
      );
      final shots = ['simulator-1', 'simulator-4', 'simulator-11'];
      final names = ['레시피 둘러보기', '내 취향 고르기', '추천 이유 비교하기'];
      for (int i = 0; i < 3; i++) {
        final x = 60.0 + 370 * i;
        label('0${i + 1}', brand(28, peach), x, 333);
        label(names[i], font(24, 700, paper), x + 55, 336);
        final codec = await ui.instantiateImageCodec(
          File('docs/screenshots/${shots[i]}.png').readAsBytesSync(),
        );
        final img = (await codec.getNextFrame()).image;
        final rect = Rect.fromLTWH(x, 400, 340, 340 * img.height / img.width);
        c.drawRRect(
          RRect.fromRectAndRadius(rect.inflate(5), const Radius.circular(27)),
          Paint()..color = const Color(0xff3e655a),
        );
        c.save();
        c.clipRRect(RRect.fromRectAndRadius(rect, const Radius.circular(22)));
        c.drawImageRect(
          img,
          Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
          rect,
          Paint()..filterQuality = FilterQuality.high,
        );
        c.restore();
        img.dispose();
        codec.dispose();
      }
      label(
        '성인용   ·   사진 TheCocktailDB   ·   AI 보조 삽화 및 문구   ·   수업용 가상 스토어',
        font(18, 500, const Color(0xffc1d5cc)),
        60,
        1195,
      );
      final pic = rec.endRecording();
      final out = await pic.toImage(1800, 1890);
      File('docs/store.png').writeAsBytesSync(
        (await out.toByteData(format: ui.ImageByteFormat.png))!.buffer
            .asUint8List(),
      );
      out.dispose();
      pic.dispose();
    });
  });
}
