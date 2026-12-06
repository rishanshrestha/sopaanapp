class RoadmapStep {
  final String title;
  final String description;
  final String timeframe;
  final bool isCompleted;

  const RoadmapStep({
    required this.title,
    required this.description,
    required this.timeframe,
    this.isCompleted = false,
  });

  RoadmapStep copyWith({bool? isCompleted}) {
    return RoadmapStep(
      title: title,
      description: description,
      timeframe: timeframe,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}

class CareerRoadmapModel {
  final String targetRole;
  final int readinessScore;
  final String readinessLevel;
  final List<RoadmapStep> steps;

  const CareerRoadmapModel({
    required this.targetRole,
    required this.readinessScore,
    required this.readinessLevel,
    required this.steps,
  });
}
