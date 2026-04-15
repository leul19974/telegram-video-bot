class AppConstants {
  AppConstants._();

  static const String appName = 'NearbyShare';
  static const String appVersion = '1.0.0';

  // Database
  static const String dbName = 'nearbyshare.db';
  static const int dbVersion = 1;

  // File transfer
  static const int chunkSize = 65536; // 64KB chunks
  static const int maxFileSize = 5 * 1024 * 1024 * 1024; // 5GB
  static const int maxBatchFiles = 100;
  static const Duration transferTimeout = Duration(minutes: 30);

  // Networking
  static const String serviceType = '_nearbyshare._tcp';
  static const int discoveryTimeout = 30; // seconds
  static const int webrtcPort = 8765;

  // Chat
  static const int maxMessageLength = 4096;
  static const int maxGroupMembers = 50;

  // Encryption
  static const int aesKeyLength = 256;
  static const int ivLength = 16;

  // UI
  static const double maxBubbleWidth = 0.75; // 75% of screen width
  static const int animationDuration = 300; // ms
}
