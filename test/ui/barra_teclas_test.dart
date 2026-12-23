import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:player_iptv/ui/design/barra_teclas.dart';
import 'package:player_iptv/ui/design/ecra.dart';

import 'apoio_telemovel.dart';

/// A barra de teclas só na TV e no computador.
void main() {
  group('barra de teclas', () {
    Future<void> montar(WidgetTester t) async {
      await t.pumpWidget(appTelemovel(const Scaffold(body: BarraTeclas([('OK', 'abrir')]))));
    }

    testWidgets('no telemóvel (Android, não TV) não aparece', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      await montar(t);
      debugDefaultTargetPlatformOverride = null;
      expect(find.text('abrir'), findsNothing);
    });

    testWidgets('no Windows aparece', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      await montar(t);
      debugDefaultTargetPlatformOverride = null;
      expect(find.text('abrir'), findsOneWidget);
    });

    testWidgets('na TV aparece', (t) async {
      EcraTv.nativo = true;
      addTearDown(() => EcraTv.nativo = false);
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      await montar(t);
      debugDefaultTargetPlatformOverride = null;
      expect(find.text('abrir'), findsOneWidget);
    });
  });
}
