import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/models/setup_status.dart';
import 'package:tap_console/providers/setup_provider.dart';
import 'package:tap_console/services/setup_api_service.dart';

/// A box out of the carton belongs to nobody: no data, no staff, nobody to log
/// in as. The owner's account on the remote server is the only credential that
/// exists, which is why this screen stands in front of the login.
class _StubSetup extends SetupApiService {
  _StubSetup({this.provisioned = false, this.branchId});

  bool provisioned;
  String? branchId;
  String? suspended;
  int? pendingOutbox;
  bool handoverNeedsManager = false;
  bool throwOnStatus = false;
  Object? failWith;

  /// What provision() answers, in order.
  final List<ProvisionResult> answers = [];
  final calls = <String>[];

  @override
  Future<SetupStatus> status() async {
    if (throwOnStatus) throw Exception('SocketException: nope');
    return SetupStatus(
      provisioned: provisioned,
      branchId: branchId,
      branchName: provisioned ? 'Main Branch' : null,
      suspended: suspended,
      pendingOutbox: pendingOutbox,
      handoverNeedsManager: handoverNeedsManager,
    );
  }

  @override
  Future<ProvisionResult> provision({
    required String username,
    required String password,
    String? branchId,
  }) async {
    calls.add('$username/$password/${branchId ?? '-'}');
    if (failWith != null) throw failWith!;
    return answers.removeAt(0);
  }
}

void main() {
  test(
    'a box that already belongs to a branch goes straight to the login',
    () async {
      final provider = SetupProvider(api: _StubSetup(provisioned: true));

      await provider.check();

      expect(provider.stage, SetupStage.ready);
    },
  );

  test('a box out of the carton asks for the owner', () async {
    final provider = SetupProvider(api: _StubSetup());

    await provider.check();

    expect(provider.stage, SetupStage.needsOwner);
  });

  test('a till configured the old way is not asked to set itself up', () async {
    // Its branch comes from the environment, so it reports provisioned:false
    // while syncing perfectly well. Gating the login on that flag put a setup
    // screen in front of a working counter.
    final provider = SetupProvider(
      api: _StubSetup(provisioned: false, branchId: 'df353066'),
    );

    await provider.check();

    expect(provider.stage, SetupStage.ready);
  });

  test('a box that cannot be reached is left to the login screen', () async {
    // Offering to wipe a box we cannot even talk to would be worse than
    // letting the login say the server is not answering.
    final provider = SetupProvider(api: _StubSetup()..throwOnStatus = true);

    await provider.check();

    expect(provider.stage, SetupStage.ready);
  });

  test('binds the box when the account runs one branch', () async {
    final api = _StubSetup();
    api.answers.add(
      const ProvisionResult(needsBranch: false, branchName: 'Main Branch'),
    );
    final provider = SetupProvider(api: api);

    await provider.provision(username: '+99312000001', password: 'secret');

    expect(provider.stage, SetupStage.done);
    expect(provider.branchName, 'Main Branch');
  });

  test('asks which branch, then binds without retyping the password', () async {
    final api = _StubSetup();
    api.answers.add(
      const ProvisionResult(
        needsBranch: true,
        branches: [
          BranchChoice(id: 'b1', name: 'Main Branch'),
          BranchChoice(id: 'b2', name: 'Terrace'),
        ],
      ),
    );
    api.answers.add(
      const ProvisionResult(needsBranch: false, branchName: 'Terrace'),
    );
    final provider = SetupProvider(api: api);

    await provider.provision(username: '+99312000001', password: 'secret');
    expect(provider.stage, SetupStage.needsBranch);
    expect(provider.branches, hasLength(2));

    await provider.provision(branchId: 'b2');

    expect(provider.stage, SetupStage.done);
    expect(provider.branchName, 'Terrace');
    // The owner typed the password once; the second pass carried it.
    expect(api.calls, ['+99312000001/secret/-', '+99312000001/secret/b2']);
  });

  test('a refused password is worth retyping, and says so', () async {
    final api = _StubSetup()
      ..failWith = const SetupFailure(
        message: 'Invalid username or password',
        wrongCredentials: true,
      );
    final provider = SetupProvider(api: api);

    await provider.provision(username: '+99312000001', password: 'wrong');

    expect(provider.stage, SetupStage.needsOwner);
    expect(provider.wrongCredentials, isTrue);
  });

  test('being refused by the box is not a wrong password either', () async {
    final api = _StubSetup()
      ..failWith = const SetupFailure(
        message: 'Missing permission: settings.manage',
        wrongCredentials: false,
        needsManager: true,
      );
    final provider = SetupProvider(api: api);

    await provider.provision(username: '+99312000001', password: 'secret');
    expect(provider.needsManager, isTrue);
    expect(provider.wrongCredentials, isFalse);

    api.failWith = null;
    api.answers.add(
      const ProvisionResult(needsBranch: false, branchName: 'Mado'),
    );
    await provider.provision();
    expect(provider.needsManager, isFalse);
  });

  test('a lost session is told apart, and clears on the next try', () async {
    final api = _StubSetup()
      ..failWith = const SetupFailure(
        message: 'already bound',
        wrongCredentials: false,
        needsLogin: true,
      );
    final provider = SetupProvider(api: api);

    await provider.provision(username: '+99312000001', password: 'secret');
    expect(provider.needsLogin, isTrue);
    expect(provider.needsManager, isFalse);

    api.failWith = null;
    api.answers.add(
      const ProvisionResult(needsBranch: false, branchName: 'Mado'),
    );
    await provider.provision();
    expect(provider.needsLogin, isFalse);
  });

  test('knows why the box stopped, until it is bound again', () async {
    final api = _StubSetup(provisioned: true)..suspended = '410: replaced';
    final provider = SetupProvider(api: api);

    await provider.check();
    expect(provider.suspended, '410: replaced');

    api.answers.add(
      const ProvisionResult(needsBranch: false, branchName: 'Mado'),
    );
    await provider.provision(username: 'o', password: 'p');
    expect(provider.suspended, isNull);
  });

  test('opening the handover reads what would be lost right then', () async {
    final api = _StubSetup(provisioned: true)..pendingOutbox = 1;
    final provider = SetupProvider(api: api);
    await provider.check();

    api.pendingOutbox = 7;
    provider.openSetup();
    await Future<void>.delayed(Duration.zero);

    expect(provider.pendingOutbox, 7);
  });

  test('a box that will not say shows no count', () async {
    final api = _StubSetup(provisioned: true)..pendingOutbox = 3;
    final provider = SetupProvider(api: api);
    await provider.check();

    api.throwOnStatus = true;
    provider.openSetup();
    await Future<void>.delayed(Duration.zero);

    expect(provider.pendingOutbox, isNull);
  });

  test('a server that cannot be reached is not a wrong password', () async {
    final api = _StubSetup()
      ..failWith = const SetupFailure(
        message: 'Could not reach the server',
        wrongCredentials: false,
      );
    final provider = SetupProvider(api: api);

    await provider.provision(username: '+99312000001', password: 'secret');

    expect(provider.stage, SetupStage.needsOwner);
    expect(provider.wrongCredentials, isFalse);
    expect(provider.error, contains('reach'));
  });

  test(
    'a bound box has no way out of setup unless it was opened by hand',
    () async {
      // Out of the carton there is nothing to go back to: the login has nobody
      // to log in as. The cancel button only belongs on the trip that started
      // from the login screen.
      final provider = SetupProvider(api: _StubSetup());

      await provider.check();

      expect(provider.stage, SetupStage.needsOwner);
      expect(provider.canCancel, isFalse);
    },
  );

  test('opening setup from the login leaves a way back', () async {
    final provider = SetupProvider(api: _StubSetup(provisioned: true));
    await provider.check();

    provider.openSetup();

    expect(provider.stage, SetupStage.needsOwner);
    expect(provider.canCancel, isTrue);

    provider.finish();

    expect(provider.stage, SetupStage.ready);
    expect(provider.canCancel, isFalse);
  });

  test('opening setup again starts from a clean form', () async {
    // Whatever the last attempt refused belongs to the last attempt.
    final api = _StubSetup(provisioned: true)
      ..failWith = const SetupFailure(
        message: 'Invalid username or password',
        wrongCredentials: true,
      );
    final provider = SetupProvider(api: api);
    provider.openSetup();
    await provider.provision(username: '+99312000001', password: 'wrong');
    expect(provider.wrongCredentials, isTrue);

    provider.finish();
    provider.openSetup();

    expect(provider.error, isNull);
    expect(provider.wrongCredentials, isFalse);
    expect(provider.branches, isEmpty);
  });

  test('the box decides whether a handover still needs a manager', () async {
    // The login screen has no token to send, so on a working box that request
    // can only be refused. It asks the box first and stops offering a button
    // that cannot work — this is where the answer arrives.
    final api = _StubSetup(provisioned: true)..handoverNeedsManager = true;
    final provider = SetupProvider(api: api);

    await provider.check();

    expect(provider.handoverNeedsManager, isTrue);
  });

  test('a box that cannot be reached is not assumed to want one', () async {
    // check() treats an unreachable box as provisioned so the login can say so
    // in its own words. The handover must not inherit a guess from that: a box
    // that never answered has told us nothing about who may bind it.
    final provider = SetupProvider(api: _StubSetup()..throwOnStatus = true);

    await provider.check();

    expect(provider.handoverNeedsManager, isFalse);
  });

  test('finishing hands over to the login', () async {
    final api = _StubSetup();
    api.answers.add(const ProvisionResult(needsBranch: false, branchName: 'X'));
    final provider = SetupProvider(api: api);
    await provider.provision(username: 'a', password: 'b');

    provider.finish();

    expect(provider.stage, SetupStage.ready);
  });
}
