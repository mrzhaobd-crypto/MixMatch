import 'package:flutter/foundation.dart';

import '../data/recipe_repository.dart';
import '../model.dart';

// 홈·취향·상세·기록 화면이 같은 인스턴스로 저장 결과를 공유한다.
class MixMatchViewModel extends ChangeNotifier {
  MixMatchViewModel(this._repo);
  final RecipeRepository _repo;
  Future<List<String>> search(String query) => _repo.search(query);
  Future<Json?> original(String id) => _repo.original(id);
  Future<List<Json>> glossary() => _repo.glossary();
  String? photoUrl(Recipe recipe) => photos ? _repo.photoUrl(recipe) : null;
  List<Recipe> catalog = [];
  List<Json> _bookmarks = [], feedback = [], makes = [];
  Set<int> get favorites =>
      _bookmarks.map((row) => row['recipeId'] as int).toSet();
  int? _profileId;
  Taste taste = Taste();
  bool needsTasteRecovery = false;
  bool saving = false;
  bool photos = true;
  void switchPhotos() {
    photos = !photos;
    notifyListeners();
  }

  // 이전 버전에는 bitter, owned, onlyOwned가 없을 수 있다.
  Taste _readTaste(Json row, Set<String> available) {
    for (final name in ['prefer', 'avoid', 'owned']) {
      final values = name == 'owned' ? row[name] ?? const [] : row[name];
      if (values is! List ||
          values.any((v) => v is! String || !available.contains(v))) {
        throw const FormatException('저장된 재료 오류');
      }
    }
    if (row['sweet'] is! int ||
        row['sour'] is! int ||
        (row['bitter'] ?? 2) is! int ||
        (row['onlyOwned'] ?? false) is! bool ||
        (row['light'] != null && row['light'] is! bool) ||
        (row['fizz'] != null && row['fizz'] is! bool)) {
      throw const FormatException('저장된 취향 형식 오류');
    }
    final value = Taste.from(row);
    if (!value.valid) throw const FormatException('저장된 취향 범위 오류');
    return value;
  }

  Future<List<Recipe>> load() async {
    final data = await Future.wait<dynamic>([
      _repo.recipes(),
      _repo.rows('preferences'),
      _repo.rows('favorites'),
      _repo.rows('feedback'),
      _repo.rows('makes'),
    ]);
    final profile = (data[1] as List<Json>).lastOrNull;
    final id = profile?['id'];
    _profileId = id is int && id > 0 ? id : null;
    catalog = data[0];
    final available = catalog.expand((r) => r.ingredients.keys).toSet();
    needsTasteRecovery = false;
    try {
      taste = profile == null ? Taste() : _readTaste(profile, available);
    } on FormatException {
      // 서버에는 쓰지 않고 다음 저장 전에 사용자가 복구할 항목을 확인한다.
      final old = profile?['avoid'];
      taste = Taste(
        avoid: old is List
            ? old.whereType<String>().where(available.contains).toSet()
            : {},
      );
      needsTasteRecovery = true;
    }
    _bookmarks = data[2];
    feedback = data[3];
    makes = data[4];
    notifyListeners();
    return catalog;
  }

  Future<List<Recipe>> recommendations(Taste selected) async =>
      selected.rank(await _repo.recipes());
  // 중복 요청을 막고 실패한 경우에도 다시 저장할 수 있도록 잠금을 해제한다.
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
    final row = await _repo.write(
      id == null ? 'preferences' : 'preferences/$id',
      next.toJson(),
      patch: id != null,
    );
    final saved = _readTaste(
      row,
      catalog.expand((r) => r.ingredients.keys).toSet(),
    );
    _profileId = row['id'];
    taste = saved;
    needsTasteRecovery = false;
  });
  // 서버가 성공을 반환한 다음에만 두 화면의 즐겨찾기를 바꾼다.
  Future<void> toggle(int id) => _write(() async {
    final existing = _bookmarks
        .where((row) => row['recipeId'] == id)
        .firstOrNull;
    if (existing == null) {
      _bookmarks.add(await _repo.write('favorites', {'recipeId': id}));
    } else {
      await _repo.remove('favorites', existing['id']);
      _bookmarks.remove(existing);
    }
  });
  Json _entry(int id) => {
    'recipeId': id,
    'created': DateTime.now().toUtc().toIso8601String(),
  };
  Future<void> record(int id) => _write(() async {
    makes.add(await _repo.write('makes', _entry(id)));
  });
  Future<void> removeEntry(int id, {required bool isMake}) => _write(() async {
    await _repo.remove(isMake ? 'makes' : 'feedback', id);
    (isMake ? makes : feedback).removeWhere((j) => j['id'] == id);
  });
  Future<void> addReview(
    int id,
    String rating,
    String memo, {
    int? editId,
  }) => _write(() async {
    final values = {'rating': rating, 'memo': memo.trim()};
    if (editId == null) {
      feedback.add(await _repo.write('feedback', {..._entry(id), ...values}));
    } else {
      final row = await _repo.write('feedback/$editId', values, patch: true);
      feedback[feedback.indexWhere((j) => j['id'] == editId)] = row;
    }
  });
  @override
  void dispose() {
    _repo.close();
    super.dispose();
  }
}
