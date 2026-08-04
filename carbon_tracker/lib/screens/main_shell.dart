import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/app_state.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_badge.dart';
import 'ai_coach_screen.dart';
import 'dashboard_screen.dart';
import 'daily_log_screen.dart';
import 'extra_input_screen.dart';
import 'progress_screen.dart';

class MainShell extends StatefulWidget {
  /// Optional shared tab notifier. When provided, the shell listens
  /// to it (and does NOT own its lifecycle) so an outside
  /// [MainShellTabController] can switch tabs. When null, the shell
  /// creates and owns its own notifier.
  final ValueNotifier<int>? tabNotifier;

  const MainShell({super.key, this.tabNotifier});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 1;
  bool _drawerOpen = false;
  late final ValueNotifier<int> _tabNotifier;
  late final bool _ownsNotifier;

  final _screens = const [
    DashboardScreen(),
    DailyLogScreen(),
    ExtraInputScreen(),
    ProgressScreen(),
    AiCoachScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _ownsNotifier = widget.tabNotifier == null;
    _tabNotifier = widget.tabNotifier ?? ValueNotifier<int>(_tab);
    _tabNotifier.addListener(_onTabChanged);
  }

  void _onTabChanged() {
    if (!mounted) return;
    setState(() => _tab = _tabNotifier.value);
  }

  @override
  void dispose() {
    _tabNotifier.removeListener(_onTabChanged);
    if (_ownsNotifier) {
      _tabNotifier.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          Column(
            children: [
              _TopBar(
                userName: state.userName,
                onMenuTap: () => setState(() => _drawerOpen = true),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  switchInCurve: Curves.easeOut,
                  switchOutCurve: Curves.easeIn,
                  child: KeyedSubtree(
                    key: ValueKey<int>(_tab),
                    child: _screens[_tab],
                  ),
                ),
              ),
            ],
          ),
          if (_drawerOpen) ...[
            GestureDetector(
              onTap: () => setState(() => _drawerOpen = false),
              child: Container(color: Colors.black.withValues(alpha: 0.35)),
            ),
            _SideDrawer(
              state: state,
              currentTab: _tab,
              onTabSelect: (i) {
                _tabNotifier.value = i;
                setState(() => _drawerOpen = false);
              },
              onClose: () => setState(() => _drawerOpen = false),
            ),
          ],
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _TopBar extends StatelessWidget {
  final String userName;
  final VoidCallback onMenuTap;
  const _TopBar({required this.userName, required this.onMenuTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.white,
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 8,
        left: 16,
        right: 16,
        bottom: 12,
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.black, width: 2),
              gradient: const LinearGradient(
                colors: [Color(0xFF1976D2), Color(0xFF43A047)],
              ),
            ),
            child:
                const Center(child: AppBadge(size: 28)),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Carbon Tracker',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary)),
              Text('Hi, $userName',
                  style: TextStyle(fontSize: 11, color: AppColors.textLight)),
            ],
          ),
          const Spacer(),
          GestureDetector(
            onTap: onMenuTap,
            child: const Icon(Icons.menu, color: AppColors.primary, size: 26),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _SideDrawer extends StatelessWidget {
  final AppState state;
  final int currentTab;
  final void Function(int) onTabSelect;
  final VoidCallback onClose;

  const _SideDrawer({
    required this.state,
    required this.currentTab,
    required this.onTabSelect,
    required this.onClose,
  });

  static const _items = [
    _NavItem('Dashboard', Icons.dashboard_outlined, 0),
    _NavItem('Daily Log', Icons.add_circle_outline, 1),
    _NavItem('Extra Input', Icons.tune_outlined, 2),
    _NavItem('Progress', Icons.trending_up, 3),
    _NavItem('AI Coach', Icons.chat_bubble_outline, 4),
  ];

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      bottom: 0,
      width: MediaQuery.of(context).size.width * 0.78,
      child: Container(
        color: AppColors.white,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.black, width: 2),
                        gradient: const LinearGradient(
                            colors: [Color(0xFF1976D2), Color(0xFF43A047)]),
                      ),
                      child: const Center(
                          child: AppBadge(size: 24)),
                    ),
                    const SizedBox(width: 8),
                    Text('Carbon Tracker',
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary)),
                    const Spacer(),
                    GestureDetector(
                        onTap: onClose,
                        child:
                            const Icon(Icons.close, color: AppColors.primary)),
                  ],
                ),
              ),

              // User info
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Hi, ${state.userName}',
                        style: TextStyle(
                            color: AppColors.textMedium,
                            fontSize: 13,
                            fontWeight: FontWeight.w500)),
                    if (state.userEmail.isNotEmpty)
                      Text(state.userEmail,
                          style: TextStyle(
                              color: AppColors.textLight, fontSize: 11)),
                    Text('Household: ${state.householdMembers}',
                        style: TextStyle(
                            color: AppColors.textLight, fontSize: 11)),
                  ],
                ),
              ),
              const Divider(height: 1),
              const SizedBox(height: 8),

              // Nav items
              ..._items.map((item) {
                final selected = currentTab == item.index;
                return GestureDetector(
                  onTap: () => onTabSelect(item.index),
                  child: Container(
                    margin:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.primary : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Icon(item.icon,
                            color:
                                selected ? Colors.white : AppColors.textMedium,
                            size: 20),
                        const SizedBox(width: 12),
                        Text(item.label,
                            style: TextStyle(
                              color: selected
                                  ? Colors.white
                                  : AppColors.textMedium,
                              fontWeight: selected
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                              fontSize: 15,
                            )),
                      ],
                    ),
                  ),
                );
              }),

              const Spacer(),

              // Progress snippet
              Padding(
                padding: const EdgeInsets.all(14),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today,
                          color: AppColors.primary, size: 16),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Your Progress',
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primaryDark)),
                          Text('Days Logged: ${state.logs.length}',
                              style: TextStyle(
                                  fontSize: 11, color: AppColors.primary)),
                          Text('Keep it up! 🌿',
                              style: TextStyle(
                                  fontSize: 11, color: AppColors.primary)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const Divider(height: 1),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.logout, color: Colors.redAccent),
                title: const Text('Sign out',
                    style: TextStyle(color: Colors.redAccent)),
                onTap: () async {
                  final auth = context.read<AuthService>();
                  await auth.signOut();
                  if (context.mounted) {
                    context.read<AppState>().resetForSignOut();
                  }
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _NavItem {
  final String label;
  final IconData icon;
  final int index;
  const _NavItem(this.label, this.icon, this.index);
}
