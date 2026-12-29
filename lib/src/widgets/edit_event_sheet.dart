import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:math' as math;
import '../models/post_item.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'member_search_picker_sheet.dart';

class EditEventSheet extends StatefulWidget {
  const EditEventSheet({
    super.key,
    required this.event,
    required this.appState,
    this.onSuccess,
  });

  final PostItem event;
  final AppState appState;
  final VoidCallback? onSuccess;

  @override
  State<EditEventSheet> createState() => _EditEventSheetState();
}

class _EditEventSheetState extends State<EditEventSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;
  late final TextEditingController _locationController;
  late final TextEditingController _locationUrlController;
  late final TextEditingController _totalSessionsController;

  // Link controllers
  late final TextEditingController _registrationLinkController;
  late final TextEditingController _responseSpreadsheetUrlController;
  late final TextEditingController _eventWhatsappLinkController;

  // Location Type
  late String _locationType;

  // Date & Time states
  DateTime? _eventDate;
  TimeOfDay? _timeFrom;
  TimeOfDay? _timeTo;

  // Registration Period states
  DateTime? _regStartDate;
  TimeOfDay? _regStartTime;
  DateTime? _regEndDate;
  TimeOfDay? _regEndTime;

  // Event Manager state — email only
  String? _eventManagerEmail;

  bool _isSubmitting = false;
  String? _errorMessage;

  final DateFormat _dateFormatter = DateFormat('yyyy-MM-dd');

  @override
  void initState() {
    super.initState();
    final event = widget.event;

    _titleController = TextEditingController(text: event.title);
    _contentController = TextEditingController(text: event.content);
    _locationController = TextEditingController(text: event.location ?? '');
    _locationUrlController = TextEditingController(text: event.locationUrl ?? '');
    _locationType = event.locationType ?? 'In-person';
    _totalSessionsController = TextEditingController(text: event.totalSessions.toString());

    _registrationLinkController = TextEditingController(text: event.registrationLink ?? '');
    _responseSpreadsheetUrlController = TextEditingController(text: event.responseSpreadsheetUrl ?? '');
    _eventWhatsappLinkController = TextEditingController(text: event.eventWhatsappLink ?? '');

    _eventDate = event.date;
    _timeFrom = _parseTimeString(event.timeFrom);
    _timeTo = _parseTimeString(event.timeTo);

    if (event.registrationStart != null && event.registrationStart!.isNotEmpty) {
      _regStartDate = DateTime.tryParse(event.registrationStart!);
    }
    _regStartTime = _parseTimeString(event.registrationStartTime);

    if (event.registrationEnd != null && event.registrationEnd!.isNotEmpty) {
      _regEndDate = DateTime.tryParse(event.registrationEnd!);
    }
    _regEndTime = _parseTimeString(event.registrationEndTime);

    _eventManagerEmail = event.eventManagerEmail;
  }

  TimeOfDay? _parseTimeString(String? timeStr) {
    if (timeStr == null || timeStr.trim().isEmpty) return null;
    final cleaned = timeStr.trim().toUpperCase();
    final match = RegExp(r'^(\d{1,2}):(\d{2})\s*(AM|PM)?$').firstMatch(cleaned);
    if (match != null) {
      var hour = int.tryParse(match.group(1)!) ?? 0;
      final minute = int.tryParse(match.group(2)!) ?? 0;
      final ampm = match.group(3);
      if (ampm == 'PM' && hour < 12) hour += 12;
      if (ampm == 'AM' && hour == 12) hour = 0;
      return TimeOfDay(hour: hour, minute: minute);
    }
    return null;
  }

  String _formatTimeOfDay(TimeOfDay? time) {
    if (time == null) return '';
    final now = DateTime.now();
    final dt = DateTime(now.year, now.month, now.day, time.hour, time.minute);
    return DateFormat('h:mm a').format(dt);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    _locationController.dispose();
    _locationUrlController.dispose();
    _totalSessionsController.dispose();
    _registrationLinkController.dispose();
    _responseSpreadsheetUrlController.dispose();
    _eventWhatsappLinkController.dispose();
    super.dispose();
  }

  Future<void> _selectDate({
    required DateTime? initial,
    required void Function(DateTime selected) onSelected,
  }) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: initial ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() => onSelected(picked));
    }
  }

  Future<void> _selectTime({
    required TimeOfDay? initial,
    required void Function(TimeOfDay selected) onSelected,
  }) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: initial ?? TimeOfDay.now(),
    );
    if (picked != null) {
      setState(() => onSelected(picked));
    }
  }

  int? _toMinutesFromTimeOfDay(TimeOfDay? tod) {
    if (tod == null) return null;
    return tod.hour * 60 + tod.minute;
  }

  int? _toMinutesFromString(String? timeStr) {
    if (timeStr == null || timeStr.trim().isEmpty) return null;
    final cleaned = timeStr.trim().toUpperCase();
    final match = RegExp(r'^(\d{1,2}):(\d{2})\s*(AM|PM)?$').firstMatch(cleaned);
    if (match == null) return null;
    var hour = int.tryParse(match.group(1)!) ?? 0;
    final minute = int.tryParse(match.group(2)!) ?? 0;
    final ampm = match.group(3);
    if (ampm == 'PM' && hour < 12) hour += 12;
    if (ampm == 'AM' && hour == 12) hour = 0;
    return hour * 60 + minute;
  }

  List<PostItem> _findClashingEvents() {
    if (_eventDate == null) return [];
    return widget.appState.posts.where((p) {
      if (!p.isEvent || !p.isPublished) return false;
      if (p.id == widget.event.id) return false;
      if (p.clubId == widget.event.clubId) return false;
      if (p.date == null) return false;
      return p.date!.year == _eventDate!.year &&
          p.date!.month == _eventDate!.month &&
          p.date!.day == _eventDate!.day;
    }).toList();
  }

  bool _isTimeClash(PostItem otherEvent) {
    final myStart = _toMinutesFromTimeOfDay(_timeFrom) ?? 9 * 60;
    final myEnd = _toMinutesFromTimeOfDay(_timeTo) ?? 17 * 60;

    final otherStart = _toMinutesFromString(otherEvent.timeFrom ?? otherEvent.time);
    final otherEnd = _toMinutesFromString(otherEvent.timeTo);

    if (otherStart == null) return true;

    final effOtherEnd = otherEnd ?? (otherStart + 120);
    final startOverlap = math.max(myStart, otherStart);
    final endOverlap = math.min(myEnd, effOtherEnd);
    return startOverlap < endOverlap;
  }

  bool _isVenueClash(PostItem otherEvent) {
    final myLoc = _locationController.text.trim().toLowerCase();
    final otherLoc = (otherEvent.location ?? '').trim().toLowerCase();
    if (myLoc.isEmpty || otherLoc.isEmpty) return false;
    return myLoc == otherLoc || myLoc.contains(otherLoc) || otherLoc.contains(myLoc);
  }

  Future<void> _submit() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _errorMessage = 'Event Title is required.');
      return;
    }

    final overlaps = _findClashingEvents().where(_isTimeClash).toList();
    if (overlaps.isNotEmpty) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.warning_amber_rounded, color: Color(0xFFD97706), size: 22),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text('Event Clash Warning', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RichText(
                text: TextSpan(
                  style: TextStyle(
                    fontSize: 14,
                    color: Theme.of(ctx).textTheme.bodyMedium?.color,
                    height: 1.4,
                  ),
                  children: [
                    const TextSpan(text: 'Another event is already scheduled at an overlapping time on this date:\n\n'),
                    TextSpan(
                      text: '• ${overlaps.first.clubName}: "${overlaps.first.title}"\n',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    TextSpan(
                      text: '  Time: ${(overlaps.first.timeFrom != null && overlaps.first.timeFrom!.isNotEmpty) ? (overlaps.first.timeTo != null ? "${overlaps.first.timeTo}" : overlaps.first.timeFrom!) : (overlaps.first.time ?? "All Day")}',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Holding events at the same time may divide student attendance. Would you like to adjust your slot or proceed anyway?',
                style: TextStyle(fontSize: 12, color: Colors.grey, height: 1.3),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Change Date/Time'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFFD97706)),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Proceed Anyway'),
            ),
          ],
        ),
      );
      if (proceed != true) return;
    }

    final totalSessions = int.tryParse(_totalSessionsController.text.trim()) ?? 1;

    setState(() {
      _errorMessage = null;
      _isSubmitting = true;
    });

    final updates = <String, dynamic>{
      'title': title,
      'content': _contentController.text.trim(),
      'location': _locationController.text.trim(),
      'locationType': _locationType,
      'locationUrl': _locationUrlController.text.trim(),
      'totalSessions': totalSessions,
      'registrationLink': _registrationLinkController.text.trim(),
      'responseSpreadsheetUrl': _responseSpreadsheetUrlController.text.trim(),
      'eventWhatsappLink': _eventWhatsappLinkController.text.trim(),
      'eventManagerEmail': _eventManagerEmail ?? '',
    };

    if (_eventDate != null) {
      updates['date'] = _dateFormatter.format(_eventDate!);
    }
    if (_timeFrom != null) {
      updates['timeFrom'] = _formatTimeOfDay(_timeFrom);
    }
    if (_timeTo != null) {
      updates['timeTo'] = _formatTimeOfDay(_timeTo);
    }

    if (_regStartDate != null) {
      updates['registrationStart'] = _dateFormatter.format(_regStartDate!);
    }
    if (_regStartTime != null) {
      updates['registrationStartTime'] = _formatTimeOfDay(_regStartTime);
    }

    if (_regEndDate != null) {
      updates['registrationEnd'] = _dateFormatter.format(_regEndDate!);
    }
    if (_regEndTime != null) {
      updates['registrationEndTime'] = _formatTimeOfDay(_regEndTime);
    }

    try {
      await widget.appState.updatePost(widget.event.id, updates);
      if (widget.onSuccess != null) {
        widget.onSuccess!();
      }
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Event details updated successfully!'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Failed to update event: $e';
          _isSubmitting = false;
        });
      }
    }
  }

  Widget _buildClashWarningBanner(bool isDark) {
    if (_eventDate == null) return const SizedBox.shrink();
    final clashes = _findClashingEvents();
    if (clashes.isEmpty) return const SizedBox.shrink();

    final hasDirectTimeOverlap = clashes.any(_isTimeClash);
    final themeAmber = isDark ? const Color(0xFFF59E0B) : const Color(0xFFD97706);
    final bgTint = isDark ? const Color(0xFF231808) : const Color(0xFFFFFBEB);
    final borderTint = isDark ? const Color(0xFF78350F) : const Color(0xFFFDE68A);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgTint,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderTint, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: themeAmber.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  hasDirectTimeOverlap ? Icons.warning_rounded : Icons.info_outline_rounded,
                  color: themeAmber,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  hasDirectTimeOverlap ? 'Scheduling Conflict Detected' : 'Other Events on This Date',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: themeAmber,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: themeAmber.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${clashes.length} ${clashes.length == 1 ? "Event" : "Events"}',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: themeAmber,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            hasDirectTimeOverlap
                ? 'Another club has scheduled an event at an overlapping time. Holding simultaneous events may split student attendance:'
                : 'Another club is hosting an event on this date. Review the timing below to coordinate smoothly:',
            style: TextStyle(
              fontSize: 12,
              color: isDark ? const Color(0xFFE2E8F0) : const Color(0xFF475569),
              height: 1.35,
            ),
          ),
          const SizedBox(height: 10),
          ...clashes.map((c) {
            final isOverlap = _isTimeClash(c);
            final isVenueMatch = _isVenueClash(c);
            final otherTimeStr = (c.timeFrom != null && c.timeFrom!.isNotEmpty)
                ? (c.timeTo != null && c.timeTo!.isNotEmpty ? '${c.timeFrom} - ${c.timeTo}' : c.timeFrom!)
                : (c.time ?? 'All Day');

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1B1408) : Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isOverlap
                      ? (isDark ? Colors.red.shade800 : Colors.red.shade300)
                      : (isDark ? Colors.amber.shade900 : Colors.amber.shade200),
                  width: isOverlap ? 1.2 : 0.8,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2, right: 8),
                    child: Icon(
                      isOverlap ? Icons.access_time_filled_rounded : Icons.calendar_today_rounded,
                      size: 15,
                      color: isOverlap ? Colors.red : themeAmber,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                c.clubName,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? Colors.white70 : const Color(0xFF1E293B),
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (isOverlap) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                decoration: BoxDecoration(
                                  color: Colors.red.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  'Time Clash',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.red,
                                  ),
                                ),
                              ),
                            ],
                            if (isVenueMatch) ...[
                              const SizedBox(width: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                decoration: BoxDecoration(
                                  color: Colors.purple.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  'Same Venue',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.purple,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          c.title,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            Icon(Icons.schedule_rounded, size: 11, color: isDark ? Colors.grey : Colors.blueGrey),
                            const SizedBox(width: 4),
                            Text(otherTimeStr, style: TextStyle(fontSize: 11, color: isDark ? Colors.grey : Colors.blueGrey)),
                            if (c.location != null && c.location!.trim().isNotEmpty) ...[
                              const SizedBox(width: 10),
                              Icon(Icons.place_outlined, size: 11, color: isDark ? Colors.grey : Colors.blueGrey),
                              const SizedBox(width: 3),
                              Expanded(
                                child: Text(
                                  c.location!.trim(),
                                  style: TextStyle(fontSize: 11, color: isDark ? Colors.grey : Colors.blueGrey),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon, Color titleColor) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppTheme.accent(context)),
          const SizedBox(width: 8),
          Text(
            title,
            style: TextStyle(
              color: titleColor,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    final mq = MediaQuery.of(context);
    final titleColor = AppTheme.textColor(context);
    final subtitleColor = isDark ? AppTheme.darkMuted : AppTheme.mutedColor(context);
    final cardBg = isDark ? AppTheme.darkSurface : Colors.white;

    return Container(
      height: mq.size.height * 0.9,
      padding: EdgeInsets.only(bottom: mq.viewInsets.bottom),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkBackground : const Color(0xFFF6F8FB),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          // Header & Close Button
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
                              'Edit Event Details',
                              style: TextStyle(
                                color: titleColor,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              widget.event.title,
                              style: TextStyle(color: subtitleColor, fontSize: 13, fontWeight: FontWeight.w500),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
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

          // Scrollable Form Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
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
                      // 1. Basic Info
                      _buildSectionHeader('General Info', Icons.info_outline, titleColor),
                      TextFormField(
                        controller: _titleController,
                        style: TextStyle(color: titleColor),
                        decoration: const InputDecoration(
                          labelText: 'Event Title',
                          prefixIcon: Icon(Icons.event_outlined),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _contentController,
                        maxLines: 4,
                        style: TextStyle(color: titleColor),
                        decoration: const InputDecoration(
                          labelText: 'Description',
                          alignLabelWithHint: true,
                          prefixIcon: Padding(
                            padding: EdgeInsets.only(bottom: 50),
                            child: Icon(Icons.description_outlined),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _totalSessionsController,
                        keyboardType: TextInputType.number,
                        style: TextStyle(color: titleColor),
                        decoration: const InputDecoration(
                          labelText: 'Total Sessions Count',
                          hintText: 'e.g. 1, 2, 3...',
                          prefixIcon: Icon(Icons.format_list_numbered_rounded),
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Event Manager Assignment Field
                      Builder(
                        builder: (context) {
                          final sess = widget.appState.session;
                          final canReassignManager = sess != null && (
                            sess.role == 'admin' ||
                            sess.roles.contains('admin') ||
                            sess.isTYOfficerOf(widget.event.clubId)
                          );

                          return InkWell(
                            onTap: canReassignManager
                                ? () {
                                    showModalBottomSheet(
                                      context: context,
                                      isScrollControlled: true,
                                      backgroundColor: Colors.transparent,
                                      builder: (_) => MemberSearchPickerSheet(
                                        clubId: widget.event.clubId,
                                        appState: widget.appState,
                                        selectedMemberEmail: _eventManagerEmail,
                                        onMemberSelected: (m) {
                                          setState(() {
                                            _eventManagerEmail = m != null
                                                ? (m['email'] ?? m['userEmail'])?.toString()
                                                : null;
                                          });
                                        },
                                      ),
                                    );
                                  }
                                : () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Only Club President & Secretary can reassign the Event Manager.'),
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
                                  },
                            child: InputDecorator(
                              decoration: InputDecoration(
                                labelText: 'Assigned Event Manager',
                                prefixIcon: const Icon(Icons.person_pin_rounded),
                                helperText: canReassignManager ? null : 'Assigned by club board',
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      _eventManagerEmail != null && _eventManagerEmail!.isNotEmpty
                                          ? _eventManagerEmail!
                                          : (canReassignManager ? 'Tap to search & assign a member' : 'None assigned'),
                                      style: TextStyle(
                                        color: _eventManagerEmail != null ? titleColor : subtitleColor,
                                        fontWeight: _eventManagerEmail != null ? FontWeight.w600 : FontWeight.normal,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Icon(
                                    canReassignManager ? Icons.search_rounded : Icons.lock_outline_rounded,
                                    size: 18,
                                    color: subtitleColor,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),

                      // 2. Date & Time
                      _buildSectionHeader('Event Date & Time', Icons.calendar_month_outlined, titleColor),
                      InkWell(
                        onTap: () => _selectDate(
                          initial: _eventDate,
                          onSelected: (d) => _eventDate = d,
                        ),
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Event Date',
                            prefixIcon: Icon(Icons.calendar_today_rounded),
                          ),
                          child: Text(
                            _eventDate != null ? _dateFormatter.format(_eventDate!) : 'Select Date',
                            style: TextStyle(color: _eventDate != null ? titleColor : subtitleColor),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () => _selectTime(
                                initial: _timeFrom,
                                onSelected: (t) => _timeFrom = t,
                              ),
                              child: InputDecorator(
                                decoration: const InputDecoration(
                                  labelText: 'Time From',
                                  prefixIcon: Icon(Icons.access_time_rounded),
                                ),
                                child: Text(
                                  _timeFrom != null ? _formatTimeOfDay(_timeFrom) : 'Select Time',
                                  style: TextStyle(color: _timeFrom != null ? titleColor : subtitleColor),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: InkWell(
                              onTap: () => _selectTime(
                                initial: _timeTo,
                                onSelected: (t) => _timeTo = t,
                              ),
                              child: InputDecorator(
                                decoration: const InputDecoration(
                                  labelText: 'Time To',
                                  prefixIcon: Icon(Icons.access_time_filled_rounded),
                                ),
                                child: Text(
                                  _timeTo != null ? _formatTimeOfDay(_timeTo) : 'Select Time',
                                  style: TextStyle(color: _timeTo != null ? titleColor : subtitleColor),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      _buildClashWarningBanner(isDark),

                      // 3. Registration Window
                      _buildSectionHeader('Registration Window', Icons.how_to_reg_outlined, titleColor),
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () => _selectDate(
                                initial: _regStartDate,
                                onSelected: (d) => _regStartDate = d,
                              ),
                              child: InputDecorator(
                                decoration: const InputDecoration(
                                  labelText: 'Start Date',
                                  prefixIcon: Icon(Icons.date_range),
                                ),
                                child: Text(
                                  _regStartDate != null ? _dateFormatter.format(_regStartDate!) : 'Not Set',
                                  style: TextStyle(color: _regStartDate != null ? titleColor : subtitleColor, fontSize: 13),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: InkWell(
                              onTap: () => _selectTime(
                                initial: _regStartTime,
                                onSelected: (t) => _regStartTime = t,
                              ),
                              child: InputDecorator(
                                decoration: const InputDecoration(
                                  labelText: 'Start Time',
                                  prefixIcon: Icon(Icons.schedule),
                                ),
                                child: Text(
                                  _regStartTime != null ? _formatTimeOfDay(_regStartTime) : 'Not Set',
                                  style: TextStyle(color: _regStartTime != null ? titleColor : subtitleColor, fontSize: 13),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () => _selectDate(
                                initial: _regEndDate,
                                onSelected: (d) => _regEndDate = d,
                              ),
                              child: InputDecorator(
                                decoration: const InputDecoration(
                                  labelText: 'End Date',
                                  prefixIcon: Icon(Icons.date_range_outlined),
                                ),
                                child: Text(
                                  _regEndDate != null ? _dateFormatter.format(_regEndDate!) : 'Not Set',
                                  style: TextStyle(color: _regEndDate != null ? titleColor : subtitleColor, fontSize: 13),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: InkWell(
                              onTap: () => _selectTime(
                                initial: _regEndTime,
                                onSelected: (t) => _regEndTime = t,
                              ),
                              child: InputDecorator(
                                decoration: const InputDecoration(
                                  labelText: 'End Time',
                                  prefixIcon: Icon(Icons.schedule_outlined),
                                ),
                                child: Text(
                                  _regEndTime != null ? _formatTimeOfDay(_regEndTime) : 'Not Set',
                                  style: TextStyle(color: _regEndTime != null ? titleColor : subtitleColor, fontSize: 13),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      // 4. Location Details
                      _buildSectionHeader('Location Details', Icons.location_on_outlined, titleColor),
                      DropdownButtonFormField<String>(
                        initialValue: _locationType,
                        dropdownColor: cardBg,
                        style: TextStyle(color: titleColor),
                        decoration: const InputDecoration(
                          labelText: 'Location Type',
                          prefixIcon: Icon(Icons.place_outlined),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'In-person', child: Text('In-person')),
                          DropdownMenuItem(value: 'Online', child: Text('Online')),
                          DropdownMenuItem(value: 'Hybrid', child: Text('Hybrid')),
                        ],
                        onChanged: (val) {
                          if (val != null) setState(() => _locationType = val);
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _locationController,
                        style: TextStyle(color: titleColor),
                        decoration: const InputDecoration(
                          labelText: 'Venue / Location Name',
                          hintText: 'e.g. Main Auditorium, Lab 3',
                          prefixIcon: Icon(Icons.location_city_outlined),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _locationUrlController,
                        style: TextStyle(color: titleColor),
                        decoration: const InputDecoration(
                          labelText: 'Location / Meeting Link',
                          hintText: 'e.g. Google Maps or Meet link',
                          prefixIcon: Icon(Icons.map_outlined),
                        ),
                      ),

                      // 5. Links & Spreadsheets
                      _buildSectionHeader('Event Links & Resources', Icons.link_rounded, titleColor),
                      TextFormField(
                        controller: _registrationLinkController,
                        style: TextStyle(color: titleColor),
                        decoration: const InputDecoration(
                          labelText: 'Registration Form Link',
                          hintText: 'https://forms.google.com/...',
                          prefixIcon: Icon(Icons.app_registration_rounded),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _responseSpreadsheetUrlController,
                        style: TextStyle(color: titleColor),
                        decoration: const InputDecoration(
                          labelText: 'Response Spreadsheet URL',
                          hintText: 'https://docs.google.com/spreadsheets/...',
                          prefixIcon: Icon(Icons.table_chart_outlined),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _eventWhatsappLinkController,
                        style: TextStyle(color: titleColor),
                        decoration: const InputDecoration(
                          labelText: 'WhatsApp Group Link',
                          hintText: 'https://chat.whatsapp.com/...',
                          prefixIcon: Icon(Icons.chat_bubble_outline_rounded),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          if (_errorMessage != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Container(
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
            ),

          // Footer Action Buttons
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
                        : const Text('Save Changes'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
