import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'design.dart';
import 'data.dart';
import 'home.dart';
import 'detail.dart';

class JournalPage extends StatefulWidget {
  const JournalPage({super.key, required this.edit, required this.explore});
  final VoidCallback edit, explore;
  @override
  State<JournalPage> createState() => _JournalPageState();
}

class _JournalPageState extends State<JournalPage> {
  int tab = 0;
  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MixMatchViewModel>(), t = vm.taste;
    final byId = {for (final r in vm.catalog) r.id: r};
    final saved = [
      for (final id in vm.favorites.toList().reversed)
        if (byId[id] != null) byId[id]!,
    ];
    return Bound(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
        children: [
          Row(
            children: [
              Expanded(child: Text('내 기록', style: font(27, 800))),
              IconButton(
                tooltip: '디자인 실험',
                onPressed: () => go(context, const Ethics()),
                icon: const Icon(Icons.science_outlined),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Material(
            color: panel,
            borderRadius: BorderRadius.circular(10),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                vertical: 9,
                horizontal: 18,
              ),
              title: Text('내 취향 수정', style: font(17, 750, gold)),
              subtitle: Text(
                vm.needsTasteRecovery
                    ? '저장된 취향을 다시 확인해 주세요.'
                    : [
                        '단맛 ${t.sweet}',
                        '신맛 ${t.sour}',
                        '쓴맛 ${t.bitter}',
                        if (t.owned.isNotEmpty) '보유 ${t.owned.length}개',
                        if (t.light != null) t.light! ? '산뜻함' : '진함',
                        if (t.fizz != null) t.fizz! ? '탄산 있음' : '탄산 없음',
                        if (t.prefer.isNotEmpty) '${t.prefer.join(", ")} 선호',
                        if (t.avoid.isNotEmpty) '${t.avoid.join(", ")} 제외',
                      ].join(' · '),
                style: font(14, 500),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: widget.edit,
            ),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 6,
            children: [
              for (final (i, name) in [
                '저장한 레시피 ${saved.length}',
                '평가 ${vm.feedback.length}',
                '제작 ${vm.makes.length}',
              ].indexed)
                ChipChoice(name, tab == i, () => setState(() => tab = i)),
            ],
          ),
          const SizedBox(height: 16),
          if ([saved.length, vm.feedback.length, vm.makes.length][tab] == 0)
            Message(
              icon: [
                Icons.bookmarks_outlined,
                Icons.rate_review_outlined,
                Icons.local_bar,
              ][tab],
              title: ['아직 저장한 레시피가 없어요', '아직 평가가 없어요', '아직 만든 기록이 없어요'][tab],
              body: [
                '마음에 드는 레시피의 책갈피를 눌러 보세요.',
                '레시피에서 평가를 작성해 보세요.',
                '레시피에서 제작 기록 추가를 눌러 보세요.',
              ][tab],
              action: '칵테일 둘러보기',
              onTap: widget.explore,
            )
          else if (tab == 0)
            RecipeGrid(saved, 'saved')
          else
            for (final j in (tab == 1 ? vm.feedback : vm.makes).reversed)
              if (byId[j['recipeId']] case final r?)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Material(
                    color: panel,
                    borderRadius: BorderRadius.circular(10),
                    child: ListTile(
                      onTap: () =>
                          go(context, Detail(r, 'item-$tab-${j["id"]}')),
                      contentPadding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
                      leading: SizedBox.square(
                        dimension: 56,
                        child: Art(r, hero: 'item-$tab-${j["id"]}', radius: 13),
                      ),
                      title: Text(
                        tab == 1 ? '${r.name} · ${j["rating"]}' : r.name,
                        style: font(16, 750),
                      ),
                      subtitle: Text(
                        [
                          if ((j['memo'] ?? '').isNotEmpty) j['memo'],
                          if (j['created'] != null)
                            DateTime.parse(j['created'])
                                .toLocal()
                                .toString()
                                .substring(0, 16),
                        ].join('\n'),
                        style: font(14, 500, muted),
                      ),
                      trailing: PopupMenuButton<String>(
                        enabled: !vm.saving,
                        tooltip: '기록 관리',
                        itemBuilder: (_) => [
                          if (tab == 1)
                            const PopupMenuItem(
                              value: 'edit',
                              child: Text('평가 수정'),
                            ),
                          const PopupMenuItem(
                            value: 'delete',
                            child: Text('기록 삭제'),
                          ),
                        ],
                        onSelected: (v) async {
                          if (v == 'edit') {
                            await showModalBottomSheet<void>(
                              context: context,
                              sheetAnimationStyle: motionStyle(context),
                              isScrollControlled: true,
                              useSafeArea: true,
                              builder: (_) => ReviewForm(r, entry: j),
                            );
                            return;
                          }
                          final make = tab == 2;
                          final yes = await showDialog<bool>(
                            context: context,
                            animationStyle: motionStyle(context),
                            builder: (c) => AlertDialog(
                              title: Text(
                                '${r.name} ${make ? "제작 기록" : "평가"} 삭제',
                              ),
                              content: const Text('삭제하면 복원할 수 없어요.'),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(c, false),
                                  child: const Text('취소'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(c, true),
                                  child: const Text('삭제'),
                                ),
                              ],
                            ),
                          );
                          if (yes != true || !context.mounted) return;
                          try {
                            await vm.removeEntry(j['id'], isMake: make);
                          } catch (_) {
                            if (context.mounted) {
                              notice(context, '삭제하지 못했어요. 다시 시도해 주세요.');
                            }
                          }
                        },
                      ),
                    ),
                  ),
                ),
          const SizedBox(height: 25),
          const Divider(color: edge),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.science_outlined),
            title: Text('다크패턴 예시', style: font(15, 650)),
            subtitle: const Text('알림 선택 방식 비교 · 학습용'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => go(context, const Ethics()),
          ),
          Text(
            credit,
            textAlign: TextAlign.center,
            style: font(12, 500, muted),
          ),
          const SizedBox(height: 4),
          Text(
            '일부 삽화와 설명은 AI로 만들었어요.',
            textAlign: TextAlign.center,
            style: font(12, 500, muted),
          ),
        ],
      ),
    );
  }
}

class Ethics extends StatefulWidget {
  const Ethics({super.key});
  @override
  State<Ethics> createState() => _EthicsState();
}

class _EthicsState extends State<Ethics> {
  bool deceptive = false, checked = false;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('다크패턴 예시')),
    body: Bound(
      child: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          Text('같은 질문, 다른 기본값', style: font(25, 800)),
          const SizedBox(height: 10),
          Text(
            '학습용 화면이에요. 실제 알림 권한을 요청하거나 선택을 저장하지 않아요.',
            style: font(15, 500, muted),
          ),
          const SizedBox(height: 22),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('미리 체크된 버전 보기', style: font(16, 700)),
            value: deceptive,
            onChanged: (v) => setState(() {
              deceptive = v;
              checked = v;
            }),
          ),
          const SizedBox(height: 10),
          Material(
            color: deceptive ? const Color(0xff43291f) : panel,
            borderRadius: BorderRadius.circular(10),
            child: CheckboxListTile(
              title: const Text('추천 알림 받기'),
              subtitle: Text(deceptive ? '다크패턴 예시' : '정직한 버전'),
              value: checked,
              onChanged: (v) => setState(() => checked = v!),
            ),
          ),
          const SizedBox(height: 30),
          Text('처음 보이는 상태 비교', style: font(18, 800)),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final unsafe in [true, false])
                Expanded(
                  child: Column(
                    children: [
                      Icon(
                        unsafe
                            ? Icons.check_box
                            : Icons.check_box_outline_blank,
                        size: 32,
                        color: unsafe ? coral : gold,
                      ),
                      Text(unsafe ? '미리 선택됨' : '직접 선택', style: font(15, 750)),
                      Text(
                        unsafe ? '다크패턴 예시' : '정직한 버전',
                        style: font(13, 500, muted),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            '미리 체크하면 사용자가 지나치기만 해도 동의한 것처럼 보입니다. 선택란을 비워 두면 원하는 사람만 직접 동의할 수 있어요.',
            style: font(16),
          ),
        ],
      ),
    ),
  );
}
