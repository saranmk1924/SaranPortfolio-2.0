import 'dart:js_interop';

@JS('getPortfolioTurnstileToken')
external JSString? _getPortfolioTurnstileToken();

@JS('refreshPortfolioTurnstile')
external void _refreshPortfolioTurnstile();

@JS('preparePortfolioTurnstile')
external void _preparePortfolioTurnstile();

Future<String?> getTurnstileToken() async {
  _preparePortfolioTurnstile();
  for (var attempt = 0; attempt < 120; attempt++) {
    final token = _getPortfolioTurnstileToken()?.toDart;
    if (token != null && token.isNotEmpty) return token;
    await Future<void>.delayed(const Duration(milliseconds: 250));
  }
  return null;
}

void refreshTurnstile() => _refreshPortfolioTurnstile();
