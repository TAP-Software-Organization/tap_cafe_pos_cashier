import 'package:flutter_bloc/flutter_bloc.dart';
import 'order_event.dart';
import 'order_state.dart';

/// Orders will be reconnected to the new backend later.
/// For now this keeps UI compiling without old API/socket calls.
class OrderBloc extends Bloc<OrderEvent, OrderState> {
  OrderBloc() : super(const OrderState()) {
    on<OrderFetchOrders>(_noopAsync);
    on<OrderFetchById>(_noopAsync);
    on<OrderUpdateStatus>(_noopAsync);
    on<OrderAccept>(_noopAsync);
    on<OrderCancel>(_noopAsync);
    on<OrderDelete>(_noopAsync);
    on<OrderRefresh>(_noopAsync);
    on<OrderFilterByStatus>((event, emit) {
      emit(state.copyWith(filterStatus: event.status));
    });
    on<OrderFilterByType>((event, emit) {
      emit(state.copyWith(filterType: event.type));
    });
    on<OrderConnectSocket>(_noopAsync);
    on<OrderDisconnectSocket>(_noopAsync);
    on<OrderNewOrderReceived>(_noopAsync);
    on<OrderStatusUpdateReceived>(_noopAsync);
    on<OrderSocketConnectionChanged>((event, emit) {
      emit(state.copyWith(isSocketConnected: event.isConnected));
    });
  }

  Future<void> _noopAsync(OrderEvent event, Emitter<OrderState> emit) async {}
}
