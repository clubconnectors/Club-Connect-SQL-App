import '../services/cloudinary_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'club_detail_screen.dart';

class MemberProfileScreen extends StatefulWidget {
  const MemberProfileScreen({
    super.key,
    required this.appState,
    this.initialMember,
    this.identifier,
    this.initialTermYear,
  });

  final AppState appState;
  final Map<String, dynamic>? initialMember;
  final String? identifier;
  final String? initialTermYear;

  @override
  State<MemberProfileScreen> createState() => _MemberProfileScreenState();
}

class _MemberProfileScreenState extends State<MemberProfileScreen> {
  late Future<Map<String, dynamic>> _profileFuture;
  bool _copied = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  void _loadProfile() {
    final searchId = widget.identifier ??
        widget.initialMember?['userId']?.toString() ??
        widget.initialMember?['email']?.toString() ??
        '';

    if (searchId.isNotEmpty) {
      _profileFuture = widget.appState
          .fetchUserProfile(searchId)
          .catchError((_) => <String, dynamic>{});
    } else {
      _profileFuture = Future.value(<String, dynamic>{});
    }
  }

  String _cleanName(String rawName, String email, String role) {
    String name = rawName.trim();
    final rolesList = [
      'president',
      'secretary',
      'treasurer',
      'advisor',
      'member',
      'club-member',
      'club-secretary',
      'user',
      'unknown',
      ''
    ];
    final isRolePlaceholder =
        rolesList.contains(name.toLowerCase()) || name.toLowerCase() == role.toLowerCase();

    if (isRolePlaceholder || name.isEmpty) {
      if (email.isNotEmpty) {
        final handle = email.split('@')[0].replaceAll('.', ' ').replaceAll('_', ' ');
        final words = handle.split(' ').where((w) => w.isNotEmpty);
        if (words.isNotEmpty) {
          return words.map((w) => '${w[0].toUpperCase()}${w.substring(1)}').join(' ');
        }
        return email;
      }
      return 'Student Member';
    }
    return name;
  }

  void _copyEmail(String email) {
    if (email.isEmpty) return;
    Clipboard.setData(ClipboardData(text: email));
    setState(() => _copied = true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Copied $email to clipboard'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  void _sendEmail(String email) async {
    if (email.isEmpty) return;
    final uri = Uri(scheme: 'mailto', path: email);
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && mounted) {
        _copyEmail(email);
      }
    } catch (_) {
      if (mounted) {
        _copyEmail(email);
      }
    }
  }

  void _navigateToClub(String clubId) {
    final club = widget.appState.clubs.where((c) => c.id == clubId).firstOrNull;
    if (club != null) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ClubDetailScreen(
            appState: widget.appState,
            club: club,
          ),
        ),
      );
    }
  }

  String _getBoardLabel(String boardType) {
    switch (boardType.toLowerCase()) {
      case 'main':
        return 'Main Board (TY)';
      case 'executive':
        return 'Executive Board (SY)';
      case 'member':
        return 'Member Board (FY)';
      default:
        return boardType.isNotEmpty ? boardType : 'Member';
    }
  }

  Color _getRoleColor(
    BuildContext context, {
    required String role,
    String? boardType,
    String? permissionRole,
    String? clubId,
    String? email,
  }) {
    final r = role.toLowerCase();
    final p = (permissionRole ?? '').toLowerCase();
    final b = (boardType ?? '').toLowerCase();

    // Direct club leadership check from AppState
    if (clubId != null && clubId.isNotEmpty && email != null && email.isNotEmpty) {
      final club = widget.appState.clubs.where((c) => c.id == clubId).firstOrNull;
      if (club != null && club.presidentEmail.toLowerCase() == email.toLowerCase()) {
        return const Color(0xFFF59E0B); // Amber / Gold for President
      }
      if (club != null && club.secretaryEmail.toLowerCase() == email.toLowerCase()) {
        return const Color(0xFF3B82F6); // Blue for Secretary
      }
      if (club != null && club.treasurerEmail.toLowerCase() == email.toLowerCase()) {
        return const Color(0xFF10B981); // Green for Treasurer
      }
      if (club != null && club.advisorEmail.toLowerCase() == email.toLowerCase()) {
        return const Color(0xFFEC4899); // Pink for Advisor
      }
    }

    // 1. President / Lead / Captain / Convener / Chair / Main Board Officer
    if (p == 'president' ||
        r.contains('president') ||
        r.contains('captain') ||
        r.contains('convener') ||
        r.contains('chair') ||
        (b == 'main' &&
            !r.contains('secretary') &&
            !r.contains('treasurer') &&
            !r.contains('advisor'))) {
      return const Color(0xFFF59E0B); // Amber / Gold
    }

    // 2. Secretary / Vice President / Assistant Secretary
    if (p == 'secretary' || r.contains('secretary') || r.contains('vice')) {
      return const Color(0xFF3B82F6); // Blue
    }

    // 3. Treasurer / Finance
    if (p == 'treasurer' || r.contains('treasurer') || r.contains('finance')) {
      return const Color(0xFF10B981); // Green
    }

    // 4. Advisor / Faculty
    if (p == 'advisor' || r.contains('advisor') || r.contains('faculty')) {
      return const Color(0xFFEC4899); // Pink
    }

    // 5. Heads / Directors / Leads / Executive Board
    if (r.contains('director') || r.contains('head') || r.contains('lead') || b == 'executive') {
      return const Color(0xFF8B5CF6); // Purple
    }

    return AppTheme.accent(context);
  }

  ImageProvider? _getClubImageProvider(String clubImage) {
    if (clubImage.isEmpty) return null;
    if (clubImage.startsWith('http://') || clubImage.startsWith('https://')) {
      return NetworkImage(CloudinaryService.optimizeUrl(clubImage, maxWidth: 300));
    }
    return AssetImage(clubImage);
  }

  List<Map<String, dynamic>> _aggregateMemberships({
    required Map<String, dynamic>? serverData,
    required String email,
    required Map<String, dynamic> initial,
  }) {
    final Map<String, Map<String, dynamic>> map = {};
    final emailLower = email.trim().toLowerCase();

    bool isGenericRole(String role) {
      final r = role.trim().toLowerCase();
      return r == 'president' ||
          r == 'secretary' ||
          r == 'treasurer' ||
          r == 'advisor' ||
          r == 'member' ||
          r == 'user' ||
          r.isEmpty;
    }

    void addOrMergeMembership(Map<String, dynamic> item, {bool isFallback = false}) {
      final clubId = item['clubId']?.toString().trim() ?? '';
      if (clubId.isEmpty) return;

      final termYear = item['termYear']?.toString().trim() ?? 'Current';
      final termKey = termYear.toLowerCase();
      final clubKey = clubId.toLowerCase();
      
      // Find matching key: exact (clubId_term) or active term match (Current vs specific active year)
      String? matchingKey;
      if (map.containsKey('${clubKey}_$termKey')) {
        matchingKey = '${clubKey}_$termKey';
      } else {
        // Check if there is an existing entry for this club where one is 'current' and both are current memberships
        for (final existingKey in map.keys) {
          if (existingKey.startsWith('${clubKey}_')) {
            final existing = map[existingKey]!;
            final existingTerm = existing['termYear']?.toString().trim().toLowerCase() ?? '';
            final existingIsCurrent = existing['isCurrent'] != false;
            final itemIsCurrent = item['isCurrent'] != false;

            if (existingIsCurrent && itemIsCurrent) {
              if (existingTerm == 'current' || termKey == 'current' || existingTerm == termKey) {
                matchingKey = existingKey;
                break;
              }
            }
          }
        }
      }

      if (matchingKey == null) {
        final newKey = '${clubKey}_$termKey';
        map[newKey] = Map<String, dynamic>.from(item);
      } else {
        final existing = map[matchingKey]!;
        final existingRole = existing['role']?.toString() ?? 'Member';
        final newRole = item['role']?.toString() ?? 'Member';

        // Role priority: If new role is custom/non-generic and existing is generic (or isFallback is false), use new role
        if (!isFallback) {
          if (isGenericRole(existingRole) && !isGenericRole(newRole)) {
            existing['role'] = newRole;
          } else if (newRole.isNotEmpty && existingRole.toLowerCase() == 'member') {
            existing['role'] = newRole;
          }
          if (item['boardType'] != null && item['boardType'].toString().isNotEmpty) {
            existing['boardType'] = item['boardType'];
          }
          if (item['permissionRole'] != null && item['permissionRole'].toString().isNotEmpty) {
            existing['permissionRole'] = item['permissionRole'];
          }
        }

        // Enrich termYear if existing is generic 'Current' and new one has specific year
        final existingTerm = existing['termYear']?.toString() ?? '';
        final newTerm = item['termYear']?.toString() ?? '';
        if ((existingTerm.isEmpty || existingTerm.toLowerCase() == 'current') &&
            newTerm.isNotEmpty &&
            newTerm.toLowerCase() != 'current') {
          existing['termYear'] = newTerm;
        }

        // Enrich image / category / fullForm if missing
        if ((existing['clubImage'] == null || existing['clubImage'].toString().isEmpty) &&
            item['clubImage'] != null &&
            item['clubImage'].toString().isNotEmpty) {
          existing['clubImage'] = item['clubImage'];
        }
        if ((existing['clubCategory'] == null || existing['clubCategory'].toString().isEmpty) &&
            item['clubCategory'] != null) {
          existing['clubCategory'] = item['clubCategory'];
        }
        if ((existing['clubFullForm'] == null || existing['clubFullForm'].toString().isEmpty) &&
            item['clubFullForm'] != null) {
          existing['clubFullForm'] = item['clubFullForm'];
        }
      }
    }

    // 1. From Server API Response (Most authoritative database records)
    final serverMemberships = (serverData?['memberships'] as List<dynamic>?)
            ?.cast<Map<String, dynamic>>() ??
        [];
    for (final m in serverMemberships) {
      addOrMergeMembership(m);
    }

    // 2. From Logged In User's Session (if viewing self)
    final session = widget.appState.session;
    if (session != null && emailLower.isNotEmpty && session.email.toLowerCase() == emailLower) {
      for (final m in session.memberships) {
        final club = widget.appState.clubs.where((c) => c.id == m.clubId).firstOrNull;
        addOrMergeMembership({
          'clubId': m.clubId,
          'clubName': m.clubName,
          'clubImage': m.clubImage ?? club?.imageAsset,
          'clubCategory': club?.category ?? '',
          'clubFullForm': club?.fullForm ?? '',
          'role': m.role,
          'permissionRole': m.permissionRole,
          'boardType': m.boardType,
          'termYear': '2026-2027',
          'isCurrent': true,
        });
      }
    }

    // 3. From Initial Member Context (The board they were clicked from)
    final initialClubId = initial['clubId']?.toString() ?? '';
    final initialRole = initial['role']?.toString() ?? '';
    if (initialClubId.isNotEmpty && initialRole.isNotEmpty) {
      final club = widget.appState.clubs.where((c) => c.id == initialClubId).firstOrNull;
      addOrMergeMembership({
        'clubId': initialClubId,
        'clubName': club?.name ?? initial['clubName']?.toString() ?? 'Club',
        'clubImage': club?.imageAsset ?? initial['clubImage']?.toString(),
        'clubCategory': club?.category ?? '',
        'clubFullForm': club?.fullForm ?? '',
        'role': initialRole,
        'permissionRole': initial['permissionRole']?.toString(),
        'boardType': initial['boardType']?.toString() ?? 'member',
        'termYear': widget.initialTermYear ?? initial['termYear']?.toString() ?? '2026-2027',
        'isCurrent': true,
      });
    }

    // 4. Fallback From AppState Club Officers (Scanning all clubs ONLY if no record exists for that club)
    if (emailLower.isNotEmpty) {
      for (final club in widget.appState.clubs) {
        if (club.presidentEmail.toLowerCase() == emailLower) {
          addOrMergeMembership({
            'clubId': club.id,
            'clubName': club.name,
            'clubImage': club.imageAsset,
            'clubCategory': club.category,
            'clubFullForm': club.fullForm,
            'role': 'President',
            'permissionRole': 'president',
            'boardType': 'main',
            'termYear': '2026-2027',
            'isCurrent': true,
          }, isFallback: true);
        }
        if (club.secretaryEmail.toLowerCase() == emailLower) {
          addOrMergeMembership({
            'clubId': club.id,
            'clubName': club.name,
            'clubImage': club.imageAsset,
            'clubCategory': club.category,
            'clubFullForm': club.fullForm,
            'role': 'Secretary',
            'permissionRole': 'secretary',
            'boardType': 'main',
            'termYear': '2026-2027',
            'isCurrent': true,
          }, isFallback: true);
        }
        if (club.treasurerEmail.toLowerCase() == emailLower) {
          addOrMergeMembership({
            'clubId': club.id,
            'clubName': club.name,
            'clubImage': club.imageAsset,
            'clubCategory': club.category,
            'clubFullForm': club.fullForm,
            'role': 'Treasurer',
            'permissionRole': 'treasurer',
            'boardType': 'main',
            'termYear': '2026-2027',
            'isCurrent': true,
          }, isFallback: true);
        }
        if (club.advisorEmail.toLowerCase() == emailLower) {
          addOrMergeMembership({
            'clubId': club.id,
            'clubName': club.name,
            'clubImage': club.imageAsset,
            'clubCategory': club.category,
            'clubFullForm': club.fullForm,
            'role': 'Advisor',
            'permissionRole': 'advisor',
            'boardType': 'main',
            'termYear': '2026-2027',
            'isCurrent': true,
          }, isFallback: true);
        }
      }
    }

    return map.values.toList();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final initial = widget.initialMember ?? {};

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'Member Profile',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        elevation: 0,
        centerTitle: true,
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _profileFuture,
        builder: (context, snapshot) {
          final data = snapshot.data;
          final userMap = data?['user'] as Map<String, dynamic>? ?? initial;

          final rawName = userMap['name']?.toString() ?? initial['name']?.toString() ?? '';
          final email = userMap['email']?.toString() ?? initial['email']?.toString() ?? '';
          final initialRole = initial['role']?.toString() ?? '';
          final name = _cleanName(rawName, email, initialRole);
          final profileImage = userMap['profileImage']?.toString() ??
              initial['profileImage']?.toString() ??
              '';
          final bio = userMap['bio']?.toString().trim() ?? '';
          final academicYear = userMap['academicYear']?.toString() ??
              initial['academicYear']?.toString() ??
              '';
          final avatarLetter = name.isNotEmpty ? name[0].toUpperCase() : '?';

          // Aggregate all memberships from server + local state + club officer records
          final memberships = _aggregateMemberships(
            serverData: data,
            email: email,
            initial: initial,
          );

          return CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // Profile Header
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: Theme.of(context).dividerColor.withValues(alpha: 0.6),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.05),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        // Avatar with ring
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [
                                AppTheme.accent(context),
                                AppTheme.accent(context).withValues(alpha: 0.4),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                          child: CircleAvatar(
                            radius: 46,
                            backgroundColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                            backgroundImage:
                                (profileImage.isNotEmpty) ? NetworkImage(CloudinaryService.optimizeUrl(profileImage, maxWidth: 300)) : null,
                            child: profileImage.isEmpty
                                ? Text(
                                    avatarLetter,
                                    style: TextStyle(
                                      fontSize: 36,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.accent(context),
                                    ),
                                  )
                                : null,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Name
                        Text(
                          name,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                letterSpacing: -0.5,
                              ),
                        ),
                        const SizedBox(height: 6),

                        // Academic Year Badge
                        if (academicYear.isNotEmpty &&
                            academicYear.toLowerCase() != 'alumni')
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppTheme.accent(context).withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: AppTheme.accent(context).withValues(alpha: 0.3),
                              ),
                            ),
                            child: Text(
                              academicYear.toLowerCase().contains('student') ||
                                      academicYear.toLowerCase().contains('year')
                                  ? academicYear
                                  : '$academicYear Student',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.accent(context),
                              ),
                            ),
                          ),

                        // Email Pill & Action Buttons
                        if (email.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Theme.of(context).dividerColor.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.mail_outline_rounded,
                                  size: 16,
                                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    email,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: isDark ? Colors.grey[300] : Colors.grey[800],
                                      fontFamily: 'monospace',
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                InkWell(
                                  onTap: () => _copyEmail(email),
                                  borderRadius: BorderRadius.circular(6),
                                  child: Padding(
                                    padding: const EdgeInsets.all(4),
                                    child: Icon(
                                      _copied ? Icons.check_rounded : Icons.copy_rounded,
                                      size: 16,
                                      color: _copied ? Colors.green : AppTheme.accent(context),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                InkWell(
                                  onTap: () => _sendEmail(email),
                                  borderRadius: BorderRadius.circular(6),
                                  child: Padding(
                                    padding: const EdgeInsets.all(4),
                                    child: Icon(
                                      Icons.send_rounded,
                                      size: 16,
                                      color: AppTheme.accent(context),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],

                        // Bio
                        if (bio.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              bio,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    fontStyle: FontStyle.italic,
                                  ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),

              // Section Header: Club Memberships
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
                  child: Row(
                    children: [
                      Container(
                        width: 4,
                        height: 20,
                        decoration: BoxDecoration(
                          color: AppTheme.accent(context),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Clubs & Positions',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                      ),
                      const SizedBox(width: 8),
                      if (memberships.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppTheme.accent(context).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${memberships.length}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.accent(context),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              // Memberships List or Empty State
              if (memberships.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Theme.of(context).dividerColor.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.diversity_3_outlined, size: 48, color: Colors.grey[400]),
                          const SizedBox(height: 12),
                          Text(
                            'No club memberships found',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: Colors.grey,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final m = memberships[index];
                        final clubId = m['clubId']?.toString() ?? '';
                        final clubName = m['clubName']?.toString() ?? 'Club';
                        final clubImage = m['clubImage']?.toString() ?? '';
                        final clubCategory = m['clubCategory']?.toString() ?? '';
                        final clubFullForm = m['clubFullForm']?.toString() ?? '';
                        final role = m['role']?.toString() ?? 'Member';
                        final boardType = m['boardType']?.toString() ?? '';
                        final termYear = m['termYear']?.toString() ?? '';
                        final isCurrent = m['isCurrent'] == true;
                        final permissionRole = m['permissionRole']?.toString();
                        final roleColor = _getRoleColor(
                          context,
                          role: role,
                          boardType: boardType,
                          permissionRole: permissionRole,
                          clubId: clubId,
                          email: email,
                        );

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: Theme.of(context).cardColor,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: isCurrent
                                  ? roleColor.withValues(alpha: 0.3)
                                  : Theme.of(context).dividerColor.withValues(alpha: 0.4),
                              width: isCurrent ? 1.5 : 1.0,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: clubId.isNotEmpty ? () => _navigateToClub(clubId) : null,
                              borderRadius: BorderRadius.circular(18),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        // Club Avatar
                                        CircleAvatar(
                                          radius: 24,
                                          backgroundColor: AppTheme.accent(context).withValues(alpha: 0.12),
                                          backgroundImage: _getClubImageProvider(clubImage),
                                          child: (clubImage.isEmpty)
                                              ? Text(
                                                  clubName.isNotEmpty ? clubName[0].toUpperCase() : '🏛️',
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 18,
                                                    color: AppTheme.accent(context),
                                                  ),
                                                )
                                              : null,
                                        ),
                                        const SizedBox(width: 14),

                                        // Club Name & Full Form
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      clubName,
                                                      style: const TextStyle(
                                                        fontWeight: FontWeight.bold,
                                                        fontSize: 16,
                                                      ),
                                                    ),
                                                  ),
                                                  if (isCurrent)
                                                    Container(
                                                      padding: const EdgeInsets.symmetric(
                                                          horizontal: 6, vertical: 2),
                                                      decoration: BoxDecoration(
                                                        color: const Color(0xFF10B981).withValues(alpha: 0.15),
                                                        borderRadius: BorderRadius.circular(6),
                                                      ),
                                                      child: const Text(
                                                        'Active',
                                                        style: TextStyle(
                                                          fontSize: 10,
                                                          fontWeight: FontWeight.bold,
                                                          color: Color(0xFF10B981),
                                                        ),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                              if (clubFullForm.isNotEmpty)
                                                Padding(
                                                  padding: const EdgeInsets.only(top: 2),
                                                  child: Text(
                                                    clubFullForm,
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                                                    ),
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                )
                                              else if (clubCategory.isNotEmpty)
                                                Padding(
                                                  padding: const EdgeInsets.only(top: 2),
                                                  child: Text(
                                                    clubCategory,
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),

                                        const Icon(
                                          Icons.arrow_forward_ios_rounded,
                                          size: 14,
                                          color: Colors.grey,
                                        ),
                                      ],
                                    ),

                                    const SizedBox(height: 12),
                                    const Divider(height: 1),
                                    const SizedBox(height: 10),

                                    // Role & Badges
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 6,
                                      crossAxisAlignment: WrapCrossAlignment.center,
                                      children: [
                                        // Appointed Role Badge
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: roleColor.withValues(alpha: 0.15),
                                            borderRadius: BorderRadius.circular(8),
                                            border: Border.all(
                                              color: roleColor.withValues(alpha: 0.4),
                                            ),
                                          ),
                                          child: Text(
                                            role,
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: roleColor,
                                            ),
                                          ),
                                        ),

                                        // Board Badge
                                        if (boardType.isNotEmpty)
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              _getBoardLabel(boardType),
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w500,
                                                color: isDark ? Colors.grey[300] : Colors.grey[700],
                                              ),
                                            ),
                                          ),

                                        // Term Year
                                        if (termYear.isNotEmpty)
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              termYear,
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: isDark ? Colors.grey[400] : Colors.grey[600],
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                      childCount: memberships.length,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
