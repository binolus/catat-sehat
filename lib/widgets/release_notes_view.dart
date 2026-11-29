import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

enum _NoteBlockType { heading, bullet, subBullet, paragraph }

class _NoteBlock {
  final _NoteBlockType type;
  final String text;

  const _NoteBlock(this.type, this.text);
}

/// Lightweight, user-friendly Markdown renderer for GitHub Release notes.
/// Converts `###` headings, `-`/`*` bullets, nested bullets, `**bold**`, `*italic*`,
/// and `` `code` `` into clean readable Flutter typography without raw Markdown symbols.
class ReleaseNotesView extends StatelessWidget {
  final String markdown;
  final bool hideTechnicalSection;

  const ReleaseNotesView({
    super.key,
    required this.markdown,
    this.hideTechnicalSection = true,
  });

  static List<TextSpan> parseInlineSpans(
    String text, {
    required TextStyle baseStyle,
    required TextStyle boldStyle,
    required TextStyle italicStyle,
    required TextStyle codeStyle,
  }) {
    final spans = <TextSpan>[];
    final pattern = RegExp(
      r'\*\*(.+?)\*\*|`([^`]+?)`|\*(?!\s)(.+?)(?<!\s)\*',
    );
    int lastIndex = 0;

    for (final match in pattern.allMatches(text)) {
      if (match.start > lastIndex) {
        spans.add(
          TextSpan(
            text: text.substring(lastIndex, match.start),
            style: baseStyle,
          ),
        );
      }
      if (match.group(1) != null) {
        spans.add(TextSpan(text: match.group(1), style: boldStyle));
      } else if (match.group(2) != null) {
        spans.add(TextSpan(text: match.group(2), style: codeStyle));
      } else if (match.group(3) != null) {
        spans.add(TextSpan(text: match.group(3), style: italicStyle));
      }
      lastIndex = match.end;
    }

    if (lastIndex < text.length) {
      spans.add(TextSpan(text: text.substring(lastIndex), style: baseStyle));
    }

    if (spans.isEmpty) {
      spans.add(TextSpan(text: text, style: baseStyle));
    }
    return spans;
  }

  List<_NoteBlock> _parseBlocks(String raw) {
    final blocks = <_NoteBlock>[];
    final lines = raw.replaceAll('\r\n', '\n').split('\n');
    bool skippingTechnical = false;

    for (final rawLine in lines) {
      final trimmed = rawLine.trim();
      if (trimmed.isEmpty || trimmed == '---' || trimmed == '***') {
        continue;
      }

      // Headings: #, ##, ###
      final headingMatch = RegExp(r'^#{1,4}\s+(.+)$').firstMatch(trimmed);
      if (headingMatch != null) {
        final title = headingMatch.group(1)!.trim();
        final lower = title.toLowerCase();
        if (hideTechnicalSection &&
            (lower.contains('verifikasi apk') ||
                lower.contains('checksum') ||
                lower.contains('sha-256'))) {
          skippingTechnical = true;
          continue;
        }
        skippingTechnical = false;
        blocks.add(_NoteBlock(_NoteBlockType.heading, title));
        continue;
      }

      if (skippingTechnical) continue;

      // Indented sub-bullet (2+ spaces before - or *)
      final subBulletMatch = RegExp(r'^\s{2,}[-*•]\s+(.+)$').firstMatch(rawLine);
      if (subBulletMatch != null) {
        blocks.add(
          _NoteBlock(_NoteBlockType.subBullet, subBulletMatch.group(1)!.trim()),
        );
        continue;
      }

      // Top-level bullet (- , * , • )
      final bulletMatch = RegExp(r'^[-*•]\s+(.+)$').firstMatch(trimmed);
      if (bulletMatch != null) {
        blocks.add(
          _NoteBlock(_NoteBlockType.bullet, bulletMatch.group(1)!.trim()),
        );
        continue;
      }

      blocks.add(_NoteBlock(_NoteBlockType.paragraph, trimmed));
    }

    return blocks;
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final blocks = _parseBlocks(markdown);
    if (blocks.isEmpty) {
      return Text(
        'Pembaruan performa dan perbaikan bug.',
        style: TextStyle(fontSize: 13, color: cs.textSecondary),
      );
    }

    final baseStyle = TextStyle(
      fontSize: 13,
      height: 1.45,
      color: cs.textPrimary,
    );
    final codeStyle = TextStyle(
      fontSize: 12.2,
      height: 1.4,
      fontWeight: FontWeight.w600,
      color: cs.primary,
      backgroundColor: cs.primary.withValues(alpha: 0.10),
    );

    Widget richText(String text, {TextStyle? customBase}) {
      final b = customBase ?? baseStyle;
      return RichText(
        text: TextSpan(
          children: parseInlineSpans(
            text,
            baseStyle: b,
            boldStyle: b.copyWith(fontWeight: FontWeight.w700),
            italicStyle: b.copyWith(fontStyle: FontStyle.italic),
            codeStyle: codeStyle,
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < blocks.length; i++) ...[
          if (i > 0)
            SizedBox(
              height: blocks[i].type == _NoteBlockType.heading ? 12 : 6,
            ),
          switch (blocks[i].type) {
            _NoteBlockType.heading => Text(
                blocks[i].text,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: cs.primary,
                ),
              ),
            _NoteBlockType.bullet => Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 6, right: 8),
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: cs.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  Expanded(child: richText(blocks[i].text)),
                ],
              ),
            _NoteBlockType.subBullet => Padding(
                padding: const EdgeInsets.only(left: 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 6, right: 8),
                      child: Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: cs.textSecondary, width: 1.2),
                        ),
                      ),
                    ),
                    Expanded(
                      child: richText(
                        blocks[i].text,
                        customBase: baseStyle.copyWith(
                          fontSize: 12.6,
                          color: cs.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            _NoteBlockType.paragraph => richText(blocks[i].text),
          },
        ],
      ],
    );
  }
}
