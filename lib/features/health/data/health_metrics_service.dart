import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../core/api_client.dart';

class HealthMetricDto {
  HealthMetricDto({
    required this.timestamp,
    this.restingHr,
    this.hrv,
    this.respRate,
    this.skinTempDiff,
  });

  final DateTime timestamp;
  final int? restingHr;
  final int? hrv;
  final double? respRate;
  final double? skinTempDiff;

  factory HealthMetricDto.fromJson(Map<String, dynamic> json) {
    return HealthMetricDto(
      timestamp: DateTime.parse(json['timestamp'] as String),
      restingHr: json['restingHR'] as int?,
      hrv: json['hrv'] as int?,
      respRate: (json['respRate'] as num?)?.toDouble(),
      skinTempDiff: (json['skinTempDiff'] as num?)?.toDouble(),
    );
  }
}

class HealthMetricsService {
  HealthMetricsService(this._dio);

  factory HealthMetricsService.defaultInstance() {
    return HealthMetricsService(ApiClient.instance.dio);
  }

  final Dio _dio;

  Future<List<HealthMetricDto>> fetchRecent({
    required DateTime from,
    DateTime? to,
  }) async {
    final resp = await _dio.get(
      '/metrics/health',
      queryParameters: {
        'from': from.toIso8601String(),
        if (to != null) 'to': to.toIso8601String(),
      },
    );

    final data = resp.data;

    if (data is String) {
      final decoded = jsonDecode(data) as List<dynamic>;
      return decoded
          .map((e) => HealthMetricDto.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    final list = (data as List<dynamic>)
        .map((e) => HealthMetricDto.fromJson(e as Map<String, dynamic>))
        .toList();

    return list;
  }
}


