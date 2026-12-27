import 'package:flutter/material.dart';

import 'screens/about_screen.dart';
import 'screens/courses_screen.dart';
import 'screens/home_screen.dart';
import 'screens/legal_screen.dart';
import 'screens/not_found_screen.dart';
import 'screens/signup_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/reset_password_screen.dart';
import 'screens/academic/academic_year_screen.dart';
import 'screens/academic/semester_screen.dart';
import 'screens/academic/subject_detail_screen.dart';
import 'screens/academic/chapter_lesson_screen.dart';
import 'screens/community/community_screen.dart';
import 'screens/community/post_detail_screen.dart';
import 'screens/community/create_post_screen.dart';
import 'screens/articles/articles_screen.dart';
import 'screens/articles/article_detail_screen.dart';
import 'screens/articles/create_article_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/profile/edit_profile_screen.dart';
import 'screens/admin/admin_dashboard_screen.dart';
import 'screens/resources_screen.dart';

/// Central route table. Query parameters are read on web deep links, e.g.
/// `/courses?category=Fiber%20Optics`.
abstract final class AppRouter {
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final uri = Uri.tryParse(settings.name ?? '/') ?? Uri(path: '/');
    final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();

    final Widget page;
    if (segments.isEmpty) {
      page = const HomeScreen();
    } else {
      switch (segments.first) {
        case 'courses' || 'course':
          page = CoursesScreen(
            initialCategory: uri.queryParameters['category'],
            initialQuery: uri.queryParameters['q'],
          );
        case 'join' || 'signup':
          page = SignupScreen(initialInterest: uri.queryParameters['interest']);
        case 'login' || 'signin':
          page = const LoginScreen();
        case 'register' || 'sign-up':
          page = const RegisterScreen();
        case 'reset-password' || 'reset':
          page = const ResetPasswordScreen();
        case 'about':
          page = const AboutScreen();
        case 'learning':
          page = const AcademicYearScreen();
        case 'year':
          page = segments.length > 1
              ? SemesterScreen(yearId: segments[1])
              : const AcademicYearScreen();
        case 'semester':
          page = segments.length > 1
              ? SubjectListScreen(semesterId: segments[1])
              : const AcademicYearScreen();
        case 'subject':
          page = segments.length > 1
              ? SubjectDetailScreen(subjectId: segments[1])
              : const AcademicYearScreen();
        case 'chapter':
          page = segments.length > 1
              ? ChapterLessonScreen(chapterId: segments[1])
              : const AcademicYearScreen();
        case 'lesson':
          page = segments.length > 1
              ? LessonDetailScreen(lessonId: segments[1])
              : const AcademicYearScreen();
        case 'community':
          page = const CommunityScreen();
        case 'post':
          page = segments.length > 1
              ? PostDetailScreen(postId: segments[1])
              : const CommunityScreen();
        case 'create-post':
          page = const CreatePostScreen();
        case 'articles':
          page = const ArticlesScreen();
        case 'article':
          page = segments.length > 1
              ? ArticleDetailScreen(slug: segments[1])
              : const ArticlesScreen();
        case 'create-article':
          page = const CreateArticleScreen();
        case 'profile':
          page = segments.length > 1
              ? ProfileScreen(userId: segments[1])
              : const ProfileScreen();
        case 'edit-profile':
          page = const EditProfileScreen();
        case 'admin':
          page = const AdminDashboardScreen();
        case 'resources':
          page = const ResourcesScreen();
        case 'privacy':
          page = const LegalScreen(document: LegalDocument.privacy);
        case 'terms':
          page = const LegalScreen(document: LegalDocument.terms);
        case 'code-of-conduct':
          page = const LegalScreen(document: LegalDocument.codeOfConduct);
        default:
          page = NotFoundScreen(path: uri.path);
      }
    }

    return PageRouteBuilder<void>(
      settings: settings,
      transitionDuration: const Duration(milliseconds: 280),
      reverseTransitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.012),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }
}
