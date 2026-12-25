import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/table_time.dart';
import '../../services/table_time_api_service.dart';
import '../../utils/api_error_message.dart';
import '../../utils/colors.dart';
import '../../utils/money.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import '../../widgets/glass_order_window_parts.dart';
import '../../utils/table_time_format.dart' show formatClock, liveTime;

/// Короткое «точно?» перед тем, что меняет деньги.
///
/// Своего DsConfirm в системе нет, а диалог тут нужен ровно дважды: закрыть
/// сеанс и убрать правило цены.
Future<bool?> confirmTableAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
}) {
  final l10n = l10nOfRead(context);
  return showDialog<bool>(
    context: context,
    builder: (dialogContext) => Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: GlassSurface(
          level: GlassLevel.solid,
          radius: AppRadius.card,
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: AppStyle.title.copyWith(color: AppColors.ink)),
              const SizedBox(height: 8),
              Text(
                message,
                style: AppStyle.body.copyWith(
                  color: AppColors.ink2,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: GlassWindowTile(
                      label: l10n.cancel,
                      height: 56,
                      onPressed: () => Navigator.of(dialogContext).pop(false),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GlassPrimaryButton(
                      label: confirmLabel,
                      height: 56,
                      onPressed: () => Navigator.of(dialogContext).pop(true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Куда переносим игру: свободные столы плитками, касание выбирает.
class _MoveSheet extends StatelessWidget {
  const _MoveSheet({required this.tables});

  final List<TableTimeTile> tables;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    const columns = 3;
    return GlassOrderWindow(
      title: l10n.ttMoveTo,
      backTileLabel: l10n.back,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GlassWindowHead(title: l10n.ttMoveTo, subtitle: l10n.ttMoveHint),
          const SizedBox(height: 16),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < tables.length; i += columns) ...[
                    if (i > 0) const SizedBox(height: 8),
                    Row(
                      children: [
                        for (var j = i; j < i + columns; j++) ...[
                          if (j > i) const SizedBox(width: 8),
                          Expanded(
                            child: j < tables.length
                                ? GlassWindowTile(
                                    label:
                                        '${tables[j].hallName} · ${tables[j].tableName}',
                                    onPressed: () =>
                                        Navigator.of(context).pop(tables[j]),
                                  )
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Тарифы: цена часа по залам, столам, дням и времени суток.
class TableTariffsSheet extends StatefulWidget {
  const TableTariffsSheet({super.key, required this.api, this.inDrawer = true});

  final TableTimeApiService api;

  /// Правила цены живут в настройках кафе — страницей, а не панелью: это не
  /// действие над столом, а то, почём кафе продаёт час. Панелью они
  /// открывались со своей вкладки, и панель осталась — ею же правила
  /// заводят из тех мест, где выясняется, что их нет.
  final bool inDrawer;

  @override
  State<TableTariffsSheet> createState() => _TableTariffsSheetState();
}

class _TableTariffsSheetState extends State<TableTariffsSheet> {
  List<TableTariff> _tariffs = const [];

  /// Залы и столы филиала — чтобы правило можно было завести не на весь
  /// филиал, а на VIP или на один стол. Берём из доски: она и так знает
  /// каждый стол с его залом, а отдельной ручки ради списка не нужно.
  List<TableTimeTile> _places = const [];
  bool _loading = true;
  String? _error;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final rows = await widget.api.tariffs();
      final places = await widget.api.board();
      if (!mounted) return;
      setState(() {
        _tariffs = rows;
        _places = places;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = apiErrorMessage(error);
        _loading = false;
      });
    }
  }

  Future<void> _edit(TableTariff? tariff) async {
    final saved = await showDsDrawer<bool>(
      context: context,
      builder: (_) =>
          _TariffSheet(api: widget.api, tariff: tariff, places: _places),
    );
    if (saved ?? false) {
      _changed = true;
      await _load();
    }
  }

  String _when(TableTariff t) {
    final l10n = l10nOf(context);
    final window = t.allDay
        ? l10n.ttAllDay
        : '${_hhmm(t.fromMinute)}–${_hhmm(t.toMinute)}';
    final days = t.everyDay ? l10n.ttEveryDay : _days(t.daysMask);
    return '$days · $window';
  }

  static String _hhmm(int minutes) {
    final m = minutes % 1440;
    return '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
  }

  String _days(int mask) {
    final l10n = l10nOf(context);
    final names = [
      l10n.ttMon,
      l10n.ttTue,
      l10n.ttWed,
      l10n.ttThu,
      l10n.ttFri,
      l10n.ttSat,
      l10n.ttSun,
    ];
    return [
      for (var i = 0; i < 7; i++)
        if (mask & (1 << i) != 0) names[i],
    ].join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final body = _body(l10n);
    if (!widget.inDrawer) return body;
    return DsDrawerSheet(
      title: l10n.ttTariffs,
      subtitle: l10n.ttTariffsHint,
      onClose: () => Navigator.of(context).pop(_changed),
      child: body,
    );
  }

  Widget _body(AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error != null) ...[
          GlassWindowNote(text: _error!),
          const SizedBox(height: AppSpace.s3),
        ],
        if (_loading)
          const Center(child: CircularProgressIndicator())
        else ...[
          for (final tariff in _tariffs)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.s2),
              child: GlassSurface(
                level: GlassLevel.strong,
                radius: AppRadius.r14,
                blur: false,
                onTap: () => _edit(tariff),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tariff.name,
                            style: AppStyle.body.copyWith(
                              color: AppColors.ink,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            _when(tariff),
                            style: AppStyle.caption.copyWith(
                              color: AppColors.ink2,
                            ),
                          ),
                          if (tariff.minMinutes > 0 ||
                              tariff.roundingMinutes > 1)
                            Text(
                              [
                                if (tariff.minMinutes > 0)
                                  l10n.ttMinLabel(tariff.minMinutes),
                                if (tariff.roundingMinutes > 1)
                                  l10n.ttRoundingLabel(tariff.roundingMinutes),
                              ].join(' · '),
                              style: AppStyle.caption.copyWith(
                                color: AppColors.ink3,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      l10n.ttPerHour(Money.format(tariff.pricePerHour)),
                      style: AppStyle.sum.copyWith(color: AppColors.ink),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: AppSpace.s3),
          Align(
            alignment: Alignment.centerLeft,
            child: GlassPill(
              label: l10n.ttTariffAdd,
              icon: Icons.add,
              tone: GlassPillTone.selected,
              blur: false,
              onPressed: () => _edit(null),
            ),
          ),
        ],
      ],
    );
  }
}

/// Одно правило цены.
class _TariffSheet extends StatefulWidget {
  const _TariffSheet({required this.api, this.tariff, this.places = const []});

  final TableTimeApiService api;
  final TableTariff? tariff;

  /// Столы филиала с их залами — из них собирается выбор «кому».
  final List<TableTimeTile> places;

  @override
  State<_TariffSheet> createState() => _TariffSheetState();
}

class _TariffSheetState extends State<_TariffSheet> {
  late final TextEditingController _name = TextEditingController(
    text: widget.tariff?.name ?? '',
  );
  late final TextEditingController _price = TextEditingController(
    text: widget.tariff == null
        ? ''
        : widget.tariff!.pricePerHour.toStringAsFixed(0),
  );
  late final TextEditingController _from = TextEditingController(
    text: _hhmm(widget.tariff?.fromMinute ?? 0),
  );
  late final TextEditingController _to = TextEditingController(
    text: _hhmm(widget.tariff?.toMinute ?? 1440),
  );
  late final TextEditingController _min = TextEditingController(
    text: '${widget.tariff?.minMinutes ?? 0}',
  );
  late final TextEditingController _rounding = TextEditingController(
    text: '${widget.tariff?.roundingMinutes ?? 1}',
  );
  late int _days = widget.tariff?.daysMask ?? 127;
  late String? _hallId = widget.tariff?.hallId;
  late String? _tableId = widget.tariff?.tableId;
  bool _busy = false;
  String? _error;

  static String _hhmm(int minutes) {
    final m = minutes % 1440;
    return '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
  }

  static int? _minutesOf(String text) {
    final match = RegExp(r'^(\d{1,2}):?(\d{2})$').firstMatch(text.trim());
    if (match == null) return null;
    final h = int.parse(match.group(1)!);
    final m = int.parse(match.group(2)!);
    if (h > 24 || m > 59) return null;
    return (h * 60 + m).clamp(0, 1440);
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _from.dispose();
    _to.dispose();
    _min.dispose();
    _rounding.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = l10nOfRead(context);
    final from = _minutesOf(_from.text);
    final to = _minutesOf(_to.text);
    final price = double.tryParse(_price.text.trim().replaceAll(',', '.'));
    if (_name.text.trim().isEmpty ||
        price == null ||
        from == null ||
        to == null) {
      setState(() => _error = l10n.ttTariffBad);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.api.saveTariff(
        id: widget.tariff?.id,
        name: _name.text.trim(),
        hallId: _hallId,
        tableId: _tableId,
        daysMask: _days,
        fromMinute: from,
        toMinute: to,
        pricePerHour: price,
        minMinutes: int.tryParse(_min.text.trim()) ?? 0,
        roundingMinutes: int.tryParse(_rounding.text.trim()) ?? 1,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = apiErrorMessage(error);
        _busy = false;
      });
    }
  }

  Future<void> _delete() async {
    final l10n = l10nOfRead(context);
    final ok = await confirmTableAction(
      context,
      title: l10n.ttTariffDelete,
      message: l10n.ttTariffDeleteHint,
      confirmLabel: l10n.ttDelete,
    );
    if (!(ok ?? false)) return;
    setState(() => _busy = true);
    try {
      await widget.api.deleteTariff(widget.tariff!.id);
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = apiErrorMessage(error);
        _busy = false;
      });
    }
  }

  /// «Кому»: весь филиал, зал или один стол. Правило стола важнее правила
  /// зала, зала — важнее филиала, и выбор здесь ровно об этом.
  ///
  /// Плоский список чипов — филиал, залы, а следом все столы вперемешку —
  /// читался как свалка: стол «VIP 2» стоял рядом с залом «Зал», и было
  /// не видно, чей он. Здесь, как у платной услуги, зал называет себя
  /// строкой, а его столы лежат под ним.
  List<Widget> _scope(AppLocalizations l10n) {
    final halls = <String, String>{};
    for (final place in widget.places) {
      if (place.hallId != null) halls[place.hallId!] = place.hallName;
    }
    if (halls.isEmpty) return const [];

    return [
      GlassWindowLabel(l10n.ttScope, color: AppColors.ink2),
      const SizedBox(height: AppSpace.s2),
      DsTagChip(
        label: l10n.ttScopeBranch,
        selected: _hallId == null && _tableId == null,
        onTap: () => setState(() {
          _hallId = null;
          _tableId = null;
        }),
      ),
      for (final hall in halls.entries) ...[
        const SizedBox(height: AppSpace.s3),
        Row(
          children: [
            Expanded(
              child: Text(
                hall.value,
                style: AppStyle.body.copyWith(color: AppColors.ink),
              ),
            ),
            DsTagChip(
              label: l10n.serviceChargeWholeHall,
              selected: _hallId == hall.key && _tableId == null,
              onTap: () => setState(() {
                _hallId = hall.key;
                _tableId = null;
              }),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s2),
        Wrap(
          spacing: AppSpace.s2,
          runSpacing: AppSpace.s2,
          children: [
            for (final place in widget.places.where(
              (p) => p.hallId == hall.key,
            ))
              DsTagChip(
                label: place.tableName,
                selected: _tableId == place.tableId,
                onTap: () => setState(() {
                  _tableId = place.tableId;
                  _hallId = place.hallId;
                }),
              ),
          ],
        ),
      ],
      const SizedBox(height: AppSpace.s4),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final names = [
      l10n.ttMon,
      l10n.ttTue,
      l10n.ttWed,
      l10n.ttThu,
      l10n.ttFri,
      l10n.ttSat,
      l10n.ttSun,
    ];
    return DsDrawerSheet(
      title: widget.tariff == null ? l10n.ttTariffAdd : widget.tariff!.name,
      subtitle: l10n.ttTariffHint,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null) ...[
            GlassWindowNote(text: _error!),
            const SizedBox(height: AppSpace.s3),
          ],
          DsField(
            label: l10n.ttTariffName,
            controller: _name,
            hintText: l10n.ttTariffNameHint,
          ),
          const SizedBox(height: AppSpace.s4),
          // Кому это правило. В бильярдной час в VIP и час в общем зале
          // стоят разного, а правило на весь филиал накрывает оба: без
          // этого выбора цену по залам из кассы было не завести вовсе.
          ..._scope(l10n),
          DsField(
            label: l10n.ttPrice,
            controller: _price,
            keyboardType: TextInputType.number,
            hintText: '60',
          ),
          const SizedBox(height: AppSpace.s4),
          Row(
            children: [
              Expanded(
                child: DsField(
                  label: l10n.ttFrom,
                  controller: _from,
                  hintText: '18:00',
                ),
              ),
              const SizedBox(width: AppSpace.s3),
              Expanded(
                child: DsField(
                  label: l10n.ttTo,
                  controller: _to,
                  hintText: '24:00',
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s4),
          GlassWindowLabel(l10n.ttDays, color: AppColors.ink2),
          const SizedBox(height: AppSpace.s2),
          Wrap(
            spacing: AppSpace.s2,
            runSpacing: AppSpace.s2,
            children: [
              for (var i = 0; i < 7; i++)
                GlassPill(
                  label: names[i],
                  height: 44,
                  horizontalPadding: 14,
                  tone: GlassPillTone.strong,
                  blur: false,
                  selected: _days & (1 << i) != 0,
                  onPressed: () => setState(() {
                    final bit = 1 << i;
                    final on = _days & bit == 0;
                    final next = on ? _days | bit : _days & ~bit;
                    // Правило без дней не действует никогда: последний день
                    // снять нельзя.
                    if (next != 0) _days = next;
                  }),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.s4),
          Row(
            children: [
              Expanded(
                child: DsField(
                  label: l10n.ttMin,
                  controller: _min,
                  keyboardType: TextInputType.number,
                  hintText: '30',
                ),
              ),
              const SizedBox(width: AppSpace.s3),
              Expanded(
                child: DsField(
                  label: l10n.ttRounding,
                  controller: _rounding,
                  keyboardType: TextInputType.number,
                  hintText: '15',
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s5),
          GlassPrimaryButton(
            label: l10n.ttSave,
            icon: Icons.check,
            onPressed: _busy ? null : _save,
          ),
          if (widget.tariff != null) ...[
            const SizedBox(height: AppSpace.s2),
            GlassWindowTile(
              label: l10n.ttDelete,
              icon: Icons.delete_outline,
              danger: true,
              height: 56,
              onPressed: _busy ? null : _delete,
            ),
          ],
        ],
      ),
    );
  }
}

/// Выбрать, куда перенести игру. Список столов даёт тот, кто зовёт: он знает,
/// какие из них свободны прямо сейчас.
Future<TableTimeTile?> showMoveTargetDrawer(
  BuildContext context,
  List<TableTimeTile> free,
) => showGlassOrderWindow<TableTimeTile>(
  context: context,
  builder: (_) => _MoveSheet(tables: free),
);
