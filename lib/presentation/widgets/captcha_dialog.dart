import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/presentation/widgets/app_widgets.dart';

// TODO: sustituir por la clave de sitio real de Cloudflare Turnstile antes de
// publicar. Esta es la clave pública de PRUEBA: aprueba a todo el mundo y no
// protege nada. La clave real solo funciona en los dominios autorizados en
// Cloudflare, así que habrá que cambiar también [_baseUrl].
const _siteKey = '1x00000000000000000000AA';
const _baseUrl = 'https://challenges.cloudflare.com';

class CaptchaDialog extends StatefulWidget {
  /// Se llama con el token después de cerrar el diálogo.
  final Function(String token) onVerified;

  const CaptchaDialog({super.key, required this.onVerified});

  @override
  State<CaptchaDialog> createState() => _CaptchaDialogState();
}

enum _Estado { cargando, listo, error, noDisponible }

class _CaptchaDialogState extends State<CaptchaDialog> {
  WebViewController? _controller;
  _Estado _estado = _Estado.cargando;
  bool _procesado = false;

  static const _html =
      '''
<!DOCTYPE html>
<html lang="es">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Verificación de CitaPro</title>
  <style>
    html, body { margin: 0; height: 100%; background: #FFFFFF; }
    body { display: flex; justify-content: center; align-items: center; }
  </style>
</head>
<body>
  <div id="captcha"></div>
  <script>
    function onCargado() {
      try {
        turnstile.render('#captcha', {
          sitekey: '$_siteKey',
          language: 'es',
          size: window.innerWidth < 300 ? 'compact' : 'normal',
          callback: function (token) { captchaToken.postMessage(token); },
          'error-callback': function () {
            captchaEstado.postMessage('error');
            return true;
          }
        });
        captchaEstado.postMessage('listo');
      } catch (e) {
        captchaEstado.postMessage('error');
      }
    }
  </script>
  <script
    src="https://challenges.cloudflare.com/turnstile/v0/api.js?render=explicit&onload=onCargado"
    onerror="captchaEstado.postMessage('error')" async defer></script>
</body>
</html>
''';

  @override
  void initState() {
    super.initState();
    // webview_flutter solo funciona en Android, iOS y macOS.
    if (WebViewPlatform.instance == null) {
      _estado = _Estado.noDisponible;
      return;
    }
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel(
        'captchaToken',
        onMessageReceived: (mensaje) => _verificado(mensaje.message),
      )
      ..addJavaScriptChannel(
        'captchaEstado',
        onMessageReceived: (mensaje) => _cambiar(
          mensaje.message == 'listo' ? _Estado.listo : _Estado.error,
        ),
      )
      ..loadHtmlString(_html, baseUrl: _baseUrl);
  }

  void _cambiar(_Estado estado) {
    if (mounted && !_procesado) setState(() => _estado = estado);
  }

  void _verificado(String token) {
    if (_procesado || !mounted || token.isEmpty) return;
    _procesado = true;
    Navigator.of(context).pop();
    widget.onVerified(token);
  }

  void _reintentar() {
    setState(() => _estado = _Estado.cargando);
    _controller?.loadHtmlString(_html, baseUrl: _baseUrl);
  }

  void _cancelar() {
    if (_procesado) return;
    _procesado = true;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.all(AppSpacing.md),
      contentPadding: const EdgeInsets.all(AppSpacing.md),
      title: const Text('Confirma que eres una persona'),
      content: SizedBox(width: 320, child: _contenido()),
      actions: [
        TextButton(onPressed: _cancelar, child: const Text('Cancelar')),
      ],
    );
  }

  Widget _contenido() {
    switch (_estado) {
      case _Estado.noDisponible:
        return const MessageState(
          icon: Icons.phonelink_off_rounded,
          title: 'Verificación no disponible',
          message: 'Abre CitaPro en tu celular para registrar tu negocio.',
        );
      case _Estado.error:
        return MessageState.error(
          title: 'No pudimos cargar la verificación',
          onRetry: _reintentar,
        );
      case _Estado.cargando:
      case _Estado.listo:
        return SizedBox(
          height: 150,
          child: Stack(
            alignment: Alignment.center,
            children: [
              WebViewWidget(controller: _controller!),
              if (_estado == _Estado.cargando)
                const CircularProgressIndicator(
                  semanticsLabel: 'Cargando verificación',
                ),
            ],
          ),
        );
    }
  }
}
