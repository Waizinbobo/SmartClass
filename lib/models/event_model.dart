enum ColumnType {
  text,
  number,
  currency,
  checkbox,
  date;

  static ColumnType fromString(String value) {
    return ColumnType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => ColumnType.text,
    );
  }

  String get label {
    switch (this) {
      case ColumnType.text:
        return 'Text';
      case ColumnType.number:
        return 'Number';
      case ColumnType.currency:
        return 'Currency';
      case ColumnType.checkbox:
        return 'Checkbox';
      case ColumnType.date:
        return 'Date';
    }
  }
}

class EventModel {
  final int? id;
  final String title;
  final int classId;
  final String createdAt;
  final String? className;

  EventModel({
    this.id,
    required this.title,
    required this.classId,
    required this.createdAt,
    this.className,
  });

  factory EventModel.fromMap(Map<String, dynamic> map) {
    return EventModel(
      id: map['id'] as int?,
      title: map['title'] as String,
      classId: map['class_id'] as int,
      createdAt: map['created_at'] as String,
      className: map['class_name'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'class_id': classId,
      'created_at': createdAt,
    };
  }
}

class EventColumnModel {
  final int? id;
  final int eventId;
  final String name;
  final ColumnType columnType;
  final String? defaultValue;
  final int sortOrder;

  EventColumnModel({
    this.id,
    required this.eventId,
    required this.name,
    required this.columnType,
    this.defaultValue,
    this.sortOrder = 0,
  });

  factory EventColumnModel.fromMap(Map<String, dynamic> map) {
    return EventColumnModel(
      id: map['id'] as int?,
      eventId: map['event_id'] as int,
      name: map['name'] as String,
      columnType: ColumnType.fromString(map['column_type'] as String),
      defaultValue: map['default_value'] as String?,
      sortOrder: map['sort_order'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'event_id': eventId,
      'name': name,
      'column_type': columnType.name,
      'default_value': defaultValue,
      'sort_order': sortOrder,
    };
  }

  static String defaultForType(ColumnType type) {
    switch (type) {
      case ColumnType.checkbox:
        return '0';
      case ColumnType.number:
        return '1';
      case ColumnType.currency:
        return '5000';
      case ColumnType.text:
      case ColumnType.date:
        return '';
    }
  }
}

class EventRowModel {
  final int? id;
  final int eventId;
  final int studentId;
  final String rollNo;
  final String studentName;

  EventRowModel({
    this.id,
    required this.eventId,
    required this.studentId,
    required this.rollNo,
    required this.studentName,
  });

  factory EventRowModel.fromMap(Map<String, dynamic> map) {
    return EventRowModel(
      id: map['id'] as int?,
      eventId: map['event_id'] as int,
      studentId: map['student_id'] as int,
      rollNo: map['roll_no'] as String? ?? '',
      studentName: map['stu_name'] as String? ?? '',
    );
  }
}

class EventValueModel {
  final int? id;
  final int rowId;
  final int columnId;
  final String value;

  EventValueModel({
    this.id,
    required this.rowId,
    required this.columnId,
    required this.value,
  });

  factory EventValueModel.fromMap(Map<String, dynamic> map) {
    return EventValueModel(
      id: map['id'] as int?,
      rowId: map['row_id'] as int,
      columnId: map['column_id'] as int,
      value: map['value'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'row_id': rowId,
      'column_id': columnId,
      'value': value,
    };
  }
}

/// Full event payload for the detail screen DataTable.
class EventDetailData {
  final EventModel event;
  final List<EventColumnModel> columns;
  final List<EventRowModel> rows;
  final Map<int, Map<int, String>> valuesByRowAndColumn;

  EventDetailData({
    required this.event,
    required this.columns,
    required this.rows,
    required this.valuesByRowAndColumn,
  });

  String valueFor(int rowId, int columnId) {
    return valuesByRowAndColumn[rowId]?[columnId] ?? '';
  }
}

class EventColumnInput {
  String name;
  ColumnType type;
  String defaultValue;

  EventColumnInput({
    this.name = '',
    this.type = ColumnType.text,
    String? defaultValue,
  }) : defaultValue = defaultValue ?? EventColumnModel.defaultForType(ColumnType.text);

  void onTypeChanged(ColumnType newType) {
    type = newType;
    defaultValue = EventColumnModel.defaultForType(newType);
  }
}
