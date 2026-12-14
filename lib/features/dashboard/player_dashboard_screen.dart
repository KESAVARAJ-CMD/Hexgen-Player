import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/services/profile_image_service.dart';
import '../../core/services/sessions_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/cyber_glass_backdrop.dart';
import '../profile/profile_screen.dart';
import '../../screens/notifications_screen.dart';
import 'tabs/booking_tab.dart';
import 'tabs/coaches_tab.dart';
import 'tabs/sessions_tab.dart';

enum _PlayerTab {
  booking('Booking', Icons.calendar_today_outlined, Icons.event_available_rounded),
  sessions('Sessions', Icons.play_arrow_outlined, Icons.play_arrow_rounded),
  connect('Connect', Icons.groups_outlined, Icons.groups_rounded),
  profile('Profile', Icons.person_outline_rounded, Icons.person_rounded);

  const _PlayerTab(this.label, this.icon, this.activeIcon);

  final String label;
  final IconData icon;
  final IconData activeIcon;
}

class PlayerDashboardScreen extends StatefulWidget {
  final String playerName;
  final String playerId;
  final int initialIndex;

  const PlayerDashboardScreen({
    super.key,
    required this.playerName,
    required this.playerId,
    this.initialIndex = 0,
  });

  static VoidCallback? _openPastSessionsCallback;
  static Map<String, dynamic>? pendingCoachForSessionAttach;

  /// Navigates to the Sessions & Nets tab with Past Sessions selected.
  static void openPastSessions(
    BuildContext context, {
    Map<String, dynamic>? preferredCoach,
  }) {
    pendingCoachForSessionAttach = preferredCoach != null
        ? Map<String, dynamic>.from(preferredCoach)
        : null;
    final callback = _openPastSessionsCallback;
    if (callback != null) {
      callback();
      Navigator.of(context).popUntil((route) => route.isFirst);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          backgroundColor: Colors.transparent,
          body: CyberGlassBackdrop(
            showOrbs: true,
            child: SafeArea(
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: AppTheme.navyBlue,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                  Expanded(
                    child: SessionsTab(
                      initialTab: 'past',
                      isSubscribed: false,
                      onUnlockSubscription: () {},
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  State<PlayerDashboardScreen> createState() => _PlayerDashboardScreenState();
}

class _PlayerDashboardScreenState extends State<PlayerDashboardScreen> {
  late _PlayerTab _currentTab;
  bool _isSubscribed = false;
  late String _currentName;
  late String _currentId;
  String? _avatarPath;
  String _sessionsInitialTab = 'upcoming';
  int _sessionsTabNonce = 0;

  @override
  void initState() {
    super.initState();
    PlayerDashboardScreen._openPastSessionsCallback = _handleOpenPastSessions;
    final index = widget.initialIndex;
    _currentTab = index >= 0 && index < _PlayerTab.values.length
        ? _PlayerTab.values[index]
        : _PlayerTab.booking;
    _currentName = widget.playerName;
    _currentId = widget.playerId;
    _refreshProfile();
  }

  @override
  void dispose() {
    if (PlayerDashboardScreen._openPastSessionsCallback ==
        _handleOpenPastSessions) {
      PlayerDashboardScreen._openPastSessionsCallback = null;
    }
    super.dispose();
  }

  void _handleOpenPastSessions() {
    if (!mounted) return;
    setState(() {
      _sessionsInitialTab = 'past';
      _sessionsTabNonce++;
      _currentTab = _PlayerTab.sessions;
    });
    _refreshProfile();
  }

  Future<void> _refreshProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString('player_name');
    final id = prefs.getString('player_id');
    final avatar = prefs.getString(ProfileImageService.avatarPrefKey);
    if (mounted) {
      setState(() {
        if (name != null && name.isNotEmpty) _currentName = name;
        if (id != null && id.isNotEmpty) _currentId = id;
        _avatarPath = avatar;
      });
    }
  }

  void _navigateToTab(_PlayerTab tab) {
    PlayerDashboardScreen.pendingCoachForSessionAttach = null;
    setState(() {
      _sessionsInitialTab = 'upcoming';
      _currentTab = tab;
    });
    _refreshProfile();
  }

  void _onSubscribeSuccess() {
    setState(() {
      _isSubscribed = true;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('⚡ PRO ATHLETE PASS ACTIVATED! Full Telemetry Unlocked.'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppTheme.navyBlue,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isBooking = _currentTab == _PlayerTab.booking;
    final page = switch (_currentTab) {
      _PlayerTab.booking => const BookingIntegrationTab(),
      _PlayerTab.sessions => SessionsTab(
        key: ValueKey('sessions_${_currentId}_$_sessionsTabNonce'),
        initialTab: _sessionsInitialTab,
        isSubscribed: _isSubscribed,
        onUnlockSubscription: _onSubscribeSuccess,
      ),
      _PlayerTab.connect => const CoachesTab(),
      _PlayerTab.profile => ProfileScreen(
        key: ValueKey('profile_$_currentId'),
        name: _currentName,
        id: _currentId,
        showTopBar: false,
        showBottomNavBar: false,
        isSubscribed: _isSubscribed,
        onProfileUpdated: _refreshProfile,
      ),
    };

    final content = SafeArea(
      bottom: false,
      child: Column(
        children: [
          if (!isBooking) _buildTopBar(),
          Expanded(child: page),
          _buildNormalBottomNavBar(),
        ],
      ),
    );

    return Scaffold(
      backgroundColor: isBooking ? AppTheme.iceBlue : Colors.transparent,
      body: isBooking
          ? content
          : CyberGlassBackdrop(showOrbs: true, child: content),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 8, 4),
      child: Row(
        children: [
          // Athlete Avatar with tap to Profile
          GestureDetector(
            onTap: () => _navigateToTab(_PlayerTab.profile),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                ProfileImageService.buildAvatar(
                  avatarPath: _avatarPath,
                  displayName: _currentName,
                  size: 38,
                  borderWidth: 2,
                ),
                // Green active dot
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          // Dynamic Greeting / Title based on Tab
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_currentTab == _PlayerTab.sessions) ...[
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          'Hi, $_currentName 🏏',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                            color: AppTheme.navyBlue,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.verified_rounded,
                        color: Color(0xFF0052FF),
                        size: 15,
                      ),
                    ],
                  ),
                  const Text(
                    'Sessions & Net Practice',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF64748B),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ] else if (_currentTab == _PlayerTab.connect) ...[
                  const Text(
                    'Coach Hub 🌐',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                      color: AppTheme.navyBlue,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const Text(
                    'Connect with Certified Mentors',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF64748B),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ] else ...[
                  const Row(
                    children: [
                      Text(
                        'Athlete Profile',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 17,
                          color: AppTheme.navyBlue,
                          letterSpacing: -0.3,
                        ),
                      ),
                      SizedBox(width: 5),
                      Icon(
                        Icons.verified_rounded,
                        color: Color(0xFF0052FF),
                        size: 16,
                      ),
                    ],
                  ),
                  Text(
                    '$_currentId • Pro Telemetry',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF64748B),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: 'Refresh Data',
            icon: const Icon(Icons.refresh_rounded, color: AppTheme.electricBlue, size: 22),
            onPressed: () async {
              await _refreshProfile();
              await SessionsService().fetchCloudSessions();
              if (mounted) {
                setState(() {});
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Row(
                      children: [
                        Icon(Icons.check_circle_rounded, color: Color(0xFF00E676), size: 18),
                        SizedBox(width: 8),
                        Text(
                          'Refreshed',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    behavior: SnackBarBehavior.floating,
                    backgroundColor: AppTheme.navyBlue,
                    duration: Duration(seconds: 1),
                  ),
                );
              }
            },
          ),
          IconButton(
            tooltip: 'Notifications',
            icon: const Icon(Icons.notifications_outlined, color: AppTheme.navyBlue),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const NotificationsScreen(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildNormalBottomNavBar() {
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 4, 16, 10),
        height: 64,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: const Color(0xFFD6E4F8),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0F2B5C).withValues(alpha: 0.08),
                    blurRadius: 18,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: _PlayerTab.values.map(_buildNavItem).toList(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(_PlayerTab tab) {
    final isSelected = _currentTab == tab;

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _navigateToTab(tab),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isSelected ? tab.activeIcon : tab.icon,
              size: 24,
              color: isSelected ? AppTheme.electricBlue : AppTheme.slateBlue,
            ),
            const SizedBox(height: 3),
            Text(
              tab.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? AppTheme.electricBlue : AppTheme.slateBlue,
                letterSpacing: 0.1,
                fontFamily: 'Roboto',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
