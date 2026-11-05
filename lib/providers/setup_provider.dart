import 'package:flutter/foundation.dart';

import '../models/setup_status.dart';
import '../services/setup_api_service.dart';

/// Where the first-run screen is in binding this box to a branch.
enum SetupStage {
  /// Asking the box whether it already belongs to someone.
  checking,

  /// It does — the login screen takes over.
  ready,

  /// It does not, and nobody has tried yet.
  needsOwner,

  /// The owner runs several branches and has to say which one this box is.
  needsBranch,

  /// Talking to the server: signing the owner in, wiping, pulling.
  working,

  /// Bound. The name is shown before handing over to the login.
  done,
}

/// The first-run screen's state.
///
/// A box out of the carton has no data and no staff, so there is nobody to log
/// in as — the owner's remote account is the only credential that exists. They
/// sign in here, the box asks the server who they are, and then it wipes
/// itself and pulls their branch from zero.
class SetupProvider extends ChangeNotifier {
  SetupProvider({SetupApiService? api}) : _api = api ?? SetupApiService();

  final SetupApiService _api;

  SetupStage stage = SetupStage.checking;

  /// The branches to choose from, when the owner runs more than one.
  List<BranchChoice> branches = const [];

  /// What this box ended up bound to.
  String? branchName;

  String? error;

  /// True when the error is a refused username or password — worth retyping,
  /// unlike a server that cannot be reached.
  bool wrongCredentials = false;

  /// True when this person may not bind this box, and has to ask someone who can.
  bool needsManager = false;

  /// Kept between the two passes: the owner types their password once, even
  /// when the first answer comes back asking which branch.
  String _username = '';
  String _password = '';

  /// The box already belongs to someone and the setup screen was opened on
  /// purpose — from the login, to hand the till to another branch. It needs a
  /// way back that an unbound box does not: there, there is nothing to go
  /// back to.
  bool _openedByHand = false;
  bool get canCancel => _openedByHand;

  /// Bind this till to a different branch than the one it holds.
  void openSetup() {
    _openedByHand = true;
    error = null;
    wrongCredentials = false;
    needsManager = false;
    branches = const [];
    stage = SetupStage.needsOwner;
    notifyListeners();
  }

  /// Whether the box already belongs to a branch.
  ///
  /// A box that cannot be reached at all is treated as provisioned: the login
  /// screen says "server is not answering" in its own words, and a setup
  /// screen offering to wipe a box we cannot even talk to would be worse.
  Future<void> check() async {
    stage = SetupStage.checking;
    notifyListeners();
    try {
      final status = await _api.status();
      branchName = status.branchName;
      // Knowing the branch is enough. Only a box with no branch at all has
      // nobody to log in as, which is the one case this screen is for.
      stage = status.knowsBranch ? SetupStage.ready : SetupStage.needsOwner;
    } catch (_) {
      stage = SetupStage.ready;
    }
    notifyListeners();
  }

  /// Bind the box. Called again with [branchId] when the owner has several
  /// branches and has picked one.
  Future<void> provision({
    String? username,
    String? password,
    String? branchId,
  }) async {
    _username = username ?? _username;
    _password = password ?? _password;

    stage = SetupStage.working;
    error = null;
    wrongCredentials = false;
    needsManager = false;
    notifyListeners();

    try {
      final result = await _api.provision(
        username: _username,
        password: _password,
        branchId: branchId,
      );
      if (result.needsBranch) {
        branches = result.branches;
        stage = SetupStage.needsBranch;
      } else {
        branchName = result.branchName;
        stage = SetupStage.done;
        // The password has done its job; there is no reason to keep it in
        // memory while the tablet sits on a counter.
        _password = '';
      }
    } on SetupFailure catch (failure) {
      error = failure.message;
      wrongCredentials = failure.wrongCredentials;
      needsManager = failure.needsManager;
      stage = branches.isEmpty ? SetupStage.needsOwner : SetupStage.needsBranch;
    } catch (e) {
      error = e.toString();
      stage = branches.isEmpty ? SetupStage.needsOwner : SetupStage.needsBranch;
    }
    notifyListeners();
  }

  /// Hand over to the login screen.
  void finish() {
    _openedByHand = false;
    stage = SetupStage.ready;
    notifyListeners();
  }

  /// Back to the owner form from the branch list — a wrong account is fixed by
  /// signing in as the right one.
  void backToOwner() {
    branches = const [];
    error = null;
    stage = SetupStage.needsOwner;
    notifyListeners();
  }
}
