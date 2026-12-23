import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data.dart';
import 'model.dart';

const gold = Color(0xfff1cb8b),
    ink = Color(0xfff8f2e8),
    muted = Color(0xffbdb9ae),
    night = Color(0xff171715),
    panel = Color(0xff242421),
    edge = Color(0xff403f39),
    coral = Color(0xffffa382);
const tones = [
  0xffffdfd5,
  0xffd9ebd7,
  0xffebddcf,
  0xffffe7bc,
  0xffd6e9e9,
  0xffffd9bf,
  0xffebedc8,
  0xffffe1cb,
  0xfffbebbc,
  0xffefdde9,
  0xfff5e5c5,
  0xffcce9db,
  0xffecddce,
  0xffe3eecb,
  0xffffe3c5,
  0xffeddbd2,
];
TextStyle font(double size, [int w = 500, Color color = ink]) => TextStyle(
  fontFamily: 'Noto',
  fontSize: size,
  color: color,
  fontVariations: [FontVariation('wght', w.toDouble())],
  letterSpacing: -.25,
  height: 1.36,
);
TextStyle brand(double size, [Color color = gold]) => TextStyle(
  fontFamily: 'Brand',
  color: color,
  fontSize: size,
  letterSpacing: -1,
  fontVariations: const [FontVariation('wght', 710), FontVariation('SOFT', 65)],
);
ThemeData theme() => ThemeData(
  fontFamily: 'Noto',
  useMaterial3: true,
  brightness: Brightness.dark,
  dividerTheme: const DividerThemeData(color: edge, thickness: 1),
  hoverColor: gold.withValues(alpha: .08),
  focusColor: gold.withValues(alpha: .16),
  splashColor: gold.withValues(alpha: .15),
  sliderTheme: const SliderThemeData(
    trackHeight: 3,
    activeTrackColor: gold,
    inactiveTrackColor: edge,
    thumbColor: gold,
    inactiveTickMarkColor: muted,
    activeTickMarkColor: night,
    thumbShape: RoundSliderThumbShape(enabledThumbRadius: 9),
  ),
  bottomSheetTheme: const BottomSheetThemeData(
    backgroundColor: night,
    modalBackgroundColor: night,
    dragHandleColor: muted,
  ),
  iconTheme: const IconThemeData(color: ink),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: gold,
      textStyle: font(14, 650),
      minimumSize: const Size(44, 46),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: gold,
      side: const BorderSide(color: edge),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
    ),
  ),

  scaffoldBackgroundColor: night,
  colorScheme: ColorScheme.fromSeed(
    seedColor: gold,
    brightness: Brightness.dark,
    onPrimary: night,
    onSurface: ink,
    onSurfaceVariant: muted,
    outline: muted,
    outlineVariant: edge,
    error: coral,
    primary: gold,
    surface: night,
  ),
  appBarTheme: AppBarTheme(
    foregroundColor: ink,
    backgroundColor: night,
    surfaceTintColor: Colors.transparent,
    titleTextStyle: font(19, 800),
    centerTitle: true,
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size(48, 51),
      textStyle: font(16, 750),
      backgroundColor: gold,
      foregroundColor: night,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: panel,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(9),
      borderSide: const BorderSide(color: edge),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(9),
      borderSide: const BorderSide(color: edge),
    ),
  ),
  snackBarTheme: SnackBarThemeData(
    behavior: SnackBarBehavior.floating,
    backgroundColor: gold,
    contentTextStyle: font(14, 650, night),
  ),
);

class Bound extends StatelessWidget {
  const Bound({super.key, required this.child, this.width = 720});
  final double width;
  final Widget child;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width),
      child: child,
    ),
  );
}

AnimationStyle? motionStyle(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context) ? AnimationStyle.noAnimation : null;

void notice(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(duration: const Duration(seconds: 2), content: Text(text)),
      snackBarAnimationStyle: motionStyle(context),
    );
}

Future<T?> go<T>(BuildContext context, Widget page) {
  final reduce = MediaQuery.disableAnimationsOf(context);
  return Navigator.push<T>(
    context,
    reduce
        ? PageRouteBuilder<T>(
            pageBuilder: (_, _, _) => page,
            transitionDuration: Duration.zero,
            reverseTransitionDuration: Duration.zero,
          )
        : MaterialPageRoute<T>(builder: (_) => page),
  );
}

class Waiting extends StatelessWidget {
  const Waiting({super.key});
  @override
  Widget build(BuildContext context) => const Center(
    child: CircularProgressIndicator(semanticsLabel: '레시피 불러오는 중'),
  );
}

class Failure extends StatelessWidget {
  const Failure({super.key, required this.retry, this.error});
  final VoidCallback retry;
  final Object? error;
  @override
  Widget build(BuildContext context) => Message(
    icon: Icons.cloud_off_rounded,
    title: error is FormatException ? '레시피 정보를 확인할 수 없어요' : '서버에 연결할 수 없어요',
    body: error is FormatException
        ? '서버의 레시피와 풍미 정보가 올바른지 확인한 뒤 다시 시도해 주세요.'
        : '서버와 네트워크를 확인한 뒤 다시 시도해 주세요.',
    action: '다시 시도',
    onTap: retry,
  );
}

class Message extends StatelessWidget {
  const Message({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    required this.action,
    required this.onTap,
  });
  final IconData icon;
  final String title, body, action;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: panel,
            child: Icon(icon, color: gold, size: 30),
          ),
          const SizedBox(height: 16),
          Text(title, style: font(20, 800), textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text(body, textAlign: TextAlign.center, style: font(14, 450, muted)),
          const SizedBox(height: 18),
          FilledButton(onPressed: onTap, child: Text(action)),
        ],
      ),
    ),
  );
}

class Art extends StatelessWidget {
  const Art(
    this.r, {
    super.key,
    this.hero,
    this.radius = 10,
    this.spotlight = false,
  });
  final Recipe r;
  final String? hero;
  final double radius;
  final bool spotlight;
  @override
  Widget build(BuildContext context) {
    final illustration = DecoratedBox(
      decoration: BoxDecoration(
        color: spotlight
            ? const Color(0xff10100f)
            : Color(tones[(r.id - 1) % tones.length]),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Center(
        child: FractionallySizedBox(
          widthFactor: spotlight ? 0.8 : 1,
          heightFactor: spotlight ? 0.85 : 1,
          child: Image.asset(
            r.art,
            fit: BoxFit.contain,
            excludeFromSemantics: true,
          ),
        ),
      ),
    );
    final vm = context.watch<MixMatchViewModel>();
    final photoUrl = vm.photoUrl(r);
    final picture = Semantics(
      image: true,
      label: '${r.name} 음료',
      child: photoUrl != null
          ? ClipRRect(
              borderRadius: BorderRadius.circular(radius),
              child: Image.network(
                photoUrl,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                frameBuilder: (_, child, frame, _) =>
                    frame == null ? illustration : child,
                errorBuilder: (_, _, _) => illustration,
              ),
            )
          : illustration,
    );
    // 같은 잔을 따라가며 상세 화면에서 선택한 음료를 알아볼 수 있다. 동작 줄이기에서는 생략한다.
    if (hero == null || MediaQuery.disableAnimationsOf(context)) return picture;
    return Hero(tag: hero!, child: picture);
  }
}

Future<void> favorite(BuildContext context, Recipe r) async {
  final vm = context.read<MixMatchViewModel>();
  try {
    await vm.toggle(r.id);
    if (context.mounted) {
      notice(
        context,
        vm.favorites.contains(r.id) ? '내 기록에 저장했어요.' : '저장을 취소했어요.',
      );
    }
  } catch (_) {
    if (context.mounted) notice(context, '저장하지 못했어요. 연결을 확인하고 다시 시도해 주세요.');
  }
}

class SaveIcon extends StatelessWidget {
  const SaveIcon(this.r, {super.key});
  final Recipe r;
  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MixMatchViewModel>();
    final saved = vm.favorites.contains(r.id);
    return IconButton(
      tooltip: '${r.name} ${saved ? "저장 취소" : "저장"}',
      onPressed: vm.saving ? null : () => favorite(context, r),
      icon: CircleAvatar(
        backgroundColor: night.withValues(alpha: .78),
        radius: 17,
        child: Icon(
          saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
          size: 21,
          color: vm.saving
              ? muted
              : saved
              ? gold
              : ink,
        ),
      ),
    );
  }
}

class ChipChoice extends StatelessWidget {
  const ChipChoice(
    this.title,
    this.on,
    this.tap, {
    super.key,
    this.exclude = false,
    this.group,
  });
  final String title;
  final bool on, exclude;
  final String? group;
  final VoidCallback tap;
  @override
  Widget build(BuildContext context) => ChoiceChip(
    label: Text(
      title,
      semanticsLabel: group == null ? title : "$group, $title",
    ),
    selected: on,
    onSelected: (_) => tap(),
    showCheckmark: false,
    labelStyle: font(14, on ? 700 : 500, on ? night : ink),
    backgroundColor: night,
    selectedColor: exclude ? coral : gold,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
    side: BorderSide(color: on ? (exclude ? coral : gold) : edge),
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
  );
}

class Primary extends StatelessWidget {
  const Primary(
    this.title,
    this.tap, {
    super.key,
    this.icon = Icons.arrow_forward_rounded,
  });
  final String title;
  final VoidCallback? tap;
  final IconData icon;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: FilledButton(
      onPressed: tap,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(child: Text(title, textAlign: TextAlign.center)),
          const SizedBox(width: 8),
          Icon(icon, size: 19),
        ],
      ),
    ),
  );
}

const credit = '사진 TheCocktailDB · MixMatch 삽화·설명';

// 모든 술에 같은 5칸 척도를 사용한다. 차이는 색뿐 아니라 숫자와 설명으로 읽을 수 있다.
class FlavorScale extends StatelessWidget {
  const FlavorScale(this.recipe, {super.key, this.target});
  final Recipe recipe;
  final Taste? target;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (name, value, wanted) in [
          ('단맛', recipe.sweet, target?.sweet),
          ('신맛', recipe.sour, target?.sour),
          ('쓴맛', recipe.bitter, target?.bitter),
        ])
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Semantics(
                label: '$name $value단계, 최대 5단계',
                excludeSemantics: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$name $value',
                      style: font(
                        14,
                        650,
                        wanted != null && value != wanted ? coral : ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        for (int i = 0; i < 5; i++)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(right: 2),
                              child: Container(
                                height: 5,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(1.5),
                                  color: i >= value
                                      ? edge
                                      : wanted != null && value != wanted
                                      ? coral
                                      : gold,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
