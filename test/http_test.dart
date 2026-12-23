import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mixmatch/data.dart';
import 'package:mixmatch/model.dart';

void main() {
  test(
    'real HTTP: save, restart Node and Flutter client, read, edit and delete',
    () async {
      final dir = await Directory.systemTemp.createTemp('mixmatch-test-');
      Process? server;
      MixMatchViewModel? client;
      Future<void> stop() async {
        client?.dispose();
        client = null;
        final p = server;
        if (p == null) return;
        p.kill();
        await p.exitCode;
        server = null;
      }

      addTearDown(() async {
        await stop();
        await dir.delete(recursive: true);
      });
      Future<MixMatchViewModel> start() async {
        final p = server = await Process.start('node', [
          '-e',
          "const s=require('./server/start.cjs')(process.argv[1]).listen(0,'127.0.0.1',()=>console.log(s.address().port));",
          '${dir.path}/db.json',
        ]);
        p.stderr.listen(stderr.add);
        final port = await p.stdout
            .transform(utf8.decoder)
            .transform(const LineSplitter())
            .first
            .timeout(const Duration(seconds: 10));
        final model = client = MixMatchViewModel(
          RecipeRepository(
            base: 'http://127.0.0.1:$port',
            networkPhotos: false,
          ),
        );
        await model.load();
        return model;
      }

      final vm = await start();
      expect(vm.catalog, hasLength(100));
      await vm.saveTaste(Taste(avoid: {'민트'}));
      final results = await vm.recommendations(vm.taste);
      expect(results.first.name, '팔로마');
      expect(results.any((r) => r.ingredients.containsKey('민트')), isFalse);
      final drink = results.first;
      await vm.toggle(drink.id);
      await vm.record(drink.id);
      await vm.addReview(drink.id, '딱 좋아요', '  시연  ');
      await stop();
      final restored = await start();
      expect(restored.taste.avoid, {'민트'});
      expect(restored.favorites, {drink.id});
      expect(restored.makes.single['recipeId'], drink.id);
      final entry = restored.feedback.single;
      expect(entry['memo'], '시연');
      expect(entry['drinkId'], drink.drinkId);
      await restored.addReview(drink.id, '너무 달아요', ' ', editId: entry['id']);
      expect(restored.feedback.single['memo'], '');
      await restored.removeEntry(entry['id'], isMake: false);
      await restored.removeEntry(restored.makes.single['id'], isMake: true);
      await restored.toggle(drink.id);
      await restored.load();
      expect(restored.feedback, isEmpty);
      expect(restored.makes, isEmpty);
      expect(restored.favorites, isEmpty);
    },
  );
}
