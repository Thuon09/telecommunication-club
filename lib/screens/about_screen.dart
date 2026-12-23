import 'package:flutter/material.dart';

import '../widgets/join_banner.dart';
import '../widgets/site_scaffold.dart';
import 'about/about_hero.dart';
import 'about/faq_section.dart';
import 'about/mission_section.dart';
import 'about/values_section.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const SiteScaffold(
      currentPath: '/about',
      hero: AboutHero(),
      sections: [
        MissionSection(),
        ValuesSection(),
        FaqSection(),
        JoinBannerSection(),
      ],
    );
  }
}
