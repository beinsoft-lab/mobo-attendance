  /// Model for representing the barcode scan license feature status.
class BarcodeScanFeature {
  final String status;
  final bool isAccessible;
  final int? daysRemaining;
  final DateTime? trialStartedAt;
  final DateTime? trialExpiredAt;
  final DateTime? activatedAt;

  BarcodeScanFeature({
    required this.status,
    required this.isAccessible,
    this.daysRemaining,
    this.trialStartedAt,
    this.trialExpiredAt,
    this.activatedAt,
  });

  factory BarcodeScanFeature.fromJson(Map<String, dynamic> json) {
    return BarcodeScanFeature(
      status: json['status'] ?? 'EXPIRED',
      isAccessible: json['is_accessible'] ?? false,
      daysRemaining: json['days_remaining'] as int?,
      trialStartedAt: json['trial_started_at'] != null
          ? DateTime.tryParse(json['trial_started_at'] as String)
          : null,
      trialExpiredAt: json['trial_expired_at'] != null
          ? DateTime.tryParse(json['trial_expired_at'] as String)
          : null,
      activatedAt: json['activated_at'] != null
          ? DateTime.tryParse(json['activated_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'status': status,
      'is_accessible': isAccessible,
      'days_remaining': daysRemaining,
      'trial_started_at': trialStartedAt?.toIso8601String(),
      'trial_expired_at': trialExpiredAt?.toIso8601String(),
      'activated_at': activatedAt?.toIso8601String(),
    };
  }
}

/// Model for representing the license check response.
class LicenseCheckResult {
  final String client;
  final BarcodeScanFeature barcodeScan;
  final DateTime serverTime;

  LicenseCheckResult({
    required this.client,
    required this.barcodeScan,
    required this.serverTime,
  });

  factory LicenseCheckResult.fromJson(Map<String, dynamic> json) {
    final features = json['features'] as Map<String, dynamic>? ?? {};
    final barcodeJson = features['barcode_scan'] as Map<String, dynamic>? ?? {};
    return LicenseCheckResult(
      client: json['client'] ?? '',
      barcodeScan: BarcodeScanFeature.fromJson(barcodeJson),
      serverTime: json['server_time'] != null
          ? DateTime.tryParse(json['server_time'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'client': client,
      'features': {'barcode_scan': barcodeScan.toJson()},
      'server_time': serverTime.toIso8601String(),
    };
  }
}
