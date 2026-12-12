class CategoryModel {
  const CategoryModel({
    required this.id,
    required this.name,
    required this.color,
    required this.isArchived,
    this.description,
    this.icon,
  });

  final String id;
  final String name;
  final String color;
  final bool isArchived;

  final String? description;
  final String? icon;

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: json['id'] as String,
      name: json['name'] as String,
      color: json['color'] as String? ?? '#64748B',
      isArchived: json['is_archived'] as bool,
      description: json['description'] as String?,
      icon: json['icon'] as String?,
    );
  }
}

class CategoryRequest {
  const CategoryRequest({
    required this.name,
    required this.color,
    this.description,
    this.icon,
  });

  final String name;
  final String color;

  final String? description;
  final String? icon;

  Map<String, dynamic> toJson() {
    return {
      'name': name.trim(),
      'description': description,
      'color': color,
      'icon': icon,
    };
  }
}
