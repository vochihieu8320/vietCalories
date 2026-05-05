/// Mirror of the backend's WaterLogRead.
class WaterLog {
  final String id;
  final String userId;
  final int amountMl;
  final DateTime consumedAt;
  final DateTime createdAt;

  const WaterLog({
    required this.id,
    required this.userId,
    required this.amountMl,
    required this.consumedAt,
    required this.createdAt,
  });

  factory WaterLog.fromJson(Map<String, dynamic> json) => WaterLog(
        id: json['id'] as String,
        userId: json['user_id'] as String,
        amountMl: (json['amount_ml'] as num).toInt(),
        consumedAt: DateTime.parse(json['consumed_at'] as String),
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}

class WaterTotal {
  final int totalMl;
  final int logCount;
  const WaterTotal({required this.totalMl, required this.logCount});

  factory WaterTotal.fromJson(Map<String, dynamic> json) => WaterTotal(
        totalMl: (json['total_ml'] as num).toInt(),
        logCount: (json['log_count'] as num).toInt(),
      );
}
