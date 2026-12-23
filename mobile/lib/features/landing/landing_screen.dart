import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/generated/app_localizations.dart';
import '../auth/widgets/auth_widgets.dart';

/// First-run onboarding, styled and working exactly like the Wizzo
/// marketplace onboarding screen: a swipeable page series, gold page dots,
/// a Skip action, and a gold CTA that becomes "Get started" on the last slide.
class LandingScreen extends StatefulWidget {
  const LandingScreen({super.key});

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen> {
  final PageController _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<({String title, String subtitle, IconData icon})> _slides(
    BuildContext context,
  ) {
    final l10n = AppLocalizations.of(context);
    return <({String title, String subtitle, IconData icon})>[
      (
        title: l10n.onboardingT1Title,
        subtitle: l10n.onboardingT1Subtitle,
        icon: Icons.search_outlined,
      ),
      (
        title: l10n.onboardingT2Title,
        subtitle: l10n.onboardingT2Subtitle,
        icon: Icons.home_outlined,
      ),
      (
        title: l10n.onboardingT3Title,
        subtitle: l10n.onboardingT3Subtitle,
        icon: Icons.verified_user_outlined,
      ),
      (
        title: l10n.onboardingT4Title,
        subtitle: l10n.onboardingT4Subtitle,
        icon: Icons.shield_outlined,
      ),
    ];
  }

  void _getStarted() {
    context.go('/auth/sign-in');
  }

  void _next() {
    _controller.nextPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final slides = _slides(context);

    return Theme(
      data: wizzoAuthTheme(context),
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Row(
                  children: <Widget>[
                    const ImmoAppMark(),
                    const Spacer(),
                    if (_page < slides.length - 1)
                      TextButton(
                        onPressed: _getStarted,
                        child: Text(
                          l10n.onboardingSkip,
                          style: TextStyle(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: slides.length,
                  onPageChanged: (i) => setState(() => _page = i),
                  itemBuilder: (context, index) {
                    final s = slides[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          _slideArt(s.icon, index),
                          const SizedBox(height: 36),
                          Text(
                            s.title,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            s.subtitle,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List<Widget>.generate(slides.length, (i) {
                  final active = i == _page;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: active ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: active
                          ? const Color(0xFFFFD60A)
                          : theme.colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                }),
              ),
              Padding(
                padding: const EdgeInsets.all(24),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _page == slides.length - 1
                        ? _getStarted
                        : _next,
                    child: Text(
                      _page == slides.length - 1
                          ? l10n.onboardingGetStarted
                          : l10n.onboardingNext,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _slideArt(IconData icon, int index) {
    final gradient = switch (index) {
      0 => const <Color>[Color(0xFFFFF8C4), Color(0xFFFFD60A)],
      1 => const <Color>[Color(0xFFDBEAFE), Color(0xFF93C5FD)],
      2 => const <Color>[Color(0xFFDCFCE7), Color(0xFF86EFAC)],
      _ => const <Color>[Color(0xFFF3E8FF), Color(0xFFC4B5FD)],
    };
    return Container(
      width: 220,
      height: 220,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradient,
        ),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 84, color: Colors.black54),
    );
  }
}
