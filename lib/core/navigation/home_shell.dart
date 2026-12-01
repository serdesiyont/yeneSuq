import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../i18n/strings.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/products/presentation/product_list_screen.dart';
import '../../features/products/presentation/add_product_sheet.dart';
import '../../features/sales/presentation/sales_screen.dart';
import '../../features/sales/presentation/record_sale_sheet.dart';
import '../../features/expenses/presentation/expense_screen.dart';
import '../../features/expenses/presentation/add_expense_sheet.dart';
import '../../features/credit/presentation/credit_screen.dart';
import '../../features/credit/presentation/manual_credit_form.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _currentIndex = 0;

  final List<Widget> _pages = const [
    DashboardScreen(),
    ProductListScreen(),
    SalesScreen(),
    ExpenseScreen(),
    CreditScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      floatingActionButton: _buildFab(),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      bottomNavigationBar: BottomAppBar(
        color: AppColors.surface,
        surfaceTintColor: AppColors.surface,
        elevation: 0,
        height: 68,
        padding: EdgeInsets.zero,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: Row(
            children: [
              _NavItem(icon: Icons.space_dashboard_outlined, activeIcon: Icons.space_dashboard, label: tr('Home'), index: 0, currentIndex: _currentIndex, onTap: () => _go(0)),
              _NavItem(icon: Icons.inventory_2_outlined, activeIcon: Icons.inventory_2, label: tr('Products'), index: 1, currentIndex: _currentIndex, onTap: () => _go(1)),
              _NavItem(icon: Icons.shopping_cart_outlined, activeIcon: Icons.shopping_cart, label: tr('Sales'), index: 2, currentIndex: _currentIndex, onTap: () => _go(2)),
              _NavItem(icon: Icons.receipt_long_outlined, activeIcon: Icons.receipt_long, label: tr('Expenses'), index: 3, currentIndex: _currentIndex, onTap: () => _go(3)),
              _NavItem(icon: Icons.credit_card_outlined, activeIcon: Icons.credit_card, label: tr('Credits'), index: 4, currentIndex: _currentIndex, onTap: () => _go(4)),
            ],
          ),
        ),
      ),
    );
  }

  void _go(int i) => setState(() => _currentIndex = i);

  /// The FAB adds the thing relevant to the current tab. The dashboard has none
  /// (matches ShopTrack). Each destination is an existing add flow.
  Widget? _buildFab() {
    if (_currentIndex == 0) return null;
    return SizedBox(
      height: 56,
      width: 56,
      child: FloatingActionButton(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: const CircleBorder(),
        onPressed: _onFabPressed,
        child: const Icon(Icons.add, size: 28),
      ),
    );
  }

  /// Each tab's add action. Products, Sales & Expenses use the web-style
  /// bottom-sheet modals; Credit keeps its richer full-screen flow (credit
  /// line-items / direction) to preserve functionality.
  void _onFabPressed() {
    switch (_currentIndex) {
      case 1:
        showAddProductSheet(context);
        break;
      case 2:
        showRecordSaleSheet(context);
        break;
      case 3:
        showAddExpenseSheet(context);
        break;
      case 4:
        Navigator.push(context, MaterialPageRoute(builder: (_) => const ManualCreditForm()));
        break;
    }
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final int index;
  final int currentIndex;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.index,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isActive = index == currentIndex;
    final color = isActive ? AppColors.primary : AppColors.textMuted;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: isActive ? AppColors.primaryContainer : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Icon(isActive ? activeIcon : icon, color: color, size: 22),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: AppType.label.copyWith(color: color, fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }
}
