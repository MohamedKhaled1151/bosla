class StudioProjectRequest {
  const StudioProjectRequest({
    required this.name,
    required this.clientName,
    required this.activityId,
    required this.billingType,
    required this.currency,
    required this.rateMinor,
  });

  final String name;
  final String clientName;
  final String activityId;

  final String billingType;
  final String currency;

  final int rateMinor;

  Map<String, dynamic> toJson() {
    return {
      'name': name.trim(),
      'client_name': clientName.trim(),
      'activity_id': activityId,
      'billing_type': billingType,
      'currency': currency,
      'rate_minor': rateMinor,
    };
  }
}
