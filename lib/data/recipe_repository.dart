import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';
import '../model.dart';

// 주소 작성과 HTTP·JSON 변환은 이 계층에서만 처리한다.
class RecipeRepository {
  RecipeRepository({
    http.Client? client,
    String? base,
    this.networkPhotos = true,
  }) : client = client ?? http.Client(),
       base = base ?? serverBase;
  final http.Client client;
  final bool networkPhotos;
  final String base;
  void close() => client.close();
  String? photoUrl(Recipe recipe) =>
      networkPhotos && recipe.hasPhoto ? '$base/photo/${recipe.drinkId}' : null;
  Future<dynamic> request(
    String path, {
    String method = 'GET',
    Json? data,
  }) async {
    final req = http.Request(method, Uri.parse('$base/$path'));
    if (data != null) {
      req.headers['Content-Type'] = 'application/json; charset=utf-8';
      req.bodyBytes = utf8.encode(jsonEncode(data));
    }
    final res = await client
        .send(req)
        .then(http.Response.fromStream)
        .timeout(const Duration(seconds: 7));
    if (res.statusCode < 200 || res.statusCode > 299) {
      throw Exception('HTTP ${res.statusCode}');
    }
    return res.bodyBytes.isEmpty
        ? null
        : jsonDecode(utf8.decode(res.bodyBytes));
  }

  Future<List<Json>> rows(String table) async =>
      List<Json>.from(await request(table));
  Future<List<Recipe>> recipes() async {
    final groups = await Future.wait([rows('recipes'), rows('flavorProfiles')]);
    // 잘못 연결된 풍미로 추천하지 않도록 누락·중복·범위를 검증한다.
    final tags = <String, Json>{};
    for (final profile in groups.last) {
      final id = profile['drinkId'];
      if (id is! String || id.isEmpty || tags.containsKey(id)) {
        throw const FormatException('풍미 식별자 오류');
      }
      tags[id] = profile;
    }
    final seen = <String>{};
    final recipeIds = <int>{};
    return groups.first.map((row) {
      final id = row['drinkId'];
      final recipeId = row['id'];
      final tag = tags[id];
      if (recipeId is! int ||
          recipeId <= 0 ||
          !recipeIds.add(recipeId) ||
          id is! String ||
          !seen.add(id) ||
          tag == null ||
          tag['recipeId'] is! int ||
          tag['recipeId'] != recipeId ||
          !['sweet', 'sour', 'bitter'].every((k) {
            final n = tag[k];
            return n is int && n >= 1 && n <= 5;
          }) ||
          tag['light'] is! bool ||
          tag['fizz'] is! bool) {
        throw const FormatException('레시피와 풍미 정보 불일치');
      }
      // 풍미 행 자체의 id가 즐겨찾기와 연결된 레시피 번호를 덮지 않도록 한다.
      return Recipe({...row, ...tag, 'id': recipeId});
    }).toList();
  }

  Future<List<Json>> glossary() => rows("catalog/ingredients");
  Future<Json?> original(String id) async => await request('catalog/$id');
  Future<List<String>> search(String q) async => List<String>.from(
    await request('catalog/search?q=${Uri.encodeQueryComponent(q)}'),
  );
  Future<Json> write(String path, Json values, {bool patch = false}) async =>
      await request(path, method: patch ? 'PATCH' : 'POST', data: values);
  Future<void> remove(String table, int id) async {
    await request('$table/$id', method: 'DELETE');
  }
}
