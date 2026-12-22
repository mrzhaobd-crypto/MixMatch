import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'design.dart';
import 'model.dart';
import 'data.dart';

class Detail extends StatelessWidget {
  const Detail(this.r, this.tag, {super.key, this.canOpenJournal = false});
  final Recipe r;
  final String tag;
  final bool canOpenJournal;
  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MixMatchViewModel>();
    final saved = vm.favorites.contains(r.id);
    return Scaffold(
      appBar: AppBar(title: const Text('레시피'), actions: [SaveIcon(r)]),
      body: Bound(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            SizedBox(height: 245, child: Art(r, hero: tag)),
            const SizedBox(height: 16),
            Text(r.en, style: brand(22, orange)),
            Text(r.name, style: font(28, 850)),
            const SizedBox(height: 10),
            Text(r.note, style: font(16, 500)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final t in [
                  '단맛 ${r.sweet}/5',
                  '신맛 ${r.sour}/5',
                  '쓴맛 ${r.bitter}/5',
                  r.light ? '산뜻함' : '진함',
                  r.fizz ? '탄산 있음' : '탄산 없음',
                ])
                  Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 7,
                      horizontal: 11,
                    ),
                    decoration: BoxDecoration(
                      color: mint,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      t,
                      semanticsLabel: '풍미, $t',
                      style: font(13, 650),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 26),
            Text('재료  ·  1잔', style: font(19, 800)),
            if (vm.taste.owned.isNotEmpty)
              Text(
                vm.taste.missing(r).isEmpty
                    ? '재료가 모두 있어요'
                    : '더 필요한 재료 · ${vm.taste.missing(r).join(", ")}',
              ),
            if (r.ingredients.keys.any(vm.taste.avoid.contains))
              Text('내가 제외한 재료가 들어 있어요', style: font(15, 700, orange)),
            const SizedBox(height: 8),
            for (final entry in r.ingredients.entries)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Text(entry.key, style: font(16)),
                    const Spacer(),
                    Text(entry.value, style: font(16, 700)),
                  ],
                ),
              ),
            const SizedBox(height: 22),
            Text('만드는 법', style: font(19, 800)),
            for (final (n, step) in r.steps.indexed)
              Padding(
                padding: const EdgeInsets.only(top: 13),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 13,
                      backgroundColor: pine,
                      child: Text('${n + 1}', style: font(13, 700, paper)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Text(step, style: font(16))),
                  ],
                ),
              ),
            const SizedBox(height: 26),
            Text(
              '${r.source} · 풍미 태그는 MixMatch 추정값',
              style: font(13, 550, muted),
            ),
            Text(
              '자료 대조일 ${r.reviewed} · 실제 시음 검증 전',
              style: font(13, 450, muted),
            ),
            if (r.hasPhoto) Original(r),
            Text(credit, style: font(12, 450, muted)),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Bound(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceEvenly,
                  spacing: 10,
                  children: [
                    TextButton.icon(
                      icon: const Icon(Icons.add_task, size: 18),
                      label: const Text('제작 기록 추가'),
                      onPressed: vm.saving
                          ? null
                          : () async {
                              try {
                                await vm.record(r.id);
                                if (context.mounted) {
                                  notice(context, '내 기록에 만든 날짜를 추가했어요.');
                                }
                              } catch (_) {
                                if (context.mounted) {
                                  notice(context, '저장하지 못했어요. 다시 시도해 주세요.');
                                }
                              }
                            },
                    ),
                    if (canOpenJournal)
                      TextButton.icon(
                        onPressed: () => Navigator.pop(context, true),
                        label: const Text('내 기록 보기'),
                        icon: const Icon(Icons.bookmarks_outlined, size: 18),
                      ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => showModalBottomSheet<void>(
                          context: context,
                          useSafeArea: true,
                          isScrollControlled: true,
                          backgroundColor: paper,
                          builder: (_) => ReviewForm(r),
                        ),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('평가 쓰기'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 51),
                          padding: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Primary(
                        saved ? '저장됨' : '저장하기',
                        vm.saving ? null : () => favorite(context, r),
                        icon: saved ? Icons.bookmark : Icons.bookmark_border,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ReviewForm extends StatefulWidget {
  const ReviewForm(this.r, {super.key, this.entry});
  final Json? entry;
  final Recipe r;
  @override
  State<ReviewForm> createState() => _ReviewFormState();
}

class _ReviewFormState extends State<ReviewForm> {
  final key = GlobalKey<FormState>();
  late final memo = TextEditingController(text: widget.entry?['memo']);
  late String? rating = widget.entry?['rating'];
  String? error;
  @override
  void dispose() {
    memo.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (!key.currentState!.validate()) return;
    try {
      await context.read<MixMatchViewModel>().addReview(
        widget.r.id,
        rating!,
        memo.text,
        editId: widget.entry?['id'],
      );
      if (mounted) {
        notice(context, '내 기록에 평가를 남겼어요.');
        Navigator.pop(context);
      }
    } catch (_) {
      if (mounted) setState(() => error = '저장에 실패했어요. 서버 연결 후 다시 시도해 주세요.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<MixMatchViewModel>().saving;
    return Bound(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          23,
          22,
          23,
          MediaQuery.viewInsetsOf(context).bottom + 25,
        ),
        child: Form(
          key: key,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${widget.r.name}, 어땠나요?',
                      style: font(21, 800),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                    tooltip: '닫기',
                  ),
                ],
              ),
              const SizedBox(height: 12),
              FormField<String>(
                validator: (_) => rating == null ? '평가를 하나 골라 주세요.' : null,
                builder: (s) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      children: [
                        for (final label in [
                          '딱 좋아요',
                          '너무 달아요',
                          '너무 셔요',
                          '아쉬워요',
                        ])
                          ChipChoice(label, label == rating, () {
                            setState(() => rating = label);
                            s.didChange(label);
                            s.validate();
                          }),
                      ],
                    ),
                    if (s.hasError)
                      Text(s.errorText!, style: font(14, 600, orange)),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: memo,
                maxLength: 300,
                maxLines: 3,
                enabled: !busy,
                decoration: const InputDecoration(
                  hintText: '다음에 기억하고 싶은 점 (선택)',
                ),
              ),
              if (error != null) Text(error!, style: font(14, 600, orange)),
              Primary(
                busy
                    ? '저장 중…'
                    : widget.entry == null
                    ? '평가 저장'
                    : '수정 저장',
                busy ? null : save,
                icon: Icons.check_rounded,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class Original extends StatefulWidget {
  const Original(this.recipe, {super.key});
  final Recipe recipe;
  @override
  State<Original> createState() => _OriginalState();
}

class _OriginalState extends State<Original> {
  Future<Json?>? call;
  bool requested = false;
  void load() => setState(() {
    requested = true;
    call = null;
  });

  @override
  Widget build(BuildContext context) => ExpansionTile(
    tilePadding: EdgeInsets.zero,
    title: const Text('TheCocktailDB 원문 보기'),
    subtitle: const Text('추천에는 위의 한국어 레시피만 사용해요. 원문 재료는 다를 수 있어요.'),
    onExpansionChanged: (open) {
      if (open && call == null) load();
    },
    children: [
      if (requested)
        FutureBuilder(
          future: call ??= context.read<MixMatchViewModel>().original(
            widget.recipe.drinkId,
          ),
          builder: (context, s) {
            if (s.connectionState != ConnectionState.done) {
              return const LinearProgressIndicator();
            }
            if (s.hasError) {
              return TextButton(
                onPressed: load,
                child: const Text('원문 불러오기 실패 · 다시 시도'),
              );
            }
            final d = s.data;
            if (d == null) {
              return const Text('원문을 찾을 수 없어요. 위의 한국어 레시피를 참고해 주세요.');
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${d["name"]}  ·  ${d["glass"] ?? ""}',
                  style: font(17, 750),
                ),
                for (final j in d['ingredients'])
                  Text('${j["name"]}   ${j["amount"]}'),
                const SizedBox(height: 8),
                Text(d['steps'] ?? '—'),
                const SizedBox(height: 16),
              ],
            );
          },
        ),
    ],
  );
}
