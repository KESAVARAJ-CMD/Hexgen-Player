import 'package:flutter/material.dart';
import '../core/services/notification_service.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/cyber_glass_backdrop.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _refreshNotifications();
    NotificationService().init();
  }

  Future<void> _refreshNotifications() async {
    setState(() => _isLoading = true);
    await NotificationService().fetchNotifications();
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: CyberGlassBackdrop(
        showOrbs: false,
        child: SafeArea(
          child: Column(
            children: [
              // ── Top Bar ──────────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      behavior: HitTestBehavior.opaque,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                        child: Icon(
                          Icons.arrow_back_rounded,
                          color: AppTheme.navyBlue,
                          size: 24,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Text(
                      'Notifications',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.navyBlue,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const Spacer(),
                    if (_isLoading)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppTheme.electricBlue,
                        ),
                      )
                    else
                      IconButton(
                        icon: const Icon(Icons.refresh_rounded, color: AppTheme.electricBlue, size: 20),
                        onPressed: _refreshNotifications,
                      ),
                  ],
                ),
              ),

              // ── Notifications Body ─────────────────────────────────────
              Expanded(
                child: ValueListenableBuilder<List<Map<String, dynamic>>>(
                  valueListenable: NotificationService().notificationsNotifier,
                  builder: (context, notifications, _) {
                    if (notifications.isEmpty && !_isLoading) {
                      return RefreshIndicator(
                        onRefresh: _refreshNotifications,
                        color: AppTheme.electricBlue,
                        child: ListView(
                          children: [
                            SizedBox(height: MediaQuery.of(context).size.height * 0.2),
                            Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 32),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      width: 80,
                                      height: 80,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFEFF6FF),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: const Color(0xFFDBEAFE),
                                          width: 1.5,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: const Color(0xFF0057FF).withValues(alpha: 0.1),
                                            blurRadius: 16,
                                            offset: const Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                      child: const Center(
                                        child: Icon(
                                          Icons.notifications_none_rounded,
                                          size: 40,
                                          color: AppTheme.electricBlue,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 20),
                                    const Text(
                                      'No Notifications Yet',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w900,
                                        color: AppTheme.navyBlue,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    const Text(
                                      "You're all caught up! Updates regarding your sessions, slot bookings, and academy alerts will appear here.",
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: Color(0xFF64748B),
                                        height: 1.45,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    return RefreshIndicator(
                      onRefresh: _refreshNotifications,
                      color: AppTheme.electricBlue,
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                        itemCount: notifications.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final item = notifications[index];
                          final title = item['title']?.toString() ?? 'Notification';
                          final message = item['message']?.toString() ?? item['body']?.toString() ?? '';
                          final createdAt = item['created_at']?.toString() ?? item['time']?.toString() ?? '';
                          final type = item['type']?.toString().toLowerCase() ?? '';

                          IconData iconData = Icons.notifications_active_rounded;
                          Color iconBg = const Color(0xFFEFF6FF);
                          Color iconColor = AppTheme.electricBlue;

                          if (type.contains('coach') || type.contains('remove')) {
                            iconData = Icons.person_remove_rounded;
                            iconBg = const Color(0xFFFEF2F2);
                            iconColor = const Color(0xFFEF4444);
                          } else if (type.contains('booking') || type.contains('slot')) {
                            iconData = Icons.calendar_today_rounded;
                            iconBg = const Color(0xFFECFDF5);
                            iconColor = const Color(0xFF10B981);
                          } else if (type.contains('review') || type.contains('session')) {
                            iconData = Icons.rate_review_rounded;
                            iconBg = const Color(0xFFF5F3FF);
                            iconColor = const Color(0xFF8B5CF6);
                          }

                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFFE2E8F0),
                                width: 1.1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.03),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: iconBg,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(iconData, size: 20, color: iconColor),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              title,
                                              style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w800,
                                                color: AppTheme.navyBlue,
                                              ),
                                            ),
                                          ),
                                          if (createdAt.isNotEmpty)
                                            Text(
                                              createdAt.contains('T')
                                                  ? createdAt.split('T').first
                                                  : createdAt,
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: Color(0xFF94A3B8),
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                        ],
                                      ),
                                      if (message.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          message,
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            color: Color(0xFF475569),
                                            height: 1.35,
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
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
