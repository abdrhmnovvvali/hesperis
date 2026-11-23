import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../cubits/insight/insight_args.dart';
import '../../../../cubits/me/journal_editor/journal_editor_cubit.dart';
import '../../../../data/models/insight/insight_request.dart';
import '../../../../data/models/local/journal_entry_model.dart';
import '../../../widgets/app_icon.dart';
import '../../../widgets/astro/moon_phase_icon.dart';
import '../../../widgets/background/hesperis_scaffold.dart';
import '../../../widgets/background/star_background.dart';
import '../../../widgets/buttons/circle_icon_button.dart';
import '../../../widgets/buttons/hesperis_button.dart';
import '../../../widgets/feedback/state_views.dart';
import '../../../widgets/inputs/select_chip.dart';
import '../../../widgets/navigation/hesperis_app_bar.dart';
import '../../insight/widgets/insight_entry_card.dart';
import '../widgets/me_dialogs.dart';
import '../widgets/me_formatters.dart';
import '../widgets/me_icons.dart';
import '../widgets/mood_dot.dart';

/// New / edit journal entry (`/me/journal/new`, `/me/journal/:id`).
class JournalEditorPage extends StatefulWidget {
  const JournalEditorPage({super.key});

  @override
  State<JournalEditorPage> createState() => _JournalEditorPageState();
}

class _JournalEditorPageState extends State<JournalEditorPage> {
  late final _cubit = context.read<JournalEditorCubit>();
  late final _title = TextEditingController(text: _cubit.state.title);
  late final _body = TextEditingController(text: _cubit.state.body);
  bool _cardRequested = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_cardRequested) {
      _cardRequested = true;
      _cubit.loadCardName(Localizations.localeOf(context).languageCode);
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _onPopBlocked() async {
    final discard = await showMeConfirm(
      context,
      title: context.tr(LocaleKeys.meDiscardTitle),
      message: context.tr(LocaleKeys.meDiscardBody),
      confirmLabel: context.tr(LocaleKeys.meDiscard),
      cancelLabel: context.tr(LocaleKeys.meKeepEditing),
      destructive: true,
    );
    if (discard && mounted) context.pop();
  }

  Future<void> _save() async {
    final ok = await _cubit.save();
    if (ok && mounted) context.pop(true);
  }

  Future<void> _more() async {
    final delete = await showMeSheet<bool>(
      context,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: ListTile(
            minTileHeight: AppSizes.listRow,
            leading: const AppIcon(MeIcons.trash, color: AppColors.error),
            title: Text(
              context.tr(LocaleKeys.meDelete),
              style: const TextStyle(color: AppColors.error, fontSize: 15),
            ),
            onTap: () => Navigator.of(sheetContext).pop(true),
          ),
        ),
      ),
    );
    if (delete != true || !mounted) return;
    final confirmed = await showMeConfirm(
      context,
      title: context.tr(LocaleKeys.meDeleteEntryTitle),
      message: context.tr(LocaleKeys.meDeleteEntryBody),
      confirmLabel: context.tr(LocaleKeys.meDelete),
      cancelLabel: context.tr(LocaleKeys.meCancel),
      destructive: true,
    );
    if (!confirmed) return;
    await _cubit.delete();
    if (mounted) context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<JournalEditorCubit, JournalEditorState>(
      builder: (context, state) {
        final blocked =
            state.dirty && state.status == JournalEditorStatus.editing;
        return PopScope(
          canPop: !blocked,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _onPopBlocked();
          },
          child: HesperisScaffold(
            glow: StarGlow.none,
            density: 30,
            appBar: HesperisAppBar(
              title: context.tr(
                state.isNew ? LocaleKeys.meNewEntry : LocaleKeys.meEntryTitle,
              ),
              onBack: () => Navigator.of(context).maybePop(),
              action: state.isNew
                  ? null
                  : CircleIconButton(
                      icon: MeIcons.more,
                      semanticLabel: context.tr(LocaleKeys.meMore),
                      onPressed: _more,
                    ),
            ),
            body: state.status == JournalEditorStatus.notFound
                ? Center(
                    child: EmptyState(
                      title: context.tr(LocaleKeys.meEntryNotFound),
                      message: '',
                    ),
                  )
                : _EditorBody(
                    state: state,
                    title: _title,
                    body: _body,
                    onSave: _save,
                  ),
          ),
        );
      },
    );
  }
}

class _EditorBody extends StatelessWidget {
  const _EditorBody({
    required this.state,
    required this.title,
    required this.body,
    required this.onSave,
  });

  final JournalEditorState state;
  final TextEditingController title;
  final TextEditingController body;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<JournalEditorCubit>();
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.xxs,
              AppSpacing.page,
              AppSpacing.md,
            ),
            children: [
              _TypeChips(selected: state.type, onSelect: cubit.setType),
              const SizedBox(height: 14),
              _ContextChips(state: state),
              const SizedBox(height: 14),
              if (state.prompt != null)
                Text(
                  state.prompt!,
                  style: AppTextStyles.quote.copyWith(
                    color: AppColors.goldSoft,
                  ),
                )
              else
                Text(
                  state.type.promptLabel(context).toUpperCase(),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.5,
                    color: AppColors.gold,
                  ),
                ),
              TextField(
                controller: title,
                onChanged: cubit.setTitle,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.sentences,
                style: AppTextStyles.h2.copyWith(fontSize: 26),
                decoration: InputDecoration(
                  hintText: context.tr(LocaleKeys.meTitleHint),
                  hintStyle: AppTextStyles.h2.copyWith(
                    fontSize: 26,
                    color: AppColors.textTertiary,
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  enabledBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(color: AppColors.line),
                  ),
                  focusedBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(color: AppColors.gold),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Semantics(
                label: context.tr(LocaleKeys.meBodyA11y),
                textField: true,
                child: TextField(
                  controller: body,
                  onChanged: cubit.setBody,
                  minLines: 8,
                  maxLines: null,
                  keyboardType: TextInputType.multiline,
                  textCapitalization: TextCapitalization.sentences,
                  style: AppTextStyles.body.copyWith(
                    fontSize: 16,
                    height: 1.65,
                  ),
                  decoration: InputDecoration(
                    hintText: state.type.placeholder(context),
                    hintStyle: AppTextStyles.body.copyWith(
                      fontSize: 16,
                      height: 1.65,
                      color: AppColors.textTertiary,
                    ),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
              if (state.type == JournalType.dream) ...[
                const SizedBox(height: 14),
                _DreamHelper(body: state.body),
                const SizedBox(height: 14),
                _DreamInsight(state: state),
              ],
            ],
          ),
        ),
        _BottomBar(state: state, onSave: onSave),
      ],
    );
  }
}

class _TypeChips extends StatelessWidget {
  const _TypeChips({required this.selected, required this.onSelect});

  final JournalType selected;
  final ValueChanged<JournalType> onSelect;

  @override
  Widget build(BuildContext context) => Semantics(
    label: context.tr(LocaleKeys.meEditorTypesA11y),
    container: true,
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        spacing: 6,
        children: [
          for (final t in JournalType.values)
            SelectChip(
              label: t.label(context),
              selected: t == selected,
              height: AppSizes.minTouch,
              onTap: () => onSelect(t),
            ),
        ],
      ),
    ),
  );
}

class _ContextChips extends StatelessWidget {
  const _ContextChips({required this.state});

  final JournalEditorState state;

  @override
  Widget build(BuildContext context) {
    Widget chip(String label, {Widget? leading}) => Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.surface3,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          ?leading,
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppColors.lavender),
          ),
        ],
      ),
    );
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        chip(MeFormat.dayMonthTime(context, state.createdAt)),
        chip(
          state.moonPhase.label(context),
          leading: MoonPhaseIcon(
            date: state.createdAt,
            size: 14,
            shadowColor: AppColors.surface3,
          ),
        ),
        if (state.cardName != null)
          chip(
            context.tr(LocaleKeys.meCardChip).fill({'name': state.cardName!}),
          ),
      ],
    );
  }
}

class _DreamHelper extends StatelessWidget {
  const _DreamHelper({required this.body});

  final String body;

  /// Up to 3 distinct longer words from the dream as symbol hints.
  static List<String> symbols(String text) {
    final seen = <String>{};
    for (final raw in text.toLowerCase().split(
      RegExp(r'[^\p{L}]+', unicode: true),
    )) {
      if (raw.length >= 5) seen.add(raw);
      if (seen.length == 3) break;
    }
    return seen.toList();
  }

  @override
  Widget build(BuildContext context) {
    final found = symbols(body);
    final label = found.isEmpty
        ? context.tr(LocaleKeys.meDreamHelperEmpty)
        : context.tr(LocaleKeys.meDreamHelper).fill({
            'symbols': found.join(', '),
          });
    return Material(
      color: AppColors.lavender.withValues(alpha: 0.08),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        side: BorderSide(color: AppColors.lavender.withValues(alpha: 0.3)),
      ),
      child: InkWell(
        customBorder: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
        // TODO(dreams): symbol dictionary screen.
        onTap: () => showMeSnack(context, context.tr(LocaleKeys.comingSoon)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.minTouch),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              spacing: 10,
              children: [
                const AppIcon(MeIcons.eye, size: 20, color: AppColors.lavender),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                Text(
                  context.tr(LocaleKeys.meEntertainment),
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textTertiary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// AI dream interpretation: the saved one (opens offline) and/or the
/// "Interpret with AI" button with its privacy line.
class _DreamInsight extends StatelessWidget {
  const _DreamInsight({required this.state});

  final JournalEditorState state;

  void _open(BuildContext context) {
    final cubit = context.read<JournalEditorCubit>();
    final text = state.body;
    openInsight(
      context,
      InsightArgs(
        request: DreamInsightRequest(text),
        onResult: (result) => cubit.attachInterpretation(result, text),
      ),
    );
  }

  void _openSaved(BuildContext context) => openInsight(
    context,
    InsightArgs(
      request: DreamInsightRequest(state.body),
      cached: state.interpretation,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final saved = state.interpretation;
    final current = state.interpretationIsCurrent;
    final enough = DreamInsightRequest.accepts(state.body);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xs,
      children: [
        if (saved != null)
          InsightEntryCard(
            title: context.tr(LocaleKeys.insightsDreamSaved),
            subtitle: saved.title.isNotEmpty
                ? saved.title
                : context.tr(LocaleKeys.insightsDreamSavedHint),
            onTap: () => _openSaved(context),
          ),
        if (!current) ...[
          HesperisButton.secondary(
            label: context.tr(
              saved == null
                  ? LocaleKeys.insightsDreamButton
                  : LocaleKeys.insightsDreamAgain,
            ),
            icon: AppIcons.sparkle,
            onPressed: enough ? () => _open(context) : null,
          ),
          Text(
            [
              if (!enough) context.tr(LocaleKeys.insightsDreamMin),
              context.tr(LocaleKeys.insightsDreamPrivacy),
            ].join(' '),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: AppColors.textTertiary),
          ),
        ],
      ],
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.state, required this.onSave});

  final JournalEditorState state;
  final VoidCallback onSave;

  static const _moodKeys = [
    LocaleKeys.meMood0,
    LocaleKeys.meMood1,
    LocaleKeys.meMood2,
    LocaleKeys.meMood3,
    LocaleKeys.meMood4,
  ];

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<JournalEditorCubit>();
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      padding: const EdgeInsets.only(top: 12, bottom: AppSpacing.sm),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.surface3)),
      ),
      child: Row(
        children: [
          Text(
            context.tr(LocaleKeys.meMood),
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Semantics(
              label: context.tr(LocaleKeys.meMood),
              container: true,
              child: Row(
                children: [
                  for (var i = 0; i < 5; i++)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: state.mood == i,
                        label: context.tr(_moodKeys[i]),
                        excludeSemantics: true,
                        child: InkResponse(
                          onTap: () => cubit.setMood(i),
                          radius: 22,
                          child: SizedBox(
                            height: AppSizes.minTouch,
                            child: Center(
                              child: Container(
                                width: 32,
                                height: 32,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: state.mood == i
                                        ? AppColors.gold
                                        : AppColors.transparent,
                                    width: 1.5,
                                  ),
                                ),
                                child: MoodDot(mood: i, size: 16),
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
          const SizedBox(width: 6),
          Semantics(
            button: true,
            enabled: state.canSave,
            child: Material(
              color: state.canSave ? AppColors.gold : AppColors.line,
              shape: const StadiumBorder(),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: state.canSave ? onSave : null,
                child: Container(
                  height: AppSizes.minTouch,
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  alignment: Alignment.center,
                  child: Text(
                    context.tr(LocaleKeys.meSave),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: state.canSave
                          ? AppColors.bgBase
                          : AppColors.textTertiary,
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
