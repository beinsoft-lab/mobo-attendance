/// Provides the compile-time identity used for all Mobo API requests.
///
/// Values are supplied with `--dart-define` or
/// `--dart-define-from-file=.env` when the company APK is built.
abstract final class ClientApiConfig {
  /// Base URL of the Mobo License and Bootstrap API.
  static const String apiBaseUrl = String.fromEnvironment(
    'LICENSE_API_BASE_URL',
    defaultValue: 'https://api-mobo.wijayasuksesmulya.co.id/',
  );

  /// Company key embedded in the APK build.
  static const String clientKey = String.fromEnvironment(
    'CLIENT_KEY',
    defaultValue: 'pt-wijaya-sukses-mulya-3a45f381',
  );
}
