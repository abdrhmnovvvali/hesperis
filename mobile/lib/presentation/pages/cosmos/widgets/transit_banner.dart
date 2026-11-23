import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/base/cubit/base_cubit.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../cubits/cosmos/horoscope/cosmos_horoscope_cubit.dart';
import '../../../../cubits/cosmos/transit/transit_alert_cubit.dart';
import '../../../../core/extensions/zodiac_l10n.dart';
import '../../../../data/models/content/horoscope_model.dart';
import '../../../widgets/app_icon.dart';
import 'cosmos_icons.dart';
import 'cosmos_l10n.dart';
import 'cosmos_links.dart';

/// Warning strip under the sign header, driven by [TransitAlertCubit]
/// (server sky, on-device retrograde offline). With nothing to warn about
/// it shows the horoscope's transit.
class TransitBanner extends StatelessWidget {
  const TransitBanner({super.key});

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<TransitAlertCubit, BaseState<TransitAlert?>>(
        builder: (context, state) => switch (state) {
          Success(data: final TransitAlert alert) => _alert(context, alert),
          Success() || Failure() || NetworkFailure() => _horoscopeTransit(),
          _ => const SizedBox.shrink(),
        },
      );

  Widget _horoscopeTransit() =>
      BlocBuilder<CosmosHoroscopeCubit, BaseState<HoroscopeModel>>(
        builder: (context, state) => switch (state) {
          Success(:final data) => _Banner(
            text: data.transitTitle,
            onTap: () => context.push(CosmosLinks.horoscope(data.period)),
          ),
          _ => const SizedBox.shrink(),
        },
      );

  Widget _alert(BuildContext context, TransitAlert alert) {
    final planet = alert.planet.label(context);
    final sign = alert.sign?.label(context) ?? '';
    final date = alert.date == null
        ? ''
        : CosmosDates.long(context, alert.date!.toLocal());
    final text = switch (alert.kind) {
      TransitAlertKind.retrograde when alert.date == null =>
        context.tr(LocaleKeys.cosmosRetroNow).fill({'planet': planet}),
      TransitAlertKind.retrograde =>
        context.tr(LocaleKeys.cosmosRetroUntil).fill({
          'planet': planet,
          'date': date,
        }),
      TransitAlertKind.ingress =>
        context.tr(LocaleKeys.cosmosTransitIngress).fill({
          'planet': planet,
          'sign': sign,
          'date': date,
        }),
      TransitAlertKind.aspect => context.tr(LocaleKeys.cosmosAspectTitle).fill({
        'a': alert.aspect!.a.label(context),
        'aspect': alert.aspect!.type.label(context),
        'b': alert.aspect!.b.label(context),
      }),
      TransitAlertKind.planetIn =>
        context.tr(LocaleKeys.cosmosTransitPlanetIn).fill({
          'planet': planet,
          'sign': sign,
        }),
    };
    return _Banner(
      text: text,
      onTap: alert.kind == TransitAlertKind.retrograde
          ? () => _explain(context, planet)
          : () => context.push(CosmosLinks.horoscope(HoroscopePeriod.day)),
    );
  }

  void _explain(
    BuildContext context,
    String planet,
  ) => showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    backgroundColor: AppColors.surface2,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xl)),
    ),
    builder: (sheet) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.sm,
          children: [
            Text(
              context.tr(LocaleKeys.cosmosRetroNow).fill({'planet': planet}),
              style: AppTextStyles.h3,
            ),
            Text(
              context.tr(LocaleKeys.cosmosRetroExplain).fill({
                'planet': planet,
              }),
              style: AppTextStyles.body,
            ),
          ],
        ),
      ),
    ),
  );
}

class _Banner extends StatelessWidget {
  const _Banner({required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Semantics(
      button: true,
      child: Material(
        color: AppColors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Ink(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppColors.warning.withValues(alpha: 0.28),
              ),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 24),
              child: Row(
                spacing: AppSpacing.xs,
                children: [
                  const AppIcon(
                    CosmosIcons.warning,
                    size: 16,
                    strokeWidth: 1.8,
                    color: AppColors.warning,
                  ),
                  Expanded(
                    child: Text(
                      text,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    context.tr(LocaleKeys.cosmosTransitWhat),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.warning,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
