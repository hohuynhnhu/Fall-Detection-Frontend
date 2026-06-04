class FamilyMember {
  final String id;
  final String name;
  final String relationship;
  final bool isPatient;
  final String cameraId;
  final bool notifyOnFall;
  final String? faceImageUrl;

  const FamilyMember({
    required this.id,
    required this.name,
    required this.relationship,
    required this.isPatient,
    required this.cameraId,
    required this.notifyOnFall,
    this.faceImageUrl,
  });

  factory FamilyMember.fromJson(Map<String, dynamic> json) => FamilyMember(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        relationship: json['relationship']?.toString() ?? '',
        isPatient: json['is_patient'] as bool? ?? false,
        cameraId: json['camera_id']?.toString() ?? 'cam_0',
        notifyOnFall: json['notify_on_fall'] as bool? ?? true,
        faceImageUrl: json['face_image_url'] as String?,
      );

  Map<String, dynamic> toJsonRegister({required String faceImageUrl}) => {
        'name': name,
        'relationship': relationship,
        'is_patient': isPatient,
        'camera_id': cameraId,
        'face_image_url': faceImageUrl,
      };

  FamilyMember copyWith({
    String? name,
    String? relationship,
    bool? isPatient,
    String? cameraId,
    bool? notifyOnFall,
    String? faceImageUrl,
  }) =>
      FamilyMember(
        id: id,
        name: name ?? this.name,
        relationship: relationship ?? this.relationship,
        isPatient: isPatient ?? this.isPatient,
        cameraId: cameraId ?? this.cameraId,
        notifyOnFall: notifyOnFall ?? this.notifyOnFall,
        faceImageUrl: faceImageUrl ?? this.faceImageUrl,
      );
}
