typedef Json = Map<String, dynamic>;

class Recipe {
  Recipe(Json row)
    : id = row['id'],
      name = row['name'],
      drinkId = row['drinkId'],
      source = row['source'],
      reviewed = row['reviewed'],
      hasPhoto = row['photo'] != null,
      bitter = row['bitter'],
      en = row['en'],
      base = row['base'],
      sweet = row['sweet'],
      sour = row['sour'],
      light = row['light'],
      fizz = row['fizz'],
      note = row['note'],
      ingredients = Map<String, String>.from(row['ingredients']),
      steps = List<String>.from(row['steps']);
  final int id, sweet, sour, bitter;
  final String drinkId, source, reviewed;
  final bool hasPhoto;
  final String name, en, base, note;
  final bool light, fizz;
  final Map<String, String> ingredients;
  final List<String> steps;
  String get tag => [
    if (bitter >= 4)
      '쌉쌀한'
    else if (sweet >= 4)
      '달콤한'
    else if (sour >= 4)
      '새콤한'
    else if (sweet <= 2)
      '드라이한'
    else
      '부드러운',
    if (fizz) '탄산' else if (light) '산뜻한' else '진한',
  ].join(' · ');
  String get art => 'assets/art/$id.png';
  bool contains(String query) => [name, en, base, ...ingredients.keys].any(
    (s) => s
        .toLowerCase()
        .replaceAll(' ', '')
        .contains(query.toLowerCase().replaceAll(' ', '')),
  );
}

class Taste {
  Taste({
    this.sweet = 2,
    this.sour = 4,
    this.bitter = 2,
    this.onlyOwned = false,
    Set<String>? owned,
    this.light = true,
    this.fizz = true,
    Set<String>? prefer,
    Set<String>? avoid,
  }) : owned = owned ?? {},
       prefer = prefer ?? {},
       avoid = avoid ?? {};
  int sweet, sour, bitter;
  bool onlyOwned;
  bool? light, fizz;
  final Set<String> prefer, avoid, owned;
  factory Taste.from(Json j) => Taste(
    sweet: j['sweet'],
    sour: j['sour'],
    bitter: j['bitter'] ?? 2,
    owned: Set.from(j['owned'] ?? []),
    onlyOwned: j['onlyOwned'] ?? false,
    light: j['light'],
    fizz: j['fizz'],
    prefer: Set.from(j['prefer']),
    avoid: Set.from(j['avoid']),
  );
  Json toJson() => {
    'sweet': sweet,
    'sour': sour,
    'bitter': bitter,
    'owned': owned.toList(),
    'onlyOwned': onlyOwned,
    'light': light,
    'fizz': fizz,
    'prefer': prefer.toList(),
    'avoid': avoid.toList(),
  };
  Taste copy() => Taste.from(toJson());
  bool get valid =>
      sweet >= 1 &&
      sweet <= 5 &&
      sour >= 1 &&
      sour <= 5 &&
      bitter >= 1 &&
      bitter <= 5 &&
      (!onlyOwned || owned.isNotEmpty) &&
      prefer.intersection(avoid).isEmpty;
  int distance(Recipe r) =>
      (r.sweet - sweet).abs() +
      (r.sour - sour).abs() +
      (r.bitter - bitter).abs() +
      (light != null && light != r.light ? 1 : 0) +
      (fizz != null && fizz != r.fizz ? 1 : 0);
  List<String> missing(Recipe r) =>
      r.ingredients.keys.where((i) => !owned.contains(i)).toList();
  int liked(Recipe r) => r.ingredients.keys.where(prefer.contains).length;
  // 제외 재료를 먼저 걸러 낸다. 취향 거리 동점일 때만 선호·보유 재료로 비교한다.
  List<Recipe> rank(Iterable<Recipe> all) {
    if (!valid) throw ArgumentError('선호 재료와 제외 재료를 확인해 주세요.');
    return all
        .where(
          (r) =>
              !r.ingredients.keys.any(avoid.contains) &&
              (!onlyOwned || missing(r).isEmpty),
        )
        .toList()
      ..sort((a, b) {
        final d = distance(a).compareTo(distance(b));
        if (d != 0) return d;
        final p = liked(b).compareTo(liked(a));
        if (p != 0) return p;
        if (owned.isNotEmpty) {
          final m = missing(a).length.compareTo(missing(b).length);
          if (m != 0) return m;
        }
        return a.id.compareTo(b.id);
      });
  }

  ({String match, String difference}) explain(Recipe r) {
    final yes = <String>[], no = <String>[];
    void scale(String key, int diff) {
      if (diff == 0) {
        yes.add('$key 일치');
      } else {
        no.add('$key ${diff.abs()}단계 ${diff > 0 ? "높음" : "낮음"}');
      }
    }

    if (r.sweet == sweet && r.sour == sour) {
      yes.add(r.bitter == bitter ? '단맛·신맛·쓴맛 일치' : '단맛·신맛 일치');
    } else {
      scale('단맛', r.sweet - sweet);
      scale('신맛', r.sour - sour);
    }
    if (r.sweet != sweet || r.sour != sour || r.bitter != bitter) {
      scale('쓴맛', r.bitter - bitter);
    }
    if (light != null) {
      (r.light == light ? yes : no).add(r.light ? '산뜻한 질감' : '진한 질감');
    }
    if (fizz != null) {
      (r.fizz == fizz ? yes : no).add(r.fizz ? '탄산 있음' : '탄산 없음');
    }
    for (final i in prefer.where(r.ingredients.containsKey)) {
      yes.add('$i 포함');
    }
    if (prefer.isNotEmpty && liked(r) == 0) no.add('선호 재료 없음');
    return (match: yes.join(' · '), difference: no.join(' · '));
  }
}
