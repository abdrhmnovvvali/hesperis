import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/base/cubit/base_cubit.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_icons.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/locale_keys.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/helpers/pager.dart';
import '../../../cubits/places/place_search_cubit.dart';
import '../../../data/models/places/place_model.dart';
import '../app_icon.dart';
import '../cards/list_row_tile.dart';
import 'hesperis_text_field.dart';

/// What the user chose: a place from the search (with coordinates) or the
/// typed text as-is ([place] null — offline or not found).
class PlacePick {
  const PlacePick(this.name, [this.place]);

  final String name;
  final PlaceModel? place;
}

/// Opens the birth place search. Resolves to null when dismissed.
Future<PlacePick?> showPlaceSearchSheet(
  BuildContext context, {
  String initial = '',
}) => showModalBottomSheet<PlacePick>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  useRootNavigator: true,
  backgroundColor: AppColors.surface1,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xxl)),
  ),
  builder: (_) => Pager.placeSearch(initial),
);

/// Search field with debounced server results. The typed text can always
/// be kept, so the flow works offline too.
class PlaceSearchSheet extends StatefulWidget {
  const PlaceSearchSheet({required this.initial, super.key});

  final String initial;

  @override
  State<PlaceSearchSheet> createState() => _PlaceSearchSheetState();
}

class _PlaceSearchSheetState extends State<PlaceSearchSheet> {
  late final _text = TextEditingController(text: widget.initial);

  @override
  void initState() {
    super.initState();
    context.read<PlaceSearchCubit>().query(widget.initial);
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _changed(String value) {
    setState(() {});
    context.read<PlaceSearchCubit>().query(value);
  }

  @override
  Widget build(BuildContext context) {
    final typed = _text.text.trim();
    return Padding(
      padding: EdgeInsets.only(bottom: context.keyboardPadding.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.lg,
            AppSpacing.page,
            AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  context.tr(LocaleKeys.birthPlaceLabel),
                  style: AppTextStyles.title,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              HesperisTextField(
                label: context.tr(LocaleKeys.birthPlaceSearchHint),
                hint: context.tr(LocaleKeys.birthPlaceHint),
                controller: _text,
                leadingIcon: AppIcons.pin,
                autofocus: true,
                textInputAction: TextInputAction.search,
                onChanged: _changed,
              ),
              const SizedBox(height: AppSpacing.sm),
              Flexible(
                child: BlocBuilder<PlaceSearchCubit, BaseState<PlaceResults>>(
                  builder: (context, state) => ListView(
                    shrinkWrap: true,
                    children: [
                      ..._results(context, state),
                      if (typed.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xs),
                        ListRowTile(
                          title: context
                              .tr(LocaleKeys.birthPlaceKeepTyped)
                              .fill({'city': typed}),
                          subtitle: context.tr(LocaleKeys.birthPlaceKeepHint),
                          leading: const AppIcon(
                            AppIcons.check,
                            size: 18,
                            color: AppColors.textSecondary,
                          ),
                          onTap: () =>
                              Navigator.of(context).pop(PlacePick(typed)),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _results(BuildContext context, BaseState<PlaceResults> state) {
    Widget note(String key) => Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Text(context.tr(key), style: AppTextStyles.bodySmall),
    );
    return switch (state) {
      Loading() => const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: LinearProgressIndicator(
            minHeight: 2,
            color: AppColors.gold,
            backgroundColor: AppColors.line,
          ),
        ),
      ],
      Failure() || NetworkFailure() => [note(LocaleKeys.birthPlaceOffline)],
      Success(:final data) when data.offline => [
        note(LocaleKeys.birthPlaceOffline),
      ],
      Success(:final data) when data.places.isEmpty => [
        note(LocaleKeys.birthPlaceNoResults),
      ],
      Success(:final data) => [
        for (final p in data.places)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: ListRowTile(
              title: p.name,
              subtitle: p.subtitle,
              leading: const AppIcon(
                AppIcons.pin,
                size: 18,
                color: AppColors.gold,
              ),
              onTap: () => Navigator.of(context).pop(PlacePick(p.name, p)),
            ),
          ),
      ],
      _ => const [],
    };
  }
}
