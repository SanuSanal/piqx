import 'dart:convert';

import '../data/page_cleanup.dart';

/// Page script: hides what [cleanup] says to. Elements are hidden, not removed, so the page's
/// own scripts still find them. It checks again whenever the page adds or removes elements, as
/// both lists and players often load late. A selector the browser can't read is ignored.
/// Installs once per page.
String pageCleanupJs(PageCleanup cleanup) => _pageCleanupJs.replaceFirst('RULES', jsonEncode(cleanup));

const _pageCleanupJs = r'''
(() => {
  if (window.__piqxCleanup || !document.documentElement) return;
  window.__piqxCleanup = true;
  const rules = RULES;
  const mark = 'data-piqx-cleaned';
  const valid = (selector) => {
    try {
      return !!selector && !!document.createDocumentFragment().querySelectorAll(selector);
    } catch (_) {
      return false;
    }
  };

  const none = '{display:none !important}';
  const style = document.createElement('style');
  style.textContent = '[' + mark + ']' + none + (valid(rules.hide) ? '\n' + rules.hide + none : '');
  document.documentElement.appendChild(style);
  if (!valid(rules.keepOnly)) return;

  let queued = false;
  const check = () => {
    queued = false;
    if (!document.body) return;
    const kept = new Set(document.body.querySelectorAll(rules.keepOnly));
    if (!kept.size) {
      for (const el of document.querySelectorAll('[' + mark + ']')) el.removeAttribute(mark);
      return;
    }
    const around = new Set();
    for (const el of kept) {
      for (let p = el.parentElement; p && !around.has(p); p = p.parentElement) around.add(p);
    }
    // Down from the top, as ads also sit next to the body: kept elements stay with all they
    // contain, the ones around them stay but are gone through too, and the rest is hidden.
    const visit = (parent) => {
      for (const el of parent.children) {
        const show = kept.has(el) || around.has(el);
        if (el.hasAttribute(mark) === show) el.toggleAttribute(mark, !show);
        if (around.has(el) && !kept.has(el)) visit(el);
      }
    };
    visit(document.documentElement);
  };
  const queue = () => {
    if (queued) return;
    queued = true;
    requestAnimationFrame(check);
  };
  new MutationObserver(queue).observe(document.documentElement, { childList: true, subtree: true });
  queue();
})();
''';
