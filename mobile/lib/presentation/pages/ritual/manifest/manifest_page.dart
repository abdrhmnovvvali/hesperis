import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/base/cubit/base_cubit.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../cubits/ritual/manifest/manifest_cubit.dart';
import '../../../../data/models/local/ritual/manifest_state_model.dart';
import '../../../widgets/app_icon.dart';
import '../../../widgets/background/hesperis_scaffold.dart';
import '../../../widgets/background/star_background.dart';
import '../../../widgets/buttons/hesperis_button.dart';
import '../../../widgets/buttons/circle_icon_button.dart';
import '../../../widgets/feedback/state_views.dart';
import '../../../widgets/inputs/hesperis_text_field.dart';
import '../../../widgets/navigation/hesperis_app_bar.dart';
import '../../../widgets/progress/progress_ring.dart';
import '../../../widgets/text/accent_title.dart';
import '../widgets/ritual_dialogs.dart';
import '../widgets/ritual_icons.dart';
import '../widgets/ritual_l10n.dart';
import '../widgets/ritual_palette.dart';

/// 369 / 555 manifestation writing.
class ManifestPage extends StatefulWidget {
  const ManifestPage({super.key, this.prefill});

  /// Intention suggested by the caller (`?intention=`), e.g. an affirmation.
  final String? prefill;

  @override
  State<ManifestPage> createState() => _ManifestPageState();
}

class _ManifestPageState extends State<ManifestPage> {
  late final _intention = TextEditingController(text: widget.prefill ?? '');
  final _line = TextEditingController();
  bool _prefillChecked = false;

  @override
  void dispose() {
    _intention.dispose();
    _line.dispose();
    super.dispose();
  }

  Future<void> _changeIntention({String? replacement}) async {
    final cubit = context.read<ManifestCubit>();
    final current = cubit.data?.state?.intention;
    final ok = await showRitualConfirm(
      context,
      title: context.tr(LocaleKeys.ritualChangeConfirmTitle),
      body: context.tr(LocaleKeys.ritualChangeConfirmBody),
      confirm: context.tr(LocaleKeys.ritualChange),
    );
    if (!ok || !mounted) return;
    _intention.text = replacement ?? current ?? '';
    await cubit.reset();
  }

  Future<void> _showMenu() async {
    final change = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: AppColors.surface1,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xxl)),
      ),
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: ListTile(
            minTileHeight: AppSizes.listRow,
            leading: const AppIcon(
              RitualIcons.edit,
              size: 20,
              color: AppColors.gold,
            ),
            title: Text(
              context.tr(LocaleKeys.ritualChangeIntention),
              style: AppTextStyles.titleSmall,
            ),
            onTap: () => Navigator.of(sheet).pop(true),
          ),
        ),
      ),
    );
    if (change ?? false) await _changeIntention();
  }

  void _onState(BuildContext context, BaseState<ManifestView> state) {
    if (_prefillChecked || state is! Success<ManifestView>) return;
    _prefillChecked = true;
    final prefill = widget.prefill?.trim() ?? '';
    final current = state.data.state;
    if (prefill.isNotEmpty &&
        current != null &&
        current.intention != prefill &&
        !current.runComplete(state.data.today)) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _changeIntention(replacement: prefill),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ManifestCubit, BaseState<ManifestView>>(
      listener: _onState,
      builder: (context, state) {
        final cubit = context.read<ManifestCubit>();
        final method = cubit.method;
        final view = cubit.data;
        final run = view?.state;
        final methodTitle = context.tr(LocaleKeys.ritualMethodTitle).fill({
          'method': method.id,
        });

        var title = methodTitle;
        String? eyebrow;
        if (view != null && run != null) {
          final day = min(view.day, method.days);
          eyebrow = '${method.id} · ${RitualFormat.dayN(context, day)}';
          final session = view.currentSession;
          if (session != null && view.justCompleted == null) {
            title = RitualFormat.sessionTitle(context, method, session);
          }
        }

        final Widget body = switch (state) {
          Success(data: final v) when v.state == null => _IntentionEditor(
            method: method,
            controller: _intention,
          ),
          Success(data: final v) when v.runComplete => _Finished(
            view: v,
            child: _RunComplete(method: method),
          ),
          Success(data: final v)
              when v.justCompleted != null || v.dayComplete =>
            _Finished(
              view: v,
              child: _SessionComplete(view: v),
            ),
          Success(data: final v) => _Writing(view: v, controller: _line),
          Failure() || NetworkFailure() => Padding(
            padding: const EdgeInsets.all(AppSpacing.page),
            child: ErrorView(onRetry: cubit.load),
          ),
          _ => const Center(
            child: CircularProgressIndicator(color: AppColors.gold),
          ),
        };

        return HesperisScaffold(
          glow: StarGlow.bottom,
          density: 60,
          appBar: HesperisAppBar(
            title: title,
            eyebrow: eyebrow,
            action: run == null
                ? null
                : CircleIconButton(
                    icon: RitualIcons.more,
                    semanticLabel: context.tr(LocaleKeys.ritualMore),
                    onPressed: _showMenu,
                  ),
          ),
          body: body,
        );
      },
    );
  }
}

class _IntentionEditor extends StatefulWidget {
  const _IntentionEditor({required this.method, required this.controller});

  final ManifestMethod method;
  final TextEditingController controller;

  @override
  State<_IntentionEditor> createState() => _IntentionEditorState();
}

class _IntentionEditorState extends State<_IntentionEditor> {
  bool _busy = false;

  Future<void> _start() async {
    setState(() => _busy = true);
    await context.read<ManifestCubit>().start(
      widget.controller.text,
      journalTitle: context.tr(LocaleKeys.ritualIntentionJournalTitle),
    );
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final how = context
        .tr(
          widget.method == ManifestMethod.m369
              ? LocaleKeys.ritualHow369
              : LocaleKeys.ritualHow555,
        )
        .fill({'days': '${widget.method.days}'});
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.xs,
        AppSpacing.page,
        AppSpacing.xl,
      ),
      children: [
        AccentTitle(
          context.tr(LocaleKeys.ritualIntentionTitle),
          style: AppTextStyles.h1.copyWith(height: 1.1),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          context.tr(LocaleKeys.ritualIntentionSub),
          style: AppTextStyles.bodySmall.copyWith(fontSize: 14),
        ),
        const SizedBox(height: AppSpacing.lg),
        HesperisTextField(
          label: context.tr(LocaleKeys.ritualIntentionLabel),
          hint: context.tr(LocaleKeys.ritualIntentionHint),
          controller: widget.controller,
          maxLines: 3,
          keyboardType: TextInputType.multiline,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: RitualPalette.card,
            borderRadius: BorderRadius.circular(AppRadii.md),
            border: Border.all(color: AppColors.lineSubtle),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.sm,
            children: [
              Text(
                widget.method.id,
                style: AppTextStyles.h3.copyWith(color: AppColors.gold),
              ),
              Expanded(child: Text(how, style: AppTextStyles.bodySmall)),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        HesperisButton(
          label: context.tr(LocaleKeys.ritualStart),
          loading: _busy,
          onPressed: widget.controller.text.trim().isEmpty ? null : _start,
        ),
      ],
    );
  }
}

/// Ring + intention header shared by the writing and finished states.
class _IntentionHeader extends StatelessWidget {
  const _IntentionHeader({required this.view});

  final ManifestView view;

  @override
  Widget build(BuildContext context) {
    final method = view.method;
    final session =
        view.justCompleted ?? view.currentSession ?? method.sessions.length - 1;
    final target = method.sessions[session];
    final count = view.counts[session];
    return Row(
      spacing: AppSpacing.md,
      children: [
        ProgressRing(
          progress: count / target,
          size: 80,
          stroke: 5,
          semanticLabel: context.tr(LocaleKeys.ritualRingLabel).fill({
            'n': '$count',
            'total': '$target',
          }),
          child: ExcludeSemantics(
            child: Text(
              '$count/$target',
              style: AppTextStyles.h3.copyWith(fontSize: 22),
            ),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(
                context.tr(LocaleKeys.ritualIntentionLabel).toUpperCase(),
                style: AppTextStyles.overline.copyWith(letterSpacing: 2),
              ),
              Text(
                view.state!.intention,
                style: AppTextStyles.quote.copyWith(height: 1.25),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Pips extends StatelessWidget {
  const _Pips({required this.count, required this.target});

  final int count;
  final int target;

  @override
  Widget build(BuildContext context) {
    if (target > 12) {
      return ExcludeSemantics(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: LinearProgressIndicator(
            value: count / target,
            minHeight: 4,
            color: AppColors.gold,
            backgroundColor: AppColors.line,
          ),
        ),
      );
    }
    return ExcludeSemantics(
      child: Row(
        spacing: 5,
        children: [
          for (var i = 0; i < target; i++)
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                height: 4,
                decoration: BoxDecoration(
                  color: i < count ? AppColors.gold : AppColors.line,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Writing extends StatefulWidget {
  const _Writing({required this.view, required this.controller});

  final ManifestView view;
  final TextEditingController controller;

  @override
  State<_Writing> createState() => _WritingState();
}

class _WritingState extends State<_Writing> {
  bool _busy = false;

  Future<void> _submit() async {
    final text = widget.controller.text;
    if (text.trim().isEmpty || _busy) return;
    setState(() => _busy = true);
    HapticFeedback.lightImpact();
    await context.read<ManifestCubit>().write(text);
    widget.controller.clear();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final view = widget.view;
    final session = view.currentSession!;
    final target = view.method.sessions[session];
    final count = view.counts[session];
    final lines = view.state!.linesFor(view.today);
    final shown = lines.sublist(lines.length - min(lines.length, count));
    final next = count + 1;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.xxs,
        AppSpacing.page,
        28,
      ),
      children: [
        _IntentionHeader(view: view),
        const SizedBox(height: 14),
        _Pips(count: count, target: target),
        const SizedBox(height: 14),
        for (var i = 0; i < shown.length; i++) ...[
          _WrittenLine(number: count - shown.length + i + 1, text: shown[i]),
          const SizedBox(height: 6),
        ],
        const SizedBox(height: AppSpacing.xs),
        Text(
          context
              .tr(LocaleKeys.ritualWriteLabel)
              .fill(RitualFormat.ordinal(next)),
          style: AppTextStyles.label,
        ),
        const SizedBox(height: 10),
        TextField(
          controller: widget.controller,
          minLines: 2,
          maxLines: 4,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) => setState(() {}),
          style: AppTextStyles.quote.copyWith(
            fontStyle: FontStyle.normal,
            fontSize: 19,
            height: 1.35,
          ),
          decoration: InputDecoration(
            hintText: view.state!.intention,
            hintStyle: AppTextStyles.quote.copyWith(
              fontStyle: FontStyle.normal,
              fontSize: 19,
              color: AppColors.textTertiary,
            ),
            filled: true,
            fillColor: RitualPalette.input,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadii.md),
              borderSide: const BorderSide(color: AppColors.line),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadii.md),
              borderSide: const BorderSide(color: AppColors.gold, width: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 10),
        HesperisButton(
          label: context.tr(LocaleKeys.ritualWrote),
          loading: _busy,
          onPressed: widget.controller.text.trim().isEmpty ? null : _submit,
        ),
      ],
    );
  }
}

class _WrittenLine extends StatelessWidget {
  const _WrittenLine({required this.number, required this.text});

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$number. $text, ${context.tr(LocaleKeys.ritualWritten)}',
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: 40),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: RitualPalette.cardSoft,
          borderRadius: BorderRadius.circular(AppRadii.sm),
          border: Border.all(color: AppColors.surface3),
        ),
        child: Row(
          spacing: 10,
          children: [
            SizedBox(
              width: 18,
              child: Text(
                '$number',
                style: AppTextStyles.h3.copyWith(
                  fontSize: 15,
                  color: AppColors.gold,
                ),
              ),
            ),
            Expanded(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.h3.copyWith(
                  fontSize: 16,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            const AppIcon(
              AppIcons.check,
              size: 14,
              strokeWidth: 2.6,
              color: AppColors.success,
            ),
          ],
        ),
      ),
    );
  }
}

class _Finished extends StatelessWidget {
  const _Finished({required this.view, required this.child});

  final ManifestView view;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.xxs,
        AppSpacing.page,
        28,
      ),
      children: [
        _IntentionHeader(view: view),
        const SizedBox(height: AppSpacing.xxl),
        child,
      ],
    );
  }
}

class _SessionComplete extends StatelessWidget {
  const _SessionComplete({required this.view});

  final ManifestView view;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ManifestCubit>();
    final method = view.method;
    final next = view.currentSession;
    final String sub;
    if (next != null) {
      sub = context.tr(LocaleKeys.ritualSessionNextSub).fill({
        'session': RitualFormat.sessionTitle(context, method, next),
      });
    } else {
      sub = context.tr(LocaleKeys.ritualDayDoneSub).fill({
        'done': '${view.state!.writtenOn(view.today)}',
        'total': '${method.perDay}',
        'next': RitualFormat.dayN(context, view.day + 1).toLowerCase(),
      });
    }
    return Column(
      spacing: 10,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            context.tr(LocaleKeys.ritualSessionDone),
            textAlign: TextAlign.center,
            style: AppTextStyles.h2.copyWith(color: AppColors.gold),
          ),
        ),
        Text(
          sub,
          textAlign: TextAlign.center,
          style: AppTextStyles.bodySmall.copyWith(fontSize: 14),
        ),
        const SizedBox(height: AppSpacing.xs),
        if (next != null) ...[
          HesperisButton(
            label: context.tr(LocaleKeys.ritualNextSession),
            onPressed: cubit.continueToNextSession,
          ),
          HesperisButton.ghost(
            label: context.tr(LocaleKeys.ritualBackToRitual),
            onPressed: () => context.pop(),
          ),
        ] else
          HesperisButton(
            label: context.tr(LocaleKeys.ritualBackToRitual),
            onPressed: () => context.pop(),
          ),
      ],
    );
  }
}

class _RunComplete extends StatelessWidget {
  const _RunComplete({required this.method});

  final ManifestMethod method;

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: 10,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            context.tr(LocaleKeys.ritualRunDone).fill({'method': method.id}),
            textAlign: TextAlign.center,
            style: AppTextStyles.h2.copyWith(color: AppColors.gold),
          ),
        ),
        Text(
          context.tr(LocaleKeys.ritualRunDoneSub),
          textAlign: TextAlign.center,
          style: AppTextStyles.bodySmall.copyWith(fontSize: 14),
        ),
        const SizedBox(height: AppSpacing.xs),
        HesperisButton(
          label: context.tr(LocaleKeys.ritualRunRestart),
          onPressed: context.read<ManifestCubit>().reset,
        ),
        HesperisButton.ghost(
          label: context.tr(LocaleKeys.ritualBackToRitual),
          onPressed: () => context.pop(),
        ),
      ],
    );
  }
}
