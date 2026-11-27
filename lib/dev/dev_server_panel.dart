import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import '../config/app_env.dart';

/// The developer's way to move the app to another backend without a rebuild.
///
/// On the sign-in screen of every build; elsewhere only a development
/// one (see `AppEnv`). The address of a
/// production build is baked in and cannot be typed over. It exists because
/// the laptop running the backend changes IP every time the Wi-Fi does, and
/// re-installing three apps to chase it is a waste of a morning.
///
/// Deliberately plain Material rather than the app's design kit — it is a
/// tool, not a screen, and the three apps keep identical copies of this file.
class DevServerChip extends StatelessWidget {
  const DevServerChip({
    super.key,
    required this.host,
    required this.onTap,
    this.label,
    this.dark = false,
  });

  /// The address as it stands, shown without its scheme so it fits.
  final String host;

  /// Слово перед адресом — «Сервер».
  ///
  /// Один адрес без подписи читается как надпись, а не как кнопка: на
  /// планшете в зале его искали и не находили, хотя он стоял на виду.
  /// Там, где чип и так очевиден (экран входа кассы), подписи нет.
  final String? label;

  final VoidCallback onTap;

  /// For a light chip on a dark header.
  final bool dark;

  static String short(String url) =>
      url.replaceFirst(RegExp(r'^https?://'), '');

  @override
  Widget build(BuildContext context) {
    final fg = dark ? Colors.white : const Color(0xFF86661D);
    final bg = dark ? Colors.white24 : const Color(0xFFFEF5DF);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.dns_outlined, size: 13, color: fg),
            const SizedBox(width: 5),
            Text(
              // The badge only on a build that is one. The chip itself is on
              // the sign-in screen of every build now, and a till in a cafe
              // wearing the word DEV tells its staff something untrue.
              [
                if (label != null) label!,
                if (AppEnv.isDev) 'DEV',
                short(host),
              ].join(' · '),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens the panel. [onSave] is given the typed address, or null to go back to
/// the address the build came with.
Future<void> showDevServerPanel(
  BuildContext context, {
  required String current,
  required String source,
  required Future<void> Function(String? url) onSave,
  List<String> presets = const [
    'http://10.0.2.2:3000',
    'http://localhost:3000',
  ],
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _DevServerDialog(
      current: current,
      source: source,
      onSave: onSave,
      presets: presets,
    ),
  );
}

class _DevServerDialog extends StatefulWidget {
  const _DevServerDialog({
    required this.current,
    required this.source,
    required this.onSave,
    required this.presets,
  });

  final String current;
  final String source;
  final Future<void> Function(String? url) onSave;
  final List<String> presets;

  @override
  State<_DevServerDialog> createState() => _DevServerDialogState();
}

class _DevServerDialogState extends State<_DevServerDialog> {
  late final TextEditingController _field = TextEditingController(
    text: widget.current,
  );

  /// What the last "Проверить" found, if anything.
  String? _checked;
  bool _reachable = false;
  bool _busy = false;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  /// Asks the server whether it is there. A typo in an IP otherwise shows up
  /// as a blank screen ten seconds later.
  Future<void> _check() async {
    final url = _normalize(_field.text);
    setState(() {
      _busy = true;
      _checked = null;
    });

    var ok = false;
    try {
      final client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 3);
      final request = await client.getUrl(Uri.parse('$url/health'));
      final response = await request.close().timeout(
        const Duration(seconds: 3),
      );
      ok = response.statusCode < 500;
      client.close(force: true);
    } catch (_) {
      ok = false;
    }

    if (!mounted) return;
    setState(() {
      _busy = false;
      _reachable = ok;
      _checked = ok
          ? 'Сервер отвечает'
          : 'Не отвечает — проверьте адрес и сеть';
    });
  }

  Future<void> _save(String? url) async {
    setState(() => _busy = true);
    await widget.onSave(url);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      // Scrollable: with the on-screen keyboard up there is barely 300px of
      // room left, and a fixed body put the buttons on top of the presets.
      scrollable: true,
      title: const Text('Адрес сервера'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Сейчас: ${widget.current}\nОткуда: ${widget.source}',
              style: const TextStyle(fontSize: 13, color: Color(0xFF5C5C5C)),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final preset in widget.presets)
                  ActionChip(
                    label: Text(
                      DevServerChip.short(preset),
                      style: const TextStyle(fontSize: 12),
                    ),
                    onPressed: () => setState(() {
                      _field.text = preset;
                      _checked = null;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _field,
              autocorrect: false,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'http://адрес:порт',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (_) => setState(() => _checked = null),
            ),
            if (_checked != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    _reachable
                        ? Icons.check_circle_outline
                        : Icons.error_outline,
                    size: 16,
                    color: _reachable
                        ? const Color(0xFF1A7544)
                        : const Color(0xFFD02533),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _checked!,
                      style: TextStyle(
                        fontSize: 12,
                        color: _reachable
                            ? const Color(0xFF1A7544)
                            : const Color(0xFFD02533),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            const Text(
              'Запросы уйдут на новый адрес сразу, сокет — после перезапуска.',
              style: TextStyle(fontSize: 12, color: Color(0xFF717171)),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => _save(null),
          child: const Text('Сбросить'),
        ),
        TextButton(
          onPressed: _busy ? null : _check,
          child: const Text('Проверить'),
        ),
        FilledButton(
          onPressed: _busy ? null : () => _save(_field.text),
          child: const Text('Сохранить'),
        ),
      ],
    );
  }
}

/// `192.168.2.50:3000` is what a person types; this is what the app needs.
String _normalize(String input) {
  var url = input.trim();
  if (url.isEmpty) return url;
  if (!url.startsWith('http://') && !url.startsWith('https://')) {
    url = 'http://$url';
  }
  while (url.endsWith('/')) {
    url = url.substring(0, url.length - 1);
  }
  return url;
}

/// Same rule as the panel uses, for the config that stores the address.
String normalizeBaseUrl(String input) => _normalize(input);
