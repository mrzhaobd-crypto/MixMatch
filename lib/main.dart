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
      builder: (_, child) => _MotionSettings(child: child!),
      debugShowCheckedModeBanner: false,
      locale: const Locale('ko'),
      supportedLocales: const [Locale('ko')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: theme(),
      home: const Shell(),
    ),
  );
}

// iOS의 동작 줄이기는 Android의 disableAnimations와 별도로 전달된다.
class _MotionSettings extends StatefulWidget {
  const _MotionSettings({required this.child});
  final Widget child;

  @override
  State<_MotionSettings> createState() => _MotionSettingsState();
}

class _MotionSettingsState extends State<_MotionSettings>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAccessibilityFeatures() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final data = MediaQuery.of(context);
    final iosReduce = WidgetsBinding
        .instance
        .platformDispatcher
        .accessibilityFeatures
        .reduceMotion;
    return MediaQuery(
      data: data.copyWith(
        disableAnimations: data.disableAnimations || iosReduce,
      ),
      child: widget.child,
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;
  int tabRevision = 0;
  Future<List<Recipe>>? loading;
  void select(int i) {
    if (tab == i) return;
    setState(() {
      tab = i;
      tabRevision++;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      bottom: false,
      child: FutureBuilder(
        future: loading ??= context.read<MixMatchViewModel>().load(),
        builder: (context, s) {
          if (s.connectionState != ConnectionState.done) return const Waiting();
          if (s.hasError) {
            return Failure(
              error: s.error,
              retry: () => setState(() {
                loading = null;
              }),
            );
          }
          if (s.requireData.isEmpty) {
            return Message(
              icon: Icons.local_bar_outlined,
              title: '아직 등록된 레시피가 없어요',
              body: '레시피가 추가되면 다시 불러와 주세요.',
              action: '다시 불러오기',
              onTap: () => setState(() {
                loading = null;
              }),
            );
          }
          final pages = [
            HomePage(onTaste: () => select(1)),
            TastePage(
              openJournal: () => select(2),
              tabRevision: () => tabRevision,
            ),
            JournalPage(edit: () => select(1), explore: () => select(0)),
          ];
          return IndexedStack(index: tab, children: pages);
        },
      ),
    ),
    bottomNavigationBar: DecoratedBox(
      decoration: const BoxDecoration(
        color: night,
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
                              color: tab == index ? gold : muted,
                              size: 25,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              label,
                              style: font(
                                12,
                                tab == index ? 800 : 500,
                                tab == index ? gold : muted,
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
