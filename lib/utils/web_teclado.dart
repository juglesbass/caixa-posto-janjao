/// Ajuda o PWA (especialmente no Safari / WebKit do iOS) a abrir o teclado
/// virtual já no primeiro toque em um campo de texto, em vez de apenas focar o
/// campo visualmente.
library;

export 'web_teclado_stub.dart'
    if (dart.library.js_interop) 'web_teclado_web.dart';
