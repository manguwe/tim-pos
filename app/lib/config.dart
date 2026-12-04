/// Build-time settings. Pass them when building, so nothing secret or shop-specific is in the code:
///
///   flutter build apk --release \
///     --dart-define=TIMPOS_SERVER_URL=https://pos.yourdomain.com \
///     --dart-define=TIMPOS_LICENCE_PUBLIC_KEY=<output of: npm run -s cli public-key --raw>
const String kServerUrl = String.fromEnvironment('TIMPOS_SERVER_URL', defaultValue: 'https://pos.example.com');

/// The 32-byte Ed25519 public key (base64url) that licence tokens are checked against.
/// It is public by design. The matching private key never leaves the server.
const String kLicencePublicKey = String.fromEnvironment('TIMPOS_LICENCE_PUBLIC_KEY', defaultValue: '');

/// The build number rises with every build made by GitHub (set with --dart-define=TIMPOS_BUILD_NUMBER). Phones compare it with the newest release the server knows.
const int kBuildNumber = int.fromEnvironment('TIMPOS_BUILD_NUMBER', defaultValue: 1);
const String kAppVersion = String.fromEnvironment('TIMPOS_VERSION', defaultValue: '1.0.0');
