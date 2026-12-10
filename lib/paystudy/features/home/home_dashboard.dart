import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:payfxglobal/paystudy/core/constants/app_colors.dart';
import 'package:payfxglobal/paystudy/features/documents/documents_UploadPage.dart';
import 'package:payfxglobal/paystudy/features/formpage/studentform.dart';
import 'package:payfxglobal/paystudy/features/application_process/application_process.dart';
import 'package:payfxglobal/paystudy/features/rmPage/rm_page.dart';
import 'package:payfxglobal/paystudy/features/emiCalculator/emi_calculator.dart';
import 'package:payfxglobal/paystudy/core/providers/loanProvider/loan_provider.dart';
import 'package:payfxglobal/widgets/custom_app_bar.dart';

class PaystudyDashboardScreen extends ConsumerStatefulWidget {
  const PaystudyDashboardScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<PaystudyDashboardScreen> createState() =>
      _PaystudyDashboardScreenState();
}

class _PaystudyDashboardScreenState
    extends ConsumerState<PaystudyDashboardScreen> {
  static const Color _navy = Color(0xFF14213D);
  static const Color _amber = Color(0xFFF59E0B);
  static const Color _ink = Color(0xFF1E2433);

  late final PageController _heroController;
  Timer? _autoSwipeTimer;
  int _currentHeroPage = 0;

  @override
  void initState() {
    super.initState();
    _heroController = PageController(viewportFraction: 0.92);
    _autoSwipeTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || !_heroController.hasClients) return;
      final nextPage = (_currentHeroPage + 1) % 3;
      _heroController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _autoSwipeTimer?.cancel();
    _heroController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loanAsync = ref.watch(loanNoProvider);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppPrimaryAppBar(title: 'Education Loan'),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 14),
              _buildHeroCarousel(context),
              const SizedBox(height: 10),
              _buildHeroIndicators(),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => StudentFormPage()),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _amber,
                      foregroundColor: Colors.white,
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: const Icon(Icons.school_rounded, size: 20),
                    label: const Text(
                      'Check Eligibility',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              _buildSectionHeader('Quick Actions', 'Manage your education loan'),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  childAspectRatio: 1.45,
                  children: [
                    _QuickActionCard(
                      icon: Icons.track_changes_rounded,
                      accentColor: const Color(0xFF0E7490),
                      title: 'Track Application',
                      subtitle: 'View live loan status',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => ApplicationProcess()),
                      ),
                    ),
                    _QuickActionCard(
                      icon: Icons.support_agent_outlined,
                      accentColor: _amber,
                      title: 'Talk To RM',
                      subtitle: 'Your Relationship Manager',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => RelationShipManager()),
                      ),
                    ),
                    _QuickActionCard(
                      icon: Icons.calculate_outlined,
                      accentColor: const Color(0xFF15803D),
                      title: 'EMI Calculator',
                      subtitle: 'Calculate monthly EMI',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => EmiCalculator()),
                      ),
                    ),
                    ...loanAsync.when(
                      data: (loanNo) {
                        if (loanNo == null) return <Widget>[];
                        return [
                          _QuickActionCard(
                            icon: Icons.upload_file_outlined,
                            accentColor: const Color(0xFF7C3AED),
                            title: 'Documents',
                            subtitle: 'Upload & verify your loan documents',
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => DocumentsUploadpage()),
                            ),
                          ),
                        ];
                      },
                      loading: () => <Widget>[],
                      error: (_, __) => <Widget>[],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeroCarousel(BuildContext context) {
    final slides = [
      _HeroSlideData(
        badge: 'LOAN JOURNEY • APPROVED',
        titleLine1: 'Study Abroad,',
        titleLine2: 'With Zero Stress',
        description:
            'Your gateway to hassle-free international education loans — from application to disbursal.',
        highlightLabel: 'Sanctioned up to',
        highlightValue: '₹2 Cr',
        pills: const ['Up to 100% Financed', '48 hrs* Approval', 'No Collateral*'],
        ctaLabel: 'Check Eligibility',
        ratingText: '4.8/5 on Google Reviews',
        bgColor: Colors.white,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => StudentFormPage()),
        ),
      ),
      _HeroSlideData(
        badge: 'GLOBAL NETWORK',
        titleLine1: '5,000+ Universities,',
        titleLine2: '20+ Banking Partners',
        description:
            'Compare offers across top Indian & international lenders with transparent rates.',
        highlightLabel: 'Cost covered',
        highlightValue: '100%',
        pills: const ['Tuition & Living', 'Pre-Visa Sanction', 'Zero Hidden Fees'],
        ctaLabel: 'Check Eligibility',
        ratingText: 'Fast-track digital process',
        bgColor: const Color(0xFFFFFBEB),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => StudentFormPage()),
        ),
      ),
      _HeroSlideData(
        badge: 'DEDICATED SUPPORT',
        titleLine1: '48 Hrs* Approval,',
        titleLine2: 'Expert Guidance',
        description:
            'Get paired with a dedicated Relationship Manager for end-to-end loan assistance.',
        highlightLabel: 'Processing time',
        highlightValue: '48 hrs',
        pills: const ['1-on-1 RM Support', 'Document Checklist', 'Live Tracking'],
        ctaLabel: 'Talk To RM',
        ratingText: 'Trusted by 10,000+ students',
        bgColor: const Color(0xFFF0F9FF),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => RelationShipManager()),
        ),
      ),
    ];

    return SizedBox(
      height: 268,
      child: PageView.builder(
        controller: _heroController,
        itemCount: slides.length,
        onPageChanged: (index) => setState(() => _currentHeroPage = index),
        itemBuilder: (context, index) {
          final slide = slides[index];
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: slide.bgColor,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: Colors.grey.shade200),
                boxShadow: [
                  BoxShadow(
                    color: _navy.withValues(alpha: 0.06),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: _navy.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          slide.badge,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: _navy,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            slide.highlightLabel,
                            style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                          ),
                          Text(
                            slide.highlightValue,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: _navy,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  RichText(
                    text: TextSpan(
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        height: 1.15,
                        color: _ink,
                      ),
                      children: [
                        TextSpan(text: '${slide.titleLine1}\n'),
                        TextSpan(
                          text: slide.titleLine2,
                          style: const TextStyle(color: _amber),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    slide.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: Colors.grey.shade700,
                      height: 1.3,
                    ),
                  ),
                  const Spacer(),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: slide.pills
                        .map(
                          (pill) => Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: Text(
                              pill,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: _ink,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      GestureDetector(
                        onTap: slide.onTap,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: _amber,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                slide.ctaLabel,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(Icons.arrow_forward_rounded, size: 14, color: Colors.white),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          slide.ratingText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeroIndicators() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(3, (index) {
        final isActive = index == _currentHeroPage;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: isActive ? 20 : 7,
          height: 7,
          decoration: BoxDecoration(
            color: isActive ? _amber : Colors.grey.shade300,
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }
}

class _HeroSlideData {
  final String badge;
  final String titleLine1;
  final String titleLine2;
  final String description;
  final String highlightLabel;
  final String highlightValue;
  final List<String> pills;
  final String ctaLabel;
  final String ratingText;
  final Color bgColor;
  final VoidCallback onTap;

  const _HeroSlideData({
    required this.badge,
    required this.titleLine1,
    required this.titleLine2,
    required this.description,
    required this.highlightLabel,
    required this.highlightValue,
    required this.pills,
    required this.ctaLabel,
    required this.ratingText,
    required this.bgColor,
    required this.onTap,
  });
}

class _QuickActionCard extends StatelessWidget {
  final IconData icon;
  final Color accentColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool fullWidth;

  const _QuickActionCard({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.fullWidth = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: fullWidth ? double.infinity : null,
          constraints: const BoxConstraints(minHeight: 100),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.grey.shade200),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 22, color: accentColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.TextColor,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
