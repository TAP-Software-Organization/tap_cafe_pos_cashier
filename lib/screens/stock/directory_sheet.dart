import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/stock_catalog.dart';
import '../../providers/language_provider.dart';
import '../../services/stock_api_service.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';

/// The short lists the store room leans on: who delivers, where it is kept,
/// and the groups the catalogue is sorted into (cards #134, #140).
enum DirectoryKind { suppliers, places, categories }

/// One sheet for both, list and form in the same panel.
///
/// Two screens for two lists of five rows each would be two screens nobody
/// can find. A row is tapped to edit it, «add» opens the same form empty, and
/// closing the form puts the list back — the same shape as picking a product
/// in the write-off sheet.
class DirectorySheet extends StatefulWidget {
  const DirectorySheet({super.key, required this.api, required this.kind});

  final StockApiService api;
  final DirectoryKind kind;

  @override
  State<DirectorySheet> createState() => _DirectorySheetState();
}

class _DirectorySheetState extends State<DirectorySheet> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _nameRu = TextEditingController();
  final TextEditingController _nameTm = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _note = TextEditingController();

  List<CatalogSupplier> _suppliers = const [];
  List<CatalogPlace> _places = const [];
  List<CatalogCategory> _categories = const [];

  /// Whether naming the warehouse under each place tells the cook anything.
  bool get _manyWarehouses =>
      _places.map((p) => p.warehouseId).whereType<String>().toSet().length > 1;

  /// Null while the list is showing. Empty-string id means a new row.
  String? _editingId;
  bool _isActive = true;
  bool _isDefault = false;

  bool _loading = true;
  bool _busy = false;
  bool _dirty = false;
  String? _error;

  bool get _isSuppliers => widget.kind == DirectoryKind.suppliers;
  bool get _isCategories => widget.kind == DirectoryKind.categories;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _nameRu.dispose();
    _nameTm.dispose();
    _phone.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      if (_isCategories) {
        // Switched-off groups come down too: taking one out of use is not
        // deleting it, and putting it back is a tap on the same row.
        final rows = await widget.api.catalogCategories(includeInactive: true);
        if (!mounted) return;
        setState(() {
          _categories = rows;
          _loading = false;
        });
      } else if (_isSuppliers) {
        final rows = await widget.api.catalogSuppliers();
        if (!mounted) return;
        setState(() {
          _suppliers = rows;
          _loading = false;
        });
      } else {
        final rows = await widget.api.catalogPlaces();
        if (!mounted) return;
        setState(() {
          _places = rows;
          _loading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  void _openForm({
    CatalogSupplier? supplier,
    CatalogPlace? place,
    CatalogCategory? category,
  }) {
    setState(() {
      _error = null;
      _editingId = supplier?.id ?? place?.id ?? category?.id ?? '';
      _isActive =
          supplier?.isActive ?? place?.isActive ?? category?.isActive ?? true;
      _isDefault = place?.isDefault ?? false;
      _name.text = supplier?.name ?? place?.nameEn ?? category?.nameEn ?? '';
      _nameRu.text = place?.nameRu ?? category?.nameRu ?? '';
      _nameTm.text = place?.nameTm ?? category?.nameTm ?? '';
      _phone.text = supplier?.phone ?? '';
      _note.text = supplier?.note ?? '';
    });
  }

  /// Move a group one place up or down the list.
  ///
  /// The list is renumbered from the top and only the rows whose number
  /// actually changed are written. Swapping two numbers would read the same
  /// until a cafe has two groups both left at zero — then the pair swaps
  /// nothing and the row appears not to move.
  Future<void> _reorder(int index, int delta) async {
    final other = index + delta;
    if (other < 0 || other >= _categories.length) return;
    final ordered = [..._categories];
    ordered.insert(other, ordered.removeAt(index));
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      for (var i = 0; i < ordered.length; i++) {
        if (ordered[i].sortOrder == i) continue;
        await widget.api.saveCategory(
          ordered[i].id,
          _namesOf(ordered[i])..['sortOrder'] = i,
        );
      }
      if (!mounted) return;
      setState(() {
        _busy = false;
        _dirty = true;
      });
      await _load();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = '$e';
      });
    }
  }

  /// A group's names as the box wants them back: PATCH carries the whole row,
  /// so moving one must not blank out what it is called.
  Map<String, dynamic> _namesOf(CatalogCategory c) => <String, dynamic>{
    'nameEn': c.nameEn,
    if (c.nameRu != null) 'nameRu': c.nameRu,
    if (c.nameTm != null) 'nameTm': c.nameTm,
  };

  Future<void> _save() async {
    final l10n = l10nOfRead(context);
    final name = _name.text.trim();
    final ru = _nameRu.text.trim();
    final tm = _nameTm.text.trim();
    // A place may be named in any one language; the base name falls back the
    // same way a product's does.
    final base = name.isNotEmpty ? name : (ru.isNotEmpty ? ru : tm);
    if (base.isEmpty) {
      setState(() => _error = l10n.catalogNameRequired);
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    final id = _editingId!.isEmpty ? null : _editingId;
    try {
      if (_isCategories) {
        await widget.api.saveCategory(id, {
          'nameEn': base,
          if (ru.isNotEmpty) 'nameRu': ru,
          if (tm.isNotEmpty) 'nameTm': tm,
          // A new group goes to the end of the list, where the person who
          // just named it will look for it.
          if (id == null) 'sortOrder': _categories.length,
          'isActive': _isActive,
        });
      } else if (_isSuppliers) {
        await widget.api.saveSupplier(id, {
          'name': base,
          if (_phone.text.trim().isNotEmpty) 'phone': _phone.text.trim(),
          if (_note.text.trim().isNotEmpty) 'note': _note.text.trim(),
          'isActive': _isActive,
        });
      } else {
        await widget.api.savePlace(id, {
          'nameEn': base,
          if (ru.isNotEmpty) 'nameRu': ru,
          if (tm.isNotEmpty) 'nameTm': tm,
          'isActive': _isActive,
        });
      }
      if (!mounted) return;
      setState(() {
        _busy = false;
        _editingId = null;
        _dirty = true;
      });
      await _load();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = '$e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = context.watch<LanguageProvider>().lang;

    return DsDrawerSheet(
      title: switch (widget.kind) {
        DirectoryKind.suppliers => l10n.catalogSuppliers,
        DirectoryKind.places => l10n.catalogPlaces,
        DirectoryKind.categories => l10n.catalogGroups,
      },
      // «New supplier» only when it is one: editing a row says whose row it
      // is, which is the thing a person needs to see while they type.
      subtitle: _subtitle(l10n, lang),
      // Whatever was saved, the screen behind has to reload: a new place
      // changes where a delivery can land.
      onClose: () => Navigator.of(context).pop(_dirty),
      child: _loading
          ? const Padding(
              padding: EdgeInsets.all(AppSpace.s6),
              child: Center(child: CircularProgressIndicator()),
            )
          : _editingId == null
          ? _list(l10n, lang)
          : _form(l10n),
    );
  }

  String? _subtitle(AppLocalizations l10n, String lang) {
    final id = _editingId;
    if (id == null) return null;
    if (id.isEmpty) {
      return switch (widget.kind) {
        DirectoryKind.suppliers => l10n.catalogNewSupplier,
        DirectoryKind.places => l10n.catalogNewPlace,
        DirectoryKind.categories => l10n.catalogNewGroup,
      };
    }
    if (_isCategories) {
      for (final c in _categories) {
        if (c.id == id) return c.name(lang);
      }
    } else if (_isSuppliers) {
      for (final s in _suppliers) {
        if (s.id == id) return s.name;
      }
    } else {
      for (final p in _places) {
        if (p.id == id) return p.name(lang);
      }
    }
    return null;
  }

  Widget _list(AppLocalizations l10n, String lang) {
    if (_isCategories) return _categoryList(l10n, lang);
    final rows = _isSuppliers
        ? [
            for (final s in _suppliers)
              (
                id: s.id,
                title: s.name,
                caption: s.phone,
                active: s.isActive,
                badge: null as String?,
              ),
          ]
        : [
            for (final p in _places)
              (
                id: p.id,
                // Which warehouse it is in, but only when the cafe has more
                // than one: with a single store the line would repeat the
                // same word under every name and say nothing (card #138).
                title: p.name(lang),
                caption: _manyWarehouses ? p.warehouseName(lang) : null,
                active: p.isActive,
                badge: p.isDefault ? l10n.catalogPlaceDefault : null,
              ),
          ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (rows.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.s3),
            child: Text(
              l10n.catalogDirectoryEmpty,
              style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
            ),
          ),
        for (final row in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.s2),
            child: DsRow(
              onTap: () => _isSuppliers
                  ? _openForm(
                      supplier: _suppliers.firstWhere((s) => s.id == row.id),
                    )
                  : _openForm(place: _places.firstWhere((p) => p.id == row.id)),
              padding: const EdgeInsets.all(AppSpace.s3),
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        row.title,
                        style: AppStyle.labelSm.copyWith(
                          color: row.active
                              ? AppColors.textPrimary
                              : AppColors.textTertiary,
                        ),
                      ),
                      if (row.caption != null || row.badge != null)
                        Text(
                          row.badge ?? row.caption!,
                          style: AppStyle.paraXs.copyWith(
                            color: AppColors.textTertiary,
                          ),
                        ),
                    ],
                  ),
                ),
                const GlassGlyph.of(
                  Icons.chevron_right,
                  size: 18,
                  color: AppColors.textTertiary,
                ),
              ],
            ),
          ),
        const SizedBox(height: AppSpace.s3),
        Align(
          alignment: Alignment.centerLeft,
          child: DsButton(
            label: _isSuppliers
                ? l10n.catalogNewSupplier
                : l10n.catalogNewPlace,
            icon: Icons.add,
            size: DsButtonSize.sm,
            onPressed: () => _openForm(),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: AppSpace.s3),
          Text(
            _error!,
            style: AppStyle.paraXs.copyWith(color: AppColors.textError),
          ),
        ],
      ],
    );
  }

  /// The groups, in the cafe's order, each with the two taps that move it.
  ///
  /// The order is the point of the list — «Beer» before «Vegetables» because
  /// that is how the bar reads its shelf — so the arrows sit on the row
  /// rather than behind a mode the person has to find and leave again.
  Widget _categoryList(AppLocalizations l10n, String lang) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_categories.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.s3),
            child: Text(
              l10n.catalogGroupsEmpty,
              style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
            ),
          ),
        for (var i = 0; i < _categories.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.s2),
            child: DsRow(
              onTap: _busy ? null : () => _openForm(category: _categories[i]),
              padding: const EdgeInsets.all(AppSpace.s3),
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _categories[i].name(lang),
                        style: AppStyle.labelSm.copyWith(
                          color: _categories[i].isActive
                              ? AppColors.textPrimary
                              : AppColors.textTertiary,
                        ),
                      ),
                      if (!_categories[i].isActive)
                        Text(
                          l10n.catalogGroupOff,
                          style: AppStyle.paraXs.copyWith(
                            color: AppColors.textTertiary,
                          ),
                        ),
                    ],
                  ),
                ),
                DsIconButton(
                  icon: Icons.arrow_upward,
                  size: 32,
                  iconSize: 16,
                  onPressed: _busy || i == 0 ? null : () => _reorder(i, -1),
                ),
                const SizedBox(width: AppSpace.s1),
                DsIconButton(
                  icon: Icons.arrow_downward,
                  size: 32,
                  iconSize: 16,
                  onPressed: _busy || i == _categories.length - 1
                      ? null
                      : () => _reorder(i, 1),
                ),
              ],
            ),
          ),
        const SizedBox(height: AppSpace.s3),
        Align(
          alignment: Alignment.centerLeft,
          child: DsButton(
            label: l10n.catalogNewGroup,
            icon: Icons.add,
            size: DsButtonSize.sm,
            onPressed: _busy ? null : () => _openForm(),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: AppSpace.s3),
          Text(
            _error!,
            style: AppStyle.paraXs.copyWith(color: AppColors.textError),
          ),
        ],
      ],
    );
  }

  Widget _form(AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_isSuppliers) ...[
          DsField(
            label: l10n.catalogSupplierName,
            controller: _name,
            hintText: 'Ak Ýol',
            enabled: !_busy,
          ),
          const SizedBox(height: AppSpace.s3),
          DsField(
            label: l10n.catalogSupplierPhone,
            controller: _phone,
            hintText: '+993 6x xxxxxx',
            keyboardType: TextInputType.phone,
            enabled: !_busy,
          ),
          const SizedBox(height: AppSpace.s3),
          DsField(
            label: l10n.catalogSupplierNote,
            controller: _note,
            hintText: l10n.catalogSupplierNoteHint,
            minLines: 2,
            maxLines: 3,
            enabled: !_busy,
          ),
        ] else ...[
          DsField(
            label: l10n.turkmenName,
            controller: _nameTm,
            hintText: _isCategories ? 'Piwo' : 'Aşhana',
            enabled: !_busy,
          ),
          const SizedBox(height: AppSpace.s3),
          DsField(
            label: l10n.russianName,
            controller: _nameRu,
            hintText: _isCategories ? 'Пиво' : 'Кухня',
            enabled: !_busy,
          ),
          const SizedBox(height: AppSpace.s3),
          DsField(
            label: l10n.englishName,
            controller: _name,
            hintText: _isCategories ? 'Beer' : 'Kitchen',
            enabled: !_busy,
          ),
          if (_isDefault) ...[
            const SizedBox(height: AppSpace.s2),
            Text(
              l10n.catalogPlaceDefault,
              style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
            ),
          ],
        ],

        // An existing row can be switched off; a new one is on by definition.
        if (_editingId!.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s4),
          DsRow(
            padding: const EdgeInsets.all(AppSpace.s3),
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(switch (widget.kind) {
                      DirectoryKind.suppliers => l10n.catalogStillDelivering,
                      DirectoryKind.places => l10n.catalogPlaceInUse,
                      DirectoryKind.categories => l10n.catalogGroupInUse,
                    }, style: AppStyle.labelSm),
                    Text(
                      switch (widget.kind) {
                        DirectoryKind.suppliers =>
                          l10n.catalogStillDeliveringHint,
                        DirectoryKind.places => l10n.catalogPlaceInUseHint,
                        DirectoryKind.categories => l10n.catalogGroupInUseHint,
                      },
                      style: AppStyle.paraXs.copyWith(
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              DsSwitch(
                value: _isActive,
                onChanged: _busy ? null : (v) => setState(() => _isActive = v),
              ),
            ],
          ),
        ],

        if (_error != null) ...[
          const SizedBox(height: AppSpace.s3),
          Text(
            _error!,
            style: AppStyle.paraXs.copyWith(color: AppColors.textError),
          ),
        ],

        const SizedBox(height: AppSpace.s5),
        DsButton.primary(
          label: l10n.save,
          expand: true,
          busy: _busy,
          onPressed: _busy ? null : _save,
        ),
        const SizedBox(height: AppSpace.s2),
        DsButton(
          label: l10n.cancel,
          expand: true,
          onPressed: _busy ? null : () => setState(() => _editingId = null),
        ),
      ],
    );
  }
}
