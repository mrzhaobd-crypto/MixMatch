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
    return Bound(
      width: 1050,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text('MixMatch', style: brand(34)),
                ),
              ),
              IconButton(
                tooltip: vm.photos ? '일러스트로 보기' : '실제 사진으로 보기',
                icon: Icon(
                  vm.photos ? Icons.palette_outlined : Icons.photo_outlined,
                  color: pine,
                ),
                onPressed: vm.switchPhotos,
              ),
              IconButton(
                tooltip: search ? '검색 닫기' : '검색',
                onPressed: () =>
                    search ? reset() : setState(() => search = true),
                icon: Icon(
                  search ? Icons.close_rounded : Icons.search_rounded,
                  size: 28,
                  color: pine,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (search)
            TextField(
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
            )
          else
            BannerArt(onTap: widget.onTaste),
          if (search && query.trim().isNotEmpty) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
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
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              vm.photos
                  ? '사진 · TheCocktailDB   /   AI 생성 삽화·설명'
                  : 'AI 생성 삽화·설명',
              style: font(12, 450, muted),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Flexible(
                child: Text(
                  search ? '검색 결과' : '칵테일 둘러보기',
                  style: font(21, 800),
                ),
              ),
              const SizedBox(width: 8),
              Text('${filtered.length}', style: font(16, 650, muted)),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final item in categories)
                  Padding(
                    padding: const EdgeInsets.only(right: 7),
                    child: ChipChoice(
                      item,
                      category == item,
                      () => setState(() => category = item),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            Message(
              icon: Icons.search_off,
              title: '검색 결과가 없어요',
              body: '이름이나 재료, 분류를 바꿔 보세요.',
              action: '전체 보기',
              onTap: reset,
            )
          else
            RecipeGrid(filtered, 'home'),
          const SizedBox(height: 18),
          Text(
            credit,
            style: font(12, 450, muted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class BannerArt extends StatelessWidget {
  const BannerArt({super.key, required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final wide = box.maxWidth >= 600;
      final small = box.maxWidth < 340;
      return Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: pine,
          borderRadius: BorderRadius.circular(26),
        ),
        child: Stack(
          alignment: Alignment.centerLeft,
          children: [
            Positioned(
              right: wide ? 22 : -12,
              top: 0,
              bottom: 0,
              width: wide ? box.maxWidth * .44 : box.maxWidth * .514,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (wide)
                    Transform.translate(
                      offset: const Offset(-80, 5),
                      child: Transform.rotate(
                        angle: -.18,
                        child: Image.asset('assets/art/2.png', height: 205),
                      ),
                    ),
                  Transform.translate(
                    offset: Offset(wide ? 55 : 0, 0),
                    child: Image.asset(
                      'assets/art/hero.png',
                      fit: BoxFit.contain,
                      height: wide ? 256 : 207,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                vertical: wide ? 32 : 23,
                horizontal: wide
                    ? 38
                    : small
                    ? 16
                    : 21,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Taste Finder',
                    style: brand(wide ? 24 : 18, const Color(0xffffc493)),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    '오늘은 어떤 맛이\n끌리세요?',
                    style: font(
                      wide
                          ? 34
                          : small
                          ? 21
                          : 25,
                      800,
                      paper,
                    ).copyWith(height: 1.24, letterSpacing: -.9),
                  ),
                  const SizedBox(height: 21),
                  FilledButton.icon(
                    onPressed: onTap,
                    iconAlignment: IconAlignment.end,
                    icon: const Icon(Icons.arrow_forward_rounded, size: 17),
                    label: Text('취향으로 찾기', style: font(14, 800, pine)),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xffffdfaf),
                      foregroundColor: pine,
                      shape: const StadiumBorder(),
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}

class RecipeGrid extends StatelessWidget {
  const RecipeGrid(this.recipes, this.source, {super.key});
  final List<Recipe> recipes;
  final String source;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final count = box.maxWidth > 830
          ? 4
          : box.maxWidth > 555
          ? 3
          : box.maxWidth >= 270
          ? 2
          : 1;
      return Wrap(
        spacing: 14,
        runSpacing: 22,
        children: [
          for (final r in recipes)
            SizedBox(
              width: (box.maxWidth - (count - 1) * 14) / count,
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
      borderRadius: BorderRadius.circular(22),
      onTap: () => go(context, Detail(r, tag)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 1.09,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Art(r, hero: tag),
                Positioned(top: 0, right: 0, child: SaveIcon(r)),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(r.name, style: font(17, 800)),
          const SizedBox(height: 3),
          Text('${r.base}  ·  ${r.tag}', style: font(13, 500, muted)),
        ],
      ),
    );
  }
}
