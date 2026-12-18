import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Força a aplicação síncrona do foco do [TextField] ainda dentro do evento de
/// toque e sinaliza o `index.html` para reforçar o foco no `touchend`/`click`.
///
/// No Flutter Web (CanvasKit), o primeiro toque em um campo sem foco chama
/// `focusNode.requestFocus()`, cujo [FocusManager] adia a aplicação (e portanto
/// a criação e o `.focus()` do `<input class="flt-text-editing">`) para uma
/// microtask. No PWA do iOS (Safari/WebKit), focar fora do gesto síncrono deixa
/// o campo focado na tela (borda ativa) sem puxar o teclado até o segundo toque.
void garantirTecladoNoPrimeiroToqueWeb() {
  if (SchedulerBinding.instance.schedulerPhase !=
      SchedulerPhase.persistentCallbacks) {
    FocusManager.instance.applyFocusChangesIfNeeded();
  }
  try {
    final fn = globalContext.getProperty<JSFunction?>(
      '__sinalizarToqueCampo'.toJS,
    );
    fn?.callAsFunction();
  } catch (_) {}
}
