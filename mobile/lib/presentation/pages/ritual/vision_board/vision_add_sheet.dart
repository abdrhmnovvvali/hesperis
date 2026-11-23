import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../data/models/local/ritual/vision_board_model.dart';
import '../../../widgets/buttons/hesperis_button.dart';
import '../../../widgets/inputs/hesperis_text_field.dart';
import '../../../widgets/inputs/segmented_tabs.dart';
import '../../../widgets/inputs/select_chip.dart';
import '../widgets/ritual_palette.dart';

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
    required this.text,
    this.palette = 0,
  });

  final VisionItemType type;
  final VisionCategory category;

  /// Quote, caption, or goals separated by new lines.
  final String text;
  final int palette;
}

Future<VisionDraft?> showVisionAddSheet(
  BuildContext context, {
  VisionCategory? category,
}) => showModalBottomSheet<VisionDraft>(
  context: context,
  isScrollControlled: true,
  backgroundColor: AppColors.surface1,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xxl)),
  ),
  builder: (_) => _VisionAddSheet(category: category ?? VisionCategory.love),
);

class _VisionAddSheet extends StatefulWidget {
  const _VisionAddSheet({required this.category});

  final VisionCategory category;

  @override
  State<_VisionAddSheet> createState() => _VisionAddSheetState();
}

class _VisionAddSheetState extends State<_VisionAddSheet> {
  final _text = TextEditingController();
  var _type = VisionItemType.quote;
  late var _category = widget.category;
  var _palette = 0;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  static const _types = [
    (VisionItemType.quote, LocaleKeys.ritualVbTypeQuote),
    (VisionItemType.goals, LocaleKeys.ritualVbTypeGoals),
    (VisionItemType.mood, LocaleKeys.ritualVbTypeMood),
  ];

  @override
  Widget build(BuildContext context) {
    final (label, hint) = switch (_type) {
      VisionItemType.quote => (
        LocaleKeys.ritualVbTypeQuote,
        LocaleKeys.ritualVbQuoteHint,
      ),
      VisionItemType.goals => (
        LocaleKeys.ritualVbGoalsLabel,
        LocaleKeys.ritualVbGoalsHint,
      ),
      VisionItemType.mood => (
        LocaleKeys.ritualVbCaptionLabel,
        LocaleKeys.ritualVbCaptionHint,
      ),
    };
    return Padding(
      padding: EdgeInsets.only(bottom: context.keyboardPadding.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.lg,
            AppSpacing.page,
            AppSpacing.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.md,
            children: [
              Text(
                context.tr(LocaleKeys.ritualVbAddTitle),
                style: AppTextStyles.h3,
              ),
              SegmentedTabs(
                labels: [for (final t in _types) context.tr(t.$2)],
                selectedIndex: _types.indexWhere((t) => t.$1 == _type),
                onChanged: (i) => setState(() => _type = _types[i].$1),
              ),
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
              HesperisTextField(
                label: context.tr(label),
                hint: context.tr(hint),
                controller: _text,
                maxLines: _type == VisionItemType.goals ? 4 : 2,
                keyboardType: TextInputType.multiline,
                onChanged: (_) => setState(() {}),
              ),
              if (_type == VisionItemType.mood) ...[
                Text(
                  context.tr(LocaleKeys.ritualVbColor),
                  style: AppTextStyles.label,
                ),
                Row(
                  spacing: 10,
                  children: [
                    for (var i = 0; i < RitualPalette.moods.length; i++)
                      Semantics(
                        button: true,
                        selected: i == _palette,
                        label:
                            '${context.tr(LocaleKeys.ritualVbColor)} ${i + 1}',
                        excludeSemantics: true,
                        child: GestureDetector(
                          onTap: () => setState(() => _palette = i),
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RitualPalette.mood(i),
                              border: Border.all(
                                color: i == _palette
                                    ? AppColors.gold
                                    : AppColors.line,
                                width: i == _palette ? 2 : 1,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                // TODO(ritual): photo picker; mood tiles stand in for images.
                Text(
                  context.tr(LocaleKeys.ritualVbPhotoSoon),
                  style: AppTextStyles.bodySmall,
                ),
              ],
              HesperisButton(
                label: context.tr(LocaleKeys.ritualVbSave),
                onPressed: _text.text.trim().isEmpty
                    ? null
                    : () => Navigator.of(context).pop(
                        VisionDraft(
                          type: _type,
                          category: _category,
                          text: _text.text,
                          palette: _palette,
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
