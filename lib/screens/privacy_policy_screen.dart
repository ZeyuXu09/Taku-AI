import 'package:flutter/material.dart';
import 'package:peakform_ai/theme/app_colors.dart';
import 'package:peakform_ai/widgets/peak_bottom_nav.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({
    super.key,
    this.onBack,
    this.onNavTap,
    this.showBottomNav = true,
  });

  final VoidCallback? onBack;
  final ValueChanged<int>? onNavTap;
  final bool showBottomNav;

  static const _updated = 'December 6, 2026';

  static const _sections = <_PolicySection>[
    _PolicySection(
      title: 'What this app does',
      paragraphs: [
        'PeakForm AI is a training app. It builds workouts for your sport, coaches your form with the camera, logs food, tracks body metrics, and keeps your game schedule.',
        'This policy explains what information the app uses, where it is kept, and the choices you have. It covers the PeakForm AI mobile app.',
      ],
    ),
    _PolicySection(
      title: 'Information you give us',
      paragraphs: [
        'Account. When you create an account we collect your name, email address, and password. The password is handled by our sign-in service. The app does not keep a copy of it.',
        'Profile. You can set a display name, profile photo, sport, training intensity, whether you train at home or in a gym, and whether you prefer imperial or metric units.',
        'Body metrics. In Growth Hub you can enter height, weight, body fat, and muscle mass. The app keeps the current values with your account and keeps the history of those entries on your device.',
        'Training. When you finish a workout we save the session title, how long it lasted, and the date. Your streak is calculated from those completed days.',
        'Nutrition. When you scan a barcode or add a food by hand we save the product name, barcode if there is one, calories, protein, fat, carbs, serving size, and the time you logged it.',
        'Games. When you add a game we save your team name, the opponent, whether it is home or away, and the date and time.',
      ],
    ),
    _PolicySection(
      title: 'Camera, photos, and coaching',
      paragraphs: [
        'The camera is used for three things: live form coaching, scanning food barcodes, and taking a profile photo. The photo library is used only if you choose a profile photo from your gallery.',
        'The app asks before it uses the camera, photo library, or notifications. You can say no, and you can turn them off later in your phone settings.',
        'AI Coach looks at the camera to estimate your pose and count reps. That analysis runs on your phone. Workout video and camera frames are not uploaded to PeakForm AI.',
        'Coach cues from a session — the exercise, the message, whether it was a correction, the rep count, and the time — are saved on your device so you can reread them in Coach Feedback. They are not sent to your cloud account.',
        'If you are signed in and you set a profile photo, that image is uploaded so it can show on your profile. Profile photos are stored in a public file bucket, which means anyone who has the image link can view the photo. You can remove the photo from your profile at any time.',
      ],
    ),
    _PolicySection(
      title: 'What stays on your device',
      paragraphs: [
        'Some information never leaves the phone: dark mode, notification switches, coach feedback, the body-metric history chart, and a local copy of workouts, nutrition, games, and training preferences so the app can open offline.',
        'Game Day Alerts are local notifications scheduled on your phone, one day before each game you have added. The lock screen widget reads the next game already stored on the device. We do not run a separate push-notification service, and we do not use advertising or analytics trackers.',
      ],
    ),
    _PolicySection(
      title: 'What is stored in your account',
      paragraphs: [
        'When you are signed in, PeakForm AI syncs your account with Supabase, which provides sign-in, the database, and file storage. That includes your profile, sports and training preferences, current body metrics, finished workouts, nutrition logs, scheduled games, and profile photo.',
        'If you are not signed in, that information stays on the device.',
      ],
    ),
    _PolicySection(
      title: 'Other services',
      paragraphs: [
        'Open Food Facts. Scanning a barcode sends only that barcode number to Open Food Facts so we can look up the product name and nutrition facts. We do not send your name, email, or account with that request. Product photos shown after a scan come from Open Food Facts.',
        'Supabase. Sign-in, your cloud records, and profile photos are processed by Supabase so the app can save and load your account.',
        'On-device pose detection. Form coaching uses an on-device pose model. Camera images for coaching are not sent to PeakForm AI servers.',
      ],
    ),
    _PolicySection(
      title: 'How we use information',
      paragraphs: [
        'We use this information to create your account, build a plan for your sport and training setup, coach your form, log food and body metrics, show your streak and schedule, and deliver the notifications you turn on.',
        'We do not sell your information. We do not use it to show ads.',
      ],
    ),
    _PolicySection(
      title: 'How long we keep it',
      paragraphs: [
        'Cloud data stays while your account exists. Information stored only on the device stays until you remove it, sign out of features that clear it, or delete the app.',
        'You can change your name, email, password, units, and profile photo in the app. You can turn Push Notifications and Game Day Alerts off in Settings, and you can sign out.',
        'You can delete your account in Settings. Deletion removes the profile, workouts, nutrition logs, games, coach notes on this phone, and profile photo tied to that account. This cannot be undone.',
      ],
    ),
    _PolicySection(
      title: 'Children',
      paragraphs: [
        'PeakForm AI is not directed at children under 13, and we do not knowingly collect personal information from them. If you believe a child under 13 has created an account, email privacy@peakform.ai and we will delete it.',
      ],
    ),
    _PolicySection(
      title: 'Security',
      paragraphs: [
        'Your account is protected by the email and password you choose. Cloud records are stored under your user id. No method of storage or transmission is perfectly secure, so use a unique password and keep your device locked.',
      ],
    ),
    _PolicySection(
      title: 'Changes',
      paragraphs: [
        'If this policy changes, we will update the date at the top of this page. Using PeakForm AI after that date means the updated policy applies to the app.',
      ],
    ),
    _PolicySection(
      title: 'Contact',
      paragraphs: [
        'Questions about this policy or your information: privacy@peakform.ai.',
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
            'Privacy Policy',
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

  Widget _sectionCard(_PolicySection section) {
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

class _PolicySection {
  const _PolicySection({required this.title, required this.paragraphs});

  final String title;
  final List<String> paragraphs;
}
