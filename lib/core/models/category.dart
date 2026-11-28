class CategoryModel {
  final int id;
  final String name;
  final String slug;
  final String icon;
  final String color;

  CategoryModel({
    required this.id,
    required this.name,
    required this.slug,
    required this.icon,
    required this.color,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id:    json['id'] as int,
      name:  json['name'] as String,
      slug:  json['slug'] as String,
      icon:  json['icon'] as String,
      color: json['color'] as String,
    );
  }
}