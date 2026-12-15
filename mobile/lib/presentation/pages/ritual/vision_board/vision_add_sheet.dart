import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../data/models/local/ritual/vision_board_model.dart';
import '../../../widgets/app_icon.dart';
import '../../../widgets/buttons/circle_icon_button.dart';
import '../../../widgets/buttons/hesperis_button.dart';
import '../../../widgets/inputs/hesperis_text_field.dart';
import '../../../widgets/inputs/select_chip.dart';
import '../widgets/ritual_icons.dart';

extension VisionCategoryL10n on VisionCategory {
  String label(BuildContext context) => context.tr(switch (this) {
    VisionCategory.love => LocaleKeys.ritualVbLove,
    VisionCategory.career => LocaleKeys.ritualVbCareer,
    VisionCategory.money => LocaleKeys.ritualVbMoney,
    VisionCategory.travel => LocaleKeys.ritualVbTravel,
  });
}

/// What the user filled in the add sheet.
class VisionDraft {
  const VisionDraft({
    required this.type,
    required this.category,
    this.text = '',
    this.photos = const [],
  });

  final VisionItemType type;
  final VisionCategory category;

  /// Quote, or goals separated by new lines.
  final String text;

  /// Picked photos' file names; one tile each.
  final List<String> photos;
}

/// Photo actions the sheet needs; backed by the vision board cubit.
class VisionPhotoActions {
  const VisionPhotoActions({
    required this.pick,
    required this.discard,
    required this.file,
    required this.limit,
  });

  final Future<List<String>> Function() pick;
  final Future<void> Function(String name) discard;
  final File Function(String name) file;

  /// How many photos one pick can return.
  final int limit;
}

Future<VisionDraft?> showVisionAddSheet(
  BuildContext context, {
  required VisionPhotoActions photos,
  VisionCategory? category,
}) => showModalBottomSheet<VisionDraft>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  backgroundColor: AppColors.surface1,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xxl)),
  ),
  builder: (_) => _VisionAddSheet(
    category: category ?? VisionCategory.love,
    photos: photos,
  ),
);

/// First a choice of what to add; then a short form for just that.
class _VisionAddSheet extends StatefulWidget {
  const _VisionAddSheet({required this.category, required this.photos});

  final VisionCategory category;
  final VisionPhotoActions photos;

  @override
  State<_VisionAddSheet> createState() => _VisionAddSheetState();
}

class _VisionAddSheetState extends State<_VisionAddSheet> {
  final _text = TextEditingController();

  /// Null while the user is still choosing.
  VisionItemType? _type;
  late var _category = widget.category;
  final _picked = <String>[];
  var _saved = false;
  var _picking = false;

  @override
  void dispose() {
    // Photos picked but not added would otherwise stay on disk.
    if (!_saved) _picked.forEach(widget.photos.discard);
    _text.dispose();
    super.dispose();
  }

  Future<void> _pickPhotos() async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final names = await widget.photos.pick();
      if (!mounted) {
        names.forEach(widget.photos.discard);
        return;
      }
      setState(() {
        _picked.addAll(names);
        if (_picked.isNotEmpty) _type = VisionItemType.mood;
      });
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _dropPhoto(String name) async {
    setState(() => _picked.remove(name));
    await widget.photos.discard(name);
  }

  void _back() {
    _picked.forEach(widget.photos.discard);
    setState(() {
      _picked.clear();
      _text.clear();
      _type = null;
    });
  }

  bool get _canSave => switch (_type) {
    VisionItemType.mood => _picked.isNotEmpty,
    null => false,
    _ => _text.text.trim().isNotEmpty,
  };

  void _save() {
    _saved = true;
    Navigator.of(context).pop(
      VisionDraft(
        type: _type!,
        category: _category,
        text: _text.text,
        photos: List.of(_picked),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: context.keyboardPadding.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          0,
          AppSpacing.page,
          AppSpacing.lg,
        ),
        child: AnimatedSize(
          duration: const Duration(milliseconds: 200),
          alignment: Alignment.topCenter,
          child: _type == null ? _chooser(context) : _form(context),
        ),
      ),
    );
  }

  Widget _chooser(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    spacing: AppSpacing.md,
    children: [
      Text(context.tr(LocaleKeys.ritualVbAddTitle), style: AppTextStyles.h3),
      Row(
        spacing: 10,
        children: [
          _TypeTile(
            icon: RitualIcons.photo,
            label: context.tr(LocaleKeys.ritualVbTypePhotos),
            busy: _picking,
            onTap: _pickPhotos,
          ),
          _TypeTile(
            icon: RitualIcons.quote,
            label: context.tr(LocaleKeys.ritualVbTypeQuote),
            onTap: () => setState(() => _type = VisionItemType.quote),
          ),
          _TypeTile(
            icon: RitualIcons.goals,
            label: context.tr(LocaleKeys.ritualVbTypeGoals),
            onTap: () => setState(() => _type = VisionItemType.goals),
          ),
        ],
      ),
      Text(
        context.tr(LocaleKeys.ritualVbPhotosHint).fill({
          'n': '${widget.photos.limit}',
        }),
        textAlign: TextAlign.center,
        style: AppTextStyles.bodySmall,
      ),
    ],
  );

  Widget _form(BuildContext context) {
    final type = _type!;
    final title = switch (type) {
      VisionItemType.mood => LocaleKeys.ritualVbTypePhotos,
      VisionItemType.quote => LocaleKeys.ritualVbTypeQuote,
      VisionItemType.goals => LocaleKeys.ritualVbGoalsLabel,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.md,
      children: [
        Row(
          spacing: AppSpacing.sm,
          children: [
            CircleIconButton(
              icon: AppIcons.back,
              semanticLabel: MaterialLocalizations.of(context)
                  .backButtonTooltip,
              onPressed: _back,
            ),
            Expanded(child: Text(context.tr(title), style: AppTextStyles.h3)),
          ],
        ),
        if (type == VisionItemType.mood)
          _PickedStrip(
            names: _picked,
            file: widget.photos.file,
            busy: _picking,
            canAdd: _picked.length < widget.photos.limit * 3,
            onAdd: _pickPhotos,
            onRemove: _dropPhoto,
          )
        else
          HesperisTextField(
            label: context.tr(title),
            hint: context.tr(
              type == VisionItemType.quote
                  ? LocaleKeys.ritualVbQuoteHint
                  : LocaleKeys.ritualVbGoalsHint,
            ),
            controller: _text,
            maxLines: type == VisionItemType.goals ? 4 : 2,
            keyboardType: TextInputType.multiline,
            onChanged: (_) => setState(() {}),
          ),
        Text(context.tr(LocaleKeys.ritualCategory), style: AppTextStyles.label),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final c in VisionCategory.values)
              SelectChip(
                label: c.label(context),
                selected: c == _category,
                onTap: () => setState(() => _category = c),
              ),
          ],
        ),
        HesperisButton(
          label: type == VisionItemType.mood && _picked.length > 1
              ? context.tr(LocaleKeys.ritualVbAddCount).fill({
                  'n': '${_picked.length}',
                })
              : context.tr(LocaleKeys.ritualVbSave),
          onPressed: _canSave ? _save : null,
        ),
      ],
    );
  }
}

class _TypeTile extends StatelessWidget {
  const _TypeTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.busy = false,
  });

  final String icon;
  final String label;
  final VoidCallback onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: AppColors.surface2,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        child: InkWell(
          onTap: busy ? null : onTap,
          borderRadius: BorderRadius.circular(AppRadii.lg),
          child: AspectRatio(
            aspectRatio: 1,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: AppSpacing.xs,
              children: [
                if (busy)
                  const SizedBox(
                    width: 26,
                    height: 26,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.gold,
                    ),
                  )
                else
                  AppIcon(icon, size: 26, color: AppColors.gold),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.label.copyWith(
                      color: AppColors.textPrimary,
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

/// The picked photos with a remove button each, and a tile to pick more.
class _PickedStrip extends StatelessWidget {
  const _PickedStrip({
    required this.names,
    required this.file,
    required this.busy,
    required this.canAdd,
    required this.onAdd,
    required this.onRemove,
  });

  final List<String> names;
  final File Function(String name) file;
  final bool busy;
  final bool canAdd;
  final VoidCallback onAdd;
  final ValueChanged<String> onRemove;

  static const _size = 88.0;

  @override
  Widget build(BuildContext context) {
    final remove = context.tr(LocaleKeys.ritualVbPhotoRemove);
    return SizedBox(
      height: _size,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final n in names)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: SizedBox.square(
                dimension: _size,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadii.md),
                      child: Image.file(
                        file(n),
                        fit: BoxFit.cover,
                        cacheWidth: 270,
                      ),
                    ),
                    Positioned(
                      top: 0,
                      right: 0,
                      child: Semantics(
                        button: true,
                        label: remove,
                        excludeSemantics: true,
                        child: GestureDetector(
                          onTap: () => onRemove(n),
                          child: Container(
                            width: 32,
                            height: 32,
                            alignment: Alignment.center,
                            color: AppColors.transparent,
                            child: Container(
                              width: 22,
                              height: 22,
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(
                                color: AppColors.bgBase,
                                shape: BoxShape.circle,
                              ),
                              child: const AppIcon(
                                AppIcons.close,
                                size: 12,
                                strokeWidth: 2.4,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (canAdd)
            Semantics(
              button: true,
              label: context.tr(LocaleKeys.ritualVbPhotoMore),
              excludeSemantics: true,
              child: Material(
                color: AppColors.surface2,
                borderRadius: BorderRadius.circular(AppRadii.md),
                child: InkWell(
                  onTap: busy ? null : onAdd,
                  borderRadius: BorderRadius.circular(AppRadii.md),
                  child: SizedBox.square(
                    dimension: _size,
                    child: Center(
                      child: busy
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.gold,
                              ),
                            )
                          : const AppIcon(
                              AppIcons.plus,
                              color: AppColors.lavender,
                            ),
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
