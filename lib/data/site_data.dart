import 'package:flutter/material.dart';

class Feature {
  const Feature({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;
}

class LearningPath {
  const LearningPath({
    required this.step,
    required this.title,
    required this.description,
    required this.meta,
    required this.icon,
  });

  final String step;
  final String title;
  final String description;
  final String meta;
  final IconData icon;
}

class Faq {
  const Faq({required this.question, required this.answer});

  final String question;
  final String answer;
}

class ValueItem {
  const ValueItem({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;
}

const List<Feature> clubFeatures = [
  Feature(
    icon: Icons.account_tree_outlined,
    title: 'Organised by your curriculum',
    description:
        'Subjects are grouped by academic year and semester, with their code, credits and professor shown where available.',
  ),
  Feature(
    icon: Icons.folder_open_rounded,
    title: 'Slides and PDFs in one place',
    description:
        'Lecture slides and PDF notes are attached to the subject or chapter they belong to, so you do not have to hunt through folders.',
  ),
  Feature(
    icon: Icons.people_outline_rounded,
    title: 'Built for different learners',
    description:
        'Use it to follow your university syllabus, revisit a topic as an engineer, or simply understand how networks work.',
  ),
  Feature(
    icon: Icons.lock_open_rounded,
    title: 'Free and open to browse',
    description:
        'No payment is required and there are no certificates or attendance requirements. Open a subject and start studying.',
  ),
];

const List<LearningPath> learningPaths = [
  LearningPath(
    step: '01',
    title: 'Choose your year',
    description:
        'Open the learning hub and pick an academic year and semester. Every subject is listed with the details available in the curriculum.',
    meta: 'Step 01 · Browse',
    icon: Icons.explore_outlined,
  ),
  LearningPath(
    step: '02',
    title: 'Open a subject',
    description:
        'Each subject page lists its chapters, lessons and any slides or PDF files uploaded for that subject.',
    meta: 'Step 02 · Study',
    icon: Icons.menu_book_outlined,
  ),
  LearningPath(
    step: '03',
    title: 'Read, download and share',
    description:
        'Open PDFs in your browser or download slide decks. Engineers and admins can add materials to the right subject or chapter.',
    meta: 'Step 03 · Learn together',
    icon: Icons.folder_shared_outlined,
  ),
];

const List<Faq> faqs = [
  Faq(
    question: 'What is this site?',
    answer:
        'It is a free learning hub for telecom engineering students, engineers and anyone interested in the field. It brings the curriculum — academic years, semesters, subjects, chapters and lessons — into one place, together with study files such as slides and PDFs.',
  ),
  Faq(
    question: 'Is it free?',
    answer:
        'Yes. Browsing the curriculum and study resources is free. The site does not sell courses, issue certificates or require payment details.',
  ),
  Faq(
    question: 'Do I need an account?',
    answer:
        'No. You can browse academic years, subjects and chapters without signing in. An account is only needed for community features, and engineer or admin accounts can upload study materials.',
  ),
  Faq(
    question: 'Where are the PDFs and slides?',
    answer:
        'Files are stored as resources and linked to a subject or chapter. Open the subject or chapter page and the uploaded slides and PDFs appear in its Resources section. PDFs open in a new tab; PowerPoint files download.',
  ),
  Faq(
    question: 'How do I upload a PDF or slide deck?',
    answer:
        'If your account has the engineer or admin role, open the subject or chapter, press “Upload slides / PDF”, enter a title, choose the type and pick the file. The file is stored and linked automatically.',
  ),
  Faq(
    question: 'Can I use the materials for my studies?',
    answer:
        'Yes, for personal study and revision. Please respect the rights of the original authors and credit the source when you share notes or slides.',
  ),
];

const List<ValueItem> clubValues = [
  ValueItem(
    icon: Icons.lightbulb_outline_rounded,
    title: 'Curiosity first',
    description:
        'There is no such thing as a silly question. We explain the why before the acronym.',
  ),
  ValueItem(
    icon: Icons.menu_book_outlined,
    title: 'Clarity over jargon',
    description:
        'Subjects, chapters and materials are named the way students and engineers actually use them.',
  ),
  ValueItem(
    icon: Icons.public_rounded,
    title: 'Open access',
    description:
        'Studying telecom engineering should not depend on paying for yet another course.',
  ),
  ValueItem(
    icon: Icons.folder_shared_outlined,
    title: 'Share what helps',
    description:
        'Slides and notes belong next to the topic they explain, so the next learner can find them.',
  ),
];

const List<String> memberBenefits = [
  'Browse subjects by academic year and semester',
  'Open chapters and lessons for every subject',
  'Read PDFs and download lecture slides',
  'Keep your learning profile and interests in one place',
  'Add materials to subjects if you are an engineer or admin',
];
