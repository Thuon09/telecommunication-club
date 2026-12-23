import 'package:flutter/material.dart';

import '../widgets/join_banner.dart';
import '../widgets/site_scaffold.dart';
import 'home/audience_section.dart';
import 'home/category_section.dart';
import 'home/featured_courses_section.dart';
import 'home/hero_section.dart';
import 'home/learning_paths_section.dart';
import 'home/why_club_section.dart';

/// Landing page. Each band lives in its own file under `screens/home/`.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const SiteScaffold(
      currentPath: '/',
      hero: HeroSection(),
      sections: [
        CategorySection(),
        FeaturedCoursesSection(),
        WhyClubSection(),
        LearningPathsSection(),
        AudienceSection(),
        JoinBannerSection(),
      ],
    );
  }
}
