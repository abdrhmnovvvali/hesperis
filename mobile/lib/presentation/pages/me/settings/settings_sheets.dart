import 'package:flutter/cupertino.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../data/models/local/user_profile_local_model.dart';
import '../../../widgets/buttons/hesperis_button.dart';
import '../../../widgets/inputs/hesperis_switch.dart';
import '../../../widgets/inputs/hesperis_text_field.dart';
import '../../../widgets/inputs/place_search_sheet.dart';
import '../../../widgets/inputs/select_chip.dart';
import '../widgets/me_dialogs.dart';

/// Cupertino pickers on the dark surface.
class MeDarkPicker extends StatelessWidget {
  const MeDarkPicker({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => CupertinoTheme(
    data: const CupertinoThemeData(
      brightness: Brightness.dark,
      textTheme: CupertinoTextThemeData(
        dateTimePickerTextStyle: TextStyle(
          fontSize: 19,
          color: AppColors.textPrimary,
        ),
      ),
    ),
    child: child,
  );
}

class _SheetFrame extends StatelessWidget {
  const _SheetFrame({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: context.keyboardPadding.bottom),
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.lg,
        AppSpacing.page,
        AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.md,
        children: [
          Semantics(
            header: true,
            child: Text(title, style: AppTextStyles.title),
          ),
          ...children,
        ],
      ),
    ),
  );
}

/// Picks a time of day; resolves to (hour, minute) or null if dismissed.
Future<(int, int)?> showMeTimeSheet(
  BuildContext context, {
  required String title,
  required int hour,
  required int minute,
}) {
  var picked = DateTime(2000, 1, 1, hour, minute);
  return showMeSheet<(int, int)>(
    context,
    builder: (sheetContext) => _SheetFrame(
      title: title,
      children: [
        SizedBox(
          height: 200,
          child: MeDarkPicker(
            child: CupertinoDatePicker(
              mode: CupertinoDatePickerMode.time,
              use24hFormat: true,
              initialDateTime: picked,
              onDateTimeChanged: (v) => picked = v,
            ),
          ),
        ),
        HesperisButton(
          label: context.tr(LocaleKeys.meSave),
          onPressed: () =>
              Navigator.of(sheetContext).pop((picked.hour, picked.minute)),
        ),
      ],
    ),
  );
}

Future<Set<Interest>?> showInterestsSheet(
  BuildContext context,
  Set<Interest> current,
) => showMeSheet<Set<Interest>>(
  context,
  builder: (_) => _InterestsSheet(current: current),
);

class _InterestsSheet extends StatefulWidget {
  const _InterestsSheet({required this.current});

  final Set<Interest> current;

  @override
  State<_InterestsSheet> createState() => _InterestsSheetState();
}

class _InterestsSheetState extends State<_InterestsSheet> {
  late final _selected = {...widget.current};

  @override
  Widget build(BuildContext context) => _SheetFrame(
    title: context.tr(LocaleKeys.meInterests),
    children: [
      Wrap(
        spacing: AppSpacing.xs,
        runSpacing: AppSpacing.xs,
        children: [
          for (final i in Interest.values)
            SelectChip(
              label: context.tr('interest_${i.name}'),
              selected: _selected.contains(i),
              height: AppSizes.minTouch,
              onTap: () => setState(
                () => _selected.contains(i)
                    ? _selected.remove(i)
                    : _selected.add(i),
              ),
            ),
        ],
      ),
      HesperisButton(
        label: context.tr(LocaleKeys.meSave),
        onPressed: () => Navigator.of(context).pop(_selected),
      ),
    ],
  );
}

/// Edits name, birth date/time and place. Resolves to the updated profile.
Future<UserProfileLocalModel?> showBirthSheet(
  BuildContext context,
  UserProfileLocalModel? current,
) => showMeSheet<UserProfileLocalModel>(
  context,
  builder: (_) => _BirthSheet(current: current),
);

class _BirthSheet extends StatefulWidget {
  const _BirthSheet({required this.current});

  final UserProfileLocalModel? current;

  @override
  State<_BirthSheet> createState() => _BirthSheetState();
}

class _BirthSheetState extends State<_BirthSheet> {
  late final _name = TextEditingController(text: widget.current?.name ?? '');
  late final _place = TextEditingController(
    text: widget.current?.birthPlace ?? '',
  );

  /// Coordinates of [_place]; null for free text.
  late double? _latitude = widget.current?.latitude;
  late double? _longitude = widget.current?.longitude;
  late String? _timezone = widget.current?.timezone;
  late DateTime _date = widget.current?.birthDate ?? DateTime(1995, 6, 15);
  late bool _unknownTime = !(widget.current?.knowsBirthTime ?? false);
  late DateTime _time = DateTime(
    2000,
    1,
    1,
    widget.current?.birthHour ?? 12,
    widget.current?.birthMinute ?? 0,
  );

  @override
  void dispose() {
    _name.dispose();
    _place.dispose();
    super.dispose();
  }

  Future<void> _pickPlace() async {
    final pick = await showPlaceSearchSheet(context, initial: _place.text);
    if (pick == null || !mounted) return;
    setState(() {
      _place.text = pick.name;
      _latitude = pick.place?.latitude;
      _longitude = pick.place?.longitude;
      _timezone = pick.place?.timezone;
    });
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final place = _place.text.trim();
    final c = widget.current;
    Navigator.of(context).pop(
      UserProfileLocalModel(
        name: name,
        birthDate: DateTime(_date.year, _date.month, _date.day),
        birthHour: _unknownTime ? null : _time.hour,
        birthMinute: _unknownTime ? null : _time.minute,
        birthPlace: place.isEmpty ? null : place,
        latitude: place.isEmpty ? null : _latitude,
        longitude: place.isEmpty ? null : _longitude,
        timezone: place.isEmpty ? null : _timezone,
        interests: c?.interests ?? const {},
        relationship: c?.relationship,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pickerBox = BoxDecoration(
      color: const Color(0xE616122B),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.line),
    );
    return _SheetFrame(
      title: context.tr(LocaleKeys.meBirthData),
      children: [
        HesperisTextField(
          label: context.tr(LocaleKeys.birthNameLabel),
          hint: context.tr(LocaleKeys.birthNameHint),
          controller: _name,
          textInputAction: TextInputAction.next,
          onChanged: (_) => setState(() {}),
        ),
        Text(context.tr(LocaleKeys.birthDateLabel), style: AppTextStyles.label),
        Container(
          height: 140,
          decoration: pickerBox,
          clipBehavior: Clip.antiAlias,
          child: MeDarkPicker(
            child: CupertinoDatePicker(
              mode: CupertinoDatePickerMode.date,
              dateOrder: DatePickerDateOrder.dmy,
              initialDateTime: _date,
              minimumDate: DateTime(1920),
              maximumDate: DateTime.now(),
              onDateTimeChanged: (v) => _date = v,
            ),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: Text(
                context.tr(LocaleKeys.birthTimeUnknown),
                style: AppTextStyles.label,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            SizedBox(
              height: AppSizes.minTouch,
              child: Center(
                child: HesperisSwitch(
                  value: _unknownTime,
                  semanticLabel: context.tr(LocaleKeys.birthTimeUnknown),
                  onChanged: (v) => setState(() => _unknownTime = v),
                ),
              ),
            ),
          ],
        ),
        if (!_unknownTime) ...[
          Text(
            context.tr(LocaleKeys.birthTimeLabel),
            style: AppTextStyles.label,
          ),
          Container(
            height: 120,
            decoration: pickerBox,
            clipBehavior: Clip.antiAlias,
            child: MeDarkPicker(
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.time,
                use24hFormat: true,
                initialDateTime: _time,
                onDateTimeChanged: (v) => _time = v,
              ),
            ),
          ),
        ],
        HesperisTextField(
          label: context.tr(LocaleKeys.birthPlaceLabel),
          hint: context.tr(LocaleKeys.birthPlaceHint),
          controller: _place,
          leadingIcon: AppIcons.pin,
          readOnly: true,
          onTap: _pickPlace,
        ),
        HesperisButton(
          label: context.tr(LocaleKeys.meSave),
          onPressed: _name.text.trim().isEmpty ? null : _save,
        ),
      ],
    );
  }
}
