import 'package:flutter/material.dart';
import 'package:payfxglobal/models/user/user.dart';
import 'package:payfxglobal/widgets/logout_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:payfxglobal/utils/app_theme.dart';

class ProfileScreen extends StatefulWidget {
  final User user;

  const ProfileScreen({super.key, required this.user});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isBiometricEnabled = false;

  // ---- Palette (Matched with Dashboard) ----
  static const Color _navy = AppTheme.PrimaryColor;
  static const Color _ink = Color(0xFF0B1B3A);
  static const Color _accent = Color(0xFFFFC72C);
  static const Color _bg = Color(0xFFF5F7FB);
  static const String _font = 'Satoshi';

  @override
  void initState() {
    super.initState();
    _loadBiometricStatus();
  }

  Future<void> _loadBiometricStatus() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _isBiometricEnabled = prefs.getBool('biometric_lock_enabled') ?? false;
    });
  }

  @override
  Widget build(BuildContext context) {
    int i = 0;
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        centerTitle: false,
        automaticallyImplyLeading: false,
        title: const Text(
          'Profile',
          style: TextStyle(
            fontFamily: _font,
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: _ink,
            letterSpacing: -0.5,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Hero Profile Card (White background with primary color border/accents)
              _FadeSlide(index: i++, child: _buildHeroCard()),
              const SizedBox(height: 20),

              // 2. Quick Stat/Info Grid Cards (Side-by-side mini cards)
              _FadeSlide(index: i++, child: _buildQuickStatsGrid()),
              const SizedBox(height: 24),

              // 3. Security Group Card
              _FadeSlide(index: i++, child: _sectionTitle('Security')),
              const SizedBox(height: 10),
              _FadeSlide(index: i++, child: _buildSecurityCard()),
              const SizedBox(height: 24),

              // 4. Support & Legal Grouped Card
              _FadeSlide(index: i++, child: _sectionTitle('Support & Legal')),
              const SizedBox(height: 10),
              _FadeSlide(index: i++, child: _buildGroupedSupportCard(context)),
              const SizedBox(height: 24),

              // 5. Account Actions & Danger Zone Grouped Card
              _FadeSlide(index: i++, child: _sectionTitle('Account & Session')),
              const SizedBox(height: 10),
              _FadeSlide(index: i++, child: _buildGroupedActionsCard(context)),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) => Text(
        text,
        style: const TextStyle(
          fontFamily: _font,
          fontSize: 15,
          fontWeight: FontWeight.w800,
          color: _ink,
          letterSpacing: 0.2,
        ),
      );

  Widget _buildHeroCard() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: _navy.withValues(alpha: 0.15), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: _navy.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(3.5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _navy,
            ),
            child: CircleAvatar(
              radius: 36,
              backgroundColor: _navy,
              child: Text(
                _getInitials(widget.user.fullName),
                style: const TextStyle(
                  fontFamily: _font,
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 22,
                ),
              ),
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.user.displayFullName,
                  style: const TextStyle(
                    fontFamily: _font,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: _ink,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.user.displayEmail,
                  style: TextStyle(
                    fontFamily: _font,
                    fontSize: 13,
                    color: Colors.grey[600],
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5F8E0),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.verified_rounded, size: 14, color: Color(0xFF0F7B4F)),
                      SizedBox(width: 5),
                      Text(
                        'Verified Account',
                        style: TextStyle(
                          fontFamily: _font,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F7B4F),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStatsGrid() {
    return Row(
      children: [
        Expanded(
          child: _statMiniCard(
            title: 'Account ID',
            value: '#${widget.user.userId}',
            icon: Icons.badge_rounded,
            color: const Color(0xFFE6F0FF),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: _statMiniCard(
            title: 'Status',
            value: 'Active',
            icon: Icons.check_circle_rounded,
            color: const Color(0xFFE5F8E0),
          ),
        ),
      ],
    );
  }

  Widget _statMiniCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _navy.withValues(alpha: 0.1), width: 1),
        boxShadow: [
          BoxShadow(
            color: _navy.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: _navy, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: _font,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[500],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontFamily: _font,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: _ink,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSecurityCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _navy.withValues(alpha: 0.1), width: 1),
        boxShadow: [
          BoxShadow(
            color: _navy.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFE6F0FF),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.fingerprint_rounded, color: _navy, size: 22),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Biometric Lock',
                  style: TextStyle(
                    fontFamily: _font,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: _ink,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Secure login with fingerprint or Face ID',
                  style: TextStyle(
                    fontFamily: _font,
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: _isBiometricEnabled,
            activeThumbColor: _accent,
            activeTrackColor: _navy.withValues(alpha: 0.15),
            onChanged: (value) async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.setBool('biometric_lock_enabled', value);
              setState(() {
                _isBiometricEnabled = value;
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildGroupedSupportCard(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _navy.withValues(alpha: 0.1), width: 1),
        boxShadow: [
          BoxShadow(
            color: _navy.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _groupedItem(
            icon: Icons.support_agent_rounded,
            iconTint: const Color(0xFFFFF1DB),
            title: 'Support Center',
            subtitle: 'Get live help & contact assistance',
            onTap: () => Navigator.pushNamed(context, '/support'),
          ),
          const Divider(height: 1, indent: 68, color: Color(0xFFEFEFEF)),
          _groupedItem(
            icon: Icons.gavel_rounded,
            iconTint: const Color(0xFFE5F8E0),
            title: 'Terms & Conditions',
            subtitle: 'Legal agreements and privacy policy',
            onTap: () => Navigator.pushNamed(context, '/payment-terms'),
          ),
          const Divider(height: 1, indent: 68, color: Color(0xFFEFEFEF)),
          _groupedItem(
            icon: Icons.info_outline_rounded,
            iconTint: const Color(0xFFE6F0FF),
            title: 'About PayFX',
            subtitle: 'Version 1.42.76 • Build 2025',
            onTap: () => Navigator.pushNamed(context, '/about-us'),
          ),
        ],
      ),
    );
  }

  Widget _buildGroupedActionsCard(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _navy.withValues(alpha: 0.1), width: 1),
        boxShadow: [
          BoxShadow(
            color: _navy.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _groupedItem(
            icon: Icons.logout_rounded,
            iconTint: const Color(0xFFFEE2E2),
            iconColor: Colors.redAccent,
            textColor: Colors.redAccent,
            title: 'Logout',
            subtitle: 'Sign out safely from your account',
            onTap: () => LogoutDialog.show(context),
          ),
          const Divider(height: 1, indent: 68, color: Color(0xFFEFEFEF)),
          _groupedItem(
            icon: Icons.no_accounts_rounded,
            iconTint: Color.fromRGBO(255, 0, 0, 0.08),
            iconColor: Colors.red,
            textColor: Colors.red,
            title: 'Close Account',
            subtitle: 'Permanently delete your account and data',
            onTap: () => Navigator.pushNamed(context, '/delete-account'),
          ),
        ],
      ),
    );
  }

  Widget _groupedItem({
    required IconData icon,
    required Color iconTint,
    Color? iconColor,
    Color? textColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconTint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor ?? _navy, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: _font,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: textColor ?? _ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontFamily: _font,
                      fontSize: 11,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, size: 12, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  String _getInitials(String name) {
    if (name.isEmpty) return '??';
    List<String> parts = name.trim().split(' ');
    if (parts.length > 1) {
      return (parts[0][0] + parts[parts.length - 1][0]).toUpperCase();
    }
    return parts[0][0].toUpperCase();
  }
}

class _FadeSlide extends StatelessWidget {
  final Widget child;
  final int index;
  const _FadeSlide({required this.child, this.index = 0});
  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 400 + index * 60),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, 20 * (1 - value)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}
