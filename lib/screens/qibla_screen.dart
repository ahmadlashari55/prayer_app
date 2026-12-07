import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme.dart';

class QiblaScreen extends StatelessWidget {
  const QiblaScreen({super.key});

  // Helper function to open external links
  Future<void> _openUrl(BuildContext context, String urlString) async {
    final url = Uri.parse(urlString);
    try {
      if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
        await launchUrl(url, mode: LaunchMode.inAppBrowserView);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open the compass link.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.primary.withAlpha(isDark ? 50 : 20),
            isDark ? AppColors.darkBg : AppColors.bg,
          ],
        ),
      ),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.primary.withAlpha(isDark ? 60 : 25),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.mosque, size: 70, color: AppColors.primary),
              ),
              const SizedBox(height: 24),
              Text(
                'Find Qibla Direction',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Choose your preferred method to locate the Kaaba.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: isDark ? Colors.white70 : AppColors.muted,
                ),
              ),
              const SizedBox(height: 40),
              
              // Responsive Cards
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _QiblaCard(
                      title: 'CAMERA\nQIBLA',
                      icon: Icons.camera_alt,
                      color: AppColors.primary,
                      onTap: () => _openUrl(
                        context, 
                        'https://qiblafinder.withgoogle.com/intl/en/'
                      ),
                    ),
                    const SizedBox(width: 20),
                    _QiblaCard(
                      title: 'COMPASS\nQIBLA',
                      icon: Icons.explore,
                      color: AppColors.primary,
                      // Yahan naya working link update kiya gaya hai
                      onTap: () => _openUrl(
                        context, 
                        'https://islamiceduhub.com/qibla-compass/'
                      ),
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 40),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.info_outline, size: 14, color: isDark ? Colors.white54 : AppColors.muted),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Both options open secure external tools for accurate results.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: isDark ? Colors.white54 : AppColors.muted),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QiblaCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _QiblaCard({required this.title, required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 160, 
        height: 220, 
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [
            BoxShadow(color: Colors.black26, blurRadius: 12, offset: Offset(0, 6))
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              top: -20, right: -20,
              child: Container(
                width: 120, height: 120,
                decoration: BoxDecoration(color: Colors.white.withAlpha(30), shape: BoxShape.circle),
              ),
            ),
            Positioned(
              top: 20, right: 20,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                child: Icon(icon, color: color, size: 32),
              ),
            ),
            Positioned(
              bottom: 24, left: 20,
              child: Text(
                title,
                style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900, height: 1.1),
              ),
            ),
          ],
        ),
      ),
    );
  }
}