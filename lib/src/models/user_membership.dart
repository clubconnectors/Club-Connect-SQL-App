/// Represents a user's membership in a specific club.
/// Parsed from the `memberships` array returned by the `/auth/me` endpoint.
class UserMembership {
  UserMembership({
    required this.clubId,
    required this.clubName,
    required this.role,
    required this.boardType,
    this.clubImage,
    this.clubSlug,
    this.email,
    this.officerRole,
    this.permissionRole,
    this.isCurrent = true,
  });

  final String clubId;
  final String clubName;
  final String role;       // Custom role in the club (e.g. "Coordinator", "President", "Member")
  final String boardType;  // "main", "executive", or "member"
  final String? clubImage;
  final String? clubSlug;
  final String? email;
  final String? officerRole; // Officer role derived from Club email fields (e.g. "president", "secretary")
  final String? permissionRole; // Explicit permission level assigned to custom role ('president', 'secretary', 'treasurer', 'standard')
  final bool isCurrent;

  /// Standard officer role names that the backend recognizes.
  static const _officerRoles = [
    'secretary', 'president', 'treasurer', 'advisor', 'vice-president', 'vice president',
  ];

  /// Whether this membership grants officer-level access.
  /// Matches the backend middleware logic: boardType in [main, executive]
  /// OR role is a standard officer role.
  /// NOTE: 'Assistant Secretary' is NOT a full officer — they can manage events but not edit club details or members.
  bool get isOfficer {
    if (!isCurrent) return false;
    if (permissionRole != null && permissionRole != 'none') return true;
    final r = role.toLowerCase().trim();
    if (boardType == 'main' || boardType == 'executive') return true;
    if (isExecutiveBoard) return true;
    if (_officerRoles.contains(r)) return true;
    // Fallback for custom roles containing officer keywords
    if (r.contains('president') || 
        r.contains('secretary') || 
        r.contains('treasurer') || 
        r.contains('advisor') || 
        r.contains('coordinator')) {
      return true;
    }
    return false;
  }

  /// Whether this membership grants report submission access.
  /// President, Secretary, or any main/executive board member can submit reports.
  bool get canSubmitReport {
    if (!isCurrent) return false;
    final perm = permissionRole?.toLowerCase();
    if (perm == 'president' || perm == 'secretary') return true;
    if (boardType == 'main' || boardType == 'executive') return true;
    final r = role.toLowerCase();
    return r == 'president' || r == 'secretary';
  }

  /// Whether this membership is on the Executive Board (SY / 2nd Year).
  /// Any role with boardType: 'executive' or containing 'assistant' is strictly SY.
  bool get isExecutiveBoard {
    if (!isCurrent) return false;
    if (boardType == 'executive') return true;
    final r = role.toLowerCase().trim();
    return r.contains('assistant');
  }

  /// Whether this membership grants permission to manage members.
  /// Only President, Vice-President, Secretary, and Advisor on Main Board (TY) can manage members.
  /// Executive Board (SY) is strictly excluded, regardless of custom role name.
  bool get canManageMembers {
    if (!isCurrent) return false;
    if (isExecutiveBoard) return false;
    final perm = permissionRole?.toLowerCase();
    if (perm == 'president' || perm == 'secretary') return true;
    final r = role.toLowerCase().trim();
    return r == 'president' || r == 'vice-president' || r == 'secretary' || r == 'advisor';
  }

  /// Whether this membership grants permission to edit club profile details
  /// (name, full form, profile picture, links, description, etc.).
  /// Only full Main Board (TY) officers can edit club details.
  /// Executive Board (SY) is strictly excluded.
  bool get canEditClubDetails {
    if (!isCurrent) return false;
    if (isExecutiveBoard) return false;
    final perm = permissionRole?.toLowerCase();
    if (perm == 'president' || perm == 'secretary' || perm == 'treasurer') return true;
    final r = role.toLowerCase().trim();
    if (boardType == 'main' && (r == 'president' || r == 'secretary' || r == 'treasurer' || r == 'advisor' || r.contains('president') || (r.contains('secretary') && !r.contains('assistant')))) return true;
    return false;
  }

  /// Whether this membership grants permission to manage club budgets and expenses.
  bool get canManageBudget {
    if (!isCurrent) return false;
    final perm = permissionRole?.toLowerCase();
    if (perm == 'president' || perm == 'treasurer') return true;
    final r = role.toLowerCase().trim();
    return r == 'president' || r.contains('president') || r == 'treasurer' || r.contains('treasurer');
  }

  /// Whether this membership grants FULL permission to manage events (create directly, edit any, delete, approve drafts).
  /// STRICT: Only President, Vice-President, and Secretary (TY Main Board) can manage events by role alone.
  /// Executive Board (SY) members are strictly excluded here.
  bool get canManageEvents {
    if (!isCurrent) return false;
    if (isExecutiveBoard) return false;
    final perm = permissionRole?.toLowerCase();
    if (perm == 'president' || perm == 'secretary') return true;
    final r = role.toLowerCase().trim();
    return r == 'president' ||
        r == 'secretary' ||
        r == 'vice-president' ||
        r.contains('president') ||
        (r.contains('secretary') && !r.contains('assistant'));
  }

  /// Whether this membership allows creating/drafting events.
  /// TY officers (who publish directly) and all Executive Board (SY) members
  /// (who create drafts submitted for TY approval) can create events.
  bool get canCreateEventDraft {
    if (!isCurrent) return false;
    return isExecutiveBoard || canManageEvents;
  }

  factory UserMembership.fromJson(Map<String, dynamic> json) {
    return UserMembership(
      clubId: json['clubId']?.toString() ?? '',
      clubName: json['clubName']?.toString() ?? '',
      role: json['role']?.toString() ?? 'Member',
      boardType: json['boardType']?.toString() ?? 'member',
      clubImage: json['clubImage']?.toString(),
      clubSlug: json['clubSlug']?.toString(),
      email: json['email']?.toString(),
      officerRole: json['officerRole']?.toString(),
      permissionRole: json['permissionRole']?.toString(),
      isCurrent: json['isCurrent'] as bool? ?? true,
    );
  }
}
