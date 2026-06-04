class EmergencyContact {
  final int id;
  final String name;
  final String phone;
  final String relation;
  final bool isActive;

  const EmergencyContact({
    required this.id,
    required this.name,
    required this.phone,
    required this.relation,
    required this.isActive,
  });

  factory EmergencyContact.fromJson(Map<String, dynamic> json) =>
      EmergencyContact(
        id: json['id'] as int,
        name: json['name'] as String,
        phone: json['phone'] as String,
        relation: json['relation'] as String,
        isActive: json['is_active'] as bool,
      );

  EmergencyContact copyWith({bool? isActive, String? name, String? phone, String? relation}) =>
      EmergencyContact(
        id: id,
        name: name ?? this.name,
        phone: phone ?? this.phone,
        relation: relation ?? this.relation,
        isActive: isActive ?? this.isActive,
      );
}
