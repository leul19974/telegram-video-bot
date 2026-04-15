/// Connection state for peer devices
enum ConnectionState {
  disconnected,
  discovering,
  connecting,
  connected,
  transferring,
  error,
}

/// Message delivery status (Telegram-style)
enum MessageStatus {
  sending,    // Clock icon
  sent,       // Single check
  delivered,  // Double check
  read,       // Double check (blue)
  failed,     // Error icon
}

/// Type of chat
enum ChatType {
  privateChat,
  group,
}

/// Transfer direction
enum TransferDirection {
  incoming,
  outgoing,
}

/// Transfer state
enum TransferState {
  queued,
  inProgress,
  paused,
  completed,
  failed,
  cancelled,
}

/// File category for auto-sorting
enum FileCategory {
  image,
  video,
  audio,
  document,
  archive,
  other,
}

/// Discovery method
enum DiscoveryMethod {
  automatic,
  qrCode,
  manual,
}

/// Device platform
enum DevicePlatform {
  android,
  ios,
  unknown,
}
