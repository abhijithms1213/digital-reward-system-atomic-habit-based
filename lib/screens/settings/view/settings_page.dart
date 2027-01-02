import 'package:drewardsystem/screens/home/view/widgets/home_ui.dart';
import 'package:flutter/material.dart';
import 'package:drewardsystem/screens/settings/viewmodel/settings_controller.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, this.controller = const SettingsController()});

  final SettingsController controller;

  BoxDecoration _card(List<Color> colors) => BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: colors,
    ),
    borderRadius: BorderRadius.circular(26),
    border: Border.all(color: Colors.white, width: 1.5),
    boxShadow: [
      BoxShadow(
        color: AppColors.primaryDark.withValues(alpha: .10),
        blurRadius: 20,
        offset: const Offset(0, 8),
      ),
    ],
  );

  Widget _badge(IconData icon, List<Color> colors, double size) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      gradient: LinearGradient(colors: colors),
      borderRadius: BorderRadius.circular(size * .34),
      border: Border.all(color: Colors.white, width: 2),
    ),
    child: Icon(icon, color: Colors.white, size: size * .5),
  );

  @override
  Widget build(BuildContext context) {
    return HomeBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          title: const Text(
            'Settings',
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: _card(const [
                AppColors.primary,
                AppColors.primaryDark,
              ]),
              child: Row(
                children: [
                  _badge(Icons.eco_rounded, const [
                    Color(0x33ffffff),
                    Color(0x66ffffff),
                  ], 64),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '90days',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'Small steps, every day',
                          style: TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            DecoratedBox(
              decoration: _card(const [Colors.white, Color(0xfff3fcf9)]),
              child: Material(
                type: MaterialType.transparency,
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(26),
                  ),
                  leading: _badge(Icons.info_outline_rounded, const [
                    Color(0xff7cc4f5),
                    Color(0xff3b9ae8),
                  ], 48),
                  title: const Text(
                    'About',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text('Learn more about 90days'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: controller.openAbout,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
