class PresenceCheckModel {
  const PresenceCheckModel({
    required this.id,
    required this.sessionId,
    required this.status,
    required this.requestedAt,
    required this.expiresAt,
    this.respondedAt,
  });

  final String id;
  final String sessionId;
  final String status;

  final DateTime requestedAt;
  final DateTime expiresAt;
  final DateTime? respondedAt;

  bool get isPending => status == 'pending';
  bool get isConfirmed => status == 'confirmed';
  bool get isDenied => status == 'denied';

  bool get isExpired =>
      status == 'expired' ||
      (isPending && !DateTime.now().toUtc().isBefore(expiresAt));

  factory PresenceCheckModel.fromJson(Map<String, dynamic> json) {
    return PresenceCheckModel(
      id: json['id'] as String,
      sessionId: json['session_id'] as String,
      status: json['status'] as String,
      requestedAt: DateTime.parse(json['requested_at'] as String).toUtc(),
      expiresAt: DateTime.parse(json['expires_at'] as String).toUtc(),
      respondedAt: json['responded_at'] == null
          ? null
          : DateTime.parse(json['responded_at'] as String).toUtc(),
    );
  }
}
