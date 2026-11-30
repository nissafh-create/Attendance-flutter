class SchoolClassModel {
  final String id;
  final String name;
  final String year; // e.g. "1st year", "2nd year", "3rd year"
  final String section; // e.g. "Information Technology", "Development of Information Systems", etc.

  SchoolClassModel({
    required this.id,
    required this.name,
    required this.year,
    required this.section,
  });

  factory SchoolClassModel.fromMap(Map<String, dynamic> data, String id) {
    return SchoolClassModel(
      id: id,
      name: data['name'] as String? ?? id,
      year: data['year'] as String? ?? data['level'] as String? ?? '1st year',
      section: data['section'] as String? ?? 'Information Technology',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'year': year,
      'section': section,
    };
  }
}
