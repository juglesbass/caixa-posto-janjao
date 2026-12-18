import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

bool? _cacheEhDispositivoToqueMovel;

bool _ehDispositivoToqueMovel() {
  final cached = _cacheEhDispositivoToqueMovel;
  if (cached != null) return cached;
  try {
    final nav = globalContext.getProperty<JSObject?>('navigator'.toJS);
    final ua = (nav?.getProperty<JSString?>('userAgent'.toJS)?.toDart) ?? '';
    final platform =
        (nav?.getProperty<JSString?>('platform'.toJS)?.toDart) ?? '';
    final touchPoints =
        (nav?.getProperty<JSNumber?>('maxTouchPoints'.toJS)?.toDartInt) ?? 0;

    final ehIOS = RegExp(r'iP(ad|hone|od)').hasMatch(ua) ||
        (platform == 'MacIntel' && touchPoints > 1);
    final ehAndroid = ua.contains('Android');
    _cacheEhDispositivoToqueMovel = ehIOS || ehAndroid;
  } catch (_) {
    _cacheEhDispositivoToqueMovel = false;
  }
  return _cacheEhDispositivoToqueMovel!;
}

/// Garante que o foco pendente no [FocusManager] seja aplicado sincronamente
/// fora da fase de build.
void garantirTecladoNoPrimeiroToqueWeb() {
  if (SchedulerBinding.instance.schedulerPhase !=
      SchedulerPhase.persistentCallbacks) {
    FocusManager.instance.applyFocusChangesIfNeeded();
  }
}

/// Constrói a camada transparente de `<input>` nativo que recebe o primeiro
/// toque no PWA mobile e transfere o foco ao [focusNode] do Flutter mantendo o
/// teclado virtual aberto.
Widget construirPonteTecladoWeb({
  required FocusNode focusNode,
  required bool ativo,
  String inputMode = 'numeric',
  ValueChanged<String>? onTextoDigitadoAntesDaTroca,
}) {
  if (!ativo || !_ehDispositivoToqueMovel()) {
    return const SizedBox.shrink();
  }
  return _PonteTecladoWeb(
    focusNode: focusNode,
    inputMode: inputMode,
    onTextoDigitadoAntesDaTroca: onTextoDigitadoAntesDaTroca,
  );
}

class _PonteTecladoWeb extends StatefulWidget {
  final FocusNode focusNode;
  final String inputMode;
  final ValueChanged<String>? onTextoDigitadoAntesDaTroca;

  const _PonteTecladoWeb({
    required this.focusNode,
    required this.inputMode,
    this.onTextoDigitadoAntesDaTroca,
  });

  @override
  State<_PonteTecladoWeb> createState() => _PonteTecladoWebState();
}

class _PonteTecladoWebState extends State<_PonteTecladoWeb> {
  bool _transferiu = false;
  Timer? _fallbackFocusTimer;

  @override
  void dispose() {
    _fallbackFocusTimer?.cancel();
    _fallbackFocusTimer = null;
    super.dispose();
  }

  void _configurarElementoInput(Object rawElement) {
    final input = rawElement as JSObject;

    input.setProperty('type'.toJS, 'text'.toJS);
    input.callMethod<JSAny?>(
      'setAttribute'.toJS,
      'inputmode'.toJS,
      widget.inputMode.toJS,
    );
    input.callMethod<JSAny?>(
      'setAttribute'.toJS,
      'autocomplete'.toJS,
      'off'.toJS,
    );
    input.callMethod<JSAny?>(
      'setAttribute'.toJS,
      'autocorrect'.toJS,
      'off'.toJS,
    );
    input.callMethod<JSAny?>(
      'setAttribute'.toJS,
      'autocapitalize'.toJS,
      'off'.toJS,
    );
    input.callMethod<JSAny?>(
      'setAttribute'.toJS,
      'spellcheck'.toJS,
      'false'.toJS,
    );
    input.callMethod<JSAny?>(
      'setAttribute'.toJS,
      'aria-hidden'.toJS,
      'true'.toJS,
    );
    input.setProperty('tabIndex'.toJS, (-1).toJS);

    final style = input.getProperty<JSObject?>('style'.toJS);
    if (style != null) {
      style.setProperty(
        'cssText'.toJS,
        'display:block;'
        'width:100%;'
        'height:100%;'
        'margin:0;'
        'padding:0;'
        'border:0;'
        'outline:none;'
        'background:transparent;'
        'color:transparent;'
        'caret-color:transparent;'
        'font-size:24px;'
        'line-height:1;'
        'opacity:0.01;'
        'box-sizing:border-box;'
        '-webkit-appearance:none;'
        'appearance:none;'
        '-webkit-user-select:text;'
        'user-select:text;'
        '-webkit-tap-highlight-color:transparent;'
        'touch-action:manipulation;'.toJS,
      );
    }

    // Impede que pointerdown/pointerup deste primeiro toque subam para o
    // <flutter-view> e façam o Flutter desmontar a ponte ou criar o
    // flt-text-editing em (-9999, -9999) ANTES do focus/click nativo do Safari.
    // Sem preventDefault(): o Safari trata o toque como um <input> comum e
    // abre o teclado nativamente já no primeiro clique.
    final pararPropagacao = ((JSObject event) {
      try {
        event.callMethod<JSAny?>('stopPropagation'.toJS);
      } catch (_) {}
    }).toJS;
    input.callMethod<JSAny?>(
      'addEventListener'.toJS,
      'pointerdown'.toJS,
      pararPropagacao,
    );
    input.callMethod<JSAny?>(
      'addEventListener'.toJS,
      'pointerup'.toJS,
      pararPropagacao,
    );

    // Rede de segurança: se algum dígito entrar antes da conclusão da troca,
    // repassa ao campo do Flutter para nada se perder.
    final onInput = ((JSObject _) {
      try {
        final valor = (input.getProperty<JSString?>('value'.toJS)?.toDart) ?? '';
        if (valor.isNotEmpty) {
          input.setProperty('value'.toJS, ''.toJS);
          widget.onTextoDigitadoAntesDaTroca?.call(valor);
        }
      } catch (_) {}
    }).toJS;
    input.callMethod<JSAny?>('addEventListener'.toJS, 'input'.toJS, onInput);

    // Caminho principal: dentro do evento `click` confiável do próprio <input>,
    // quando o Safari já está abrindo o teclado virtual.
    final onClick = ((JSObject event) {
      try {
        event.callMethod<JSAny?>('stopPropagation'.toJS);
      } catch (_) {}
      _transferirFocoParaFlutter(input);
    }).toJS;
    input.callMethod<JSAny?>('addEventListener'.toJS, 'click'.toJS, onClick);

    // Fallback: caso `focus` dispare sem um `click` subsequente (ex.: navegação
    // pelo teclado do iOS), conclui a transferência logo após o teclado iniciar.
    final onFocus = ((JSObject _) {
      if (_transferiu || !mounted) return;
      _fallbackFocusTimer?.cancel();
      _fallbackFocusTimer = Timer(const Duration(milliseconds: 120), () {
        if (!_transferiu && mounted) {
          _transferirFocoParaFlutter(input);
        }
      });
    }).toJS;
    input.callMethod<JSAny?>('addEventListener'.toJS, 'focus'.toJS, onFocus);
  }

  void _transferirFocoParaFlutter(JSObject bridgeInput) {
    if (_transferiu || !mounted) return;
    _transferiu = true;
    _fallbackFocusTimer?.cancel();
    _fallbackFocusTimer = null;

    widget.focusNode.requestFocus();
    garantirTecladoNoPrimeiroToqueWeb();

    try {
      final fn = globalContext.getProperty<JSFunction?>(
        '__concluirTrocaTecladoWeb'.toJS,
      );
      fn?.callAsFunction(null, bridgeInput);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return HtmlElementView.fromTagName(
      tagName: 'input',
      isVisible: false,
      onElementCreated: _configurarElementoInput,
    );
  }
}
