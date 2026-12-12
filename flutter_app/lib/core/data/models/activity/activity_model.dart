class ActivityModel {
  const ActivityModel({
    required this.id,
    required this.name,
    required this.color,
    required this.isArchived,
    this.description,
    this.icon,
    this.categoryId,
  });

  final String id;
  final String name;
  final String color;
  final bool isArchived;

  final String? description;
  final String? icon;
  final String? categoryId;

  factory ActivityModel.fromJson(Map<String, dynamic> json) {
    return ActivityModel(
      id: json['id'] as String,
      name: json['name'] as String,
      color: json['color'] as String? ?? '#64748B',
      isArchived: json['is_archived'] as bool,
      description: json['description'] as String?,
      icon: json['icon'] as String?,
      categoryId: json['category_id'] as String?,
    );
  }
}

class ActivityRequest {
  const ActivityRequest({
    required this.name,
    required this.color,
    this.description,
    this.icon,
    this.categoryId,
  });

  final String name;
  final String color;
  final String? description;
  final String? icon;
  final String? categoryId;

  Map<String, dynamic> toJson() {
    return {
      'name': name.trim(),
      'description': description,
      'color': color,
      'icon': icon,
      'category_id': categoryId,
    };
  }
}
