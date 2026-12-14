import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Arabic and English landing pages offer the same signed APK', () {
    final pages = File('docs/index.html')
        .readAsStringSync()
        .split('id="content-en"');
    expect(pages, hasLength(2));
    for (final page in pages) {
      expect(page, isNot(contains('SHA-256')));
      expect(page, isNot(contains('<td>iOS</td>')));
    }

    final download = RegExp(
      r'releases/download/v(\d+\.\d+\.\d+)/raff-v\1\.apk',
    );
    final size = RegExp(r'\(([\d,]+) (?:bytes|بايت)');

    for (final pattern in [download, size]) {
      final values = <String>{};
      for (final page in pages) {
        final matches = pattern.allMatches(page);
        expect(matches, isNotEmpty, reason: pattern.pattern);
        values.addAll(matches.map((match) => match.group(1)!));
      }
      expect(values, hasLength(1), reason: pattern.pattern);
    }
  });

  test(
    'Both landing galleries include the settings screen and valid images',
    () {
      final html = File('docs/index.html').readAsStringSync();
      final galleries = html
          .split('<div class="shots-row" data-shots>')
          .skip(1)
          .toList();
      expect(galleries, hasLength(2));
      for (final (index, gallery) in galleries.indexed) {
        final images = RegExp(r'src="(screenshots/[^"]+)"')
            .allMatches(gallery.split('</section>').first)
            .map((match) => match.group(1)!);
        final suffix = index == 0 ? '' : '-en';
        expect(images, contains('screenshots/05-settings$suffix.png'));
        for (final image in images) {
          expect(File('docs/$image').lengthSync(), greaterThan(0));
        }
      }
    },
  );

  test('Both download buttons in each language match the release tag', () {
    final pages = File('docs/index.html')
        .readAsStringSync()
        .split('id="content-en"');
    for (final page in pages) {
      final tag = RegExp(r'releases/tag/(v\d+\.\d+\.\d+)"')
          .allMatches(page)
          .single
          .group(1)!;
      final links = RegExp(r'releases/download/([^"]+)"').allMatches(page);
      expect(links.map((link) => link.group(1)), [
        '$tag/raff-$tag.apk',
        '$tag/raff-$tag.apk',
      ]);
      final labels = RegExp(r'— (v[\d.]+)</a>').allMatches(page);
      expect(labels.map((label) => label.group(1)), [tag, tag]);
    }
  });

  test('Both landing languages link the Raff privacy page', () {
    final pages = File('docs/index.html')
        .readAsStringSync()
        .split('id="content-en"');
    for (final page in pages) {
      expect(
        page,
        contains('https://husseinmohamed99.github.io/privacy/raff/'),
      );
      expect(page, isNot(contains('href="privacy.html"')));
    }
  });
}
