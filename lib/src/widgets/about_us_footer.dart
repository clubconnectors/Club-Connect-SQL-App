import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../screens/about_us_screen.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

class AboutUsFooter extends StatelessWidget {
  const AboutUsFooter({
    super.key,
    required this.appState,
    this.padding = const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
    this.showDivider = true,
  });

  final AppState appState;
  final EdgeInsetsGeometry padding;
  final bool showDivider;

  static const String feedbackFormUrl =
      'https://docs.google.com/forms/d/e/1FAIpQLSd23dyn8XKztjQKbMt0yp0XlYBduN4UnRyIn1MSKKGyXn-vqg/viewform?usp=publish-editor';

  Future<void> _openFeedback() async {
    final uri = Uri.parse(feedbackFormUrl);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _openAboutUs(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AboutUsScreen(appState: appState),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dividerColor = isDark ? Colors.white.withValues(alpha: 0.08) : Theme.of(context).dividerColor;
    final mutedColor = isDark ? AppTheme.darkMuted : AppTheme.muted;

    final feedbackButtonBg = isDark ? const Color(0xFF1E293B) : const Color(0xFF0F172A);
    final feedbackButtonFg = isDark ? const Color(0xFFF8FAFC) : Colors.white;
    final feedbackButtonBorder = isDark ? Colors.white.withValues(alpha: 0.12) : const Color(0xFF1E293B);

    return Padding(
      padding: padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDivider) ...[
            Divider(color: dividerColor, height: 1),
            const SizedBox(height: 20),
          ],

          // Share Feedback or Propose Feature Button (Theme-blended)
          InkWell(
            onTap: _openFeedback,
            borderRadius: BorderRadius.circular(30),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: feedbackButtonBg,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: feedbackButtonBorder, width: 1),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.08),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.chat_bubble_outline_rounded, size: 15, color: feedbackButtonFg),
                  const SizedBox(width: 8),
                  Text(
                    'Share Feedback or Propose Feature',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: feedbackButtonFg,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          Text(
            '“Built by students, for students at WCE Sangli”',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              fontStyle: FontStyle.italic,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white70 : const Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 4),

          Text(
            'Club Connect • Walchand College of Engineering, Sangli',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: mutedColor.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 14),

          // About Us link button
          InkWell(
            onTap: () => _openAboutUs(context),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.02),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? Colors.white.withValues(alpha: 0.06) : Colors.black.withValues(alpha: 0.04),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: AppTheme.accent(context).withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Icon(
                        Icons.info_outline_rounded,
                        size: 13,
                        color: AppTheme.accent(context),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'About Us',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '•  Meet the Team',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: mutedColor,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 10,
                    color: mutedColor,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
