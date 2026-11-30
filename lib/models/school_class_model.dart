class SchoolClassModel {
  final String id;
  final String name;
  final String level;

  SchoolClassModel({
    required this.id,
    required this.name,
    required this.level,
  });

  factory SchoolClassModel.fromMap(Map<String, dynamic> data, String id) {
    return SchoolClassModel(
      id: id,
      name: data['name'] as String? ?? '',
      level: data['level'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'level': level,
    };
  }
}
