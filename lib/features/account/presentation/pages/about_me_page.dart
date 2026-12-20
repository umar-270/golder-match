import 'package:flutter/material.dart';

import 'about_me_view.dart';

/// About Me opened from Edit Profile.
class AboutMePage extends StatelessWidget {
  const AboutMePage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(body: SafeArea(child: AboutMeView(onBack: () => Navigator.pop(context))));
}
