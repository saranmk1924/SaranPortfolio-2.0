import 'dart:js_interop';

@JS('getPortfolioTurnstileToken')
external JSString? _getPortfolioTurnstileToken();

@JS('refreshPortfolioTurnstile')
external void _refreshPortfolioTurnstile();

Future<String?> getTurnstileToken() async {
  for (var attempt = 0; attempt < 32; attempt++) {
    final token = _getPortfolioTurnstileToken()?.toDart;
    if (token != null && token.isNotEmpty) return token;
    await Future<void>.delayed(const Duration(milliseconds: 250));
  }
  return null;
}

void refreshTurnstile() => _refreshPortfolioTurnstile();
