import 'package:equatable/equatable.dart';

abstract class ShiftEvent extends Equatable {
  const ShiftEvent();

  @override
  List<Object?> get props => [];
}

class ShiftFetchCurrent extends ShiftEvent {
  const ShiftFetchCurrent();
}

class ShiftOpen extends ShiftEvent {
  const ShiftOpen({this.openingCash = 0});

  final double openingCash;

  @override
  List<Object?> get props => [openingCash];
}

class ShiftClose extends ShiftEvent {
  const ShiftClose({required this.closingCash, this.notes, this.countedCard});

  final double closingCash;
  final String? notes;

  /// The card terminal's total; null when the till did not ask for it.
  final double? countedCard;

  @override
  List<Object?> get props => [closingCash, notes, countedCard];
}

class ShiftClearError extends ShiftEvent {
  const ShiftClearError();
}
