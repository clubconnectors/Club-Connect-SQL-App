import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

class MemberFormSheet extends StatefulWidget {
  const MemberFormSheet({
    super.key,
    required this.appState,
    required this.clubId,
    this.member,
    required this.onSuccess,
  });

  final AppState appState;
  final String clubId;
  final Map<String, dynamic>? member;
  final void Function(String message) onSuccess;

  @override
  State<MemberFormSheet> createState() => _MemberFormSheetState();
}

class _MemberFormSheetState extends State<MemberFormSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _roleController;
  late final TextEditingController _yearController;
  
  late String _boardType;
  late String _academicYear;
  String _executiveRoleSelection = 'Assistant Secretary';
  String _mainRoleSelection = 'Secretary';
  String _mainPermissionRole = 'secretary';
  
  String? _errorMessage;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final member = widget.member;
    final isEditing = member != null;

    _nameController = TextEditingController(text: member?['name']?.toString() ?? '');
    _emailController = TextEditingController(text: member?['email']?.toString() ?? '');
    _roleController = TextEditingController(
      text: member?['role']?.toString() ?? (isEditing ? '' : 'Member'),
    );

    _boardType = member?['boardType']?.toString() ?? 'member';
    _academicYear = member?['academicYear']?.toString() ?? 'FY';

    final existingRole = member?['role']?.toString() ?? '';
    if (_boardType == 'executive') {
      if (existingRole == 'Assistant Secretary' || existingRole == 'Assistant Treasurer') {
        _executiveRoleSelection = existingRole;
      } else {
        _executiveRoleSelection = 'Custom Role';
      }
    } else {
      _executiveRoleSelection = 'Assistant Secretary';
    }

    if (_boardType == 'main') {
      if (existingRole == 'Secretary' || existingRole == 'Treasurer') {
        _mainRoleSelection = existingRole;
      } else if (existingRole.isNotEmpty && existingRole != 'Member') {
        _mainRoleSelection = 'Custom Role';
      } else {
        _mainRoleSelection = 'Secretary';
      }
    } else {
      _mainRoleSelection = 'Secretary';
    }

    final existingPerm = member?['permissionRole']?.toString();
    if (existingPerm != null && existingPerm.isNotEmpty) {
      _mainPermissionRole = existingPerm;
    } else if (existingRole.toLowerCase() == 'secretary') {
      _mainPermissionRole = 'secretary';
    } else if (existingRole.toLowerCase() == 'treasurer') {
      _mainPermissionRole = 'treasurer';
    } else if (existingRole.toLowerCase() == 'president') {
      _mainPermissionRole = 'president';
    } else {
      _mainPermissionRole = 'secretary';
    }

    // Retrieve year from joinedAt, default to current year
    String initialYear = DateTime.now().year.toString();
    if (isEditing && member['joinedAt'] != null) {
      final joinedDate = DateTime.tryParse(member['joinedAt'].toString());
      if (joinedDate != null) {
        initialYear = joinedDate.year.toString();
      }
    }
    _yearController = TextEditingController(text: initialYear);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _roleController.dispose();
    _yearController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final role = _roleController.text.trim();
    final yearText = _yearController.text.trim();

    if (name.isEmpty) {
      setState(() => _errorMessage = 'Name cannot be empty.');
      return;
    }
    if (email.isEmpty) {
      setState(() => _errorMessage = 'Email cannot be empty.');
      return;
    }
    if (!email.toLowerCase().endsWith('@walchandsangli.ac.in')) {
      setState(() => _errorMessage = 'Email must end with @walchandsangli.ac.in');
      return;
    }

    final yearVal = int.tryParse(yearText);
    if (yearVal == null || yearVal < 2000 || yearVal > 2100) {
      setState(() => _errorMessage = 'Please enter a valid 4-digit year (e.g. 2026).');
      return;
    }

    String finalRole = role;
    if (_boardType == 'member') {
      finalRole = 'Member';
    } else if (_boardType == 'main') {
      final isPresident = widget.appState.session?.role == 'president' || widget.appState.session?.role == 'admin';
      if (isPresident && _mainRoleSelection != 'Custom Role') {
        finalRole = _mainRoleSelection;
      } else {
        if (finalRole.isEmpty) finalRole = 'Member';
      }
    } else if (_boardType == 'executive' && _executiveRoleSelection != 'Custom Role') {
      finalRole = _executiveRoleSelection;
    } else {
      if (finalRole.isEmpty) finalRole = 'Member';
    }

    // Role Check: If boardType is somehow empty, fall back to standard placement
    if (_boardType.isEmpty) {
      final rLower = finalRole.toLowerCase().trim();
      if (rLower == 'president' ||
          rLower == 'secretary' ||
          rLower == 'treasurer' ||
          rLower == 'advisor') {
        _boardType = 'main';
      } else if (rLower.contains('assistant')) {
        _boardType = 'executive';
      } else {
        _boardType = 'member';
      }
    }

    setState(() {
      _errorMessage = null;
      _isSubmitting = true;
    });

    try {
      final isEditing = widget.member != null;
      // Construct joinedAt date from the specified year
      final joinedDate = DateTime(yearVal, DateTime.now().month, DateTime.now().day);

      String? permissionRoleToSave;
      if (_boardType == 'main') {
        final isPresident = widget.appState.session?.role == 'president' || widget.appState.session?.role == 'admin';
        if (isPresident && _mainRoleSelection == 'Secretary') {
          permissionRoleToSave = 'secretary';
        } else if (isPresident && _mainRoleSelection == 'Treasurer') {
          permissionRoleToSave = 'treasurer';
        } else {
          permissionRoleToSave = _mainPermissionRole;
        }
      } else if (_boardType == 'executive') {
        permissionRoleToSave = 'executive';
      } else {
        permissionRoleToSave = null;
      }

      if (isEditing) {
        final mId = widget.member!['_id']?.toString() ?? widget.member!['id']?.toString() ?? '';
        await widget.appState.updateClubMember(widget.clubId, mId, {
          'name': name,
          'email': email,
          'role': finalRole,
          'boardType': _boardType,
          'academicYear': _academicYear,
          'joinedAt': joinedDate.toIso8601String(),
          'permissionRole': permissionRoleToSave,
        });
        widget.onSuccess('Member "$name" updated successfully!');
      } else {
        await widget.appState.addClubMember(
          widget.clubId,
          name: name,
          email: email,
          role: finalRole,
          boardType: _boardType,
          academicYear: _academicYear,
          joinedAt: joinedDate,
          permissionRole: permissionRoleToSave,
        );
        widget.onSuccess('Member "$name" added successfully!');
      }

      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to save member: $e';
        _isSubmitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    final mq = MediaQuery.of(context);
    final isEditing = widget.member != null;
    final userRole = widget.appState.session?.role;
    final isPresident = userRole == 'president' || userRole == 'admin';

    final titleColor = AppTheme.textColor(context);
    final subtitleColor = isDark ? AppTheme.darkMuted : AppTheme.mutedColor(context);
    final cardBg = isDark ? AppTheme.darkSurface : Colors.white;

    return Container(
      height: mq.size.height * 0.85,
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkBackground : const Color(0xFFF6F8FB),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          // Header Widget mirroring _CreatePostSheet
          Container(
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              border: Border(
                bottom: BorderSide(
                  color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.blueGrey.withValues(alpha: 0.08),
                ),
              ),
            ),
            child: Column(
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 10),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white.withValues(alpha: 0.15) : Colors.black.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isEditing ? 'Edit Member' : 'Add New Member',
                              style: TextStyle(
                                color: titleColor,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              isEditing ? 'Update member details' : 'Add a new member to the club roster',
                              style: TextStyle(color: subtitleColor, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(Icons.close_rounded, color: isDark ? Colors.white : AppTheme.text),
                        style: IconButton.styleFrom(
                          backgroundColor: isDark ? Colors.white.withValues(alpha: 0.15) : Colors.black.withValues(alpha: 0.05),
                          padding: const EdgeInsets.all(6),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          // Form Content
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + mq.viewInsets.bottom),
              child: Card(
                color: cardBg,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.blueGrey.withValues(alpha: 0.08),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Name
                      TextFormField(
                        controller: _nameController,
                        style: TextStyle(color: titleColor),
                        decoration: const InputDecoration(
                          labelText: 'Name',
                          hintText: 'Enter full name',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Email
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        style: TextStyle(color: titleColor),
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          hintText: 'email@walchandsangli.ac.in',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Board Type
                      DropdownButtonFormField<String>(
                        initialValue: _boardType,
                        dropdownColor: cardBg,
                        style: TextStyle(color: titleColor),
                        decoration: const InputDecoration(
                          labelText: 'Board Type',
                          prefixIcon: Icon(Icons.dashboard_outlined),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'main', child: Text('Main Board (TY)')),
                          DropdownMenuItem(value: 'executive', child: Text('Executive Board (SY)')),
                          DropdownMenuItem(value: 'member', child: Text('Member Board (FY)')),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setState(() {
                              _boardType = val;
                              if (val == 'member') {
                                _roleController.text = 'Member';
                              }
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 16),

                      // Custom Role (only if not member)
                      if (_boardType == 'main') ...[
                        if (isPresident) ...[
                          DropdownButtonFormField<String>(
                            initialValue: _mainRoleSelection,
                            dropdownColor: cardBg,
                            style: TextStyle(color: titleColor),
                            decoration: const InputDecoration(
                              labelText: 'Main Board Role',
                              prefixIcon: Icon(Icons.star_outline),
                            ),
                            items: const [
                              DropdownMenuItem(value: 'Secretary', child: Text('Secretary')),
                              DropdownMenuItem(value: 'Treasurer', child: Text('Treasurer')),
                              DropdownMenuItem(value: 'Custom Role', child: Text('Custom Role')),
                            ],
                            onChanged: (val) {
                              if (val != null) {
                                setState(() => _mainRoleSelection = val);
                              }
                            },
                          ),
                          const SizedBox(height: 16),
                          if (_mainRoleSelection == 'Custom Role') ...[
                            TextFormField(
                              controller: _roleController,
                              style: TextStyle(color: titleColor),
                              decoration: const InputDecoration(
                                labelText: 'Custom Role',
                                hintText: 'e.g. Vice President, Coordinator',
                                prefixIcon: Icon(Icons.badge_outlined),
                              ),
                            ),
                            const SizedBox(height: 16),
                            _buildPermissionSelector(cardBg, titleColor, subtitleColor, isDark),
                          ],
                        ] else ...[
                          TextFormField(
                            controller: _roleController,
                            style: TextStyle(color: titleColor),
                            decoration: const InputDecoration(
                              labelText: 'Custom Role',
                              hintText: 'e.g. Vice President, Coordinator',
                              prefixIcon: Icon(Icons.badge_outlined),
                            ),
                          ),
                          const SizedBox(height: 16),
                          _buildPermissionSelector(cardBg, titleColor, subtitleColor, isDark),
                        ],
                      ] else if (_boardType == 'executive') ...[
                        DropdownButtonFormField<String>(
                          initialValue: _executiveRoleSelection,
                          dropdownColor: cardBg,
                          style: TextStyle(color: titleColor),
                          decoration: const InputDecoration(
                            labelText: 'Executive Role',
                            prefixIcon: Icon(Icons.star_outline),
                          ),
                          items: const [
                            DropdownMenuItem(value: 'Assistant Secretary', child: Text('Assistant Secretary')),
                            DropdownMenuItem(value: 'Assistant Treasurer', child: Text('Assistant Treasurer')),
                            DropdownMenuItem(value: 'Custom Role', child: Text('Custom Role')),
                          ],
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _executiveRoleSelection = val);
                            }
                          },
                        ),
                        const SizedBox(height: 16),
                        if (_executiveRoleSelection == 'Custom Role') ...[
                          TextFormField(
                            controller: _roleController,
                            style: TextStyle(color: titleColor),
                            decoration: const InputDecoration(
                              labelText: 'Custom Role',
                              hintText: 'e.g. Coordinator',
                              prefixIcon: Icon(Icons.badge_outlined),
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                      ] else if (_boardType != 'member') ...[
                        TextFormField(
                          controller: _roleController,
                          style: TextStyle(color: titleColor),
                          decoration: const InputDecoration(
                            labelText: 'Custom Role',
                            hintText: 'e.g. Coordinator, Treasurer',
                            prefixIcon: Icon(Icons.badge_outlined),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Academic Year
                      DropdownButtonFormField<String>(
                        initialValue: _academicYear,
                        dropdownColor: cardBg,
                        style: TextStyle(color: titleColor),
                        decoration: const InputDecoration(
                          labelText: 'Academic Year',
                          prefixIcon: Icon(Icons.school_outlined),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'FY', child: Text('FY')),
                          DropdownMenuItem(value: 'SY', child: Text('SY')),
                          DropdownMenuItem(value: 'TY', child: Text('TY')),
                          DropdownMenuItem(value: 'Final Year', child: Text('Final Year')),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _academicYear = val);
                          }
                        },
                      ),
                      const SizedBox(height: 16),

                      // Joining Year
                      TextFormField(
                        controller: _yearController,
                        keyboardType: TextInputType.number,
                        style: TextStyle(color: titleColor),
                        decoration: const InputDecoration(
                          labelText: 'Joining Year',
                          hintText: 'e.g. 2024',
                          prefixIcon: Icon(Icons.calendar_today_outlined),
                        ),
                      ),

                      if (_errorMessage != null) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.red.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.error_outline, color: Colors.red, size: 20),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _errorMessage!,
                                  style: const TextStyle(color: Colors.red, fontSize: 13, fontWeight: FontWeight.w500),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          
          // Sticky Footer Action
          Container(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            decoration: BoxDecoration(
              color: cardBg,
              border: Border(
                top: BorderSide(
                  color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.blueGrey.withValues(alpha: 0.08),
                ),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: _isSubmitting ? null : _submit,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.accent(context),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : Text(isEditing ? 'Save Changes' : 'Add Member'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionSelector(
    Color cardBg,
    Color titleColor,
    Color subtitleColor,
    bool isDark,
  ) {
    final options = [
      {
        'value': 'secretary',
        'title': 'Secretary Permissions',
        'subtitle': 'Direct approvals, publishing & event management',
        'icon': Icons.assignment_turned_in_rounded,
        'color': const Color(0xFF4F46E5),
        'badge': 'Recommended for Co-Heads',
      },
      {
        'value': 'president',
        'title': 'President Permissions',
        'subtitle': 'Full authority: members, club details & approvals',
        'icon': Icons.admin_panel_settings_rounded,
        'color': const Color(0xFFD97706),
        'badge': 'Full Control',
      },
      {
        'value': 'treasurer',
        'title': 'Treasurer Permissions',
        'subtitle': 'Budget management & expense tracking',
        'icon': Icons.account_balance_wallet_rounded,
        'color': const Color(0xFF059669),
        'badge': 'Finances',
      },
      {
        'value': 'standard',
        'title': 'Standard Board Member',
        'subtitle': 'Dashboard & internal chat (drafts require approval)',
        'icon': Icons.groups_rounded,
        'color': const Color(0xFF64748B),
        'badge': 'Standard Access',
      },
    ];

    final currentOption = options.firstWhere(
      (opt) => opt['value'] == _mainPermissionRole,
      orElse: () => options[0],
    );

    final activeColor = currentOption['color'] as Color;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? activeColor.withValues(alpha: 0.08) : activeColor.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: activeColor.withValues(alpha: 0.3),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: activeColor.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.shield_outlined,
                  size: 16,
                  color: activeColor,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Permission Level',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: titleColor,
                  letterSpacing: -0.2,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: activeColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  currentOption['badge'] as String,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: activeColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _mainPermissionRole,
            isExpanded: true,
            dropdownColor: cardBg,
            itemHeight: 56.0,
            decoration: InputDecoration(
              labelText: 'Granted Authority',
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              filled: true,
              fillColor: cardBg,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: isDark ? Colors.white.withValues(alpha: 0.12) : Colors.black.withValues(alpha: 0.12),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: isDark ? Colors.white.withValues(alpha: 0.12) : Colors.black.withValues(alpha: 0.12),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: activeColor,
                  width: 1.6,
                ),
              ),
            ),
            selectedItemBuilder: (context) {
              return options.map((opt) {
                return Row(
                  children: [
                    Icon(opt['icon'] as IconData, size: 18, color: opt['color'] as Color),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        opt['title'] as String,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: titleColor,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                );
              }).toList();
            },
            items: options.map((opt) {
              final isSelected = opt['value'] == _mainPermissionRole;
              final optColor = opt['color'] as Color;
              return DropdownMenuItem<String>(
                value: opt['value'] as String,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: optColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(opt['icon'] as IconData, size: 16, color: optColor),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Row(
                              children: [
                                Text(
                                  opt['title'] as String,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                                    color: isSelected ? optColor : titleColor,
                                  ),
                                ),
                                const Spacer(),
                                if (isSelected)
                                  Icon(Icons.check_rounded, size: 16, color: optColor),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              opt['subtitle'] as String,
                              style: TextStyle(
                                fontSize: 11,
                                color: subtitleColor,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
            onChanged: (val) {
              if (val != null) {
                setState(() => _mainPermissionRole = val);
              }
            },
          ),
          const SizedBox(height: 10),
          _buildCapabilitySummary(_mainPermissionRole, activeColor, subtitleColor),
        ],
      ),
    );
  }

  Widget _buildCapabilitySummary(String role, Color activeColor, Color subtitleColor) {
    List<Map<String, dynamic>> items;
    switch (role) {
      case 'president':
        items = [
          {'allowed': true, 'text': 'Full authority: manage members and edit club settings'},
          {'allowed': true, 'text': 'Direct approval & instant publishing of drafts'},
          {'allowed': true, 'text': 'Full budget oversight and reports management'},
        ];
        break;
      case 'treasurer':
        items = [
          {'allowed': true, 'text': 'Manage club finances, log expenses & track balance'},
          {'allowed': true, 'text': 'Access officer dashboard & club internal channels'},
          {'allowed': false, 'text': 'Event drafts require Secretary/President approval'},
        ];
        break;
      case 'standard':
        items = [
          {'allowed': true, 'text': 'Access officer dashboard & club internal channels'},
          {'allowed': true, 'text': 'Create event drafts for review'},
          {'allowed': false, 'text': 'Cannot approve/publish drafts or manage members'},
        ];
        break;
      case 'secretary':
      default:
        items = [
          {'allowed': true, 'text': 'Direct approval & instant publishing of event drafts'},
          {'allowed': true, 'text': 'Create & manage club events, notices & annual reports'},
          {'allowed': false, 'text': 'Cannot modify club profile or remove officers'},
        ];
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: activeColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: activeColor.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: items.map((item) {
          final isAllowed = item['allowed'] as bool;
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 2.5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  isAllowed ? Icons.check_circle_rounded : Icons.info_outline_rounded,
                  size: 14,
                  color: isAllowed ? activeColor : subtitleColor,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item['text'] as String,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: isAllowed ? FontWeight.w600 : FontWeight.w400,
                      color: isAllowed ? activeColor.withValues(alpha: 0.95) : subtitleColor,
                      height: 1.25,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}
