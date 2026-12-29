import 'package:club_connect_flutter/src/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import '../services/cloudinary_service.dart';
import '../services/file_download_service.dart';
import '../models/post_item.dart';
import '../state/app_state.dart';
import '../widgets/glass_card.dart';
import '../widgets/edit_event_sheet.dart';
import '../widgets/create_notification_sheet.dart';
import 'event_participants_screen.dart';

class PostDetailScreen extends StatefulWidget {
  const PostDetailScreen({
    super.key,
    required this.appState,
    required this.initialPost,
  });

  final AppState appState;
  final PostItem initialPost;

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  bool _submitting = false;
  String? _message;
  late final Future<PostItem> _postFuture;
  bool _isInterested = false;

  @override
  void initState() {
    super.initState();
    _postFuture = widget.appState.fetchPost(widget.initialPost.id);
    _checkInterestStatus();
  }

  void _checkInterestStatus() async {
    final session = widget.appState.session;
    if (session == null) return;
    try {
      final interested = await widget.appState.checkInterest(widget.initialPost.id);
      if (mounted) {
        setState(() {
          _isInterested = interested;
        });
      }
    } catch (e) {
      debugPrint('Error checking interest status: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.initialPost.type == 'event' ? 'Event Detail' : 'Announcement',
        ),
        actions: [
          if (widget.initialPost.isEvent && widget.appState.session != null)
            Builder(
              builder: (context) {
                final sess = widget.appState.session!;
                final clubMatch = widget.appState.clubs.where((c) => c.id == widget.initialPost.clubId).toList();
                final club = clubMatch.isNotEmpty ? clubMatch.first : null;
                final isOfficer = sess.canManageEventsOf(widget.initialPost.clubId, club: club, event: widget.initialPost);
                final isAdmin = sess.role == 'admin' || sess.roles.contains('admin');
                if (isOfficer || isAdmin) {
                  return IconButton(
                    icon: const Icon(Icons.edit_outlined),
                    tooltip: 'Edit Event Details',
                    onPressed: () {
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (_) => EditEventSheet(
                          event: widget.initialPost,
                          appState: widget.appState,
                          onSuccess: () {
                            if (mounted) setState(() {});
                          },
                        ),
                      );
                    },
                  );
                }
                return const SizedBox.shrink();
              },
            ),
        ],
      ),
      body: FutureBuilder<PostItem>(
        future: _postFuture,
        initialData: widget.initialPost,
        builder: (context, snapshot) {
          final post = snapshot.data ?? widget.initialPost;
          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (post.coverAsset != null &&
                          post.coverAsset!.isNotEmpty)
                        GestureDetector(
                          onTap: () => _showFullScreenImage(context, post.coverAsset!),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(28),
                            child: post.coverAsset!.startsWith('http')
                                ? Image.network(
                                    CloudinaryService.optimizeUrl(post.coverAsset!, maxWidth: 1000),
                                    width: double.infinity,
                                    height: 240,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => Image.asset(
                                      'assets/images/club-default.jpg',
                                      width: double.infinity,
                                      height: 240,
                                      fit: BoxFit.cover,
                                    ),
                                  )
                                : Image.asset(
                                    post.coverAsset!.startsWith('/')
                                        ? 'assets/images${post.coverAsset!}'
                                        : post.coverAsset!,
                                    width: double.infinity,
                                    height: 240,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => Image.asset(
                                      'assets/images/club-default.jpg',
                                      width: double.infinity,
                                      height: 240,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                          ),
                        ),
                      const SizedBox(height: 18),
                      GlassCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              post.title,
                              style: Theme.of(context).textTheme.displaySmall,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'by ${post.clubName}',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 16),
                             MarkdownBody(
                               data: post.content,
                               styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
                                 p: Theme.of(context).textTheme.bodyLarge,
                                 listBullet: Theme.of(context).textTheme.bodyLarge,
                               ),
                               onTapLink: (text, href, title) async {
                                 if (href != null) {
                                   final uri = Uri.parse(href);
                                   if (await canLaunchUrl(uri)) {
                                     launchUrl(uri, mode: LaunchMode.externalApplication);
                                   }
                                 }
                               },
                             ),
                             if (post.descriptionImages.isNotEmpty) ...[
                               const SizedBox(height: 16),
                               Text(
                                 'Description Media',
                                 style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                               ),
                               const SizedBox(height: 8),
                               SizedBox(
                                 height: 130,
                                 child: ListView.builder(
                                   scrollDirection: Axis.horizontal,
                                   itemCount: post.descriptionImages.length,
                                   itemBuilder: (context, index) {
                                     final imgUrl = post.descriptionImages[index];
                                     return Padding(
                                       padding: const EdgeInsets.only(right: 10),
                                       child: GestureDetector(
                                         onTap: () => _showFullScreenImage(context, imgUrl),
                                         child: ClipRRect(
                                           borderRadius: BorderRadius.circular(12),
                                           child: Image.network(
                                             CloudinaryService.optimizeUrl(imgUrl, maxWidth: 500),
                                             width: 170,
                                             height: 130,
                                             fit: BoxFit.cover,
                                             errorBuilder: (_, _, _) => Container(
                                               width: 170,
                                               height: 130,
                                               color: Colors.grey.shade300,
                                               child: const Icon(Icons.broken_image, color: Colors.grey),
                                             ),
                                           ),
                                         ),
                                       ),
                                     );
                                   },
                                 ),
                               ),
                             ],
                            if (post.date != null) ...[
                              const SizedBox(height: 20),
                              _MetaRow(
                                icon: Icons.calendar_month_rounded,
                                label:
                                    '${post.date!.day}/${post.date!.month}/${post.date!.year}',
                              ),
                            ],
                            Builder(
                              builder: (context) {
                                final formattedTime = (post.timeFrom != null && post.timeFrom!.isNotEmpty)
                                    ? (post.timeTo != null && post.timeTo!.isNotEmpty ? '${post.timeFrom} - ${post.timeTo}' : post.timeFrom!)
                                    : post.time;
                                if (formattedTime == null || formattedTime.isEmpty) return const SizedBox.shrink();
                                return Column(
                                  children: [
                                    const SizedBox(height: 10),
                                    _MetaRow(
                                      icon: Icons.schedule_rounded,
                                      label: formattedTime,
                                    ),
                                  ],
                                );
                              },
                            ),
                            if (post.location != null) ...[
                              const SizedBox(height: 10),
                              _MetaRow(
                                icon: Icons.place_outlined,
                                label: post.location!,
                              ),
                            ],
                            // ── Event Manager Card ────────────────────────
                            if (post.isEvent &&
                                post.eventManagerEmail != null &&
                                post.eventManagerEmail!.isNotEmpty) ...[
                              const SizedBox(height: 14),
                              Builder(
                                builder: (context) {
                                  final isDark = Theme.of(context).brightness == Brightness.dark;
                                  return Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? const Color(0xFF1E1E24)
                                          : const Color(0xFFFFF7ED),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: isDark
                                            ? const Color(0xFFFF6B35).withValues(alpha: 0.30)
                                            : const Color(0xFFFFD8B4),
                                        width: 1,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 38,
                                          height: 38,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFFF6B35).withValues(alpha: 0.15),
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          alignment: Alignment.center,
                                          child: const Icon(
                                            Icons.shield_rounded,
                                            size: 20,
                                            color: Color(0xFFFF6B35),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Text(
                                                'EVENT MANAGER',
                                                style: TextStyle(
                                                  color: Color(0xFFFF6B35),
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w800,
                                                  letterSpacing: 0.6,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                post.eventManagerEmail!,
                                                style: TextStyle(
                                                  color: isDark ? Colors.white : const Color(0xFF1F2937),
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        InkWell(
                                          onTap: () {
                                            Clipboard.setData(ClipboardData(text: post.eventManagerEmail!));
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(
                                                content: Text('Copied ${post.eventManagerEmail!}'),
                                                behavior: SnackBarBehavior.floating,
                                                duration: const Duration(seconds: 2),
                                              ),
                                            );
                                          },
                                          borderRadius: BorderRadius.circular(8),
                                          child: Padding(
                                            padding: const EdgeInsets.all(6),
                                            child: Icon(
                                              Icons.copy_rounded,
                                              size: 16,
                                              color: isDark ? Colors.white54 : const Color(0xFF9CA3AF),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ],

                            // ── Internal Club Info (Submitted by & Approved by) ──
                            // Only visible inside the club (members, officers, advisors, admins), hidden from public.
                            if (widget.appState.session != null) ...[
                              Builder(
                                builder: (ctx) {
                                  final isDark = Theme.of(ctx).brightness == Brightness.dark;
                                  final sess = widget.appState.session!;
                                  final clubMatch = widget.appState.clubs.where((c) => c.id == post.clubId).toList();
                                  final club = clubMatch.isNotEmpty ? clubMatch.first : null;
                                  final isClubAffiliate = sess.role == 'admin' ||
                                      sess.roles.contains('admin') ||
                                      sess.role == 'advisor' ||
                                      sess.role == 'teacher' ||
                                      sess.roles.contains('advisor') ||
                                      sess.roles.contains('teacher') ||
                                      sess.isClubOfficerOf(post.clubId, club: club) ||
                                      sess.isClubMemberOf(post.clubId) ||
                                      sess.canManageEventsOf(post.clubId, club: club, event: post);

                                  if (!isClubAffiliate) return const SizedBox.shrink();

                                  return Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      // ── Submitted by (Author) Badge ─────────────
                                      if (post.authorName != null && post.authorName!.isNotEmpty) ...[
                                        const SizedBox(height: 10),
                                        Container(
                                          width: double.infinity,
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                          decoration: BoxDecoration(
                                            color: isDark
                                                ? Colors.white.withValues(alpha: 0.05)
                                                : const Color(0xFFF1F5F9),
                                            borderRadius: BorderRadius.circular(12),
                                            border: Border.all(
                                              color: isDark
                                                  ? Colors.white.withValues(alpha: 0.10)
                                                  : const Color(0xFFE2E8F0),
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              const Icon(
                                                Icons.person_outline_rounded,
                                                size: 16,
                                                color: Colors.blueGrey,
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  'Submitted by: ${post.authorName!}',
                                                  style: TextStyle(
                                                    color: AppTheme.textColor(ctx),
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],

                                      // ── Approved by Badge ───────────────────────
                                      if (post.approvedByName != null && post.approvedByName!.isNotEmpty) ...[
                                        const SizedBox(height: 10),
                                        Container(
                                          width: double.infinity,
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                          decoration: BoxDecoration(
                                            color: isDark
                                                ? const Color(0xFF2E7D32).withValues(alpha: 0.12)
                                                : const Color(0xFFF0FDF4),
                                            borderRadius: BorderRadius.circular(12),
                                            border: Border.all(
                                              color: isDark
                                                  ? const Color(0xFF2E7D32).withValues(alpha: 0.30)
                                                  : const Color(0xFFBBF7D0),
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              const Icon(
                                                Icons.verified_rounded,
                                                size: 16,
                                                color: Color(0xFF2E7D32),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  'Approved by: ${post.approvedByName!}',
                                                  style: TextStyle(
                                                    color: isDark ? const Color(0xFF86EFAC) : const Color(0xFF166534),
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ],
                                  );
                                },
                              ),
                            ],
                             if (post.isEvent) ...[
                              _buildReportSection(post),
                              const SizedBox(height: 18),
                              _buildEventActionButton(post),
                              if (widget.appState.session != null) ...[
                                Builder(
                                  builder: (ctx) {
                                    final sess = widget.appState.session!;
                                    final clubMatch = widget.appState.clubs.where((c) => c.id == post.clubId).toList();
                                    final club = clubMatch.isNotEmpty ? clubMatch.first : null;
                                    final isOfficer = sess.canManageEventsOf(post.clubId, club: club, event: post);
                                    final isSupervisor = sess.role == 'advisor' ||
                                        sess.role == 'teacher' ||
                                        sess.role == 'admin' ||
                                        sess.roles.contains('advisor') ||
                                        sess.roles.contains('teacher');
                                    // Is this user the assigned event manager?
                                    final isEventManager = post.eventManagerEmail != null &&
                                        post.eventManagerEmail!.trim().isNotEmpty &&
                                        sess.email.trim().toLowerCase() ==
                                            post.eventManagerEmail!.trim().toLowerCase();

                                    final canManage = isOfficer || isSupervisor || isEventManager;
                                    final canAnnounce = isEventManager || canManage;

                                    if (!canManage && !canAnnounce) {
                                      return const SizedBox.shrink();
                                    }

                                    return Column(
                                      crossAxisAlignment: CrossAxisAlignment.stretch,
                                      children: [
                                        if (canManage)
                                          Padding(
                                            padding: const EdgeInsets.only(top: 12.0),
                                            child: OutlinedButton.icon(
                                              icon: const Icon(Icons.people_outline_rounded),
                                              label: const Text('Manage Attendance & Certificates'),
                                              onPressed: () {
                                                Navigator.of(context).push(
                                                  MaterialPageRoute(
                                                    builder: (_) => EventParticipantsScreen(
                                                      appState: widget.appState,
                                                      event: post,
                                                    ),
                                                  ),
                                                );
                                              },
                                            ),
                                          ),
                                        if (canAnnounce)
                                          Padding(
                                            padding: const EdgeInsets.only(top: 10.0),
                                            child: FilledButton.icon(
                                              icon: const Icon(Icons.campaign_rounded),
                                              label: const Text('Send Event Announcement'),
                                              style: FilledButton.styleFrom(
                                                backgroundColor: const Color(0xFFFF6B35),
                                              ),
                                              onPressed: () {
                                                showModalBottomSheet(
                                                  context: context,
                                                  isScrollControlled: true,
                                                  backgroundColor: Colors.transparent,
                                                  builder: (_) => CreateNotificationSheet(
                                                    appState: widget.appState,
                                                    initialType: 'event',
                                                    clubId: post.clubId,
                                                    onSuccess: (msg) {
                                                      ScaffoldMessenger.of(context).showSnackBar(
                                                        SnackBar(
                                                          content: Text(msg),
                                                          behavior: SnackBarBehavior.floating,
                                                          backgroundColor: Colors.green.shade700,
                                                        ),
                                                      );
                                                    },
                                                  ),
                                                );
                                              },
                                            ),
                                          ),
                                      ],
                                    );
                                  },
                                ),
                              ],
                            ],
                            if (_message != null) ...[
                              const SizedBox(height: 12),
                              Text(_message!),
                            ],
                          ],
                        ),
                      ),
                      if (post.attachments.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        Text(
                          'Attachments',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (post.attachments.isNotEmpty)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                  sliver: SliverGrid(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                      childAspectRatio: 1.1,
                    ),
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final src = post.attachments[index];
                      return GestureDetector(
                        onTap: () => _showFullScreenImage(context, src),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(22),
                          child: src.startsWith('http')
                              ? Image.network(
                                  CloudinaryService.optimizeUrl(src, maxWidth: 800),
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Image.asset(
                                    'assets/images/club-default.jpg',
                                    fit: BoxFit.cover,
                                  ),
                                )
                              : Image.asset(
                                  src.startsWith('/') ? 'assets/images$src' : src,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Image.asset(
                                    'assets/images/club-default.jpg',
                                    fit: BoxFit.cover,
                                  ),
                                ),
                        ),
                      );
                    }, childCount: post.attachments.length),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  /// Builds the appropriate action button based on event state and user login:
  /// - Event ended → disabled "Event Ended"
  /// - Before registration & logged in → "I'm Interested" / "You're Interested ✓"
  /// - Registration open & has link → "Register Now →" (opens external link)
  /// - Registration open & no link → nothing
  /// - After registration → nothing
  /// - No registration dates & logged in & event upcoming → "I'm Interested"
  Widget _buildEventActionButton(PostItem post) {
    final isLoggedIn = widget.appState.session != null;

    // Draft Event State
    if (post.isDraft) {
      final sess = widget.appState.session;
      final clubMatch = widget.appState.clubs.where((c) => c.id == post.clubId).toList();
      final club = clubMatch.isNotEmpty ? clubMatch.first : null;
      final isTY = sess != null && sess.isTYOfficerOf(post.clubId, club: club);

      if (isTY) {
        return SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF2E7D32),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            icon: const Icon(Icons.check_circle_outline),
            label: const Text('Approve & Publish Event', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            onPressed: () async {
              try {
                await widget.appState.approvePost(post.id);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Event approved & published!'), backgroundColor: Color(0xFF2E7D32)),
                  );
                  setState(() {});
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Failed to approve: $e'), backgroundColor: Colors.red),
                  );
                }
              }
            },
          ),
        );
      }

      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
        decoration: BoxDecoration(
          color: Colors.amber.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.amber.shade700),
        ),
        child: const Text(
          'Draft Event — Pending President & Secretary Approval',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 13),
        ),
      );
    }

    // Event has ended
    if (!post.isUpcoming) {
      return SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: null,
          child: const Text('Event Ended'),
        ),
      );
    }

    // If registration dates are configured, use the timeline logic
    if (post.hasRegistrationDates) {
      // Before registration starts
      if (post.isBeforeRegistration) {
        if (!isLoggedIn) {
          return const SizedBox.shrink(); // Not logged in, no "I'm Interested"
        }
        return _buildInterestedButton(post);
      }

      // Registration is open
      if (post.isRegistrationOpen) {
        final link = post.registrationLink;
        if (link == null || link.isEmpty) {
          return const SizedBox.shrink(); // No link → show nothing
        }
        return SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () => _openRegistrationLink(link),
            icon: const Icon(Icons.open_in_new_rounded),
            label: const Text('Register Now →'),
          ),
        );
      }

      // After registration ended
      if (post.isAfterRegistration) {
        return const SizedBox.shrink(); // Show nothing
      }
    }

    // No registration dates configured but event is upcoming
    // Logged-in users see "I'm Interested", logged-out see nothing
    if (isLoggedIn) {
      return _buildInterestedButton(post);
    }

    return const SizedBox.shrink();
  }

  Widget _buildInterestedButton(PostItem post) {
    return SizedBox(
      width: double.infinity,
      child: _submitting
          ? const Center(child: Padding(padding: EdgeInsets.all(8), child: CircularProgressIndicator()))
          : FilledButton.icon(
              onPressed: () => _toggleInterest(post.id),
              icon: Icon(
                _isInterested ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              ),
              label: Text(
                _isInterested ? "You're Interested ✓" : "I'm Interested",
              ),
              style: FilledButton.styleFrom(
                backgroundColor: _isInterested
                    ? Theme.of(context).colorScheme.secondary
                    : null,
              ),
            ),
    );
  }

  Future<void> _toggleInterest(String eventId) async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _message = null;
    });
    try {
      if (_isInterested) {
        await widget.appState.removeInterest(eventId);
        setState(() {
          _isInterested = false;
          _message = 'Interest removed.';
        });
      } else {
        await widget.appState.markInterested(eventId);
        setState(() {
          _isInterested = true;
          _message = "You'll be notified about updates to this event.";
        });
      }
    } catch (error) {
      setState(() => _message = error.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _openRegistrationLink(String link) async {
    final uri = Uri.parse(link);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      Clipboard.setData(ClipboardData(text: link));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open link. Copied to clipboard instead.')),
        );
      }
    }
  }

  Widget _buildReportSection(PostItem post) {
    final session = widget.appState.session;
    if (session == null) return const SizedBox.shrink();

    final clubMatch = widget.appState.clubs.where((c) => c.id == post.clubId).toList();
    final club = clubMatch.isNotEmpty ? clubMatch.first : null;

    // 1. Check if user is a Teacher, Advisor, or Admin
    final isTeacherOrSupervisor = session.role == 'advisor' ||
        session.role == 'teacher' ||
        session.role == 'admin' ||
        session.roles.contains('advisor') ||
        session.roles.contains('teacher') ||
        session.roles.contains('admin') ||
        (club != null && club.advisorEmail.isNotEmpty && club.advisorEmail.toLowerCase() == session.email.toLowerCase());

    // 2. Check if user belongs to this specific club (officer, executive board, or member)
    final isClubMemberOrOfficer = session.isClubOfficerOf(post.clubId, club: club) ||
        session.isClubMemberOf(post.clubId) ||
        session.canManageEventsOf(post.clubId, club: club, event: post) ||
        session.canSubmitReportFor(post.clubId, club: club);

    // Strictly restricted to Teachers/Advisors and the Club. Never visible to the general public.
    if (!isTeacherOrSupervisor && !isClubMemberOrOfficer) {
      return const SizedBox.shrink();
    }

    final isClubOfficer = session.canSubmitReportFor(post.clubId, club: club) ||
        session.role == 'admin' ||
        session.roles.contains('admin');
    final hasReport = post.reportUrl != null && post.reportUrl!.isNotEmpty;

    // If no report has been uploaded yet, only show the section to officers who can upload one.
    // General members or viewers should not see an empty placeholder.
    if (!hasReport && !isClubOfficer) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceBg(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.file_copy_rounded, size: 16, color: AppTheme.accent(context)),
              const SizedBox(width: 8),
              const Text(
                'ACTIVITY REPORT',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (hasReport) ...[
            Text(
              'Report submitted by ${post.reportSubmittedByName ?? "Club Officer"}',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
            ),
            if (post.reportSubmittedAt != null)
              Text(
                'Submitted on: ${post.reportSubmittedAt!.toLocal().toString().split(' ')[0]}',
                style: const TextStyle(fontSize: 11, color: Colors.grey),
              ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.download_rounded, size: 14),
                    label: const Text('Download Report', style: TextStyle(fontSize: 12)),
                    onPressed: () {
                      _openPdfUrl(post.reportUrl!, title: '${post.title}_Report');
                    },
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Share Report',
                  icon: const Icon(Icons.share_rounded, size: 18),
                  color: AppTheme.accent(context),
                  onPressed: () {
                    FileDownloadService.downloadAndShareFile(
                      context: context,
                      url: post.reportUrl!,
                      filename: '${post.title}_Report',
                      shareText: 'Activity Report for ${post.title}',
                    );
                  },
                ),
                IconButton(
                  tooltip: 'Copy Link',
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  onPressed: () {
                    _copyReportLink(post.reportUrl!);
                  },
                ),
                if (isClubOfficer) ...[
                  IconButton(
                    tooltip: 'Remove Report',
                    icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 18),
                    onPressed: () => _confirmRemoveReport(post.id),
                  ),
                ],
              ],
            ),
          ] else ...[
            const Text(
              'No report uploaded yet.',
              style: TextStyle(fontSize: 12, color: Colors.grey, fontStyle: FontStyle.italic),
            ),
            if (isClubOfficer) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  icon: const Icon(Icons.upload_file_rounded, size: 16),
                  label: const Text('Upload/Submit Report'),
                  onPressed: () => _showSubmitReportDialog(post.id),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  void _copyReportLink(String link) {
    Clipboard.setData(ClipboardData(text: link));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Report link copied to clipboard!')),
    );
  }

  Future<void> _openPdfUrl(String url, {String? title}) async {
    await FileDownloadService.downloadAndOpenFile(
      context: context,
      url: url,
      filename: title ?? 'document',
    );
  }

  void _confirmRemoveReport(String postId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Report'),
        content: const Text('Are you sure you want to delete the submitted activity report?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(ctx);
              setState(() => _submitting = true);
              try {
                await widget.appState.deleteEventReport(postId);
                setState(() => _message = 'Report removed successfully.');
              } catch (e) {
                setState(() => _message = 'Failed to remove report: $e');
              } finally {
                setState(() => _submitting = false);
              }
            },
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }

  void _showSubmitReportDialog(String postId) {
    final urlController = TextEditingController();
    bool dialogSubmitting = false;
    String? dialogError;
    File? selectedFile;
    String? selectedFileName;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Submit Activity Report'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: urlController,
                enabled: !dialogSubmitting && selectedFile == null,
                decoration: const InputDecoration(
                  labelText: 'Report PDF URL',
                  hintText: 'Enter PDF document URL',
                ),
                keyboardType: TextInputType.url,
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('OR', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.upload_file_rounded),
                label: Text(selectedFile != null ? 'Change Selected File' : 'Upload from Device'),
                onPressed: dialogSubmitting ? null : () async {
                  FilePickerResult? result = await FilePicker.platform.pickFiles(
                    type: FileType.custom,
                    allowedExtensions: ['pdf', 'doc', 'docx'],
                  );

                  if (result != null && result.files.single.path != null) {
                    setDialogState(() {
                      selectedFile = File(result.files.single.path!);
                      selectedFileName = result.files.single.name;
                      urlController.clear();
                    });
                  }
                },
              ),
              if (selectedFileName != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Selected: $selectedFileName',
                  style: const TextStyle(fontSize: 12, color: Colors.green, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
              ],
              if (dialogError != null) ...[
                const SizedBox(height: 12),
                Text(
                  dialogError!,
                  style: const TextStyle(color: Colors.red, fontSize: 13),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: dialogSubmitting ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: dialogSubmitting
                  ? null
                  : () async {
                      final url = urlController.text.trim();
                      if (url.isEmpty && selectedFile == null) {
                        setDialogState(() {
                          dialogError = 'Please provide a URL or select a file to upload.';
                        });
                        return;
                      }
                      setDialogState(() {
                        dialogSubmitting = true;
                        dialogError = null;
                      });
                      try {
                        String finalUrl = url;
                        String finalFileName = 'event_report.pdf';

                        if (selectedFile != null) {
                          final uploadedUrl = await CloudinaryService.uploadFile(selectedFile!);
                          if (uploadedUrl == null) {
                            throw Exception('Failed to upload file to server.');
                          }
                          finalUrl = uploadedUrl;
                          finalFileName = selectedFileName ?? 'uploaded_report.pdf';
                        } else {
                          try {
                            Uri uri = Uri.parse(finalUrl);
                            if (uri.pathSegments.isNotEmpty) {
                              finalFileName = uri.pathSegments.last;
                            }
                            if (finalFileName.isEmpty || !finalFileName.contains('.')) {
                              finalFileName = 'event_report.pdf';
                            }
                          } catch (_) {
                            finalFileName = 'event_report.pdf';
                          }
                        }

                        await widget.appState.submitEventReport(postId, finalUrl, finalFileName);
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                        }
                        setState(() => _message = 'Report submitted successfully.');
                      } catch (e) {
                        setDialogState(() {
                          dialogSubmitting = false;
                          dialogError = 'Failed to submit report: $e';
                        });
                      }
                    },
              child: dialogSubmitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Submit'),
            ),
          ],
        ),
      ),
    );
  }
  void _showFullScreenImage(BuildContext context, String imageUrl) {
    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        pageBuilder: (context, anim1, anim2) {
          return Scaffold(
            backgroundColor: Colors.black.withValues(alpha: 0.9),
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              iconTheme: const IconThemeData(color: Colors.white),
              elevation: 0,
            ),
            body: Center(
              child: InteractiveViewer(
                child: imageUrl.startsWith('http')
                    ? Image.network(
                        CloudinaryService.optimizeUrl(imageUrl, maxWidth: 1600),
                        fit: BoxFit.contain,
                      )
                    : Image.asset(
                        imageUrl.startsWith('/') ? 'assets/images$imageUrl' : imageUrl,
                        fit: BoxFit.contain,
                      ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18),
        const SizedBox(width: 8),
        Expanded(
          child: Text(label, style: Theme.of(context).textTheme.bodyLarge),
        ),
      ],
    );
  }
}
