import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';

class AboutUsScreen extends StatelessWidget {
  const AboutUsScreen({super.key, required this.appState});

  final AppState appState;

  Future<void> _openUrl(BuildContext context, String url) async {
    final uri = Uri.parse(url);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        await launchUrl(uri);
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not open link: $url'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _sendEmail(BuildContext context, String email) async {
    final uri = Uri(
      scheme: 'mailto',
      path: email,
    );
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        if (context.mounted) {
          await _copyEmailFallback(context, email);
        }
      }
    } catch (_) {
      if (context.mounted) {
        await _copyEmailFallback(context, email);
      }
    }
  }

  Future<void> _copyEmailFallback(BuildContext context, String email) async {
    await Clipboard.setData(ClipboardData(text: email));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Copied $email to clipboard'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    final backgroundColor = Theme.of(context).scaffoldBackgroundColor;
    final cardColor = Theme.of(context).cardColor;
    final onSurface = Theme.of(context).colorScheme.onSurface;
    final borderColor = AppTheme.borderColor(context);

    // Team members strictly matching latest commit
    final team = [
      {
        'name': 'Amish Prabhu',
        'degree': 'B.Tech Computer Science & Engg.',
        'image': 'assets/images/team/amish.jpg',
        'initials': 'AP',
        'email': 'amishsprabhu@gmail.com',
        'linkedin': 'https://www.linkedin.com/in/amish-prabhu/',
        'github': 'https://github.com/AmishPrabhu',
      },
      {
        'name': 'Shruti Patil',
        'degree': 'B.Tech Computer Science & Engg.',
        'image': 'assets/images/team/shruti.jpg',
        'initials': 'SP',
        'email': 'patilshruti2111@gmail.com',
        'linkedin': 'https://www.linkedin.com/in/shruti-patil-8aa456334/',
        'github': 'https://github.com/Shruti03-patil',
      },
      {
        'name': 'Om Kulkarni',
        'degree': 'B.Tech Computer Science & Engg.',
        'image': 'assets/images/team/om.jpg',
        'initials': 'OK',
        'email': 'godsire.om@gmail.com',
        'linkedin': 'https://www.linkedin.com/in/om-kulkarni20/',
        'github': 'https://github.com/Om-Godsire',
      },
    ];

    // Three chapters timeline
    final phases = [
      {
        'phase': 'PHASE 1 / THE FIRST SPARK',
        'number': '01',
        'symbol': '</>',
        'isCodeSymbol': true,
        'title': 'The Hackathon Prototype',
        'desc':
            'Built in an intensive 36-hour sprint to replace scattered WhatsApp notices with a live clash-detection calendar and verified secretary dashboards.',
      },
      {
        'phase': 'PHASE 2 / CENTRALIZING CAMPUS',
        'number': '02',
        'icon': Icons.language_rounded,
        'isCodeSymbol': false,
        'title': 'The Campus Website',
        'desc':
            'Rebuilt into a full production platform adopted by all 20+ clubs across WCE Sangli, giving the campus a single verified event and registration feed.',
      },
      {
        'phase': 'PHASE 3 / THE MOBILE CHAPTER',
        'number': '03',
        'icon': Icons.smartphone_rounded,
        'isCodeSymbol': false,
        'title': 'The Mobile App',
        'desc':
            'Expanding campus connection into students\' pockets with instant notifications, digital entry passes, and real-time updates on the go.',
      },
    ];

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text(
          'About Us',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        centerTitle: false,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // =========================================================
              // 1. HERO HEADER
              // =========================================================
              const SizedBox(height: 12),
              Center(
                child: Column(
                  children: [
                    Text(
                      'A small spark.\nA connected campus.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 28,
                        height: 1.2,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                        color: onSurface,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'From a hackathon idea to a campus website and a mobile experience, Club-Connect brings the clubs and students of Walchand College of Engineering together.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.5,
                        color: isDark ? AppTheme.darkMuted : const Color(0xFF475569),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Campus Scope Row
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.03),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: borderColor, width: 1),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildScopeItem(count: '20+', label: 'Clubs', onSurface: onSurface, isDark: isDark),
                          _buildDotDivider(isDark),
                          _buildScopeItem(count: '3,500+', label: 'Students', onSurface: onSurface, isDark: isDark),
                          _buildDotDivider(isDark),
                          Text(
                            'WCE Sangli',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isDark ? AppTheme.darkMuted : const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),

              // =========================================================
              // 2. THE THREE PHASES TIMELINE: HOW WE GOT HERE
              // =========================================================
              // Subheader Bar
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'HOW WE GOT HERE',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                      color: onSurface,
                    ),
                  ),
                  Text(
                    'Three chapters. One community.',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: isDark ? AppTheme.darkMuted : AppTheme.muted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Divider(color: borderColor, height: 1),
              const SizedBox(height: 24),

              // Vertical Connected Wave Timeline for Mobile
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: phases.length,
                itemBuilder: (context, index) {
                  final p = phases[index];
                  final isLast = index == phases.length - 1;

                  return IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Left Node & Timeline Line
                        Column(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: isDark ? Colors.white : const Color(0xFF0F172A),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.1),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Text(
                                  p['number'] as String,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? const Color(0xFF0F172A) : Colors.white,
                                  ),
                                ),
                              ),
                            ),
                            if (!isLast)
                              Expanded(
                                child: Container(
                                  width: 2,
                                  margin: const EdgeInsets.symmetric(vertical: 8),
                                  color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(width: 16),

                        // Right Card Content
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(bottom: isLast ? 0 : 28),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Phase Tag
                                Text(
                                  p['phase'] as String,
                                  style: TextStyle(
                                    fontFamily: 'monospace',
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                    color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569),
                                  ),
                                ),
                                const SizedBox(height: 6),

                                // Title with icon
                                Row(
                                  children: [
                                    if (p['isCodeSymbol'] == true)
                                      Padding(
                                        padding: const EdgeInsets.only(right: 8),
                                        child: Text(
                                          p['symbol'] as String,
                                          style: TextStyle(
                                            fontFamily: 'monospace',
                                            fontSize: 16,
                                            fontWeight: FontWeight.w800,
                                            color: onSurface,
                                          ),
                                        ),
                                      )
                                    else
                                      Padding(
                                        padding: const EdgeInsets.only(right: 8),
                                        child: Icon(
                                          p['icon'] as IconData,
                                          size: 18,
                                          color: onSurface,
                                        ),
                                      ),
                                    Expanded(
                                      child: Text(
                                        p['title'] as String,
                                        style: TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.bold,
                                          color: onSurface,
                                          letterSpacing: -0.3,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  width: double.infinity,
                                  height: 1,
                                  color: borderColor,
                                ),
                                const SizedBox(height: 10),

                                // Description
                                Text(
                                  p['desc'] as String,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    height: 1.5,
                                    color: isDark ? Colors.white70 : const Color(0xFF475569),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 36),

              // =========================================================
              // 3. THE CREATORS (AMISH, SHRUTI, OM)
              // =========================================================
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Divider(color: borderColor, height: 1),
                  const SizedBox(height: 24),
                  Text(
                    'The Creators',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.5,
                      color: onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Built by three students from WCE Sangli.',
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark ? AppTheme.darkMuted : AppTheme.muted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Creators Cards
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: team.length,
                separatorBuilder: (context, index) => const SizedBox(height: 20),
                itemBuilder: (context, index) {
                  final member = team[index];
                  final githubUrl = member['github'];

                  return Container(
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: borderColor, width: 1.2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.03),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Large Portrait Photo
                        ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: AspectRatio(
                            aspectRatio: 3 / 3.4,
                            child: Image.asset(
                              member['image'] as String,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) => Container(
                                color: isDark ? Colors.grey[850] : Colors.grey[200],
                                child: Center(
                                  child: Text(
                                    member['initials'] as String,
                                    style: TextStyle(
                                      fontSize: 36,
                                      fontWeight: FontWeight.w800,
                                      color: onSurface,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Member Meta (Name & Degree)
                        Text(
                          member['name'] as String,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            letterSpacing: -0.3,
                            color: onSurface,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          member['degree'] as String,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: isDark ? AppTheme.darkMuted : AppTheme.muted,
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Action Buttons Bar (Email, LinkedIn, GitHub)
                        Container(
                          padding: const EdgeInsets.only(top: 14),
                          decoration: BoxDecoration(
                            border: Border(top: BorderSide(color: borderColor, width: 0.8)),
                          ),
                          child: Row(
                            children: [
                              // Email Button
                              Expanded(
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () => _sendEmail(context, member['email'] as String),
                                  onLongPress: () => _copyEmailFallback(context, member['email'] as String),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(vertical: 9),
                                    decoration: BoxDecoration(
                                      color: isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF1F5F9),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.mail_outline_rounded, size: 14, color: onSurface),
                                        const SizedBox(width: 6),
                                        Text(
                                          'Email',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: onSurface,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),

                              // LinkedIn Button
                              Expanded(
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () => _openUrl(context, member['linkedin'] as String),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(vertical: 9),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF0A66C2).withValues(alpha: isDark ? 0.18 : 0.09),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.share_outlined, size: 14, color: Color(0xFF0A66C2)),
                                        SizedBox(width: 6),
                                        Text(
                                          'LinkedIn',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF0A66C2),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),

                              // GitHub Button (if available)
                              if (githubUrl != null) ...[
                                const SizedBox(width: 8),
                                InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () => _openUrl(context, githubUrl),
                                  child: Container(
                                    padding: const EdgeInsets.all(9),
                                    decoration: BoxDecoration(
                                      color: isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF1F5F9),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(Icons.code_rounded, size: 16, color: onSurface),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScopeItem({
    required String count,
    required String label,
    required Color onSurface,
    required bool isDark,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          count,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: onSurface,
          ),
        ),
        const SizedBox(width: 3),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: isDark ? AppTheme.darkMuted : const Color(0xFF64748B),
          ),
        ),
      ],
    );
  }

  Widget _buildDotDivider(bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Text(
        '•',
        style: TextStyle(
          color: isDark ? const Color(0xFF475569) : const Color(0xFFCBD5E1),
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
