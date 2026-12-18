/// Ponte de teclado para o PWA (especialmente Safari / WebKit no iOS).
///
/// No iOS (em especial iOS 18/26/27 + Flutter Web CanvasKit, issue #197795),
/// o primeiro toque em um `TextField` cai em `<flutter-view>` e foca o
/// `<input class="flt-text-editing">` oculto em `(-9999, -9999)` fora de um
/// `click`, fazendo o campo ganhar foco visual sem subir o teclado até o
/// segundo toque.
///
/// Sobrepor um `<input>` HTML real e transparente enquanto o campo está sem
/// foco faz o primeiro toque cair diretamente no `<input>` nativo (o Safari
/// abre o teclado na hora) e transferir o foco ao `FocusNode` do Flutter ainda
/// dentro do `click`, mantendo o teclado aberto para digitação normal.
library;

export 'web_teclado_stub.dart'
    if (dart.library.js_interop) 'web_teclado_web.dart';
