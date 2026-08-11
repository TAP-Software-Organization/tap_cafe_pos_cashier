import 'package:flutter/material.dart';

class SlotDraft {
  SlotDraft({
    this.id,
    String nameTm = '',
    String nameRu = '',
    String nameEn = '',
    List<String>? dishIds,
  }) : nameTmController = TextEditingController(text: nameTm),
       nameRuController = TextEditingController(text: nameRu),
       nameEnController = TextEditingController(text: nameEn),
       dishIds = dishIds ?? [];

  final String? id;
  final TextEditingController nameTmController;
  final TextEditingController nameRuController;
  final TextEditingController nameEnController;
  List<String> dishIds;

  void dispose() {
    nameTmController.dispose();
    nameRuController.dispose();
    nameEnController.dispose();
  }

  Map<String, dynamic> toPayload(int sortOrder) {
    final nameEn = nameEnController.text.trim().isEmpty
        ? 'Slot ${sortOrder + 1}'
        : nameEnController.text.trim();
    final nameRu = nameRuController.text.trim().isEmpty
        ? nameEn
        : nameRuController.text.trim();
    final nameTm = nameTmController.text.trim().isEmpty
        ? nameEn
        : nameTmController.text.trim();

    return {
      'nameEn': nameEn,
      'nameRu': nameRu,
      'nameTm': nameTm,
      'quantity': 1,
      'minSelection': 1,
      'maxSelection': 1,
      'isRequired': true,
      'sortOrder': sortOrder,
      'options': [
        for (var j = 0; j < dishIds.length; j++)
          {
            'dishId': dishIds[j],
            'priceDelta': 0,
            'isDefault': j == 0,
            'sortOrder': j,
          },
      ],
    };
  }
}
