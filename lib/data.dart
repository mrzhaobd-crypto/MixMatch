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
  RecipeRepository({
    http.Client? client,
    String? base,
    this.networkPhotos = true,
  }) : client = client ?? http.Client(),
       base = base ?? serverBase;
  final http.Client client;
  final bool networkPhotos;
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
    return res.bodyBytes.isEmpty
        ? null
        : jsonDecode(utf8.decode(res.bodyBytes));
  }

  Future<List<Json>> rows(String table) async =>
      List<Json>.from(await request(table));
  Future<List<Recipe>> recipes() async {
    final groups = await Future.wait([rows('recipes'), rows('flavorProfiles')]);
    final tags = {for (final p in groups.last) p['drinkId']: p};
    return [
      for (final row in groups.first)
        Recipe({...row, ...tags[row['drinkId']]!}),
    ];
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

class MixMatchViewModel extends ChangeNotifier {
  MixMatchViewModel(this.repo);
  final RecipeRepository repo;
  List<Recipe> catalog = [];
  List<Json> _bookmarks = [], feedback = [], makes = [];
  Set<int> get favorites =>
      _bookmarks.map((row) => row['recipeId'] as int).toSet();
  int? _profileId;
  Taste taste = Taste();
  bool saving = false;
  bool photos = true;
  void switchPhotos() {
    photos = !photos;
    notifyListeners();
  }

  Future<List<Recipe>> load() async {
    final data = await Future.wait<dynamic>([
      repo.recipes(),
      repo.rows('preferences'),
      repo.rows('favorites'),
      repo.rows('feedback'),
      repo.rows('makes'),
    ]);
    final profile = (data[1] as List<Json>).lastOrNull;
    _profileId = profile?['id'];
    taste = profile == null ? Taste() : Taste.from(profile);
    _bookmarks = data[2];
    feedback = data[3];
    makes = data[4];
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

    final id = _profileId;
    final row = await repo.write(
      id == null ? 'preferences' : 'preferences/$id',
      next.toJson(),
      patch: id != null,
    );
    _profileId = row['id'];
    taste = Taste.from(row);
  });
  Future<void> toggle(int id) => _write(() async {
    final existing = _bookmarks
        .where((row) => row['recipeId'] == id)
        .firstOrNull;
    if (existing == null) {
      _bookmarks.add(await repo.write('favorites', {'recipeId': id}));
    } else {
      await repo.remove('favorites', existing['id']);
      _bookmarks.remove(existing);
    }
  });
  Json _entry(int id) => {
    'recipeId': id,
    'created': DateTime.now().toUtc().toIso8601String(),
  };
  Future<void> record(int id) => _write(() async {
    makes.add(await repo.write('makes', _entry(id)));
  });
  Future<void> removeEntry(int id, {required bool isMake}) => _write(() async {
    await repo.remove(isMake ? 'makes' : 'feedback', id);
    (isMake ? makes : feedback).removeWhere((j) => j['id'] == id);
  });
  Future<void> addReview(int id, String rating, String memo, {int? editId}) =>
      _write(() async {
        final values = {'rating': rating, 'memo': memo.trim()};
        if (editId == null) {
          feedback.add(
            await repo.write('feedback', {..._entry(id), ...values}),
          );
        } else {
          final row = await repo.write('feedback/$editId', values, patch: true);
          feedback[feedback.indexWhere((j) => j['id'] == editId)] = row;
        }
      });
  @override
  void dispose() {
    repo.client.close();
    super.dispose();
  }
}
