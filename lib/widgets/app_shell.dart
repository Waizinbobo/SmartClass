import 'package:flutter/material.dart';

/// Global shell: fixed bottom navigation + full-height body per tab.
class AppShell extends StatelessWidget {
  final PreferredSizeWidget? appBar;
  final int currentIndex;
  final ValueChanged<int> onIndexChanged;
  final List<Widget> pages;

  const AppShell({
    super.key,
    this.appBar,
    required this.currentIndex,
    required this.onIndexChanged,
    required this.pages,
  });

  /// Scroll/content bottom inset when extra padding beyond [Scaffold] body is needed.
  static double contentBottomInset(BuildContext context) {
    return 16;
  }

  @override
  Widget build(BuildContext context) {
    assert(pages.isNotEmpty, 'AppShell requires at least one page');

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FB),
      appBar: appBar,
      body: IndexedStack(
        index: currentIndex.clamp(0, pages.length - 1),
        children: pages,
      ),
      bottomNavigationBar: _AppBottomNavBar(
        currentIndex: currentIndex,
        onTap: onIndexChanged,
      ),
    );
  }
}

/// Wraps tab content with horizontal padding and optional scroll.
class AppTabPage extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final bool scrollable;

  const AppTabPage({
    super.key,
    required this.child,
    this.padding,
    this.scrollable = true,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedPadding = padding ??
        EdgeInsets.fromLTRB(
          _horizontalPadding(context),
          0,
          _horizontalPadding(context),
          AppShell.contentBottomInset(context),
        );

    if (!scrollable) {
      return Padding(
        padding: resolvedPadding,
        child: child,
      );
    }

    return SingleChildScrollView(
      padding: resolvedPadding,
      child: child,
    );
  }

  static double _horizontalPadding(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width > 1200) return 32;
    if (width > 600) return 24;
    return 16;
  }
}

class _AppBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _AppBottomNavBar({
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isTablet = width > 600;
    final isDesktop = width > 1200;
    final iconSize = isDesktop ? 26.0 : isTablet ? 24.0 : 22.0;
    final fontSize = isDesktop ? 13.0 : isTablet ? 12.0 : 11.0;

    return Material(
      elevation: 12,
      shadowColor: Colors.black26,
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: isDesktop ? 16 : 8,
            vertical: 8,
          ),
          child: Row(
            children: [
              _NavItem(
                icon: Icons.dashboard_outlined,
                activeIcon: Icons.dashboard,
                label: 'Overview',
                index: 0,
                currentIndex: currentIndex,
                onTap: onTap,
                iconSize: iconSize,
                fontSize: fontSize,
              ),
              _NavItem(
                icon: Icons.class_outlined,
                activeIcon: Icons.class_,
                label: 'Class',
                index: 1,
                currentIndex: currentIndex,
                onTap: onTap,
                iconSize: iconSize,
                fontSize: fontSize,
              ),
              _NavItem(
                icon: Icons.people_outline,
                activeIcon: Icons.people,
                label: 'Students',
                index: 2,
                currentIndex: currentIndex,
                onTap: onTap,
                iconSize: iconSize,
                fontSize: fontSize,
              ),
              _NavItem(
                icon: Icons.event_outlined,
                activeIcon: Icons.event,
                label: 'Events',
                index: 3,
                currentIndex: currentIndex,
                onTap: onTap,
                iconSize: iconSize,
                fontSize: fontSize,
              ),
              _NavItem(
                icon: Icons.present_to_all_outlined,
                activeIcon: Icons.present_to_all,
                label: 'Present',
                index: 4,
                currentIndex: currentIndex,
                onTap: onTap,
                iconSize: iconSize,
                fontSize: fontSize,
              ),
              _NavItem(
                icon: Icons.settings_outlined,
                activeIcon: Icons.settings,
                label: 'Settings',
                index: 5,
                currentIndex: currentIndex,
                onTap: onTap,
                iconSize: iconSize,
                fontSize: fontSize,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final int index;
  final int currentIndex;
  final ValueChanged<int> onTap;
  final double iconSize;
  final double fontSize;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.index,
    required this.currentIndex,
    required this.onTap,
    required this.iconSize,
    required this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    final isActive = currentIndex == index;
    const activeColor = Color(0xFF4A90E2);
    final color = isActive ? activeColor : Colors.grey;

    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => onTap(index),
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              color: isActive
                  ? activeColor.withValues(alpha: 0.1)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isActive ? activeIcon : icon,
                  color: color,
                  size: iconSize,
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontSize: fontSize,
                    fontWeight:
                        isActive ? FontWeight.w600 : FontWeight.normal,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
