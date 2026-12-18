import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_texto.dart';
import '../utils/currency_formatter.dart';
import '../utils/web_teclado.dart';

/// O campo do valor da venda, com o botão Lançar colado nele.
///
/// É o mesmo na tela Início e no lançamento rápido do "+", para os dois
/// lugares onde se lança dinheiro terem a mesma cara e o mesmo jeito. O botão
/// fica dentro do campo de propósito: o teclado numérico do iPhone não tem
/// tecla de confirmar, e colado no valor ele nunca some atrás do teclado.
class CampoValorVenda extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final bool autofocus;

  /// Mostra o botão Lançar — só quando há valor digitado.
  final bool podeLancar;

  /// Desliga o botão enquanto um lançamento está sendo gravado, para um toque
  /// duplo não lançar duas vezes.
  final bool enviando;

  final String? erro;
  final ValueChanged<String> onChanged;
  final VoidCallback onLancar;

  /// Limpa o valor digitado em um toque (ex.: após somar atalho errado).
  final VoidCallback? onLimpar;

  /// Rótulo do campo. Na correção de um lançamento vira só "Valor".
  final String rotulo;

  const CampoValorVenda({
    super.key,
    required this.controller,
    this.focusNode,
    this.autofocus = false,
    required this.podeLancar,
    this.enviando = false,
    this.erro,
    required this.onChanged,
    required this.onLancar,
    this.onLimpar,
    this.rotulo = 'Valor da Venda',
  });

  @override
  State<CampoValorVenda> createState() => _CampoValorVendaState();
}

class _CampoValorVendaState extends State<CampoValorVenda> {
  FocusNode? _ownFocusNode;

  FocusNode get _effectiveFocusNode =>
      widget.focusNode ?? (_ownFocusNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      _effectiveFocusNode.addListener(_aoMudarFocoWeb);
    }
  }

  @override
  void didUpdateWidget(covariant CampoValorVenda oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (kIsWeb && oldWidget.focusNode != widget.focusNode) {
      final antigo = oldWidget.focusNode ?? _ownFocusNode;
      antigo?.removeListener(_aoMudarFocoWeb);
      if (widget.focusNode != null) {
        _ownFocusNode?.dispose();
        _ownFocusNode = null;
      }
      _effectiveFocusNode.addListener(_aoMudarFocoWeb);
    }
  }

  @override
  void dispose() {
    if (kIsWeb) {
      (widget.focusNode ?? _ownFocusNode)?.removeListener(_aoMudarFocoWeb);
    }
    _ownFocusNode?.dispose();
    super.dispose();
  }

  void _aoMudarFocoWeb() {
    if (mounted) setState(() {});
  }

  void _repassarDigitosAntesDaTroca(String texto) {
    final digitos = texto.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitos.isEmpty) return;
    final atual = widget.controller.value;
    final combinado = '${atual.text}$digitos';
    final formatado = CurrencyInputFormatter().formatEditUpdate(
      atual,
      TextEditingValue(
        text: combinado,
        selection: TextSelection.collapsed(offset: combinado.length),
      ),
    );
    widget.controller.value = formatado;
    widget.onChanged(formatado.text);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPri = isDark ? AppColors.darkTextPri : AppColors.lightTextPri;
    final textSec = isDark ? AppColors.darkTextSec : AppColors.lightTextSec;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    Widget? sufixo;
    if (widget.podeLancar || widget.onLimpar != null) {
      // `Focus(descendantsAreFocusable: false)` impede que o botão LANÇAR ou ×
      // roube o foco do <input> no PWA antes do onPressed rodar (o que derrubava
      // o teclado no meio do toque e causava engasgo). O GestureDetector opaco
      // evita que toques na borda do botão vazem para o unfocus global do app.
      sufixo = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {},
        child: Focus(
          canRequestFocus: false,
          descendantsAreFocusable: false,
          child: Padding(
            padding: const EdgeInsets.only(right: 6, top: 6, bottom: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.onLimpar != null)
                  IconButton(
                    onPressed: widget.enviando ? null : widget.onLimpar,
                    icon: Icon(Icons.cancel_rounded, color: textSec, size: 20),
                    tooltip: 'Limpar valor',
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                  ),
                if (widget.podeLancar)
                  ElevatedButton.icon(
                    onPressed: widget.enviando ? null : widget.onLancar,
                    icon: const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
                    label: const Text(
                      'LANÇAR',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: AppTexto.corpo,
                        letterSpacing: 0.5,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      disabledBackgroundColor: AppColors.accent,
                      disabledForegroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      // Sem sombra: profundidade por borda e cor, como o resto.
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppColors.radiusSm),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    final campo = TextField(
      controller: widget.controller,
      focusNode: kIsWeb ? _effectiveFocusNode : widget.focusNode,
      autofocus: widget.autofocus,
      // CurrencyInputFormatter trabalha por dígitos (centavos) e ignora vírgula:
      // teclado numérico puro oferece teclas maiores e mais limpas em iOS/Android.
      keyboardType: TextInputType.number,
      inputFormatters: [CurrencyInputFormatter()],
      textInputAction: TextInputAction.done,
      style: TextStyle(
        fontSize: AppTexto.entrada,
        fontWeight: FontWeight.w800,
        color: textPri,
      ),
      decoration: InputDecoration(
        labelText: widget.rotulo,
        labelStyle: TextStyle(fontSize: AppTexto.corpo, fontWeight: FontWeight.bold, color: textSec),
        hintText: 'R\$ 0,00',
        // Icone na mesma linha do primeiro elemento de todo bloco da tela.
        // 17 = recuo de 16 + 1 da borda: nos cartoes a borda ocupa espaco, no
        // campo ela e desenhada por fora. Sem isso o Flutter centraliza o
        // icone numa caixa de 48.
        prefixIcon: const Padding(
          padding: EdgeInsets.only(left: 17, right: 8),
          child: Icon(Icons.attach_money_rounded, color: AppColors.accentLight, size: 26),
        ),
        prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 48),
        suffixIcon: sufixo,
        errorText: widget.erro,
        filled: true,
        fillColor: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusMd),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusMd),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusMd),
          borderSide: const BorderSide(color: AppColors.accentLight, width: 2),
        ),
      ),
      onTap: kIsWeb ? garantirTecladoNoPrimeiroToqueWeb : null,
      onTapAlwaysCalled: kIsWeb,
      onChanged: widget.onChanged,
      onSubmitted: widget.enviando ? null : (_) => widget.onLancar(),
    );

    if (!kIsWeb) return campo;

    final rotaAtual = ModalRoute.of(context)?.isCurrent ?? true;
    final abaAtiva = TickerMode.valuesOf(context).enabled;
    final mostrarPonte =
        !_effectiveFocusNode.hasFocus && !widget.enviando && rotaAtual && abaAtiva;

    final double recuoDireito;
    if (widget.podeLancar && widget.onLimpar != null) {
      recuoDireito = 164;
    } else if (widget.podeLancar) {
      recuoDireito = 124;
    } else if (widget.onLimpar != null) {
      recuoDireito = 46;
    } else {
      recuoDireito = 0;
    }

    return Stack(
      children: [
        campo,
        if (mostrarPonte)
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            right: recuoDireito,
            child: construirPonteTecladoWeb(
              focusNode: _effectiveFocusNode,
              ativo: true,
              inputMode: 'numeric',
              onTextoDigitadoAntesDaTroca: _repassarDigitosAntesDaTroca,
            ),
          ),
      ],
    );
  }
}

/// Descrição, placa ou observação do lançamento — opcional. Mesmo campo na
/// tela Início e no lançamento rápido.
class CampoDescricao extends StatefulWidget {
  final TextEditingController controller;
  final VoidCallback? onSubmitted;

  const CampoDescricao({super.key, required this.controller, this.onSubmitted});

  @override
  State<CampoDescricao> createState() => _CampoDescricaoState();
}

class _CampoDescricaoState extends State<CampoDescricao> {
  FocusNode? _focusNode;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      _focusNode = FocusNode()..addListener(_aoMudarFocoWeb);
    }
  }

  @override
  void dispose() {
    _focusNode?.removeListener(_aoMudarFocoWeb);
    _focusNode?.dispose();
    super.dispose();
  }

  void _aoMudarFocoWeb() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    final campo = TextField(
      controller: widget.controller,
      focusNode: _focusNode,
      decoration: InputDecoration(
        // Mais curto que o "Descrição / Placa / Observação (Opcional)" de
        // antes, que era cortado com reticências em celular de 375px.
        labelText: 'Descrição / placa (opcional)',
        hintText: 'Ex: troca de óleo, placa ABC-1234',
        prefixIcon: const Padding(
          padding: EdgeInsets.only(left: 17, right: 8),
          child: Icon(Icons.edit_note_rounded),
        ),
        prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 40),
        filled: true,
        fillColor: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        isDense: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusSm),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusSm),
          borderSide: BorderSide(color: borderColor),
        ),
      ),
      onTap: kIsWeb ? garantirTecladoNoPrimeiroToqueWeb : null,
      onTapAlwaysCalled: kIsWeb,
      onSubmitted: widget.onSubmitted == null ? null : (_) => widget.onSubmitted!(),
    );

    if (!kIsWeb) return campo;

    final focus = _focusNode!;
    final rotaAtual = ModalRoute.of(context)?.isCurrent ?? true;
    final abaAtiva = TickerMode.valuesOf(context).enabled;
    final mostrarPonte = !focus.hasFocus && rotaAtual && abaAtiva;

    return Stack(
      children: [
        campo,
        if (mostrarPonte)
          Positioned.fill(
            child: construirPonteTecladoWeb(
              focusNode: focus,
              ativo: true,
              inputMode: 'text',
              onTextoDigitadoAntesDaTroca: (texto) {
                final combinado = '${widget.controller.text}$texto';
                widget.controller.value = TextEditingValue(
                  text: combinado,
                  selection: TextSelection.collapsed(offset: combinado.length),
                );
              },
            ),
          ),
      ],
    );
  }
}
