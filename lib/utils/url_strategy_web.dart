import 'package:flutter_web_plugins/url_strategy.dart';

/// Uses clean paths (e.g. /courses) instead of fragment URLs on web.
void configureUrlStrategy() {
  usePathUrlStrategy();
}
