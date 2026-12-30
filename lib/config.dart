/// Build settings, passed with --dart-define (see README).
class Config {
  /// Where Iraj Core's APIs are: /app/v1 and /staff/v1 under it.
  static const apiBase = String.fromEnvironment(
    'API_BASE',
    defaultValue: 'https://app.irajcore.com/api',
  );

  /// Sent as X-Iraj-App-Version, so the server can ask old apps to update.
  static const appVersion = String.fromEnvironment(
    'APP_VERSION',
    defaultValue: '0.1.0',
  );
}
