import 'package:url_launcher/url_launcher.dart';

import 'logger.dart';

/// Web pages the app links to.
abstract final class Links {
  /// Free, confidential helplines by country (independent directory).
  static final helplines = Uri.parse('https://findahelpline.com');

  static const _site = 'https://easiergoods.store';

  /// Privacy policy in [lang] (English is the site's root version).
  static Uri privacy(String lang) => _page(lang, 'privacy');

  /// Terms of use in [lang].
  static Uri terms(String lang) => _page(lang, 'terms');

  static Uri _page(String lang, String page) =>
      Uri.parse(lang == 'en' ? '$_site/$page' : '$_site/$lang/$page');
}

/// Opens [url] in the browser. Returns false if nothing could open it.
Future<bool> openLink(Uri url) async {
  try {
    return await launchUrl(url, mode: LaunchMode.externalApplication);
  } catch (e) {
    log.warning('Could not open $url: $e');
    return false;
  }
}
