import 'package:flutter/material.dart';

//  Demsay Logo 

class DemsayLogo extends StatelessWidget {
  final double height;
  const DemsayLogo({super.key, this.height = 32});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/demsay_logo.png',
      height: height,
      fit: BoxFit.contain,
    );
  }
}

//  Holtek Logo 

class HoltekLogo extends StatelessWidget {
  final double height;
  const HoltekLogo({super.key, this.height = 32});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/holtek_logo_deepblue.png',
      height: height,
      fit: BoxFit.contain,
    );
  }
}

//  Dual Logo Header 

class LogoHeader extends StatelessWidget {
  final double logoHeight;
  const LogoHeader({super.key, this.logoHeight = 40});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      color: cs.surface,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Center(
                      child: Image.asset(
                        'assets/demsay_logo.png',
                        height: 32,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  Container(
                    height: logoHeight * 0.8,
                    width: 1,
                    color: cs.outlineVariant,
                  ),
                  Expanded(
                    child: Center(
                      child: Transform.translate(
                        offset: const Offset(0, -12),
                        child: Image.asset(
                          'assets/holtek_logo_deepblue.png',
                          height: logoHeight,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Divider(height: 1, thickness: 1, color: cs.outlineVariant),
              const SizedBox(height: 8),
              Image.asset(
                'assets/embedded-world-logo.png',
                width: double.infinity,
                height: 32,
                fit: BoxFit.contain,
              ),
              const SizedBox(height: 4),
            ],
          ),
        ),
      ),
    );
  }
}
