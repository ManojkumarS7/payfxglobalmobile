import 'package:flutter/material.dart';

class NavigationBarItem {
  final IconData icon;
  final IconData? activeIcon;
  final String label;

  const NavigationBarItem({
    required this.icon,
    this.activeIcon,
    required this.label,
  });
}

class StunningCurvedNavigationBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<NavigationBarItem> items;
  final Color backgroundColor;
  final Color unselectedColor;
  final Color activeColor;
  final Color indicatorColor;
  final Curve animationCurve;
  final Duration animationDuration;
  final double height;
  final BorderRadius? borderRadius;
  final List<BoxShadow>? boxCurlShadows;

  const StunningCurvedNavigationBar({
    Key? key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
    this.backgroundColor = Colors.white,
    this.unselectedColor = const Color(0xFF94A3B8),
    this.activeColor = const Color(0xFF0F172A),
    this.indicatorColor = const Color(0xFFFFC72C),
    this.animationCurve = Curves.easeInOutCubic,
    this.animationDuration = const Duration(milliseconds: 350),
    this.height = 70.0,
    this.borderRadius,
    this.boxCurlShadows,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      height: height,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: borderRadius ?? BorderRadius.circular(32),
        boxShadow: boxCurlShadows ?? [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
        border: Border.all(
          color: Colors.grey.withValues(alpha: 0.12),
          width: 1.5,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final itemWidth = constraints.maxWidth / items.length;
          return Stack(
            children: [
              // Animated Sliding Curved Pill Indicator
              AnimatedPositioned(
                duration: animationDuration,
                curve: animationCurve,
                left: currentIndex * itemWidth + 6,
                top: 6,
                bottom: 6,
                width: itemWidth - 12,
                child: Container(
                  decoration: BoxDecoration(
                    color: indicatorColor,
                    borderRadius: BorderRadius.circular(26),
                    boxShadow: [
                      BoxShadow(
                        color: indicatorColor.withValues(alpha: 0.35),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                ),
              ),
              // Navigation Items Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: List.generate(items.length, (index) {
                  final item = items[index];
                  final isSelected = currentIndex == index;

                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onTap: () => onTap(index),
                      child: Container(
                        height: height,
                        alignment: Alignment.center,
                        child: AnimatedSwitcher(
                          duration: animationDuration,
                          switchInCurve: animationCurve,
                          switchOutCurve: animationCurve,
                          transitionBuilder: (child, animation) {
                            return ScaleTransition(
                              scale: animation,
                              child: FadeTransition(
                                opacity: animation,
                                child: child,
                              ),
                            );
                          },
                          child: isSelected
                              ? Row(
                                  mainAxisSize: MainAxisSize.min,
                                  key: ValueKey('selected_$index'),
                                  children: [
                                    Icon(
                                      item.activeIcon ?? item.icon,
                                      color: activeColor,
                                      size: 22,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      item.label,
                                      style: TextStyle(
                                        fontFamily: 'Satoshi',
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: activeColor,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                )
                              : Column(
                                  mainAxisSize: MainAxisSize.min,
                                  key: ValueKey('unselected_$index'),
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      item.icon,
                                      color: unselectedColor,
                                      size: 22,
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      item.label,
                                      style: TextStyle(
                                        fontFamily: 'Satoshi',
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                        color: unselectedColor,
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
                }),
              ),
            ],
          );
        },
      ),
    );
  }
}
