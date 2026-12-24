import 'matches.dart';

/// What to clear off a sport's stream pages, read from the `"cleanup"` section of `streams.json`:
///
/// ```json
/// "cleanup": {
///   "football": {"hide": "nav", "keepOnly": "details[vt-data-events-row]"}
/// }
/// ```
///
/// Both are CSS selectors, and either can be left out. Missing or malformed parts clear nothing.
class PageCleanup {
  const PageCleanup({this.hide, this.keepOnly});

  static const none = PageCleanup();

  /// Elements to hide on every page.
  final String? hide;

  /// On pages that have any of these elements, everything else is hidden. Pages without them,
  /// such as the ones with the player, are left whole.
  final String? keepOnly;

  bool get isEmpty => hide == null && keepOnly == null;

  /// Reads the `"cleanup"` section of [data], the decoded `streams.json`.
  static Map<Sport, PageCleanup> allFromJson(Object? data) {
    final cleanup = data is Map ? data['cleanup'] : null;
    if (cleanup is! Map) return const {};
    return {
      for (final sport in Sport.values)
        if (cleanup[sport.name] case final Map rules)
          sport: PageCleanup(hide: _selector(rules['hide']), keepOnly: _selector(rules['keepOnly'])),
    };
  }

  static String? _selector(Object? value) => value is String && value.trim().isNotEmpty ? value.trim() : null;

  Map<String, Object?> toJson() => {'hide': hide, 'keepOnly': keepOnly};
}
