class ClassModel {
  String id;
  String name;
  DateTime createdAt;
  List<StudentModel> students;

  ClassModel({
    required this.id,
    required this.name,
    required this.createdAt,
    this.students = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'createdAt': createdAt.millisecondsSinceEpoch,
    };
  }

  factory ClassModel.fromMap(Map<String, dynamic> map) {
    return ClassModel(
      id: map['id'],
      name: map['name'],
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt']),
    );
  }
}

class StudentModel {
  String id;
  String classId;
  String name;
  String rollNumber;
  String phoneNumber;
  DateTime createdAt;

  StudentModel({
    required this.id,
    required this.classId,
    required this.name,
    required this.rollNumber,
    required this.phoneNumber,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'classId': classId,
      'name': name,
      'rollNumber': rollNumber,
      'phoneNumber': phoneNumber,
      'createdAt': createdAt.millisecondsSinceEpoch,
    };
  }

  factory StudentModel.fromMap(Map<String, dynamic> map) {
    return StudentModel(
      id: map['id'],
      classId: map['classId'],
      name: map['name'],
      rollNumber: map['rollNumber'],
      phoneNumber: map['phoneNumber'],
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt']),
    );
  }
}

class EventModel {
  String id;
  String classId;
  String title;
  List<EventColumn> columns;
  List<EventStudentData> studentData;
  DateTime createdAt;

  EventModel({
    required this.id,
    required this.classId,
    required this.title,
    this.columns = const [],
    this.studentData = const [],
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'classId': classId,
      'title': title,
      'columns': columns.map((c) => c.toMap()).toList(),
      'createdAt': createdAt.millisecondsSinceEpoch,
    };
  }

  factory EventModel.fromMap(Map<String, dynamic> map) {
    return EventModel(
      id: map['id'],
      classId: map['classId'],
      title: map['title'],
      columns: (map['columns'] as List<dynamic>?)
          ?.map((c) => EventColumn.fromMap(c))
          .toList() ?? [],
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt']),
    );
  }
}

class EventColumn {
  String id;
  String name;
  ColumnType type;

  EventColumn({
    required this.id,
    required this.name,
    required this.type,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'type': type.toString(),
    };
  }

  factory EventColumn.fromMap(Map<String, dynamic> map) {
    return EventColumn(
      id: map['id'],
      name: map['name'],
      type: ColumnType.values.firstWhere(
        (e) => e.toString() == map['type'],
        orElse: () => ColumnType.text,
      ),
    );
  }
}

class EventStudentData {
  String id;
  String eventId;
  String studentId;
  Map<String, dynamic> columnValues;

  EventStudentData({
    required this.id,
    required this.eventId,
    required this.studentId,
    required this.columnValues,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'eventId': eventId,
      'studentId': studentId,
      'columnValues': columnValues,
    };
  }

  factory EventStudentData.fromMap(Map<String, dynamic> map) {
    return EventStudentData(
      id: map['id'],
      eventId: map['eventId'],
      studentId: map['studentId'],
      columnValues: Map<String, dynamic>.from(map['columnValues'] ?? {}),
    );
  }
}

enum ColumnType {
  text,
  amount,
  checkbox,
}
