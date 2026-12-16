import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';
import 'package:MyRoyal/base/festive/festive_config.dart';
import 'package:MyRoyal/base/festive/widgets/festive_header_background.dart';

Widget host(FestiveTheme? theme, {VoidCallback? onTap}) => MaterialApp(
      home: Scaffold(
        body: FestiveHeaderBackground(
          theme: theme,
          child: SizedBox(
            height: 80,
            child: TextButton(
              onPressed: onTap ?? () {},
              child: const Text('Selamat pagi'),
            ),
          ),
        ),
      ),
    );

void main() {
  testWidgets('no theme renders gradient only', (tester) async {
    await tester.pumpWidget(host(null));
    expect(find.byType(CachedNetworkImage), findsNothing);
    expect(find.byType(LottieBuilder), findsNothing);
    expect(find.byKey(FestiveHeaderBackground.scrimKey), findsNothing);
    expect(find.text('Selamat pagi'), findsOneWidget);
  });

  testWidgets('theme without header assets renders gradient only',
      (tester) async {
    await tester.pumpWidget(host(const FestiveTheme(accentColor: Colors.red)));
    expect(find.byType(CachedNetworkImage), findsNothing);
    expect(find.byKey(FestiveHeaderBackground.scrimKey), findsNothing);
  });

  testWidgets('header image url renders cached image and scrim',
      (tester) async {
    await tester.pumpWidget(host(const FestiveTheme(
        headerImageUrl: 'https://cdn.example/imlek_header.webp')));
    final image =
        tester.widget<CachedNetworkImage>(find.byType(CachedNetworkImage));
    expect(image.imageUrl, 'https://cdn.example/imlek_header.webp');
    expect(image.fit, BoxFit.cover);
    expect(find.byKey(FestiveHeaderBackground.scrimKey), findsOneWidget);
  });

  testWidgets('lottie url renders lottie', (tester) async {
    await tester.pumpWidget(host(const FestiveTheme(
        headerLottieUrl: 'https://cdn.example/lantern.json')));
    expect(find.byType(LottieBuilder), findsOneWidget);
  });

  testWidgets('child is always on top and tappable', (tester) async {
    var taps = 0;
    await tester.pumpWidget(host(
      const FestiveTheme(
        headerImageUrl: 'https://cdn.example/imlek_header.webp',
        headerLottieUrl: 'https://cdn.example/lantern.json',
      ),
      onTap: () => taps++,
    ));
    await tester.tap(find.text('Selamat pagi'));
    expect(taps, 1);
  });
}
