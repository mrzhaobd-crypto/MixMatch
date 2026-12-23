import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data.dart';
import 'design.dart';
import 'model.dart';
import 'detail.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.onTaste});
  final VoidCallback onTaste;
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String category = '전체', query = '';
  bool search = false;
  final scroll = ScrollController();
  final controller = TextEditingController();
  Future<List<String>>? online;
  String? onlineQuery;
  void lookup() {
    if (query.trim().isNotEmpty) {
      setState(() {
        online = null;
        onlineQuery = query.trim();
      });
    }
  }

  @override
  void dispose() {
    scroll.dispose();
    controller.dispose();
    super.dispose();
  }

  void reset() {
    controller.clear();
    setState(() {
      online = null;
      onlineQuery = null;
      category = '전체';
      query = '';
      search = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MixMatchViewModel>();
    final recipes = vm.catalog;
    final categories = [
      '전체',
      '탄산',
      '새콤한',
      '달콤한',
      '쌉쌀한',
      '드라이한',
      ...recipes.map((r) => r.base).toSet(),
    ];
    final filtered = recipes
        .where(
          (r) =>
              r.contains(query) &&
              switch (category) {
                '전체' => true,
                '탄산' => r.fizz,
                '새콤한' => r.sour >= 4,
                '달콤한' => r.sweet >= 4,
                '쌉쌀한' => r.bitter >= 4,
                '드라이한' => r.sweet <= 2,
                _ => r.base == category,
              },
        )
        .toList();
    final feature = !search && category == '전체' && filtered.isNotEmpty;
    return Bound(
      width: 960,
      child: LayoutBuilder(
        builder: (context, box) {
          final columns =
              box.maxWidth >= 730 &&
                  MediaQuery.textScalerOf(context).scale(16) < 21
              ? 2
              : 1;
          return ListView(
            controller: scroll,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.only(bottom: 26),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: vm.photos ? '일러스트로 보기' : '실제 사진으로 보기',
                      icon: Icon(
                        vm.photos
                            ? Icons.palette_outlined
                            : Icons.photo_outlined,
                      ),
                      onPressed: vm.switchPhotos,
                    ),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('MixMatch', style: brand(30, ink)),
                      ),
                    ),
                    IconButton(
                      tooltip: search ? '검색 닫기' : '검색',
                      icon: Icon(
                        search ? Icons.close_rounded : Icons.search_rounded,
                        size: 26,
                      ),
                      onPressed: () =>
                          search ? reset() : setState(() => search = true),
                    ),
                  ],
                ),
              ),
              if (search)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
                  child: TextField(
                    autofocus: true,
                    controller: controller,
                    maxLength: 55,
                    textInputAction: TextInputAction.done,
                    onChanged: (s) => setState(() {
                      query = s;
                      online = null;
                      onlineQuery = null;
                    }),
                    decoration: const InputDecoration(
                      counterText: '',
                      prefixIcon: Icon(Icons.search),
                      hintText: '이름이나 재료를 검색하세요',
                    ),
                  ),
                )
              else ...[
                if (feature) FeaturedDrink(filtered.first),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
                  child: FilledButton(
                    onPressed: widget.onTaste,
                    child: Row(
                      children: [
                        const SizedBox(width: 4),
                        const Icon(Icons.tune_rounded, size: 21),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text('취향으로 찾기', style: font(16, 750, night)),
                        ),
                        const Icon(Icons.arrow_forward_rounded, size: 22),
                        const SizedBox(width: 4),
                      ],
                    ),
                  ),
                ),
              ],
              if (search && query.trim().isNotEmpty) ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                    ),
                    onPressed: lookup,
                    icon: const Icon(Icons.travel_explore),
                    label: const Text('TheCocktailDB에서 영문명 검색'),
                  ),
                ),
                if (onlineQuery != null)
                  FutureBuilder(
                    future: online ??= context.read<MixMatchViewModel>().search(
                      onlineQuery!,
                    ),
                    builder: (context, s) {
                      if (s.connectionState != ConnectionState.done) {
                        return const LinearProgressIndicator();
                      }
                      if (s.hasError) {
                        return TextButton(
                          onPressed: lookup,
                          child: const Text('온라인 검색 실패 · 다시 시도'),
                        );
                      }
                      final matches = recipes
                          .where((r) => s.requireData.contains(r.drinkId))
                          .toList();
                      if (matches.isEmpty) {
                        return const Text('온라인 검색과 일치하는 선정 레시피가 없어요.');
                      }
                      return Wrap(
                        spacing: 6,
                        children: [
                          for (final r in matches)
                            ActionChip(
                              label: Text(r.en),
                              onPressed: () =>
                                  go(context, Detail(r, 'external-${r.id}')),
                            ),
                        ],
                      );
                    },
                  ),
              ],
              if (search)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
                  child: Text(
                    '검색 결과  ${filtered.length}',
                    style: font(19, 750),
                  ),
                ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  children: [
                    for (final item in categories)
                      Padding(
                        padding: const EdgeInsets.only(right: 18),
                        child: Semantics(
                          button: true,
                          selected: category == item,
                          child: InkWell(
                            onTap: () {
                              scroll.jumpTo(0);
                              setState(() => category = item);
                            },
                            child: Container(
                              alignment: Alignment.center,
                              constraints: const BoxConstraints(
                                minHeight: 48,
                                minWidth: 44,
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                border: Border(
                                  bottom: BorderSide(
                                    color: category == item
                                        ? gold
                                        : Colors.transparent,
                                    width: 2,
                                  ),
                                ),
                              ),
                              child: Text(
                                item == '전체' ? '전체  ${recipes.length}' : item,
                                style: font(
                                  15,
                                  category == item ? 750 : 520,
                                  category == item ? gold : muted,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const Divider(height: 1),
              if (filtered.isEmpty)
                Message(
                  icon: Icons.search_off,
                  title: '검색 결과가 없어요',
                  body: '이름이나 재료, 분류를 바꿔 보세요.',
                  action: '전체 보기',
                  onTap: reset,
                )
              else
                // Each row is a separate lazy ListView child, including on tablets.
                for (int i = feature ? 1 : 0; i < filtered.length; i += columns)
                  Padding(
                    key: ValueKey('row-${filtered[i].id}'),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        Expanded(child: RecipeCard(filtered[i], 'home')),
                        if (columns == 2) ...[
                          const SizedBox(width: 28),
                          Expanded(
                            child: i + 1 < filtered.length
                                ? RecipeCard(filtered[i + 1], 'home')
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ],
                    ),
                  ),
              const SizedBox(height: 18),
              Text(
                credit,
                style: font(12, 450, muted),
                textAlign: TextAlign.center,
              ),
            ],
          );
        },
      ),
    );
  }
}

// 첫 레시피를 사진으로 강조하되 목록 순서와 필터 결과는 그대로 유지한다.
class FeaturedDrink extends StatelessWidget {
  const FeaturedDrink(this.r, {super.key});
  final Recipe r;
  @override
  Widget build(BuildContext context) {
    final tag = 'home-${r.id}';
    return LayoutBuilder(
      builder: (context, box) {
        final h = (box.maxWidth * .78).clamp(250.0, 370.0);
        final w = box.maxWidth;
        return Material(
          color: const Color(0xff10100f),
          child: InkWell(
            onTap: () => go(context, Detail(r, tag)),
            child: Stack(
              children: [
                Positioned.fill(
                  child: Align(
                    alignment: w > 620
                        ? const Alignment(.65, 0)
                        : Alignment.centerRight,
                    child: ShaderMask(
                      blendMode: BlendMode.dstIn,
                      shaderCallback: (b) => const LinearGradient(
                        colors: [
                          Colors.transparent,
                          Color(0x22000000),
                          Colors.black,
                        ],
                        stops: [0, .22, .52],
                      ).createShader(b),
                      child: SizedBox(
                        width: w > 620 ? h * 1.2 : w * .75,
                        height: double.infinity,
                        child: Art(r, hero: tag, radius: 0, spotlight: true),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: .52),
                        ],
                        stops: const [.56, 1],
                      ),
                    ),
                  ),
                ),
                ConstrainedBox(
                  constraints: BoxConstraints(minHeight: h),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      w > 620 ? 52 : 22,
                      44,
                      w * .48,
                      24,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(r.en, style: brand(42, ink)),
                        ),
                        Text(r.name, style: font(22, 730)),
                        const SizedBox(height: 8),
                        Text(
                          r.ingredients.keys.take(3).join(' · '),
                          style: font(14, 510, ink),
                        ),
                        const SizedBox(height: 22),
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 9,
                          children: [
                            Text('레시피 보기', style: font(15, 720, gold)),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              color: gold,
                              size: 19,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(right: 12, top: 10, child: SaveIcon(r)),
              ],
            ),
          ),
        );
      },
    );
  }
}

class RecipeGrid extends StatelessWidget {
  const RecipeGrid(this.recipes, this.source, {super.key});
  final List<Recipe> recipes;
  final String source;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final two =
          box.maxWidth >= 690 &&
          MediaQuery.textScalerOf(context).scale(16) < 21;
      return Wrap(
        spacing: 28,
        children: [
          for (final r in recipes)
            SizedBox(
              width: two ? (box.maxWidth - 28) / 2 : box.maxWidth,
              child: RecipeCard(r, source),
            ),
        ],
      );
    },
  );
}

class RecipeCard extends StatelessWidget {
  const RecipeCard(this.r, this.source, {super.key});
  final Recipe r;
  final String source;
  @override
  Widget build(BuildContext context) {
    final tag = '$source-${r.id}';
    return InkWell(
      onTap: () => go(context, Detail(r, tag)),
      child: Container(
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: edge)),
        ),
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            SizedBox.square(
              dimension: 66,
              child: Art(r, hero: tag, radius: 33),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(r.name, style: font(17, 720)),
                  const SizedBox(height: 5),
                  Text('${r.base} · ${r.tag}', style: font(14, 480, muted)),
                ],
              ),
            ),
            SaveIcon(r),
          ],
        ),
      ),
    );
  }
}
