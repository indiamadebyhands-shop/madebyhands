import 'package:flutter/material.dart';
import 'package:madebyhands/core/legal/legal_info.dart';
import 'package:madebyhands/core/legal/privacy_text.dart';
import 'package:madebyhands/core/legal/terms_text.dart';

/// One of the two legal documents. Buyers and creators read the same text.
enum LegalDocument {
  terms(
    'Terms & conditions',
    'MadeByHands Terms and Conditions',
    termsVersion,
    termsEffectiveDate,
    'Applies to madebyhands.shop and the MadeByHands Android, iOS and web apps',
    termsSections,
  ),
  privacy(
    'Privacy policy',
    'MadeByHands Privacy Policy',
    privacyVersion,
    privacyEffectiveDate,
    privacyAppliesTo,
    privacySections,
  );

  final String shortTitle;
  final String title;
  final String version;
  final String effectiveDate;
  final String appliesTo;
  final List<TermsSection> sections;
  const LegalDocument(
    this.shortTitle,
    this.title,
    this.version,
    this.effectiveDate,
    this.appliesTo,
    this.sections,
  );

  String get versionLine => effectiveDate.trim().isEmpty
      ? 'Version $version'
      : 'Version $version  |  Effective ${effectiveDate.trim()}';
}

/// A legal document laid out for reading on a phone. Each side of the app
/// passes its own colours.
class TermsDocument extends StatelessWidget {
  final LegalDocument document;
  final Color headingColor;
  final Color bodyColor;
  final Color mutedColor;

  const TermsDocument({
    super.key,
    this.document = LegalDocument.terms,
    required this.headingColor,
    required this.bodyColor,
    required this.mutedColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          document.title,
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.bold,
            color: headingColor,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          document.versionLine,
          style: TextStyle(fontSize: 12, color: mutedColor),
        ),
        const SizedBox(height: 4),
        Text(
          document.appliesTo,
          style: TextStyle(fontSize: 12, color: mutedColor),
        ),
        const SizedBox(height: 14),
        Divider(height: 1, color: mutedColor.withValues(alpha: 0.4)),
        const SizedBox(height: 18),
        for (final section in document.sections)
          _Section(
            section: section,
            headingColor: headingColor,
            bodyColor: bodyColor,
            mutedColor: mutedColor,
          ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  final TermsSection section;
  final Color headingColor;
  final Color bodyColor;
  final Color mutedColor;

  const _Section({
    required this.section,
    required this.headingColor,
    required this.bodyColor,
    required this.mutedColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              '${section.number}. ${section.title.toUpperCase()}',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: headingColor,
              ),
            ),
          ),
          const SizedBox(height: 8),
          for (final clause in section.clauses)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 38,
                    child: Text(
                      clause.number,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.55,
                        fontWeight: FontWeight.w600,
                        color: mutedColor,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      resolveTermsText(clause.text),
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.55,
                        color: bodyColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
