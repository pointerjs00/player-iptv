import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:player_iptv/dados/biblioteca.dart';
import 'package:player_iptv/dados/preferencias.dart';
import 'package:player_iptv/modelo/conta.dart';
import 'package:player_iptv/janelas/sinal_player.dart';
import 'package:player_iptv/verificar/pausa_player.dart';
import 'package:player_iptv/verificar/servico.dart';

void main() {
  late Directory pasta;
  late ServicoVerificacao s;
  late SinalPlayer sinal;
  final dono = Object();

  setUp(() async {
    pasta = Directory.systemTemp.createTempSync('pausa');
    s = ServicoVerificacao(await Biblioteca.abrir(pasta));
    sinal = SinalPlayer();
  });
  tearDown(() {
    try {
      pasta.deleteSync(recursive: true);
    } on FileSystemException {/* Windows */}
  });

  testWidgets('abrir pausa logo; fechar só retoma ao fim de 10 s', (t) async {
    final p = PausaDuranteOPlayer(s, sinal);
    addTearDown(p.dispose);
    expect(s.emPausa, isFalse);
    sinal.abrir(dono);
    expect(s.emPausa, isTrue);
    sinal.fechar(dono);
    await t.pump(const Duration(seconds: 9));
    expect(s.emPausa, isTrue);
    await t.pump(const Duration(seconds: 2));
    expect(s.emPausa, isFalse);
  });

  testWidgets('com o player já aberto ao criar, começa em pausa', (t) async {
    sinal.abrir(dono);
    final p = PausaDuranteOPlayer(s, sinal);
    addTearDown(p.dispose);
    expect(s.emPausa, isTrue);
  });

  testWidgets('sair de um canal e abrir logo outro não retoma pelo meio', (t) async {
    final p = PausaDuranteOPlayer(s, sinal);
    addTearDown(p.dispose);
    sinal.abrir(dono);
    sinal.fechar(dono);
    await t.pump(const Duration(seconds: 5));
    sinal.abrir(dono);
    await t.pump(const Duration(seconds: 30));
    expect(s.emPausa, isTrue);
  });

  testWidgets('«Continuar já» vale até fechar o player; o próximo canal volta a pausar', (t) async {
    final p = PausaDuranteOPlayer(s, sinal);
    addTearDown(p.dispose);
    sinal.abrir(dono);
    s.retomar();
    sinal.abrir(dono); // trocar de canal na mesma janela
    expect(s.emPausa, isFalse);
    sinal.fechar(dono);
    await t.pump(const Duration(seconds: 11));
    sinal.abrir(dono);
    expect(s.emPausa, isTrue);
  });

  testWidgets('desligada em «Como verificar» não pausa; desligar a meio retoma logo e ligar pausa', (t) async {
    final prefs = Preferencias.omissao()..pausarAoVer = false;
    final p = PausaDuranteOPlayer(s, sinal, preferencias: prefs);
    addTearDown(p.dispose);
    sinal.abrir(dono);
    expect(s.emPausa, isFalse);
    prefs.pausarAoVer = true;
    expect(s.emPausa, isTrue);
    prefs.pausarAoVer = false;
    expect(s.emPausa, isFalse);
    s.pausar();
    prefs.volume = 10; // outra preferência não mexe na pausa
    expect(s.emPausa, isTrue);
  });

  testWidgets('sabendo a lista que se vê, só o servidor dela espera; volta 10 s depois de fechar', (t) async {
    final p = PausaDuranteOPlayer(s, sinal);
    addTearDown(p.dispose);
    final c1 = contaDeLinha('http://um.pt/get.php?username=u&password=p')!, c2 = contaDeLinha('http://dois.pt/get.php?username=u&password=p')!;
    sinal.abrir(dono, conta: c1);
    expect((s.emPausa, s.aVer), (false, c1));
    sinal.abrir(dono, conta: c2);
    expect(s.aVer, c2);
    sinal.fechar(dono);
    await t.pump(const Duration(seconds: 9));
    expect(s.aVer, c2);
    await t.pump(const Duration(seconds: 2));
    expect(s.aVer, isNull);
  });

  testWidgets('depois de dispose o sinal não faz nada e não ficam temporizadores', (t) async {
    final p = PausaDuranteOPlayer(s, sinal);
    sinal.abrir(dono);
    sinal.fechar(dono); // com a espera a correr
    p.dispose();
    s.retomar();
    sinal.abrir(dono);
    expect(s.emPausa, isFalse);
  });
}
