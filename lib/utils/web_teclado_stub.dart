import 'package:flutter/widgets.dart';

/// Fora do navegador (APK Android / IPA iOS), o foco nativo já abre o teclado
/// no primeiro toque sem intervenção adicional.
void garantirTecladoNoPrimeiroToqueWeb() {}

/// No-op fora do navegador: APK e IPA não precisam de ponte DOM.
Widget construirPonteTecladoWeb({
  required FocusNode focusNode,
  required bool ativo,
  String inputMode = 'numeric',
  ValueChanged<String>? onTextoDigitadoAntesDaTroca,
}) =>
    const SizedBox.shrink();
