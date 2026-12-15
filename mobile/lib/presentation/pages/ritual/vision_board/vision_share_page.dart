import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../cubits/ritual/vision_board/vision_board_cubit.dart';
import '../../../../data/models/local/ritual/vision_board_model.dart';
import '../../../../data/models/local/ritual/vision_poster_info.dart';
import '../../../widgets/background/hesperis_scaffold.dart';
import '../../../widgets/buttons/hesperis_button.dart';
import '../../../widgets/inputs/segmented_tabs.dart';
import '../../../widgets/inputs/select_chip.dart';
import '../../../widgets/navigation/hesperis_app_bar.dart';
import 'vision_poster.dart';

/// Lets the user turn the board into a lock-screen wallpaper or a story
/// image and hand it to the share sheet (Save Image, Instagram, ...).
/// Everything is drawn on the device; no photo is uploaded.
Future<void> showVisionSharePage(
  BuildContext context, {
  required VisionBoardModel board,
  required String title,
  required VisionBoardCubit cubit,
}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    fullscreenDialog: true,
    builder: (_) => _VisionSharePage(board: board, title: title, cubit: cubit),
  ),
);

class _VisionSharePage extends StatefulWidget {
  const _VisionSharePage({
    required this.board,
    required this.title,
    required this.cubit,
  });

  final VisionBoardModel board;
  final String title;
  final VisionBoardCubit cubit;

  @override
  State<_VisionSharePage> createState() => _VisionSharePageState();
}

class _VisionSharePageState extends State<_VisionSharePage> {
  final _boundary = GlobalKey();
  final _shareButton = GlobalKey();
  var _format = VisionPosterFormat.wallpaper;
  var _template = VisionTemplate.cream;

  var _busy = false;
  late final Future<VisionPosterInfo> _info = widget.cubit.posterInfo();

  /// From October on, the board is about next year (as its default title).
  int get _year {
    final now = DateTime.now();
    return now.month >= 10 ? now.year + 1 : now.year;
  }

  static const _storyLogical = Size(360, 640);
  static const _storyPixelWidth = 1080.0;

  /// The poster's logical size and the pixel ratio that gives the target
  /// resolution: the phone's own screen for a wallpaper, 1080×1920 for a
  /// story.
  (Size, double) _canvas(BuildContext context) {
    final mq = MediaQuery.of(context);
    return switch (_format) {
      VisionPosterFormat.wallpaper => (mq.size, mq.devicePixelRatio),
      VisionPosterFormat.story => (
        _storyLogical,
        _storyPixelWidth / _storyLogical.width,
      ),
    };
  }

  Future<void> _share() async {
    if (_busy) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final failed = context.tr(LocaleKeys.ritualVbShareFailed);
    final (_, ratio) = _canvas(context);
    final origin = _originOf(_shareButton);
    try {
      await _info;
      final boundary =
          _boundary.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: ratio);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      final file = await widget.cubit.saveExport(bytes!.buffer.asUint8List());
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'image/png')],
          sharePositionOrigin: origin,
        ),
      );
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.surface3,
          content: Text(
            failed,
            style: const TextStyle(color: AppColors.textPrimary),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Rect? _originOf(GlobalKey key) {
    final box = key.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  @override
  Widget build(BuildContext context) {
    final (size, _) = _canvas(context);
    const formats = VisionPosterFormat.values;
    final pictures = widget.board.pictures.length;
    final hidden = pictures - _template.maxPictures;
    return HesperisScaffold(
      density: 30,
      appBar: HesperisAppBar(
        title: context.tr(LocaleKeys.ritualVbShareTitle),
        onBack: () => Navigator.of(context).pop(),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.page,
                  vertical: AppSpacing.xs,
                ),
                child: Center(
                  child: AspectRatio(
                    aspectRatio: size.width / size.height,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppRadii.lg),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadii.lg),
                        child: FutureBuilder<VisionPosterInfo>(
                          future: _info,
                          builder: (context, snap) {
                            final info = snap.data;
                            if (info == null) {
                              return const Center(
                                child: CircularProgressIndicator(
                                  color: AppColors.gold,
                                ),
                              );
                            }
                            return FittedBox(
                              child: RepaintBoundary(
                                key: _boundary,
                                child: SizedBox.fromSize(
                                  size: size,
                                  child: MediaQuery(
                                    // The poster keeps its layout at any
                                    // text size.
                                    data: MediaQuery.of(context).copyWith(
                                      textScaler: TextScaler.noScaling,
                                    ),
                                    child: VisionPoster(
                                      template: _template,
                                      format: _format,
                                      data: VisionPosterData(
                                        board: widget.board,
                                        title: widget.title,
                                        info: info,
                                        photoFile: widget.cubit.photoFile,
                                        year: _year,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 22,
              child: hidden > 0
                  ? Text(
                      context.tr(LocaleKeys.ritualVbShareFits).fill({
                        'n': '${_template.maxPictures}',
                        'total': '$pictures',
                      }),
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodySmall,
                    )
                  : null,
            ),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.page,
                ),
                itemCount: VisionTemplate.values.length,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (context, i) {
                  final t = VisionTemplate.values[i];
                  return SelectChip(
                    label: context.tr(t.labelKey),
                    selected: t == _template,
                    onTap: () => setState(() => _template = t),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.sm,
                AppSpacing.page,
                AppSpacing.sm,
              ),
              child: SegmentedTabs(
                labels: [
                  context.tr(LocaleKeys.ritualVbShareWallpaper),
                  context.tr(LocaleKeys.ritualVbShareStory),
                ],
                selectedIndex: formats.indexOf(_format),
                onChanged: (i) => setState(() => _format = formats[i]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
              child: Text(
                context.tr(
                  _format == VisionPosterFormat.wallpaper
                      ? LocaleKeys.ritualVbShareWallpaperHint
                      : LocaleKeys.ritualVbShareStoryHint,
                ),
                textAlign: TextAlign.center,
                style: AppTextStyles.bodySmall,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.sm,
                AppSpacing.page,
                AppSpacing.sm,
              ),
              child: HesperisButton(
                key: _shareButton,
                label: context.tr(LocaleKeys.ritualVbShareButton),
                loading: _busy,
                onPressed: _share,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
