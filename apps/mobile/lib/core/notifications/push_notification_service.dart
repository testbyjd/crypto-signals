abstract class PushNotificationService {
  Future<PushAvailability> initialize();

  Future<PushPermissionState> requestPermission();

  Future<PushPermissionState> currentPermission();

  Stream<String> get tokenRefreshStream;

  Stream<PushDeepLink> get deepLinkStream;

  Future<String?> readToken();

  Future<void> dispose();
}

enum PushAvailability {
  available,
  unavailable,
}

enum PushPermissionState {
  granted,
  denied,
  permanentlyDenied,
  notDetermined,
}

class PushDeepLink {
  const PushDeepLink({
    required this.path,
    this.signalSlug,
  });

  final String path;
  final String? signalSlug;

  factory PushDeepLink.fromMessageData(Map<String, dynamic> data) {
    final explicitPath = data['deep_link'] as String? ?? data['path'] as String?;
    final slug = data['signal_slug'] as String? ?? data['slug'] as String?;
    if (explicitPath != null && explicitPath.isNotEmpty) {
      return PushDeepLink(path: explicitPath, signalSlug: slug);
    }
    if (slug != null && slug.isNotEmpty) {
      return PushDeepLink(path: '/signals/$slug', signalSlug: slug);
    }
    return const PushDeepLink(path: '/home');
  }
}
