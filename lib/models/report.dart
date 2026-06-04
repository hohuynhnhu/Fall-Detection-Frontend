class Report {
  final int id;
  final String category;
  final String title;
  final String description;
  final String status;
  final String? adminReply;
  final double? repliedAt;
  final double createdAt;
  final double updatedAt;
  final String datetimeVn;

  const Report({
    required this.id,
    required this.category,
    required this.title,
    required this.description,
    required this.status,
    this.adminReply,
    this.repliedAt,
    required this.createdAt,
    required this.updatedAt,
    required this.datetimeVn,
  });

  factory Report.fromJson(Map<String, dynamic> json) => Report(
        id: json['id'] as int,
        category: json['category'] as String,
        title: json['title'] as String,
        description: json['description'] as String,
        status: json['status'] as String,
        adminReply: json['admin_reply'] as String?,
        repliedAt: (json['replied_at'] as num?)?.toDouble(),
        createdAt: (json['created_at'] as num).toDouble(),
        updatedAt: (json['updated_at'] as num).toDouble(),
        datetimeVn: json['datetime_vn'] as String,
      );
}
