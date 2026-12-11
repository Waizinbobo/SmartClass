class PresentationTypeModel {
  final int? id;
  final String name;
  final String description;

  PresentationTypeModel({
    this.id,
    required this.name,
    this.description = '',
  });

  factory PresentationTypeModel.fromMap(Map<String, dynamic> map) {
    return PresentationTypeModel(
      id: map['id'] as int?,
      name: map['name'] as String,
      description: map['description'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'description': description,
    };
  }
}

class PresentationModel {
  final int? id;
  final int classId;
  final int presentationTypeId;
  final int groupNo;
  final int presentationOrder;
  final String title;
  final int? leaderStudentId;
  final String presentationDate;
  final String description;
  final String createdAt;
  final String? presentationTypeName;
  final String? className;
  final String? leaderName;
  final String? leaderRoll;
  final int memberCount;

  PresentationModel({
    this.id,
    required this.classId,
    required this.presentationTypeId,
    required this.groupNo,
    required this.presentationOrder,
    required this.title,
    this.leaderStudentId,
    required this.presentationDate,
    this.description = '',
    required this.createdAt,
    this.presentationTypeName,
    this.className,
    this.leaderName,
    this.leaderRoll,
    this.memberCount = 0,
  });

  factory PresentationModel.fromMap(Map<String, dynamic> map) {
    return PresentationModel(
      id: map['id'] as int?,
      classId: map['class_id'] as int,
      presentationTypeId: map['presentation_type_id'] as int,
      groupNo: map['group_no'] as int,
      presentationOrder: map['presentation_order'] as int,
      title: map['title'] as String,
      leaderStudentId: map['leader_student_id'] as int?,
      presentationDate: map['presentation_date'] as String,
      description: map['description'] as String? ?? '',
      createdAt: map['created_at'] as String,
      presentationTypeName: map['presentation_type_name'] as String?,
      className: map['class_name'] as String?,
      leaderName: map['leader_name'] as String?,
      leaderRoll: map['leader_roll'] as String?,
      memberCount: map['member_count'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toInsertMap() {
    return {
      'class_id': classId,
      'presentation_type_id': presentationTypeId,
      'group_no': groupNo,
      'presentation_order': presentationOrder,
      'title': title,
      'leader_student_id': leaderStudentId,
      'presentation_date': presentationDate,
      'description': description,
      'created_at': createdAt,
    };
  }

  Map<String, dynamic> toUpdateMap() {
    return {
      'class_id': classId,
      'presentation_type_id': presentationTypeId,
      'group_no': groupNo,
      'presentation_order': presentationOrder,
      'title': title,
      'leader_student_id': leaderStudentId,
      'presentation_date': presentationDate,
      'description': description,
    };
  }

  String get leaderDisplay {
    if (leaderName == null || leaderName!.isEmpty) return 'Not assigned';
    final roll = leaderRoll != null && leaderRoll!.isNotEmpty
        ? ' (${leaderRoll})'
        : '';
    return leaderName! + roll;
  }
}

class PresentationMemberModel {
  final int? id;
  final int presentationId;
  final int studentId;
  final String? studentName;
  final String? studentRoll;

  PresentationMemberModel({
    this.id,
    required this.presentationId,
    required this.studentId,
    this.studentName,
    this.studentRoll,
  });

  factory PresentationMemberModel.fromMap(Map<String, dynamic> map) {
    return PresentationMemberModel(
      id: map['id'] as int?,
      presentationId: map['presentation_id'] as int,
      studentId: map['student_id'] as int,
      studentName: map['student_name'] as String?,
      studentRoll: map['student_roll'] as String?,
    );
  }
}

class PresentationDetailData {
  final PresentationModel presentation;
  final List<PresentationMemberModel> members;

  PresentationDetailData({
    required this.presentation,
    required this.members,
  });
}
