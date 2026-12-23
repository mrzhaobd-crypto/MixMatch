import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'model.dart';
import 'data.dart';
import 'design.dart';
import 'detail.dart';

class TastePage extends StatefulWidget {
  const TastePage({
    super.key,
    required this.openJournal,
    required this.tabRevision,
  });
  final ValueGetter<int> tabRevision;
  final VoidCallback openJournal;
  @override
  State<TastePage> createState() => _TastePageState();
}

class _TastePageState extends State<TastePage> {
  final key = GlobalKey<FormState>();
  late Taste draft = context.read<MixMatchViewModel>().taste.copy();
  bool more = false;
  bool reviewingDefaults = false;
  final filters = <String, String>{};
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
      // IndexedStack은 탭을 떠나도 mounted 상태다. 저장만 완료하고 이전 화면을 열지 않는다.
      final visit = widget.tabRevision();
      await vm.saveTaste(draft);
      if (!mounted ||
          visit != widget.tabRevision() ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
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
          Text('$v / 5', style: font(15, 800, gold)),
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
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: LayoutBuilder(
      builder: (context, box) {
        final title = Text(label, style: font(15, 680));
        final options = DecoratedBox(
          decoration: BoxDecoration(
            color: panel,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Row(
            children: [
              for (final (k, v) in [(a, true), (b, false), ('상관없음', null)])
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: v == value,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => setState(() => update(v)),
                      child: Container(
                        alignment: Alignment.center,
                        constraints: const BoxConstraints(minHeight: 46),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 3,
                          vertical: 7,
                        ),
                        decoration: v != value
                            ? null
                            : BoxDecoration(
                                color: gold.withValues(alpha: .13),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: gold),
                              ),
                        child: Text(
                          k,
                          textAlign: TextAlign.center,
                          semanticsLabel: '$label, $k',
                          style: font(
                            14,
                            v == value ? 720 : 500,
                            v == value ? gold : muted,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
        if (box.maxWidth < MediaQuery.textScalerOf(context).scale(295)) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [title, const SizedBox(height: 6), options],
          );
        }
        return Row(
          children: [
            SizedBox(width: 65, child: title),
            Expanded(child: options),
          ],
        );
      },
    ),
  );

  // 이름이 비슷해도 별개의 재료다. 사용자가 직접 고른 항목만 제외한다.
  static const related = {
    '민트': ['민트리큐르'],
    '커피': ['커피리큐르', '에스프레소'],
    '체리': ['체리브랜디'],
    '올리브': ['올리브절임물'],
    '레몬': ['레몬라임소다'],
    '라임': ['레몬라임소다'],
    '꿀': ['꿀시럽'],
  };

  void toggleIngredient(Set<String> picked, String item) {
    setState(() {
      if (!picked.add(item)) picked.remove(item);
      if (draft.owned.isEmpty) draft.onlyOwned = false;
    });
    key.currentState?.validate();
  }

  Widget group(
    String title,
    List<String> options,
    Set<String> selected,
    bool exclude, {
    Set<String> available = const {},
  }) {
    final suggestions = exclude
        ? selected
              .expand((v) => related[v] ?? const <String>[])
              .where(available.contains)
              .toSet()
              .difference(selected)
        : <String>{};
    return ExpansionTile(
      expansionAnimationStyle: motionStyle(context),
      tilePadding: EdgeInsets.zero,
      shape: const Border(),
      collapsedShape: const Border(),
      title: Row(
        children: [
          Flexible(child: Text(title, style: font(16, 680))),
          const Spacer(),
          Flexible(
            child: Text(
              selected.isEmpty ? '선택 안 함' : selected.join(' · '),
              style: font(
                14,
                600,
                selected.isEmpty
                    ? muted
                    : exclude
                    ? coral
                    : gold,
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (exclude)
          Text('선택한 이름과 같은 재료만 추천에서 제외해요.', style: font(13, 500, muted)),
        if (suggestions.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text('관련 재료도 제외할까요?', style: font(14, 650, gold)),
          Wrap(
            spacing: 6,
            children: [
              for (final item in suggestions)
                ActionChip(
                  label: Text('$item도 제외'),
                  avatar: const Icon(Icons.add, size: 16),
                  onPressed: () => toggleIngredient(selected, item),
                ),
            ],
          ),
        ],
        ingredients(title, options, selected, exclude),
        TextButton.icon(
          onPressed: () => setState(() => more = !more),
          icon: Icon(more ? Icons.expand_less : Icons.expand_more),
          label: Text(more ? '재료 접기' : '모든 재료 보기'),
        ),
      ],
    );
  }

  Widget ingredients(
    String label,
    List<String> options,
    Set<String> picked,
    bool exclude,
  ) {
    final query = filters[label] ?? '';
    final searchable = options.length > 20;
    final visible = searchable
        ? options.where((v) => v.contains(query))
        : options;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 15),
        if (label == '가지고 있는 재료') Text(label, style: font(16, 750)),
        if (searchable)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: TextFormField(
              key: ValueKey(label),
              initialValue: query,
              onChanged: (value) =>
                  setState(() => filters[label] = value.trim()),
              decoration: InputDecoration(
                hintText: '$label 검색',
                prefixIcon: const Icon(Icons.search),
              ),
            ),
          ),
        if (visible.isEmpty) const Text('일치하는 재료가 없어요.'),
        Wrap(
          spacing: 6,
          children: [
            for (final item in visible)
              ChipChoice(
                item,
                picked.contains(item),
                () => toggleIngredient(picked, item),
                exclude: exclude,
                group: label,
              ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MixMatchViewModel>();
    if (vm.needsTasteRecovery && !reviewingDefaults) {
      return Message(
        icon: Icons.tune_rounded,
        title: '저장된 취향을 확인할 수 없어요',
        body: '확인 가능한 제외 재료는 유지합니다. 나머지는 기본값으로 열고, 재료를 확인한 뒤 추천 보기를 누르면 저장됩니다.',
        action: '기본값으로 다시 설정',
        onTap: () => setState(() => reviewingDefaults = true),
      );
    }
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
              padding: const EdgeInsets.fromLTRB(21, 12, 21, 14),
              child: AbsorbPointer(
                absorbing: vm.saving,
                child: Form(
                  key: key,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text('취향 설정', style: font(26, 780))),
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
                      const SizedBox(height: 15),
                      Row(
                        children: [
                          Expanded(child: Text('맛의 강도', style: font(17, 730))),
                          Text('1 약하게  ·  5 강하게', style: font(13, 500, muted)),
                        ],
                      ),
                      const SizedBox(height: 14),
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
                      const Divider(color: edge),
                      group('제외 재료', list, draft.avoid, true, available: items),
                      group('선호 재료', list, draft.prefer, false),
                      ExpansionTile(
                        expansionAnimationStyle: motionStyle(context),
                        tilePadding: EdgeInsets.zero,
                        shape: const Border(),
                        collapsedShape: const Border(),
                        title: Text(
                          '보유 재료 · ${draft.owned.length}',
                          style: font(16, 750),
                        ),
                        subtitle: draft.onlyOwned
                            ? Text('가진 재료로만 추천 중', style: font(13, 550, gold))
                            : null,
                        children: [
                          Text(
                            '재료가 적게 부족한 순으로 동점 정렬',
                            style: font(13, 500, muted),
                          ),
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
                          sheetAnimationStyle: motionStyle(context),
                          useSafeArea: true,
                          showDragHandle: true,
                          builder: (_) => const IngredientSheet(),
                        ),
                      ),
                      FormField<bool>(
                        validator: (_) => draft.valid
                            ? null
                            : '${draft.prefer.intersection(draft.avoid).join(", ")}을(를) 한쪽에서 빼 주세요.',
                        builder: (f) => f.hasError
                            ? Text(f.errorText!, style: font(14, 700, coral))
                            : const SizedBox.shrink(),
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
                if (error != null) Text(error!, style: font(14, 650, coral)),
                Primary(
                  vm.saving ? '저장 중…' : '추천 보기',
                  vm.saving ? null : submit,
                  icon: Icons.arrow_forward_rounded,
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
              Text('취향에 가까운 ${recipes.take(5).length}잔', style: font(21, 780)),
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
              const SizedBox(height: 16),
              const Divider(height: 1),
              for (final r in recipes.take(5)) result(r, t),
              const SizedBox(height: 16),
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
    final missing = t.missing(r);
    final thumbnail = SizedBox.square(
      dimension: 82,
      child: Art(r, hero: tag, radius: 9),
    );
    final heading = Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(r.name, style: font(18, 760)),
              Text('${r.en}  ·  ${r.base}', style: font(13, 500, muted)),
            ],
          ),
        ),
        SaveIcon(r),
      ],
    );
    final values = FlavorScale(r, target: t);
    return InkWell(
      onTap: () async {
        final journal = await go<bool>(
          context,
          Detail(r, tag, canOpenJournal: true),
        );
        if (mounted && journal == true) Navigator.pop(context, true);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 17),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: edge)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LayoutBuilder(
              builder: (context, box) {
                final narrow =
                    box.maxWidth < MediaQuery.textScalerOf(context).scale(305);
                return Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        thumbnail,
                        const SizedBox(width: 15),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              heading,
                              if (!narrow) ...[
                                const SizedBox(height: 9),
                                values,
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (narrow) ...[const SizedBox(height: 12), values],
                  ],
                );
              },
            ),
            const SizedBox(height: 12),
            if (reason.difference.isNotEmpty)
              _line(
                Icons.compare_arrows_rounded,
                '다른 점   ${reason.difference}',
                coral,
              ),
            if (reason.match.isNotEmpty)
              _line(Icons.check_circle_outline_rounded, reason.match, gold),
            if (t.owned.isNotEmpty)
              _line(
                Icons.kitchen_outlined,
                missing.isEmpty
                    ? '재료가 모두 있어요'
                    : '더 필요한 재료 · ${missing.join(", ")}',
                ink,
              ),
            Text(
              '풍미   ${r.tag}',
              semanticsLabel: '예상 풍미 ${r.tag}',
              style: font(13, 500, muted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _line(IconData icon, String text, Color color) => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 16, color: color),
        ),
        const SizedBox(width: 7),
        Expanded(child: Text(text, style: font(14, 580, color))),
      ],
    ),
  );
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
