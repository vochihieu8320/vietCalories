/// Mirror of the backend's AnalyzeResponse from POST /api/v1/analyze.
class AnalyzeResult {
  final bool success;
  final String dishName;
  final String confidence; // "high" | "medium" | "low"
  final int caloriesKcal;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final String? notes;

  const AnalyzeResult({
    required this.success,
    required this.dishName,
    required this.confidence,
    required this.caloriesKcal,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.notes,
  });

  factory AnalyzeResult.fromJson(Map<String, dynamic> json) {
    final n = json['nutrition'] as Map<String, dynamic>;
    return AnalyzeResult(
      success: json['success'] as bool? ?? true,
      dishName: json['dish_name'] as String,
      confidence: json['confidence'] as String,
      caloriesKcal: (n['calories_kcal'] as num).toInt(),
      proteinG: (n['protein_g'] as num).toDouble(),
      carbsG: (n['carbs_g'] as num).toDouble(),
      fatG: (n['fat_g'] as num).toDouble(),
      notes: json['notes'] as String?,
    );
  }
}
