import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/base/cubit/base_cubit.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../cubits/ritual/vision_board/vision_board_cubit.dart';
import '../../../../data/models/local/ritual/vision_board_model.dart';
import '../../../widgets/app_icon.dart';
import '../../../widgets/background/hesperis_scaffold.dart';
import '../../../widgets/buttons/hesperis_button.dart';
import '../../../widgets/buttons/circle_icon_button.dart';
import '../../../widgets/feedback/state_views.dart';
import '../../../widgets/inputs/hesperis_text_field.dart';
import '../../../widgets/inputs/select_chip.dart';
import '../../../widgets/navigation/hesperis_app_bar.dart';
import '../widgets/ritual_card.dart';
import '../widgets/ritual_dialogs.dart';
import '../widgets/ritual_icons.dart';
import '../widgets/ritual_palette.dart';
import 'vision_add_sheet.dart';
import 'vision_poster.dart';
import 'vision_share_page.dart';

class VisionBoardPage extends StatefulWidget {
  const VisionBoardPage({super.key});

  @override
  State<VisionBoardPage> createState() => _VisionBoardPageState();
}

class _VisionBoardPageState extends State<VisionBoardPage> {
  /// Null = "Hamısı".
  VisionCategory? _filter;

  /// Ids picked for deletion; null when not selecting.
  Set<String>? _selection;

  void _toggle(String id) => setState(() {
    final s = _selection ??= {};
    if (!s.remove(id)) s.add(id);
  });

  void _endSelection() => setState(() => _selection = null);

  String _defaultTitle(BuildContext context) {
    final now = DateTime.now();
    // From October on, the board is about next year.
    final year = now.month >= 10 ? now.year + 1 : now.year;
    return context.tr(LocaleKeys.ritualVisionDefaultTitle).fill({
      'year': '$year',
    });
  }

  Future<void> _rename(VisionBoardModel board) async {
    final cubit = context.read<VisionBoardCubit>();
    final title = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface1,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xxl)),
      ),
      builder: (_) =>
          _RenameSheet(initial: board.title ?? _defaultTitle(context)),
    );
    if (title != null) await cubit.rename(title);
  }

  Future<void> _add() async {
    final cubit = context.read<VisionBoardCubit>();
    final draft = await showVisionAddSheet(
      context,
      category: _filter,
      photos: VisionPhotoActions(
        pick: cubit.pickPhotos,
        discard: cubit.discardPhoto,
        file: cubit.photoFile,
        limit: VisionBoardCubit.photosPerPick,
      ),
    );
    if (draft == null) return;
    switch (draft.type) {
      case VisionItemType.quote:
        await cubit.addQuote(draft.text, draft.category);
      case VisionItemType.goals:
        await cubit.addGoals(draft.text.split('\n'), draft.category);
      case VisionItemType.mood:
        await cubit.addPhotos(draft.photos, draft.category);
    }
  }

  Future<void> _deleteSelected() async {
    final ids = _selection;
    if (ids == null || ids.isEmpty) return;
    final cubit = context.read<VisionBoardCubit>();
    final ok = await showRitualConfirm(
      context,
      title: context.tr(LocaleKeys.ritualVbDeleteManyTitle).fill({
        'n': '${ids.length}',
      }),
      body: context.tr(LocaleKeys.ritualVbDeleteBody),
      confirm: context.tr(LocaleKeys.ritualDelete),
      destructive: true,
    );
    if (!ok) return;
    await cubit.removeAll(ids);
    if (mounted) _endSelection();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<VisionBoardCubit, BaseState<VisionBoardModel>>(
      builder: (context, state) {
        final board = context.read<VisionBoardCubit>().data;
        // Back leaves select mode before it leaves the page.
        return PopScope(
          canPop: _selection == null,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _endSelection();
          },
          child: HesperisScaffold(
            density: 40,
            appBar: HesperisAppBar(
              eyebrow: context.tr(LocaleKeys.ritualVisionEyebrow),
              title: board?.title ?? _defaultTitle(context),
              action: board == null
                  ? null
                  : CircleIconButton(
                      icon: RitualIcons.edit,
                      semanticLabel: context.tr(LocaleKeys.ritualVbRename),
                      onPressed: () => _rename(board),
                    ),
            ),
            body: switch (state) {
              Success(data: final b) => _Board(
                board: b,
                filter: _filter,
                onFilter: (c) => setState(() => _filter = c),
                selection: _selection,
                onAdd: _add,
                onToggle: _toggle,
                onSelect: () => setState(() => _selection = {}),
                onSelectAll: (ids) => setState(() => _selection = ids),
                onCancel: _endSelection,
                onDelete: _deleteSelected,
                onShare: () => showVisionSharePage(
                  context,
                  board: b,
                  title: b.title ?? _defaultTitle(context),
                  cubit: context.read<VisionBoardCubit>(),
                ),
              ),
              Failure() || NetworkFailure() => Padding(
                padding: const EdgeInsets.all(AppSpacing.page),
                child: ErrorView(
                  onRetry: context.read<VisionBoardCubit>().load,
                ),
              ),
              _ => const Center(
                child: CircularProgressIndicator(color: AppColors.gold),
              ),
            },
          ),
        );
      },
    );
  }
}

class _Board extends StatelessWidget {
  const _Board({
    required this.board,
    required this.filter,
    required this.onFilter,
    required this.selection,
    required this.onAdd,
    required this.onToggle,
    required this.onSelect,
    required this.onSelectAll,
    required this.onCancel,
    required this.onDelete,
    required this.onShare,
  });

  final VisionBoardModel board;
  final VisionCategory? filter;
  final ValueChanged<VisionCategory?> onFilter;
  final Set<String>? selection;
  final VoidCallback onAdd;
  final ValueChanged<String> onToggle;
  final VoidCallback onSelect;
  final ValueChanged<Set<String>> onSelectAll;
  final VoidCallback onCancel;
  final VoidCallback onDelete;
  final VoidCallback onShare;

  static const _moodHeights = [200.0, 140.0, 170.0, 160.0, 185.0];

  double _estimate(VisionItemModel item) => switch (item.type) {
    VisionItemType.quote => 56 + item.text.length * 0.9,
    VisionItemType.goals => 52 + item.goals.length * 44,
    VisionItemType.mood => _moodHeights[item.palette % _moodHeights.length],
  };

  @override
  Widget build(BuildContext context) {
    final items = board.items
        .where((e) => filter == null || e.category == filter)
        .toList();
    final left = <Widget>[];
    final right = <Widget>[];
    var hl = 0.0;
    var hr = 0.0;
    for (final item in items) {
      final w = _Item(
        key: ValueKey(item.id),
        item: item,
        height: item.type == VisionItemType.mood ? _estimate(item) : null,
        selected: selection?.contains(item.id),
        onTap: selection == null ? null : () => onToggle(item.id),
        onLongPress: () => onToggle(item.id),
      );
      if (hl <= hr) {
        left.add(w);
        hl += _estimate(item) + 10;
      } else {
        right.add(w);
        hr += _estimate(item) + 10;
      }
    }
    final selecting = selection != null;
    if (!selecting) {
      (hl <= hr ? left : right).add(_AddTile(onTap: onAdd));
    }

    Widget column(List<Widget> children) => Expanded(
      child: Column(
        spacing: 10,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );

    final list = ListView(
      padding: const EdgeInsets.fromLTRB(0, AppSpacing.xxs, 0, AppSpacing.xl),
      children: [
        RitualChipRow(
          label: context.tr(LocaleKeys.ritualCategory),
          children: [
            SelectChip(
              label: context.tr(LocaleKeys.ritualVbAll),
              selected: filter == null,
              height: 34,
              onTap: () => onFilter(null),
            ),
            for (final c in VisionCategory.values)
              SelectChip(
                label: c.label(context),
                selected: filter == c,
                height: 34,
                onTap: () => onFilter(c),
              ),
          ],
        ),
        if (board.items.isNotEmpty)
          _SelectBar(
            count: items.length,
            selected: selection?.length,
            onSelect: onSelect,
            onCancel: onCancel,
            onSelectAll: () => onSelectAll({for (final i in items) i.id}),
          )
        else
          const SizedBox(height: AppSpacing.sm),
        if (items.isEmpty && filter != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, AppSpacing.sm),
            child: Text(
              context.tr(LocaleKeys.ritualVbEmpty),
              style: AppTextStyles.bodySmall,
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [column(left), column(right)],
          ),
        ),
        if (board.items.isNotEmpty && !selecting)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.lg,
              AppSpacing.page,
              0,
            ),
            child: HesperisButton(
              label: context.tr(LocaleKeys.ritualVbShareCta),
              onPressed: onShare,
            ),
          ),
      ],
    );
    if (!selecting) return list;
    final n = selection!.length;
    return Column(
      children: [
        Expanded(child: list),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.sm,
              AppSpacing.page,
              AppSpacing.sm,
            ),
            child: HesperisButton.tonal(
              icon: RitualIcons.trash,
              label: context.tr(LocaleKeys.ritualVbDeleteCount).fill({
                'n': '$n',
              }),
              onPressed: n == 0 ? null : onDelete,
            ),
          ),
        ),
      ],
    );
  }
}

/// "7 items · Select", or while selecting "Cancel · 3 selected · All".
class _SelectBar extends StatelessWidget {
  const _SelectBar({
    required this.count,
    required this.selected,
    required this.onSelect,
    required this.onCancel,
    required this.onSelectAll,
  });

  final int count;

  /// Null when not selecting.
  final int? selected;
  final VoidCallback onSelect;
  final VoidCallback onCancel;
  final VoidCallback onSelectAll;

  @override
  Widget build(BuildContext context) {
    Widget link(String label, VoidCallback onTap) => TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: AppColors.gold,
        minimumSize: const Size(AppSizes.minTouch, AppSizes.minTouch),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      ),
      child: Text(
        label,
        style: AppTextStyles.label.copyWith(
          color: AppColors.gold,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
    final n = selected;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page - AppSpacing.sm,
        AppSpacing.xxs,
        AppSpacing.page - AppSpacing.sm,
        AppSpacing.xxs,
      ),
      child: n == null
          ? Row(
              children: [
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    context.tr(LocaleKeys.ritualVbItemCount).fill({
                      'n': '$count',
                    }),
                    style: AppTextStyles.bodySmall,
                  ),
                ),
                link(context.tr(LocaleKeys.ritualVbSelect), onSelect),
              ],
            )
          : Row(
              children: [
                link(context.tr(LocaleKeys.ritualCancel), onCancel),
                Expanded(
                  child: Text(
                    context.tr(LocaleKeys.ritualVbSelectedCount).fill({
                      'n': '$n',
                    }),
                    textAlign: TextAlign.center,
                    style: AppTextStyles.label.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                link(context.tr(LocaleKeys.ritualVbSelectAll), onSelectAll),
              ],
            ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({
    required this.item,
    required this.onLongPress,
    super.key,
    this.height,
    this.selected,
    this.onTap,
  });

  final VisionItemModel item;
  final VoidCallback onLongPress;
  final double? height;

  /// Null when not selecting.
  final bool? selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final child = switch (item.type) {
      VisionItemType.quote => _QuoteTile(text: item.text),
      VisionItemType.goals => _GoalsTile(item: item),
      VisionItemType.mood => _MoodTile(item: item, height: height ?? 160),
    };
    final sel = selected;
    if (sel == null) {
      return Semantics(
        onLongPressHint: context.tr(LocaleKeys.ritualVbSelectHint),
        child: GestureDetector(onLongPress: onLongPress, child: child),
      );
    }
    return Semantics(
      selected: sel,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Stack(
          children: [
            // Goal rows must not toggle while selecting.
            IgnorePointer(
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 150),
                opacity: sel ? 1 : 0.55,
                child: child,
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadii.lg),
                    border: Border.all(
                      color: sel ? AppColors.gold : AppColors.transparent,
                      width: 2,
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: sel ? AppColors.gold : RitualPalette.captionChip,
                  border: Border.all(
                    color: sel ? AppColors.gold : AppColors.textPrimary,
                    width: 1.5,
                  ),
                ),
                child: sel
                    ? const AppIcon(
                        AppIcons.check,
                        size: 14,
                        strokeWidth: 2.6,
                        color: AppColors.bgBase,
                      )
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuoteTile extends StatelessWidget {
  const _QuoteTile({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: BoxDecoration(
      gradient: RitualPalette.quoteTile,
      borderRadius: BorderRadius.circular(AppRadii.lg),
      border: Border.all(color: AppColors.gold.withValues(alpha: 0.45)),
    ),
    child: Text(
      '“$text”',
      style: AppTextStyles.quote.copyWith(height: 1.25, color: AppColors.gold),
    ),
  );
}

class _GoalsTile extends StatelessWidget {
  const _GoalsTile({required this.item});

  final VisionItemModel item;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<VisionBoardCubit>();
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
      decoration: BoxDecoration(
        color: RitualPalette.card,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: AppColors.lineSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr(LocaleKeys.ritualVbGoals).toUpperCase(),
            style: AppTextStyles.overline.copyWith(
              letterSpacing: 2,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          for (var i = 0; i < item.goals.length; i++)
            _GoalRow(
              goal: item.goals[i],
              onTap: () => cubit.toggleGoal(item.id, i),
            ),
        ],
      ),
    );
  }
}

class _GoalRow extends StatelessWidget {
  const _GoalRow({required this.goal, required this.onTap});

  final VisionGoal goal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: goal.done,
      label: goal.text,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.xs),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.minTouch),
          child: Row(
            spacing: AppSpacing.xs,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: goal.done ? AppColors.gold : AppColors.transparent,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: goal.done ? AppColors.gold : AppColors.lineStrong,
                    width: 1.5,
                  ),
                ),
                child: goal.done
                    ? const AppIcon(
                        AppIcons.check,
                        size: 14,
                        strokeWidth: 2.6,
                        color: AppColors.bgBase,
                      )
                    : null,
              ),
              Expanded(
                child: Text(
                  goal.text,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.35,
                    color: goal.done
                        ? AppColors.textTertiary
                        : AppColors.textPrimary,
                    decoration: goal.done ? TextDecoration.lineThrough : null,
                    decorationColor: AppColors.textTertiary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The user's photo, or a colour tile when none was picked.
class _MoodTile extends StatelessWidget {
  const _MoodTile({required this.item, required this.height});

  final VisionItemModel item;
  final double height;

  @override
  Widget build(BuildContext context) {
    final photo = item.photo == null
        ? null
        : context.read<VisionBoardCubit>().photoFile(item.photo!);
    return Container(
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: RitualPalette.mood(item.palette),
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: RitualPalette.heroBorder),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (photo != null)
            VisionPhoto(file: photo, cacheWidth: 600)
          else
            Positioned(
              left: 0,
              right: 0,
              bottom: 34,
              height: 80,
              child: ExcludeSemantics(
                child: CustomPaint(painter: _HorizonPainter()),
              ),
            ),
          if (item.text.isNotEmpty)
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: RitualPalette.captionChip,
                    borderRadius: BorderRadius.circular(AppRadii.xs),
                  ),
                  child: Text(
                    item.text,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _HorizonPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final wave = Path()
      ..moveTo(0, h * 0.62)
      ..cubicTo(w * 0.12, h * 0.5, w * 0.25, h * 0.5, w * 0.375, h * 0.62)
      ..cubicTo(w * 0.5, h * 0.75, w * 0.62, h * 0.75, w * 0.75, h * 0.62)
      ..cubicTo(w * 0.85, h * 0.52, w * 0.94, h * 0.55, w, h * 0.57)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas
      ..drawPath(wave, Paint()..color = AppColors.gold.withValues(alpha: 0.18))
      ..drawCircle(
        Offset(w * 0.75, h * 0.27),
        12,
        Paint()..color = AppColors.goldSoft.withValues(alpha: 0.7),
      );
  }

  @override
  bool shouldRepaint(_HorizonPainter old) => false;
}

class _AddTile extends StatelessWidget {
  const _AddTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = context.tr(LocaleKeys.ritualVbAdd);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: AppColors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.lg),
          child: CustomPaint(
            painter: _DashedBorderPainter(),
            child: SizedBox(
              height: 120,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: AppSpacing.xs,
                children: [
                  const AppIcon(AppIcons.plus, color: AppColors.lavender),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.lavender,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(0.75),
      const Radius.circular(AppRadii.lg),
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = AppColors.lineStrong;
    for (final metric in (Path()..addRRect(rrect)).computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + 6), paint);
        d += 10;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) => false;
}

class _RenameSheet extends StatefulWidget {
  const _RenameSheet({required this.initial});

  final String initial;

  @override
  State<_RenameSheet> createState() => _RenameSheetState();
}

class _RenameSheetState extends State<_RenameSheet> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: context.keyboardPadding.bottom),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.page),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.md,
            children: [
              Text(
                context.tr(LocaleKeys.ritualVbRename),
                style: AppTextStyles.h3,
              ),
              HesperisTextField(
                label: context.tr(LocaleKeys.ritualVbTitleLabel),
                controller: _controller,
                textInputAction: TextInputAction.done,
              ),
              HesperisButton(
                label: context.tr(LocaleKeys.ritualSave),
                onPressed: () => Navigator.of(context).pop(_controller.text),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
