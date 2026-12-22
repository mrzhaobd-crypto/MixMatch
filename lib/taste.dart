import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'model.dart';
import 'data.dart';
import 'design.dart';
import 'detail.dart';

class TastePage extends StatefulWidget {
  const TastePage({super.key, required this.openJournal});
  final VoidCallback openJournal;
  @override
  State<TastePage> createState() => _TastePageState();
}

class _TastePageState extends State<TastePage> {
  final key = GlobalKey<FormState>();
  late Taste draft = context.read<MixMatchViewModel>().taste.copy();
  bool more = false;
  String? error;
  final scroll = ScrollController();
  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!key.currentState!.validate()) {
      scroll.jumpTo(scroll.position.maxScrollExtent);
      return;
    }
    setState(() => error = null);
    try {
      final vm = context.read<MixMatchViewModel>();
      await vm.saveTaste(draft);
      if (!mounted) return;
      final journal = await go<bool>(context, Results(vm.taste.copy()));
      if (mounted && journal == true) widget.openJournal();
    } catch (_) {
      if (mounted) {
        setState(() => error = '저장에 실패했어요. 입력은 유지됩니다. 연결 후 다시 시도해 주세요.');
      }
    }
  }

  Widget scale(String label, int v, ValueChanged<int> change) => Column(
    children: [
      Row(
        children: [
          Text(label, style: font(16, 750)),
          const Spacer(),
          Text('$v / 5', style: font(15, 800, pine)),
        ],
      ),
      Semantics(
        label: label,
        child: Slider(
          value: v.toDouble(),
          min: 1,
          max: 5,
          divisions: 4,
          semanticFormatterCallback: (n) => '$label ${n.toInt()}단계',
          onChanged: (n) => setState(() => change(n.toInt())),
        ),
      ),
    ],
  );
  Widget choice(
    String label,
    bool? value,
    String a,
    String b,
    ValueChanged<bool?> update,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: 12),
      Text(label, style: font(16, 750)),
      const SizedBox(height: 6),
      Wrap(
        spacing: 7,
        children: [
          for (final (k, v) in [(a, true), (b, false), ('상관없음', null)])
            ChipChoice(
              k,
              value == v,
              () => setState(() => update(v)),
              group: label,
            ),
        ],
      ),
    ],
  );
  Widget ingredients(
    String label,
    List<String> options,
    Set<String> picked,
    bool exclude,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: 15),
      Text(label, style: font(16, 750)),
      const SizedBox(height: 5),
      Wrap(
        spacing: 6,
        children: [
          for (final item in options)
            ChipChoice(
              item,
              picked.contains(item),
              () {
                setState(() {
                  if (!picked.add(item)) picked.remove(item);
                  if (draft.owned.isEmpty) draft.onlyOwned = false;
                });
                key.currentState?.validate();
              },
              exclude: exclude,
              group: label,
            ),
        ],
      ),
    ],
  );
  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MixMatchViewModel>();
    final items = {
      '민트',
      '라임',
      '자몽',
      '레몬',
      '진',
      '럼',
      '위스키',
      '보드카',
      '데킬라',
      ...vm.catalog.expand((r) => r.ingredients.keys),
    };
    final list = items
        .where(
          (i) =>
              more ||
              items.take(9).contains(i) ||
              draft.avoid.contains(i) ||
              draft.prefer.contains(i),
        )
        .toList();
    return Bound(
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              controller: scroll,
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 10),
              child: AbsorbPointer(
                absorbing: vm.saving,
                child: Form(
                  key: key,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text('취향 설정', style: font(27, 850)),
                          const Spacer(),
                          TextButton(
                            onPressed: () {
                              setState(() {
                                draft = Taste(
                                  light: null,
                                  fizz: null,
                                  sweet: 3,
                                  sour: 3,
                                  bitter: 3,
                                );
                                error = null;
                              });
                              key.currentState?.reset();
                            },
                            child: const Text('초기화'),
                          ),
                        ],
                      ),
                      Text(
                        '좋아하는 맛과 피하고 싶은 재료를 골라 주세요.',
                        style: font(14, 500, muted),
                      ),
                      const SizedBox(height: 20),
                      scale('단맛', draft.sweet, (v) => draft.sweet = v),
                      scale('신맛', draft.sour, (v) => draft.sour = v),
                      scale('쓴맛', draft.bitter, (v) => draft.bitter = v),
                      choice(
                        '질감',
                        draft.light,
                        '산뜻하게',
                        '진하게',
                        (v) => draft.light = v,
                      ),
                      choice(
                        '탄산',
                        draft.fizz,
                        '있음',
                        '없음',
                        (v) => draft.fizz = v,
                      ),
                      const SizedBox(height: 16),
                      const Divider(color: edge),
                      ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        shape: const Border(),
                        collapsedShape: const Border(),
                        title: Text(
                          '보유 재료 · ${draft.owned.length}',
                          style: font(16, 750),
                        ),
                        subtitle: Text(
                          draft.onlyOwned
                              ? '가진 재료로만 추천'
                              : '선택 사항 · 재료가 적게 부족한 순으로 동점 정렬',
                          style: font(13, 500, muted),
                        ),
                        children: [
                          ingredients(
                            '가지고 있는 재료',
                            items.toList(),
                            draft.owned,
                            false,
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('가진 재료로만 추천'),
                            value: draft.onlyOwned,
                            onChanged: draft.owned.isEmpty
                                ? null
                                : (v) => setState(() => draft.onlyOwned = v),
                          ),
                        ],
                      ),
                      TextButton.icon(
                        icon: const Icon(Icons.translate),
                        label: const Text('영문 재료명 확인'),
                        onPressed: () => showModalBottomSheet<void>(
                          context: context,
                          useSafeArea: true,
                          showDragHandle: true,
                          builder: (_) => const IngredientSheet(),
                        ),
                      ),
                      ingredients('선호 재료', list, draft.prefer, false),
                      ingredients('제외 재료', list, draft.avoid, true),
                      FormField<bool>(
                        validator: (_) => draft.valid
                            ? null
                            : '${draft.prefer.intersection(draft.avoid).join(", ")}을(를) 한쪽에서 빼 주세요.',
                        builder: (f) => f.hasError
                            ? Text(f.errorText!, style: font(14, 700, orange))
                            : const SizedBox.shrink(),
                      ),
                      TextButton.icon(
                        onPressed: () => setState(() => more = !more),
                        icon: Icon(
                          more ? Icons.expand_less : Icons.expand_more,
                        ),
                        label: Text(more ? '재료 접기' : '모든 재료 보기'),
                      ),
                      Text(
                        '제외 재료가 들어간 레시피는 추천하지 않아요.',
                        style: font(13, 500, muted),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 13),
            child: Column(
              children: [
                if (error != null) Text(error!, style: font(14, 650, orange)),
                Primary(
                  vm.saving ? '저장 중…' : '추천 보기',
                  vm.saving ? null : submit,
                  icon: Icons.auto_awesome_outlined,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class Results extends StatefulWidget {
  const Results(this.taste, {super.key});
  final Taste taste;
  @override
  State<Results> createState() => _ResultsState();
}

class _ResultsState extends State<Results> {
  Future<List<Recipe>> fetch() =>
      context.read<MixMatchViewModel>().recommendations(widget.taste);
  Future<List<Recipe>>? future;
  void edit() => Navigator.pop(context);
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('추천 결과'),
      actions: [TextButton(onPressed: edit, child: const Text('조건 수정'))],
    ),
    body: Bound(
      child: FutureBuilder(
        future: future ??= fetch(),
        builder: (context, s) {
          if (s.connectionState != ConnectionState.done) return const Waiting();
          if (s.hasError) {
            return Failure(
              error: s.error,
              retry: () => setState(() {
                future = null;
              }),
            );
          }
          final recipes = s.requireData;
          if (recipes.isEmpty) {
            return Message(
              icon: Icons.filter_alt_off_outlined,
              title: '조건에 맞는 칵테일이 없어요',
              body: '제외 재료나 보유 재료 조건을 바꿔 보세요.',
              action: '조건 다시 고르기',
              onTap: edit,
            );
          }
          final t = widget.taste;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
            children: [
              Text('내 취향에 가까운 순서예요', style: font(23, 800)),
              const SizedBox(height: 6),
              Text(
                [
                  '단맛 ${t.sweet}',
                  '신맛 ${t.sour}',
                  '쓴맛 ${t.bitter}',
                  if (t.onlyOwned) '보유 재료만',
                  if (t.light != null) t.light! ? '산뜻함' : '진함',
                  if (t.fizz != null) t.fizz! ? '탄산 있음' : '탄산 없음',
                  if (t.prefer.isNotEmpty) '${t.prefer.join(", ")} 선호',
                  if (t.avoid.isNotEmpty) '${t.avoid.join(", ")} 제외',
                ].join('  ·  '),
                style: font(14, 500, muted),
              ),
              const SizedBox(height: 22),
              for (final r in recipes.take(5)) result(r, t),
              Text(
                '조건에 가까운 최대 5잔을 보여 드려요. 풍미는 레시피에 따른 예상이에요.\n$credit',
                style: font(13, 450, muted),
              ),
            ],
          );
        },
      ),
    ),
  );
  Widget result(Recipe r, Taste t) {
    final tag = 'result-${r.id}', reason = t.explain(r);
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: edge),
          borderRadius: BorderRadius.circular(22),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () async {
            final journal = await go<bool>(
              context,
              Detail(r, tag, canOpenJournal: true),
            );
            if (mounted && journal == true) Navigator.pop(context, true);
          },
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    SizedBox.square(
                      dimension: 86,
                      child: Art(r, hero: tag, radius: 16),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(r.name, style: font(19, 800)),
                          Text(r.en, style: brand(16, muted)),
                        ],
                      ),
                    ),
                    SaveIcon(r),
                  ],
                ),
                const SizedBox(height: 12),
                Semantics(
                  label: '예상 풍미 ${r.tag}',
                  excludeSemantics: true,
                  child: Text('풍미   ${r.tag}', style: font(14, 700, pine)),
                ),
                const SizedBox(height: 6),
                if (t.owned.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Text(
                      t.missing(r).isEmpty
                          ? '재료가 모두 있어요'
                          : '더 필요한 재료 · ${t.missing(r).join(", ")}',
                      style: font(14, 650, pine),
                    ),
                  ),
                if (reason.match.isNotEmpty)
                  Text('잘 맞아요   ${reason.match}', style: font(14, 650, pine)),
                if (reason.difference.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Text(
                      '다른 점   ${reason.difference}',
                      style: font(14, 500, orange),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class IngredientSheet extends StatefulWidget {
  const IngredientSheet({super.key});
  @override
  State<IngredientSheet> createState() => _IngredientSheetState();
}

class _IngredientSheetState extends State<IngredientSheet> {
  late final vm = context.read<MixMatchViewModel>();
  Future<List<Json>>? lookup;
  @override
  Widget build(BuildContext context) => SafeArea(
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              Expanded(child: Text('영문 재료명', style: font(20, 800))),
              const CloseButton(),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Text(
            'TheCocktailDB 목록과 겹치는 재료만 표시해요. 한국어 이름은 앱의 분류 기준이에요.',
            style: font(14, 500, muted),
          ),
        ),
        Expanded(
          child: FutureBuilder(
            future: lookup ??= vm.glossary(),
            builder: (context, s) {
              if (s.connectionState != ConnectionState.done) {
                return const Waiting();
              }
              if (s.hasError) {
                return Center(
                  child: TextButton(
                    onPressed: () => setState(() {
                      lookup = null;
                    }),
                    child: const Text('재료 조회 실패 · 다시 시도'),
                  ),
                );
              }
              final rows = s.requireData;
              if (rows.isEmpty) {
                return const Center(child: Text('일치하는 재료가 없어요.'));
              }
              return ListView.builder(
                itemCount: rows.length,
                itemBuilder: (_, i) => ListTile(
                  title: Text(rows[i]['ko']),
                  subtitle: Text(rows[i]['en']),
                ),
              );
            },
          ),
        ),
      ],
    ),
  );
}
