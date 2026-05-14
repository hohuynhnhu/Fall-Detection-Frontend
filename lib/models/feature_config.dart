class FeatureConfig {
  final bool enableFaceRecognition;
  final bool enableSoundDetection;
  final bool sleepAsFall;
  final double soundListenSeconds;

  const FeatureConfig({
    required this.enableFaceRecognition,
    required this.enableSoundDetection,
    required this.sleepAsFall,
    required this.soundListenSeconds,
  });

  factory FeatureConfig.fromJson(Map<String, dynamic> json) => FeatureConfig(
        enableFaceRecognition:
            (json['enable_face_recognition'] as bool?) ?? false,
        enableSoundDetection:
            (json['enable_sound_detection'] as bool?) ?? false,
        sleepAsFall: (json['sleep_as_fall'] as bool?) ?? false,
        soundListenSeconds:
            (json['sound_listen_seconds'] as num?)?.toDouble() ?? 3.0,
      );

  Map<String, dynamic> toJson() => {
        'enable_face_recognition': enableFaceRecognition,
        'enable_sound_detection': enableSoundDetection,
        'sleep_as_fall': sleepAsFall,
        'sound_listen_seconds': soundListenSeconds,
      };

  FeatureConfig copyWith({
    bool? enableFaceRecognition,
    bool? enableSoundDetection,
    bool? sleepAsFall,
    double? soundListenSeconds,
  }) =>
      FeatureConfig(
        enableFaceRecognition:
            enableFaceRecognition ?? this.enableFaceRecognition,
        enableSoundDetection: enableSoundDetection ?? this.enableSoundDetection,
        sleepAsFall: sleepAsFall ?? this.sleepAsFall,
        soundListenSeconds: soundListenSeconds ?? this.soundListenSeconds,
      );
}
