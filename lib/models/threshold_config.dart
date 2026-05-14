class ThresholdConfig {
  final double bodyAngleLying;
  final double bodyAngleSitting;
  final double aspectRatioLying;
  final double fallVelocityThreshold;
  final int fallConfirmFrames;
  final int fallHistoryWindow;
  final int sleepConfirmFrames;
  final double walkVelocityThreshold;
  final double walkKneeLiftThreshold;
  final int walkAlternatingWindow;
  final int cameraIndex;
  final bool flipHorizontal;
  final int modelComplexity;

  const ThresholdConfig({
    required this.bodyAngleLying,
    required this.bodyAngleSitting,
    required this.aspectRatioLying,
    required this.fallVelocityThreshold,
    required this.fallConfirmFrames,
    required this.fallHistoryWindow,
    required this.sleepConfirmFrames,
    required this.walkVelocityThreshold,
    required this.walkKneeLiftThreshold,
    required this.walkAlternatingWindow,
    required this.cameraIndex,
    required this.flipHorizontal,
    required this.modelComplexity,
  });

  factory ThresholdConfig.fromJson(Map<String, dynamic> json) => ThresholdConfig(
        bodyAngleLying: (json['body_angle_lying'] as num?)?.toDouble() ?? 65.0,
        bodyAngleSitting: (json['body_angle_sitting'] as num?)?.toDouble() ?? 45.0,
        aspectRatioLying: (json['aspect_ratio_lying'] as num?)?.toDouble() ?? 0.5,
        fallVelocityThreshold:
            (json['fall_velocity_threshold'] as num?)?.toDouble() ?? 80.0,
        fallConfirmFrames: (json['fall_confirm_frames'] as num?)?.toInt() ?? 5,
        fallHistoryWindow: (json['fall_history_window'] as num?)?.toInt() ?? 10,
        sleepConfirmFrames: (json['sleep_confirm_frames'] as num?)?.toInt() ?? 30,
        walkVelocityThreshold:
            (json['walk_velocity_threshold'] as num?)?.toDouble() ?? 20.0,
        walkKneeLiftThreshold:
            (json['walk_knee_lift_threshold'] as num?)?.toDouble() ?? 0.08,
        walkAlternatingWindow:
            (json['walk_alternating_window'] as num?)?.toInt() ?? 5,
        cameraIndex: (json['camera_index'] as num?)?.toInt() ?? 0,
        flipHorizontal: (json['flip_horizontal'] as bool?) ?? false,
        modelComplexity: (json['model_complexity'] as num?)?.toInt() ?? 1,
      );

  Map<String, dynamic> toJson() => {
        'body_angle_lying': bodyAngleLying,
        'body_angle_sitting': bodyAngleSitting,
        'aspect_ratio_lying': aspectRatioLying,
        'fall_velocity_threshold': fallVelocityThreshold,
        'fall_confirm_frames': fallConfirmFrames,
        'fall_history_window': fallHistoryWindow,
        'sleep_confirm_frames': sleepConfirmFrames,
        'walk_velocity_threshold': walkVelocityThreshold,
        'walk_knee_lift_threshold': walkKneeLiftThreshold,
        'walk_alternating_window': walkAlternatingWindow,
        'camera_index': cameraIndex,
        'flip_horizontal': flipHorizontal,
        'model_complexity': modelComplexity,
      };

  ThresholdConfig copyWith({
    double? bodyAngleLying,
    double? bodyAngleSitting,
    double? aspectRatioLying,
    double? fallVelocityThreshold,
    int? fallConfirmFrames,
    int? fallHistoryWindow,
    int? sleepConfirmFrames,
    double? walkVelocityThreshold,
    double? walkKneeLiftThreshold,
    int? walkAlternatingWindow,
    int? cameraIndex,
    bool? flipHorizontal,
    int? modelComplexity,
  }) =>
      ThresholdConfig(
        bodyAngleLying: bodyAngleLying ?? this.bodyAngleLying,
        bodyAngleSitting: bodyAngleSitting ?? this.bodyAngleSitting,
        aspectRatioLying: aspectRatioLying ?? this.aspectRatioLying,
        fallVelocityThreshold:
            fallVelocityThreshold ?? this.fallVelocityThreshold,
        fallConfirmFrames: fallConfirmFrames ?? this.fallConfirmFrames,
        fallHistoryWindow: fallHistoryWindow ?? this.fallHistoryWindow,
        sleepConfirmFrames: sleepConfirmFrames ?? this.sleepConfirmFrames,
        walkVelocityThreshold:
            walkVelocityThreshold ?? this.walkVelocityThreshold,
        walkKneeLiftThreshold:
            walkKneeLiftThreshold ?? this.walkKneeLiftThreshold,
        walkAlternatingWindow:
            walkAlternatingWindow ?? this.walkAlternatingWindow,
        cameraIndex: cameraIndex ?? this.cameraIndex,
        flipHorizontal: flipHorizontal ?? this.flipHorizontal,
        modelComplexity: modelComplexity ?? this.modelComplexity,
      );
}
