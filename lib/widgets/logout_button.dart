import 'package:baytown_admin/providers/providers.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Ends the session: drops the realtime socket first so the server stops
/// pushing to a client that is about to forget its token, then clears auth.
Future<void> confirmLogout(BuildContext context) async {
  context.read<OrderProvider>().disconnectRealtime();
  context.read<ReservationProvider>().disconnectRealtime();
  await context.read<AuthProvider>().logout();
}
