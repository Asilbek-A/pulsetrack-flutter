import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/theme.dart';
import 'core/auth_token_storage.dart';
import 'core/providers/health_data_provider.dart';
import 'core/services/user_service.dart';
import 'features/home/presentation/home_screen.dart';
import 'features/health/presentation/health_screen.dart';
import 'features/activity/presentation/activity_screen.dart';
import 'features/community/presentation/community_screen.dart';
import 'features/profile/presentation/profile_screen.dart';
import 'features/auth/presentation/auth_shell.dart';
import 'features/permissions/presentation/permissions_screen.dart';
import 'features/setup/presentation/setup_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PulseTrackApp());
}

// Global health data provider instance
final healthDataProvider = HealthDataProvider();

class PulseTrackApp extends StatelessWidget {
  const PulseTrackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: healthDataProvider,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'PulseTrack',
        theme: buildAppTheme(),
        home: const _Root(),
        routes: {
          '/home': (context) => const MainShell(),
          '/permissions': (context) => const PermissionsScreen(),
        },
      ),
    );
  }
}

class _Root extends StatefulWidget {
  const _Root();

  @override
  State<_Root> createState() => _RootState();
}

class _RootState extends State<_Root> {
  late Future<Map<String, bool>> _initFuture;

  @override
  void initState() {
    super.initState();
    _initFuture = _initialize();
  }

  Future<Map<String, bool>> _initialize() async {
    final token = await AuthTokenStorage.instance.getToken();
    final isLoggedIn = token != null && token.isNotEmpty;
    
    final prefs = await SharedPreferences.getInstance();
    final permissionsAsked = prefs.getBool('permissions_asked') ?? false;
    final profileComplete = prefs.getBool('profile_complete') ?? false;
    
    // Check profile completeness if logged in
    bool isProfileeComplete = profileComplete;
    if (isLoggedIn && !profileComplete) {
      try {
        final userService = UserService();
        final profile = await userService.getProfilee();
        if (profile != null) {
          // Check if required fields are filled
          final hasName = (profile['firstName'] != null && 
                          profile['firstName'].toString().isNotEmpty) ||
                         (profile['lastName'] != null && 
                          profile['lastName'].toString().isNotEmpty);
          final hasBirthDate = profile['birthDate'] != null;
          final hasGender = profile['gender'] != null && 
                           profile['gender'].toString().isNotEmpty;
          final hasHeight = profile['heightCm'] != null && 
                           profile['heightCm'] > 0;
          final hasWeight = profile['weightKg'] != null && 
                           profile['weightKg'] > 0;
          
          isProfileeComplete = hasName && hasBirthDate && hasGender && 
                             hasHeight && hasWeight;
          
          if (isProfileeComplete) {
            await prefs.setBool('profile_complete', true);
          }
        }
      } catch (e) {
        print('Error checking profile: $e');
      }
    }
    
    return {
      'isLoggedIn': isLoggedIn,
      'permissionsAsked': permissionsAsked,
      'profileComplete': isProfileeComplete,
    };
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, bool>>(
      future: _initFuture,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final data = snapshot.data!;
        final isLoggedIn = data['isLoggedIn'] ?? false;
        final permissionsAsked = data['permissionsAsked'] ?? false;
        final profileComplete = data['profileComplete'] ?? false;

        // If not logged in, show auth
        if (!isLoggedIn) {
          return const AuthShell();
        }

        // If logged in but profile not complete, show setup
        if (!profileComplete) {
          return const SetupScreen();
        }

        // If logged in but permissions not asked, show permissions
        // SKIP permissions on web (not supported)
        if (!permissionsAsked && !kIsWeb) {
          return const PermissionsScreen();
        }

        // All good, show main app
        return const MainShell();
      },
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  final _screens = const [
    HomeScreen(),
    HealthScreen(),
    ActivityScreen(),
    CommunityScreen(),
    ProfileeScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: _WhoopBottomNav(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
      ),
    );
  }
}

/// WHOOP-style bottom navigation bar
class _WhoopBottomNav extends StatelessWidget {
  const _WhoopBottomNav({
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF000000),
        border: Border(
          top: BorderSide(color: Color(0xFF1A1A1A), width: 0.5),
        ),
      ),
      padding: EdgeInsets.only(
        top: 8,
        bottom: bottomPadding > 0 ? bottomPadding : 8,
        left: 8,
        right: 8,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _WhoopNavItem(
            label: 'OVERVIEW',
            icon: Icons.grid_view_rounded,
            activeIcon: Icons.grid_view_rounded,
            index: 0,
            currentIndex: currentIndex,
            onTap: onTap,
          ),
          _WhoopNavItem(
            label: 'HEALTH',
            icon: Icons.monitor_heart_outlined,
            activeIcon: Icons.monitor_heart,
            index: 1,
            currentIndex: currentIndex,
            onTap: onTap,
          ),
          _WhoopNavItem(
            label: 'COACHING',
            icon: Icons.fitness_center_outlined,
            activeIcon: Icons.fitness_center,
            index: 2,
            currentIndex: currentIndex,
            onTap: onTap,
          ),
          _WhoopNavItem(
            label: 'COMMUNITY',
            icon: Icons.people_outline_rounded,
            activeIcon: Icons.people_rounded,
            index: 3,
            currentIndex: currentIndex,
            onTap: onTap,
          ),
          _WhoopNavItem(
            label: 'MORE',
            icon: Icons.more_horiz_rounded,
            activeIcon: Icons.more_horiz_rounded,
            index: 4,
            currentIndex: currentIndex,
            onTap: onTap,
          ),
        ],
      ),
    );
  }
}

class _WhoopNavItem extends StatelessWidget {
  const _WhoopNavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.index,
    required this.currentIndex,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final int index;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final isActive = index == currentIndex;
    final color = isActive ? Colors.white : const Color(0xFF666666);

    return GestureDetector(
      onTap: () => onTap(index),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 64,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isActive ? activeIcon : icon,
              color: color,
              size: 22,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 9,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                color: color,
                letterSpacing: 0.8,
              ),
            ),
          ],
        ),
      ),
    );
  }
}


