import 'package:flutter/material.dart';

import '../theme.dart';

class IntroScreen extends StatefulWidget {
  final VoidCallback onDone;

  const IntroScreen({super.key, required this.onDone});

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;
  int _page = 0;

  final _pages = const [
    _IntroData(
      icon: Icons.nightlight_round,
      eyebrow: 'REST WITH INTENTION',
      title: 'Make room for\nbetter sleep.',
      body: 'Build a calm evening routine by taking social apps out of your bedtime.',
      color: Color(0xFF7C3AED),
    ),
    _IntroData(
      icon: Icons.auto_awesome_rounded,
      eyebrow: 'YOUR ROUTINE, YOUR RULES',
      title: 'One schedule.\nLess scrolling.',
      body: 'Choose the apps you want to pause and let Sleep Mode protect your focus.',
      color: Color(0xFF0EA5E9),
    ),
    _IntroData(
      icon: Icons.favorite_rounded,
      eyebrow: 'SMALL CHANGES ADD UP',
      title: 'Wake up with\nmore energy.',
      body: 'APK Blocker keeps your boundaries simple, visible and easy to maintain.',
      color: Color(0xFF10B981),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    )..forward();
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0, .08), end: Offset.zero)
        .animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_page == _pages.length - 1) {
      widget.onDone();
      return;
    }
    setState(() => _page++);
    _controller
      ..reset()
      ..forward();
  }

  @override
  Widget build(BuildContext context) {
    final page = _pages[_page];
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: page.color,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.shield_rounded, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 10),
                  const Text('APK Blocker', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  const Spacer(),
                  if (_page < _pages.length - 1)
                    TextButton(onPressed: widget.onDone, child: const Text('Skip')),
                ],
              ),
              Expanded(
                child: FadeTransition(
                  opacity: _fade,
                  child: SlideTransition(
                    position: _slide,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 178,
                          height: 178,
                          decoration: BoxDecoration(
                            color: page.color.withOpacity(.1),
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Container(
                              width: 112,
                              height: 112,
                              decoration: BoxDecoration(
                                color: page.color,
                                borderRadius: BorderRadius.circular(36),
                                boxShadow: [BoxShadow(color: page.color.withOpacity(.3), blurRadius: 28, offset: const Offset(0, 14))],
                              ),
                              child: Icon(page.icon, color: Colors.white, size: 50),
                            ),
                          ),
                        ),
                        const SizedBox(height: 52),
                        Text(page.eyebrow, style: TextStyle(color: page.color, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.7)),
                        const SizedBox(height: 14),
                        Text(page.title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 34, height: 1.05, fontWeight: FontWeight.w900, letterSpacing: -1.2, color: AppColors.text)),
                        const SizedBox(height: 18),
                        Text(page.body, textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, height: 1.5, color: AppColors.textMuted)),
                      ],
                    ),
                  ),
                ),
              ),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(_pages.length, (i) => AnimatedContainer(duration: const Duration(milliseconds: 220), margin: const EdgeInsets.symmetric(horizontal: 4), width: i == _page ? 26 : 8, height: 8, decoration: BoxDecoration(color: i == _page ? page.color : AppColors.border, borderRadius: BorderRadius.circular(8))))),
              const SizedBox(height: 24),
              SizedBox(width: double.infinity, child: FilledButton(onPressed: _next, style: FilledButton.styleFrom(backgroundColor: page.color, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))), child: Text(_page == _pages.length - 1 ? 'Set up Sleep Mode' : 'Continue', style: const TextStyle(fontWeight: FontWeight.w800)))),
            ],
          ),
        ),
      ),
    );
  }
}

class _IntroData {
  final IconData icon;
  final String eyebrow;
  final String title;
  final String body;
  final Color color;
  const _IntroData({required this.icon, required this.eyebrow, required this.title, required this.body, required this.color});
}
