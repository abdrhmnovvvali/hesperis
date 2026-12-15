import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../data/models/local/ritual/vision_board_model.dart';
import '../../../../data/models/local/ritual/vision_poster_info.dart';
import 'vision_collage.dart';
import 'vision_poster_parts.dart';
import 'vision_templates.dart';

export 'vision_poster_parts.dart'
    show VisionBoardPieces, VisionPhoto, VisionPosterFormat;

/// The looks the board can be exported in: three collage styles that
/// take every picture, then the themed designs with room for a few.
enum VisionTemplate {
  cream(LocaleKeys.ritualVbTplCream, CollagePoster.maxPictures),
  white(LocaleKeys.ritualVbTplWhite, CollagePoster.maxPictures),
  night(LocaleKeys.ritualVbTplNight, CollagePoster.maxPictures),
  ticket(LocaleKeys.ritualVbTplTicket, 6),
  tarot(LocaleKeys.ritualVbTplTarot, 3),
  newspaper(LocaleKeys.ritualVbTplNewspaper, 5),
  natal(LocaleKeys.ritualVbTplNatal, 9);

  const VisionTemplate(this.labelKey, this.maxPictures);

  final String labelKey;

  /// How many pictures the design has room for, from the board's start.
  final int maxPictures;

  bool get isCollage => maxPictures == CollagePoster.maxPictures;
}

/// Everything a template draws from.
class VisionPosterData {
  const VisionPosterData({
    required this.board,
    required this.title,
    required this.info,
    required this.photoFile,
    required this.year,
  });

  final VisionBoardModel board;
  final String title;
  final VisionPosterInfo info;
  final File Function(String name) photoFile;

  /// The year the board is about.
  final int year;
}

/// The board laid out as one image in [template]. Sized by its parent.
class VisionPoster extends StatelessWidget {
  const VisionPoster({
    required this.data,
    required this.template,
    required this.format,
    super.key,
  });

  final VisionPosterData data;
  final VisionTemplate template;
  final VisionPosterFormat format;

  @override
  Widget build(BuildContext context) => switch (template) {
    VisionTemplate.cream => CollagePoster(
      data: data,
      format: format,
      style: CollageStyle.cream,
    ),
    VisionTemplate.white => CollagePoster(
      data: data,
      format: format,
      style: CollageStyle.white,
    ),
    VisionTemplate.night => CollagePoster(
      data: data,
      format: format,
      style: CollageStyle.night,
    ),
    VisionTemplate.ticket => TicketPoster(data: data, format: format),
    VisionTemplate.tarot => TarotPoster(data: data, format: format),
    VisionTemplate.newspaper => NewspaperPoster(data: data, format: format),
    VisionTemplate.natal => NatalPoster(data: data, format: format),
  };
}

/// A gold dot and one goal.
class GoalLine extends StatelessWidget {
  const GoalLine({required this.text, super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 8,
      children: [
        Container(
          width: 5,
          height: 5,
          decoration: const BoxDecoration(
            color: AppColors.gold,
            shape: BoxShape.circle,
          ),
        ),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySmall.copyWith(
              color: color ?? AppColors.textBody,
            ),
          ),
        ),
      ],
    ),
  );
}
