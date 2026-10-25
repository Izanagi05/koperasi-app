import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class CustomBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final bool hasDueInstallment;

  const CustomBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.hasDueInstallment = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06), width: 1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF075D20).withValues(alpha: 0.12),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildNavItem(
              index: 0,
              icon: Icons.home_rounded,
              label: 'Beranda',
            ),
            _buildNavItem(
              index: 1,
              icon: Icons.business_center_rounded,
              label: 'Pinjaman',
              badgeText: hasDueInstallment ? 'Tagihan' : null,
            ),
            _buildNavItem(
              index: 2,
              icon: Icons.account_balance_wallet_rounded,
              label: 'Simpanan',
            ),
            _buildNavItem(
              index: 3,
              icon: Icons.auto_awesome_rounded,
              label: 'Sahabat AI',
              isAi: true,
            ),
            _buildNavItem(
              index: 4,
              icon: Icons.person_rounded,
              label: 'Akun',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required String label,
    String? badgeText,
    bool isAi = false,
  }) {
    final isSelected = currentIndex == index;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.symmetric(
        horizontal: isSelected ? 12 : 8,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: isSelected
            ? (isAi ? const Color(0xFFE8F5E9) : AppColors.primaryLight)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(24),
      ),
      child: InkWell(
        onTap: () => onTap(index),
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: isSelected ? 20 : 21,
                  color: isSelected ? AppColors.primary : const Color(0xFF6B7280),
                ),
                if (isSelected) ...[
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ],
            ),
            if (badgeText != null && !isSelected)
              Positioned(
                top: -3,
                right: -3,
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: AppColors.alertRed,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

