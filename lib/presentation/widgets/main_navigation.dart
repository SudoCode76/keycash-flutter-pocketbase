import 'package:flutter/material.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
import '../../core/theme/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../pages/home/home_page.dart';
import '../pages/transactions/add_transaction_page.dart';
import '../pages/reports/reports_page.dart';
import '../pages/categories/categories_page.dart';
import '../pages/profile/profile_page.dart';

class MainNavigation extends StatefulWidget {
  final int initialIndex; // Nuevo parámetro para controlar la pestaña inicial

  const MainNavigation({
    super.key,
    this.initialIndex = 0, // Por defecto inicia en Home
  });

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  late int _selectedIndex;

  // Lista de páginas con callback para navegación
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;

    // Inicializar páginas con callback para navegación
    _pages = [
      HomePage(
        onNavigateToTab: _navigateToTab, // Callback para navegación
      ),
      const AddTransactionPage(),
      const ReportsPage(),
      const CategoriesPage(),
      const ProfilePage(),
    ];
  }

  // Método para navegar a una pestaña específica
  void _navigateToTab(int index) {
    setState(() {
      _selectedIndex = index;
    });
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
              gap: 8,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              activeColor: AppColors.primary,
              iconSize: 22,
              textSize: 12,
              tabBackgroundColor: AppColors.primary.withOpacity(0.1),
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              selectedIndex: _selectedIndex,
              onTabChange: (index) {
                setState(() {
                  _selectedIndex = index;
                });
              },
              tabs: const [
                GButton(
                  icon: Icons.home_rounded,
                  text: 'Inicio',
                ),
                GButton(
                  icon: Icons.add_circle_outline_rounded,
                  text: 'Registrar',
                ),
                GButton(
                  icon: Icons.analytics_rounded,
                  text: 'Reportes',
                ),
                GButton(
                  icon: Icons.category_rounded,
                  text: 'Categorías',
                ),
                GButton(
                  icon: Icons.person_rounded,
                  text: 'Perfil',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Widget auxiliar para obtener la instancia de MainNavigation desde cualquier lugar
class NavigationHelper {
  static void navigateToTab(BuildContext context, int tabIndex) {
    // Buscar el MainNavigation en el árbol de widgets
    final mainNavState = context.findAncestorStateOfType<_MainNavigationState>();
    if (mainNavState != null) {
      mainNavState._navigateToTab(tabIndex);
    } else {
      // Si no se encuentra, navegar usando Navigator
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => MainNavigation(initialIndex: tabIndex),
        ),
      );
    }
  }
}