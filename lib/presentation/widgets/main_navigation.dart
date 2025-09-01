import 'package:flutter/material.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
import '../../core/theme/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../pages/home/home_page.dart';
import '../pages/transactions/add_transaction_page.dart';
import '../pages/reports/reports_page.dart';
import '../pages/categories/categories_page.dart';
import '../pages/profile/profile_page.dart';
import '../../features/chat/pages/chat_page.dart';

class MainNavigation extends StatefulWidget {
  final int initialIndex;

  const MainNavigation({
    super.key,
    this.initialIndex = 0,
  });

  static const int chatTabIndex = 5;

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  late int _selectedIndex;
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;
    _pages = [
      HomePage(onNavigateToTab: _navigateToTab),
      const AddTransactionPage(),
      const ReportsPage(),
      const CategoriesPage(),
      const ChatPage(),
      const ProfilePage(),

    ];
  }

  void _navigateToTab(int index) {
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      body: IndexedStack(
        index: _selectedIndex,
        children: _pages,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppConstants.spacing,
              vertical: AppConstants.spacingSmall,
            ),
            child: GNav(
              rippleColor: AppColors.primary.withOpacity(0.1),
              hoverColor: AppColors.primary.withOpacity(0.1),
              haptic: true,
              tabBorderRadius: 12,
              tabActiveBorder: Border.all(
                color: AppColors.primary.withOpacity(0.2),
                width: 1,
              ),
              curve: Curves.easeInOut,
              duration: const Duration(milliseconds: 300),
              gap: 0, // solo iconos
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              activeColor: AppColors.primary,
              iconSize: 24,
              tabBackgroundColor: AppColors.primary.withOpacity(0.1),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              selectedIndex: _selectedIndex,
              onTabChange: (index) => setState(() => _selectedIndex = index),
              tabs: const <GButton>[
                GButton(icon: Icons.home_rounded),
                GButton(icon: Icons.add_circle_outline_rounded),
                GButton(icon: Icons.analytics_rounded),
                GButton(icon: Icons.category_rounded),
                GButton(icon: Icons.chat_bubble_outline_rounded),
                GButton(icon: Icons.person_rounded),

              ],
            ),
          ),
        ),
      ),
    );
  }
}

class NavigationHelper {
  static void navigateToTab(BuildContext context, int tabIndex) {
    final mainNavState = context.findAncestorStateOfType<_MainNavigationState>();
    if (mainNavState != null) {
      mainNavState._navigateToTab(tabIndex);
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => MainNavigation(initialIndex: tabIndex),
        ),
      );
    }
  }
}