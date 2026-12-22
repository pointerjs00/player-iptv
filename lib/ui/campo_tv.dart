import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'design/abanar.dart';

/// Um campo de texto que se usa com o comando da TV: receber o foco não abre o teclado no
/// ecrã (fica só de leitura até carregar em OK ou tocar), e as setas cima/baixo saem do campo
/// em vez de ficarem presas nele. Num campo de várias linhas, a escrever, cima/baixo movem o
/// cursor; Voltar (a tecla ou o "voltar" do sistema) acaba a edição e as setas voltam a mudar o foco.
class CampoTv extends StatefulWidget {
  const CampoTv({
    super.key,
    required this.decoration,
    this.onChanged,
    this.controller,
    this.minLines,
    this.maxLines = 1,
    this.autofocus = false,
    this.obscureText = false,
    this.focusNode,
    this.onSubmitted,
    this.textInputAction,
    this.aoSeta,
    this.aoDescer,
  });

  final InputDecoration decoration;
  final ValueChanged<String>? onChanged;
  final TextEditingController? controller;
  final int? minLines;
  final int? maxLines;
  final bool autofocus;

  /// Esconde o texto (passwords).
  final bool obscureText;

  /// O foco do campo, para o pôr nele de fora (sem ele, o campo tem um seu).
  final FocusNode? focusNode;

  /// Confirmado (Enter, OK do comando ou a ação do teclado no ecrã), com o texto do campo.
  final ValueChanged<String>? onSubmitted;

  /// A ação do teclado no ecrã («Concluído», «Pesquisar»…).
  final TextInputAction? textInputAction;

  /// ESQUERDA/DIREITA antes de o campo as tratar: recebe a tecla e se o campo está a escrever;
  /// devolve true se já tratou (por exemplo, saltou para o campo ao lado).
  final bool Function(LogicalKeyboardKey tecla, bool aEscrever)? aoSeta;

  /// BAIXO, antes da procura do costume: devolve true se já levou o foco para algum lado.
  final bool Function()? aoDescer;

  @override
  State<CampoTv> createState() => _CampoTvState();
}

class _CampoTvState extends State<CampoTv> {
  FocusNode? _proprio;
  FocusNode get _foco => widget.focusNode ?? (_proprio ??= FocusNode());
  bool _aEscrever = false;

  @override
  void initState() {
    super.initState();
    _foco.addListener(_mudouFoco);
  }

  @override
  void didUpdateWidget(CampoTv old) {
    super.didUpdateWidget(old);
    if (old.focusNode != widget.focusNode) {
      (old.focusNode ?? _proprio)?.removeListener(_mudouFoco);
      _foco.addListener(_mudouFoco);
    }
  }

  void _mudouFoco() {
    if (!_foco.hasFocus && _aEscrever) {
      setState(() => _aEscrever = false);
    } else if (_foco.hasFocus && !_aEscrever && defaultTargetPlatform == TargetPlatform.windows) {
      // com um teclado a sério não há nada a abrir: chegar ao campo (Tab, Ctrl+F) já é escrever
      setState(() => _aEscrever = true);
    }
  }

  @override
  void dispose() {
    _foco.removeListener(_mudouFoco);
    _proprio?.dispose();
    super.dispose();
  }

  void _escrever() {
    setState(() => _aEscrever = true);
    // o campo deixa de ser só de leitura no próximo frame: aí pede-se o teclado
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _foco.hasFocus) SystemChannels.textInput.invokeMethod<void>('TextInput.show');
    });
  }

  void _pararDeEscrever() {
    setState(() => _aEscrever = false);
    SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
  }

  /// Num campo de várias linhas, o cursor já não tem para onde ir nessa direção: a seta sai do campo
  /// (na TV, fechado o teclado, ↓ vai logo aos botões por baixo).
  bool _naPonta({required bool baixo}) {
    if (defaultTargetPlatform == TargetPlatform.windows) return false; // aí o Tab é que sai
    final v = widget.controller?.value;
    if (v == null || !v.selection.isValid || !v.selection.isCollapsed) return false;
    return v.selection.extentOffset == (baixo ? v.text.length : 0);
  }

  KeyEventResult _tecla(FocusNode _, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    if (_aEscrever && (k == LogicalKeyboardKey.goBack || k == LogicalKeyboardKey.escape)) {
      // Voltar fecha o teclado (não a página/diálogo) e devolve as setas à navegação
      _pararDeEscrever();
      return KeyEventResult.handled;
    }
    if ((k == LogicalKeyboardKey.arrowLeft || k == LogicalKeyboardKey.arrowRight) &&
        (widget.aoSeta?.call(k, _aEscrever) ?? false)) {
      return KeyEventResult.handled;
    }
    final variasLinhas = widget.maxLines != 1;
    // Enter físico a escrever, num campo de uma linha: confirma (o teclado físico não manda a ação
    // «Concluído»; no Windows é assim que se confirma)
    if (_aEscrever &&
        !variasLinhas &&
        widget.onSubmitted != null &&
        (k == LogicalKeyboardKey.enter || k == LogicalKeyboardKey.numpadEnter)) {
      _pararDeEscrever();
      widget.onSubmitted!(widget.controller?.text ?? '');
      return KeyEventResult.handled;
    }
    if ((k == LogicalKeyboardKey.arrowDown || k == LogicalKeyboardKey.arrowUp) &&
        !(variasLinhas && _aEscrever && !_naPonta(baixo: k == LogicalKeyboardKey.arrowDown))) {
      if (k == LogicalKeyboardKey.arrowDown && (widget.aoDescer?.call() ?? false)) return KeyEventResult.handled;
      final moveu =
          _foco.focusInDirection(k == LogicalKeyboardKey.arrowDown ? TraversalDirection.down : TraversalDirection.up);
      // sem nada nessa direção, quem está à volta decide (por exemplo CIMA no topo de uma secção
      // vai à barra das secções)
      return moveu ? KeyEventResult.handled : KeyEventResult.ignored;
    }
    // sem estar a escrever, ESQUERDA/DIREITA também saem do campo (numa barra com botões ao lado)
    if (!_aEscrever && (k == LogicalKeyboardKey.arrowLeft || k == LogicalKeyboardKey.arrowRight)) {
      final moveu = _foco.focusInDirection(
          k == LogicalKeyboardKey.arrowLeft ? TraversalDirection.left : TraversalDirection.right);
      return moveu ? KeyEventResult.handled : KeyEventResult.ignored;
    }
    if (!_aEscrever &&
        (k == LogicalKeyboardKey.select || k == LogicalKeyboardKey.enter || k == LogicalKeyboardKey.gameButtonA)) {
      _escrever();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    // a escrever, o Voltar do sistema (no Android TV o IME come a tecla BACK e a app só recebe o
    // "voltar") acaba a edição em vez de fechar a página/diálogo; sem escrever, volta normalmente
    return PopScope(
      canPop: !_aEscrever,
      onPopInvokedWithResult: (fechou, _) {
        if (!fechou && _aEscrever) _pararDeEscrever();
      },
      child: Focus(
        onKeyEvent: _tecla,
        skipTraversal: true,
        canRequestFocus: false,
        child: Abanar(motivo: widget.decoration.errorText, child: TextField(
          focusNode: _foco,
          controller: widget.controller,
          minLines: widget.minLines,
          maxLines: widget.maxLines,
          autofocus: widget.autofocus,
          obscureText: widget.obscureText,
          readOnly: !_aEscrever,
          decoration: widget.decoration,
          onTap: _aEscrever ? null : _escrever,
          onChanged: widget.onChanged,
          textInputAction: widget.textInputAction,
          // por omissão, o ✓ do teclado no ecrã tira o foco ao campo e, com o comando, a seta seguinte
          // recomeça no topo do ecrã: aqui só se acaba de escrever. («Seguinte» passa ao outro campo.)
          onEditingComplete: widget.textInputAction == TextInputAction.next ? null : _pararDeEscrever,
          onSubmitted: (v) {
            setState(() => _aEscrever = false);
            widget.onSubmitted?.call(v);
          },
        )),
      ),
    );
  }
}

/// O foco está num campo de texto a escrever (não só de leitura): as teclas do comando (Voltar,
/// Menu) ficam para o campo.
bool focoAEscrever() {
  final contexto = FocusManager.instance.primaryFocus?.context;
  final campo = contexto?.widget is EditableText
      ? contexto!.widget as EditableText
      : contexto?.findAncestorWidgetOfExactType<EditableText>();
  return campo != null && !campo.readOnly;
}
