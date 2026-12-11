import 'dart:js_interop';

@JS('getPortfolioTurnstileToken')
external JSString? _getPortfolioTurnstileToken();

String? getTurnstileToken() => _getPortfolioTurnstileToken()?.toDart;
