import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'model.dart';

String get serverBase {
  const value = String.fromEnvironment('API_BASE');
  if (value.isNotEmpty) return value;
  if (kIsWeb) return Uri.base.origin;
  return defaultTargetPlatform == TargetPlatform.android
      ? 'http://10.0.2.2:4317'
      : 'http://127.0.0.1:4317';
}

class RecipeRepository {
  RecipeRepository({http.Client? client, String? base})
    : client = client ?? http.Client(),
      base = base ?? serverBase;
  final http.Client client;
  final String base;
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
    return jsonDecode(utf8.decode(res.bodyBytes));
  }

  Future<List<Recipe>> recipes() async => [
    for (final j in await request('recipes') as List) Recipe(j),
  ];
  Future<Json> profile() async => await request('profile');
  Future<List<Json>> feedback() async =>
      List<Json>.from(await request('feedback'));
  Future<Json> patch(Json data) async =>
      await request('profile', method: 'PATCH', data: data);
  Future<Json> review(Json data) async =>
      await request('feedback', method: 'POST', data: data);
}

class MixMatchViewModel extends ChangeNotifier {
  MixMatchViewModel(this.repo);
  final RecipeRepository repo;
  List<Recipe> catalog = [];
  Set<int> favorites = {};
  List<Json> feedback = [];
  Taste taste = Taste();
  bool saving = false;
  Future<List<Recipe>> load() async {
    final data = await Future.wait<dynamic>([
      repo.recipes(),
      repo.profile(),
      repo.feedback(),
    ]);
    final profile = data[1] as Json;
    final loadedTaste = Taste.from(profile['taste']);
    favorites = Set<int>.from(profile['favorites']);
    taste = loadedTaste;
    feedback = data[2];
    catalog = data[0];
    notifyListeners();
    return catalog;
  }

  Future<List<Recipe>> recommendations(Taste selected) async =>
      selected.rank(await repo.recipes());
  Future<void> _write(Future<void> Function() action) async {
    if (saving) throw StateError('저장 중');
    saving = true;
    notifyListeners();
    try {
      await action();
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  Future<void> saveTaste(Taste next) => _write(() async {
    if (!next.valid) throw ArgumentError();
    final result = await repo.patch({'taste': next.toJson()});
    taste = Taste.from(result['taste']);
  });
  Future<void> toggle(int id) => _write(() async {
    final next = {...favorites};
    if (!next.add(id)) next.remove(id);
    final result = await repo.patch({'favorites': next.toList()});
    favorites = Set.from(result['favorites']);
  });
  Future<void> addReview(int id, String rating, String memo) =>
      _write(() async {
        final result = await repo.review({
          'recipeId': id,
          'rating': rating,
          'memo': memo.trim(),
          'created': DateTime.now().toUtc().toIso8601String(),
        });
        feedback = [...feedback, result];
      });
  @override
  void dispose() {
    repo.client.close();
    super.dispose();
  }
}
