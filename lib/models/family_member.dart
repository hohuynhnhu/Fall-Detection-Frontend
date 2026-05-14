class FamilyMember {
  final String id;
  final String name;
  final String phoneNumber;
  final String? email;
  final String relationship;
  final bool notifyOnFall;
  final DateTime createdAt;

  const FamilyMember({
    required this.id,
    required this.name,
    required this.phoneNumber,
    this.email,
    required this.relationship,
    required this.notifyOnFall,
    required this.createdAt,
  });

  factory FamilyMember.fromJson(Map<String, dynamic> json) => FamilyMember(
        id: json['id'] as String,
        name: json['name'] as String,
        phoneNumber: json['phone_number'] as String,
        email: json['email'] as String?,
        relationship: json['relationship'] as String,
        notifyOnFall: json['notify_on_fall'] as bool,
        createdAt: DateTime.parse(json['created_at'] as String),
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'phone_number': phoneNumber,
        if (email != null) 'email': email,
        'relationship': relationship,
        'notify_on_fall': notifyOnFall,
      };
}
