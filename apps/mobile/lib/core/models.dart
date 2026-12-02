// Sözleşme v0.2.0 modelleri (shared/schemas/sonar.schema.json ile birebir, alan adları aynı).

int _i(Object? v) => (v as num).toInt();

enum RoomType {
  reception,
  openOffice,
  executive,
  meeting,
  lounge,
  training,
  rnd,
  controlCenter,
  server,
  other,
}

enum StaffKind { human, ai }

enum StaffStatus { idle, working, waiting, error }

enum AppLevel { launch, summary, action }

enum ApprovalKind {
  financial,
  delete,
  criticalSetting,
  externalSend,
  productionChange,
  other,
}

enum ApprovalStatus { pending, approved, rejected }

enum Collection { floors, departments, rooms, staff, appLinks }

class Company {
  const Company({required this.id, required this.name, this.createdAt});

  final String id;
  final String name;
  final String? createdAt;

  factory Company.fromJson(Map<String, dynamic> j) => Company(
        id: j['id'] as String,
        name: j['name'] as String,
        createdAt: j['createdAt'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        if (createdAt != null) 'createdAt': createdAt,
      };
}

class Floor {
  const Floor({
    required this.id,
    required this.name,
    required this.order,
    required this.plateCols,
    required this.plateRows,
  });

  final String id;
  final String name;
  final int order;
  final int plateCols;
  final int plateRows;

  factory Floor.fromJson(Map<String, dynamic> j) => Floor(
        id: j['id'] as String,
        name: j['name'] as String,
        order: _i(j['order']),
        plateCols: _i(j['plateCols']),
        plateRows: _i(j['plateRows']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'order': order,
        'plateCols': plateCols,
        'plateRows': plateRows,
      };
}

class Department {
  const Department({
    required this.id,
    required this.name,
    required this.floorId,
    required this.order,
    required this.cols,
    required this.rows,
    this.managerId,
    this.description,
  });

  final String id;
  final String name;
  final String floorId;
  final int order;
  final int cols;
  final int rows;
  final String? managerId;
  final String? description;

  factory Department.fromJson(Map<String, dynamic> j) => Department(
        id: j['id'] as String,
        name: j['name'] as String,
        floorId: j['floorId'] as String,
        order: _i(j['order']),
        cols: _i(j['cols']),
        rows: _i(j['rows']),
        managerId: j['managerId'] as String?,
        description: j['description'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'floorId': floorId,
        'order': order,
        'cols': cols,
        'rows': rows,
        if (managerId != null) 'managerId': managerId,
        if (description != null) 'description': description,
      };

  Department withoutManager() => Department(
        id: id,
        name: name,
        floorId: floorId,
        order: order,
        cols: cols,
        rows: rows,
        description: description,
      );
}

class Room {
  const Room({
    required this.id,
    required this.name,
    required this.type,
    required this.floorId,
    required this.order,
    required this.cols,
    required this.rows,
  });

  final String id;
  final String name;
  final RoomType type;
  final String floorId;
  final int order;
  final int cols;
  final int rows;

  factory Room.fromJson(Map<String, dynamic> j) => Room(
        id: j['id'] as String,
        name: j['name'] as String,
        type: RoomType.values.byName(j['type'] as String),
        floorId: j['floorId'] as String,
        order: _i(j['order']),
        cols: _i(j['cols']),
        rows: _i(j['rows']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type.name,
        'floorId': floorId,
        'order': order,
        'cols': cols,
        'rows': rows,
      };
}

class Staff {
  const Staff({
    required this.id,
    required this.name,
    required this.kind,
    required this.departmentId,
    required this.status,
    this.title,
    this.roomId,
    this.provider,
    this.model,
    this.tools,
    this.permissions,
  });

  final String id;
  final String name;
  final StaffKind kind;
  final String? title;
  final String departmentId;
  final String? roomId;
  final StaffStatus status;
  final String? provider;
  final String? model;
  final List<String>? tools;
  final List<String>? permissions;

  factory Staff.fromJson(Map<String, dynamic> j) => Staff(
        id: j['id'] as String,
        name: j['name'] as String,
        kind: StaffKind.values.byName(j['kind'] as String),
        title: j['title'] as String?,
        departmentId: j['departmentId'] as String,
        roomId: j['roomId'] as String?,
        status: StaffStatus.values.byName(j['status'] as String),
        provider: j['provider'] as String?,
        model: j['model'] as String?,
        tools: (j['tools'] as List?)?.cast<String>(),
        permissions: (j['permissions'] as List?)?.cast<String>(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'kind': kind.name,
        if (title != null) 'title': title,
        'departmentId': departmentId,
        if (roomId != null) 'roomId': roomId,
        'status': status.name,
        if (provider != null) 'provider': provider,
        if (model != null) 'model': model,
        if (tools != null) 'tools': tools,
        if (permissions != null) 'permissions': permissions,
      };

  Staff withoutRoom() => Staff(
        id: id,
        name: name,
        kind: kind,
        title: title,
        departmentId: departmentId,
        status: status,
        provider: provider,
        model: model,
        tools: tools,
        permissions: permissions,
      );
}

class AppLink {
  const AppLink({
    required this.id,
    required this.name,
    required this.departmentId,
    required this.level,
    this.launchUrl,
    this.summaryEndpoint,
    this.requiresApproval,
  });

  final String id;
  final String name;
  final String departmentId;
  final AppLevel level;
  final String? launchUrl;
  final String? summaryEndpoint;
  final bool? requiresApproval;

  factory AppLink.fromJson(Map<String, dynamic> j) => AppLink(
        id: j['id'] as String,
        name: j['name'] as String,
        departmentId: j['departmentId'] as String,
        level: AppLevel.values.byName(j['level'] as String),
        launchUrl: j['launchUrl'] as String?,
        summaryEndpoint: j['summaryEndpoint'] as String?,
        requiresApproval: j['requiresApproval'] as bool?,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'departmentId': departmentId,
        'level': level.name,
        if (launchUrl != null) 'launchUrl': launchUrl,
        if (summaryEndpoint != null) 'summaryEndpoint': summaryEndpoint,
        if (requiresApproval != null) 'requiresApproval': requiresApproval,
      };
}

class Approval {
  const Approval({
    required this.id,
    required this.kind,
    required this.status,
    required this.requestedBy,
    required this.createdAt,
    this.summary,
    this.decidedAt,
  });

  final String id;
  final ApprovalKind kind;
  final ApprovalStatus status;
  final String requestedBy;
  final String? summary;
  final String createdAt;
  final String? decidedAt;

  factory Approval.fromJson(Map<String, dynamic> j) => Approval(
        id: j['id'] as String,
        kind: ApprovalKind.values.byName(j['kind'] as String),
        status: ApprovalStatus.values.byName(j['status'] as String),
        requestedBy: j['requestedBy'] as String,
        summary: j['summary'] as String?,
        createdAt: j['createdAt'] as String,
        decidedAt: j['decidedAt'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind.name,
        'status': status.name,
        'requestedBy': requestedBy,
        if (summary != null) 'summary': summary,
        'createdAt': createdAt,
        if (decidedAt != null) 'decidedAt': decidedAt,
      };

  Approval decided(ApprovalStatus next, String at) => Approval(
        id: id,
        kind: kind,
        status: next,
        requestedBy: requestedBy,
        summary: summary,
        createdAt: createdAt,
        decidedAt: at,
      );
}

class SonarData {
  const SonarData({
    required this.company,
    required this.floors,
    required this.departments,
    required this.rooms,
    required this.staff,
    required this.appLinks,
    required this.approvals,
  });

  static const String schemaVersion = '0.2.0';

  final Company company;
  final List<Floor> floors;
  final List<Department> departments;
  final List<Room> rooms;
  final List<Staff> staff;
  final List<AppLink> appLinks;
  final List<Approval> approvals;

  /// Bina boş başlar (sahte veri yok).
  factory SonarData.empty() => const SonarData(
        company: Company(id: 'sirket', name: 'SONAR'),
        floors: [],
        departments: [],
        rooms: [],
        staff: [],
        appLinks: [],
        approvals: [],
      );

  factory SonarData.fromJson(Map<String, dynamic> j) {
    List<T> list<T>(String key, T Function(Map<String, dynamic>) f) =>
        (j[key] as List).map((e) => f(e as Map<String, dynamic>)).toList();
    return SonarData(
      company: Company.fromJson(j['company'] as Map<String, dynamic>),
      floors: list('floors', Floor.fromJson),
      departments: list('departments', Department.fromJson),
      rooms: list('rooms', Room.fromJson),
      staff: list('staff', Staff.fromJson),
      appLinks: list('appLinks', AppLink.fromJson),
      approvals: list('approvals', Approval.fromJson),
    );
  }

  Map<String, dynamic> toJson() => {
        'schemaVersion': schemaVersion,
        'company': company.toJson(),
        'floors': floors.map((e) => e.toJson()).toList(),
        'departments': departments.map((e) => e.toJson()).toList(),
        'rooms': rooms.map((e) => e.toJson()).toList(),
        'staff': staff.map((e) => e.toJson()).toList(),
        'appLinks': appLinks.map((e) => e.toJson()).toList(),
        'approvals': approvals.map((e) => e.toJson()).toList(),
      };

  SonarData copyWith({
    List<Floor>? floors,
    List<Department>? departments,
    List<Room>? rooms,
    List<Staff>? staff,
    List<AppLink>? appLinks,
    List<Approval>? approvals,
  }) =>
      SonarData(
        company: company,
        floors: floors ?? this.floors,
        departments: departments ?? this.departments,
        rooms: rooms ?? this.rooms,
        staff: staff ?? this.staff,
        appLinks: appLinks ?? this.appLinks,
        approvals: approvals ?? this.approvals,
      );
}
