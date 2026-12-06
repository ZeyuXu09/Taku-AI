import 'package:flutter/material.dart';
import 'package:peakform_ai/theme/app_colors.dart';
import 'package:peakform_ai/widgets/peak_bottom_nav.dart';

class TermsOfServiceScreen extends StatelessWidget {
  const TermsOfServiceScreen({
    super.key,
    this.onBack,
    this.onNavTap,
    this.showBottomNav = true,
  });

  final VoidCallback? onBack;
  final ValueChanged<int>? onNavTap;
  final bool showBottomNav;

  static const _updated = 'December 6, 2026';

  static const _sections = <_TermsSection>[
    _TermsSection(
      title: 'Using PeakForm AI',
      paragraphs: [
        'These terms cover the PeakForm AI mobile app. By creating an account or using the app, you agree to them and to the Privacy Policy in Settings.',
        'If you do not agree, do not use the app.',
      ],
    ),
    _TermsSection(
      title: 'What the app provides',
      paragraphs: [
        'PeakForm AI builds workouts from the sport, intensity, and home or gym setting you choose. It can coach your form with the camera, log food from a barcode or a manual entry, track height and body metrics in Growth Hub, and keep a game schedule with reminders and a lock screen widget.',
        'Form coaching runs on your phone. Workout video is not uploaded. When you are signed in, your profile, current body metrics, finished workouts, nutrition logs, games, and profile photo can sync to your account. Some copies stay on the device so the app can open offline.',
        'Features can change, and a feature may be unavailable while you are offline.',
      ],
    ),
    _TermsSection(
      title: 'Your account',
      paragraphs: [
        'You sign in with an email address and a password. You are responsible for keeping them private and for activity on your account.',
        'Enter information that is yours, or that you have permission to enter. That includes your name, profile photo, body metrics, foods, and games.',
        'You can change your email, password, units, and profile photo in the app, and you can sign out in Settings. You can delete the account there too. Deletion is permanent and removes the data stored with the account.',
      ],
    ),
    _TermsSection(
      title: 'Training and health',
      paragraphs: [
        'Workouts, form cues, rep counts, body metrics, BMI labels, and nutrition numbers are general fitness tools. They are not medical advice, a diagnosis, or a substitute for a doctor, physical therapist, or coach.',
        'The camera can misread your pose. Nutrition facts from a barcode lookup or from what you type can be incomplete or wrong. Check the package when it matters.',
        'Exercise can cause injury. You choose the movements, the load, and when to stop. PeakForm AI is not watching you in person and is not responsible for how you train. Use a clear space, and stop if something hurts. Talk to a professional before you start a new program, especially if you are injured or have a health condition.',
      ],
    ),
    _TermsSection(
      title: 'Acceptable use',
      paragraphs: [
        'Use the app for your own training. Do not use someone else’s account, try to break into the service, or interfere with how it runs.',
        'Do not upload a profile photo you do not have the right to use. Do not point the camera at other people for coaching or a profile photo unless they agree.',
        'Do not use the app to break the law.',
      ],
    ),
    _TermsSection(
      title: 'Your content',
      paragraphs: [
        'You keep ownership of the name, photo, logs, and other details you add. You allow PeakForm AI to store and display that content so the app can work, including showing your profile and syncing your account.',
        'Profile photos are stored so the app can display them. As described in the Privacy Policy, anyone with the image link can view a profile photo. You can remove the photo in the app.',
      ],
    ),
    _TermsSection(
      title: 'Other services',
      paragraphs: [
        'Sign-in, cloud records, and profile photos are handled by Supabase. Scanning a barcode sends that barcode to Open Food Facts to look up a product. Those services have their own terms, and a lookup can fail or return the wrong product.',
        'Pose detection for AI Coach runs on your device.',
      ],
    ),
    _TermsSection(
      title: 'The app as provided',
      paragraphs: [
        'PeakForm AI is provided as available. Plans, cues, rep counts, nutrition numbers, and schedules can be wrong. The app may be interrupted, and we may change or remove a feature.',
        'To the extent the law allows, PeakForm AI is not liable for training injuries, lost data, or other damages that come from using the app. Some places do not allow these limits, so they apply only as far as the law allows.',
      ],
    ),
    _TermsSection(
      title: 'Age',
      paragraphs: [
        'PeakForm AI is not for children under 13. If you are under 18, use the app with a parent or guardian.',
      ],
    ),
    _TermsSection(
      title: 'Changes',
      paragraphs: [
        'We may update these terms. The date at the top of this page will change. Using PeakForm AI after that date means the updated terms apply.',
      ],
    ),
    _TermsSection(
      title: 'Contact',
      paragraphs: [
        'Questions about these terms: privacy@peakform.ai.',
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                children: [
                  _buildHeader(context),
                  const SizedBox(height: 20),
                  Text(
                    'Last updated $_updated',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  for (final section in _sections) ...[
                    _sectionCard(section),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
            if (showBottomNav)
              PeakBottomNav(
                currentIndex: 4,
                onTap: onNavTap ?? (_) {},
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        Material(
          color: AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(color: AppColors.cardBorder),
          ),
          child: InkWell(
            onTap: onBack ?? () => Navigator.of(context).maybePop(),
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 32,
              height: 32,
              child: Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 16,
                color: AppColors.textTertiary,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            'Terms of Service',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
        ),
      ],
    );
  }

  Widget _sectionCard(_TermsSection section) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            section.title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < section.paragraphs.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            Text(
              section.paragraphs[i],
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TermsSection {
  const _TermsSection({required this.title, required this.paragraphs});

  final String title;
  final List<String> paragraphs;
}
