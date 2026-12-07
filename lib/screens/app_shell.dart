import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/greenhouse_provider.dart';
import '../theme/app_theme.dart';
import 'calendar_sync_screen.dart';
import 'controls_screen.dart';
import 'home_screen.dart';
import 'plant_ai_screen.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<GreenhouseProvider>();
    final activeIndex = provider.activeTabIndex;
    final toast = provider.toastMessage;

    return Scaffold(
      backgroundColor: AppColors.bgScreen,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            IndexedStack(
              index: activeIndex,
              children: const [
                HomeScreen(),
                ControlsScreen(),
                PlantAiScreen(),
                CalendarSyncScreen(),
              ],
            ),
            // Floating botanical toast banner
            AnimatedPositioned(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              top: toast != null ? 10 : -70,
              left: 20,
              right: 20,
              child: IgnorePointer(
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.pine,
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.pine.withOpacity(0.28),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.check_circle_outline_rounded,
                          size: 16,
                          color: AppColors.emeraldLight,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            toast ?? '',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.96),
          border: Border(
            top: BorderSide(color: AppColors.pine.withOpacity(0.08)),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _NavItem(
                  icon: Icons.home_rounded,
                  label: 'Home',
                  active: activeIndex == 0,
                  onTap: () => provider.setActiveTab(0),
                ),
                _NavItem(
                  icon: Icons.tune_rounded,
                  label: 'Controls',
                  active: activeIndex == 1,
                  onTap: () => provider.setActiveTab(1),
                ),
                _NavItem(
                  icon: Icons.center_focus_strong_rounded,
                  label: 'Plant AI',
                  active: activeIndex == 2,
                  onTap: () => provider.setActiveTab(2),
                ),
                _NavItem(
                  icon: Icons.calendar_month_rounded,
                  label: 'Calendar',
                  active: activeIndex == 3,
                  onTap: () => provider.setActiveTab(3),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 66,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: active ? AppColors.pine : Colors.transparent,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 19,
                color: active ? Colors.white : AppColors.textSubtle,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? AppColors.pine : AppColors.textSubtle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
