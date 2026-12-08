import 'package:dio/dio.dart';

import '../models/iam_permission.dart';
import '../models/iam_role.dart';
import '../models/permission_override.dart';
import '../models/staff_member.dart';
import 'auth_service.dart';

class IamApiService {
  IamApiService({AuthService? authService})
    : _authService = authService ?? AuthService.instance;

  final AuthService _authService;

  Future<List<StaffMember>> fetchStaff() async {
    _ensureAuthenticated();
    try {
      final response = await _authService.authenticatedDio.get('/staff');
      final data = response.data;
      if (data is! List) {
        throw Exception('Unexpected staff response format');
      }
      return data
          .map((item) => StaffMember.fromJson(item as Map<String, dynamic>))
          .toList();
    } on DioException catch (error) {
      throw _wrapError('Failed to fetch staff', error);
    }
  }

  Future<List<IamRole>> fetchRoles() async {
    _ensureAuthenticated();
    try {
      final response = await _authService.authenticatedDio.get('/iam/roles');
      final data = response.data;
      if (data is! List) {
        throw Exception('Unexpected roles response format');
      }
      return data
          .map((item) => IamRole.fromJson(item as Map<String, dynamic>))
          .toList()
          .where((role) => role.scope == 'BRANCH')
          .toList();
    } on DioException catch (error) {
      throw _wrapError('Failed to fetch roles', error);
    }
  }

  Future<List<IamPermission>> fetchPermissions() async {
    _ensureAuthenticated();
    try {
      final response = await _authService.authenticatedDio.get(
        '/iam/permissions',
      );
      final data = response.data;
      if (data is! List) {
        throw Exception('Unexpected permissions response format');
      }
      return data
          .map((item) => IamPermission.fromJson(item as Map<String, dynamic>))
          .toList();
    } on DioException catch (error) {
      throw _wrapError('Failed to fetch permissions', error);
    }
  }

  Future<void> inviteStaff({
    required String phone,
    required String username,
    required String roleId,
    required String initialPin,
  }) async {
    _ensureAuthenticated();
    try {
      await _authService.authenticatedDio.post(
        '/staff/invite',
        data: {
          'phone': phone,
          'username': username,
          'roleId': roleId,
          'initialPin': initialPin,
        },
      );
    } on DioException catch (error) {
      throw _wrapError('Failed to create staff member', error);
    }
  }

  /// Changes anything about someone already on the staff. Every field is
  /// optional and only what is passed is sent, so toggling the switch in the
  /// list and saving the card both go through here without one undoing the
  /// other.
  Future<StaffMember> updateStaff({
    required String userId,
    bool? isActive,
    String? username,
    String? phone,
    String? roleId,
    String? newPin,
    String? newPassword,
  }) async {
    _ensureAuthenticated();
    final data = <String, dynamic>{};
    if (isActive != null) data['isActive'] = isActive;
    if (username != null) data['username'] = username;
    if (phone != null) data['phone'] = phone;
    if (roleId != null) data['roleId'] = roleId;
    if (newPin != null) data['newPin'] = newPin;
    // A box older than 1.1.16 refuses the unknown field (400) rather than
    // ignoring it, so it is sent only when a password was typed.
    if (newPassword != null) data['newPassword'] = newPassword;

    try {
      final response = await _authService.authenticatedDio.patch(
        '/staff/$userId',
        data: data,
      );
      return StaffMember.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw _wrapError('Failed to update staff member', error);
    }
  }

  /// Removes an account the branch never used. The box refuses it the moment
  /// the person has any history, and says so — the message is shown as it
  /// comes back rather than guessed at here.
  Future<void> deleteStaff(String userId) async {
    _ensureAuthenticated();
    try {
      await _authService.authenticatedDio.delete('/staff/$userId');
    } on DioException catch (error) {
      throw _wrapError('Failed to delete staff member', error);
    }
  }

  Future<List<PermissionOverride>> fetchPermissionOverrides(
    String userId,
  ) async {
    _ensureAuthenticated();
    try {
      final response = await _authService.authenticatedDio.get(
        '/iam/users/$userId/permission-overrides',
      );
      final data = response.data;
      if (data is! List) {
        throw Exception('Unexpected permission overrides response format');
      }
      return data
          .map(
            (item) => PermissionOverride.fromJson(item as Map<String, dynamic>),
          )
          .toList();
    } on DioException catch (error) {
      throw _wrapError('Failed to fetch permission overrides', error);
    }
  }

  Future<PermissionOverride> upsertPermissionOverride({
    required String userId,
    required String permissionId,
    required bool isGranted,
  }) async {
    _ensureAuthenticated();
    try {
      final response = await _authService.authenticatedDio.put(
        '/iam/users/$userId/permission-overrides',
        data: {'permissionId': permissionId, 'isGranted': isGranted},
      );
      return PermissionOverride.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw _wrapError('Failed to update permission override', error);
    }
  }

  Future<void> clearPermissionOverride({
    required String userId,
    required String permissionId,
  }) async {
    _ensureAuthenticated();
    try {
      await _authService.authenticatedDio.delete(
        '/iam/users/$userId/permission-overrides/$permissionId',
      );
    } on DioException catch (error) {
      throw _wrapError('Failed to clear permission override', error);
    }
  }

  void _ensureAuthenticated() {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }
  }

  Exception _wrapError(String prefix, DioException error) {
    final message = error.response?.data is Map
        ? ((error.response?.data as Map)['message'] ?? error.message)
        : error.message;
    return Exception('$prefix: $message');
  }
}
