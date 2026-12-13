import 'package:web/web.dart' as web;

bool get isSecureContext => web.window.isSecureContext;
bool get hasTouchInput => web.window.navigator.maxTouchPoints > 0;

bool legacyCopy(String text) {
  web.HTMLTextAreaElement? area;
  try {
    area = web.document.createElement('textarea') as web.HTMLTextAreaElement
      ..value = text
      ..readOnly = true
      ..style.position = 'fixed'
      ..style.top = '0'
      ..style.left = '0'
      ..style.width = '1px'
      ..style.height = '1px'
      ..style.opacity = '0'
      ..style.fontSize = '16px';
    web.document.body!.append(area);
    area.focus();
    area.select();
    area.setSelectionRange(0, text.length);
    return web.document.execCommand('copy');
  } catch (_) {
    return false;
  } finally {
    area?.remove();
  }
}
