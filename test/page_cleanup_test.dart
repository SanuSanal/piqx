import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:piqx/data/matches.dart';
import 'package:piqx/data/page_cleanup.dart';
import 'package:piqx/widgets/web_cleanup.dart';

void main() {
  test('each sport has its own selectors', () {
    final cleanup = PageCleanup.allFromJson(jsonDecode(
      '{"cleanup": {"football": {"hide": " nav ", "keepOnly": "details[vt-data-events-row]"},'
      ' "cricket": {"hide": "header"}}}',
    ));
    expect(cleanup[Sport.football]!.hide, 'nav');
    expect(cleanup[Sport.football]!.keepOnly, 'details[vt-data-events-row]');
    expect(cleanup[Sport.cricket]!.hide, 'header');
    expect(cleanup[Sport.cricket]!.keepOnly, isNull);
  });

  test('missing or malformed parts clear nothing', () {
    expect(PageCleanup.allFromJson(jsonDecode('{"football": "https://example.com"}')), isEmpty);
    expect(PageCleanup.allFromJson(jsonDecode('{"cleanup": "nav"}')), isEmpty);
    final cleanup = PageCleanup.allFromJson(jsonDecode('{"cleanup": {"football": "nav", "cricket": {"hide": 3, "keepOnly": " "}}}'));
    expect(cleanup[Sport.football], isNull);
    expect(cleanup[Sport.cricket]!.isEmpty, isTrue);
  });

  test('selectors reach the page script as quoted text', () {
    final js = pageCleanupJs(const PageCleanup(hide: 'a[title="x"]'));
    expect(js, contains(r'const rules = {"hide":"a[title=\"x\"]","keepOnly":null};'));
  });
}
