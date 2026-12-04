import '../l10n/app_localizations.dart';

/// Причины, по которым блюдо снимают с заказа.
///
/// Те же шесть, что знает коробка (`OrderItemCancelReason`), и в том же
/// порядке: коробка принимает только их, и причина, которой нет в этом
/// списке, вернулась бы отказом валидации. Порядок — от самой частой к
/// самой редкой, «Другое» последним: это приглашение написать, а не ответ.
const cancelReasonCodes = <String>[
  'GUEST_CHANGED_MIND',
  'TOO_SLOW',
  'WRONG_ITEM',
  'QUALITY',
  'OUT_OF_STOCK',
  'OTHER',
];

/// Причина отказа от блюда — словами, на языке кассы.
String cancelReasonLabel(AppLocalizations l10n, String? reason) {
  switch (reason) {
    case 'GUEST_CHANGED_MIND':
      return l10n.cancelReasonGuestChangedMind;
    case 'TOO_SLOW':
      return l10n.cancelReasonTooSlow;
    case 'WRONG_ITEM':
      return l10n.cancelReasonWrongItem;
    case 'QUALITY':
      return l10n.cancelReasonQuality;
    case 'OUT_OF_STOCK':
      return l10n.cancelReasonOutOfStock;
    default:
      return l10n.cancelReasonOther;
  }
}
