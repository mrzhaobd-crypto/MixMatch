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
  bool saving = false;
  bool photos = true;
  void switchPhotos() {
    photos = !photos;
    notifyListeners();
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
    _profileId = row['id'];
    taste = Taste.from(row);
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
