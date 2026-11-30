class CourseModel {
  final String id;
  final String name;
  final String teacherId;
  final List<String> classIds;

  CourseModel({
    required this.id,
    required this.name,
    required this.teacherId,
    required this.classIds,
  });

  factory CourseModel.fromMap(Map<String, dynamic> data, String id) {
    return CourseModel(
      id: id,
      name: data['name'] as String? ?? '',
      teacherId: data['teacherId'] as String? ?? '',
      classIds: List<String>.from(data['classIds'] ?? []),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'teacherId': teacherId,
      'classIds': classIds,
    };
  }
}
