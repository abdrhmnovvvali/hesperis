import 'package:flutter/material.dart';

import '../../../../../core/constants/locale_keys.dart';
import '../../../../widgets/feedback/ai_writing_view.dart';

/// Loading state of the deep reading (the shared AI "being written" view).
class DeepWritingView extends StatelessWidget {
  const DeepWritingView({super.key});

  static const _steps = [
    LocaleKeys.tarotDeepWriting1,
    LocaleKeys.tarotDeepWriting2,
    LocaleKeys.tarotDeepWriting3,
  ];

  @override
  Widget build(BuildContext context) => const AiWritingView(steps: _steps);
}
