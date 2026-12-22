import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'model.dart';
import 'data.dart';
import 'design.dart';
import 'home.dart';
import 'taste.dart';
import 'journal.dart';

void main() => runApp(const MixMatch());

class MixMatch extends StatelessWidget {
  const MixMatch({super.key, this.repository});
  final RecipeRepository? repository;
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (_) => MixMatchViewModel(repository ?? RecipeRepository()),
    child: MaterialApp(
      title: 'MixMatch',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ko'),
      supportedLocales: const [Locale('ko')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: theme(),
      home: const Shell(),
    ),
  );
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;
  late Future<List<Recipe>> loading = context.read<MixMatchViewModel>().load();
  void select(int i) => setState(() => tab = i);
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      bottom: false,
      child: FutureBuilder(
        future: loading,
        builder: (context, s) {
          if (s.connectionState != ConnectionState.done) return const Waiting();
          if (s.hasError) {
            return Failure(
              retry: () => setState(
                () => loading = context.read<MixMatchViewModel>().load(),
              ),
            );
          }
          final pages = [
            HomePage(onTaste: () => select(1)),
            TastePage(openJournal: () => select(2)),
            JournalPage(edit: () => select(1), explore: () => select(0)),
          ];
          return IndexedStack(index: tab, children: pages);
        },
      ),
    ),
    bottomNavigationBar: DecoratedBox(
      decoration: const BoxDecoration(
        color: paper,
        border: Border(top: BorderSide(color: edge)),
      ),
      child: SafeArea(
        top: false,
        child: Bound(
          width: 650,
          child: Row(
            children: [
              for (final (index, label, icon, active) in [
                (0, '탐색', Icons.explore_outlined, Icons.explore),
                (1, '취향 추천', Icons.tune, Icons.tune),
                (
                  2,
                  '내 기록',
                  Icons.bookmark_border_rounded,
                  Icons.bookmark_rounded,
                ),
              ])
                Expanded(
                  child: Semantics(
                    selected: tab == index,
                    button: true,
                    child: InkWell(
                      onTap: () => select(index),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              tab == index ? active : icon,
                              color: tab == index ? pine : muted,
                              size: 25,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              label,
                              style: font(
                                12,
                                tab == index ? 800 : 500,
                                tab == index ? pine : muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
