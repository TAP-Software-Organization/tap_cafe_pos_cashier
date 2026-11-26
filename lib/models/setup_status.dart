/// Whether this box knows which branch it belongs to.
///
/// A box out of the carton belongs to nobody: it has no data and no staff, so
/// there is nobody to log in as. That is the whole reason the setup screen
/// stands in front of the login rather than behind it.
class SetupStatus {
  const SetupStatus({
    required this.provisioned,
    this.branchId,
    this.branchName,
    this.suspended,
    this.pendingOutbox,
    this.handoverNeedsManager = false,
  });

  final bool provisioned;
  final String? branchId;
  final String? branchName;

  /// Why the box has stopped syncing, when it has. The till keeps working.
  final String? suspended;

  /// Changes on the box the server has not had yet, which binding would lose.
  /// Null when the box could not say.
  final int? pendingOutbox;

  /// Whether binding this box now needs a signed-in manager.
  ///
  /// There are two ways into the handover and only one of them holds a token:
  /// the button under the login sends none, so on a working box the box
  /// refused it every time and the screen looked broken. Asking first means
  /// the button is only offered where it would be taken.
  ///
  /// False when the box does not say. An older box answers exactly as it did
  /// before this field existed, and hiding the one way back on a box that has
  /// stopped syncing would be the worse mistake of the two.
  final bool handoverNeedsManager;

  /// Whether this box knows which branch it is at all.
  ///
  /// `provisioned` is only true for a box bound through the setup screen. A
  /// till configured the old way — the branch in its environment — reports
  /// false while happily syncing, and gating the login on that flag alone
  /// would have put a setup screen in front of a working counter.
  bool get knowsBranch => provisioned || (branchId?.isNotEmpty ?? false);

  factory SetupStatus.fromJson(Map<String, dynamic> json) => SetupStatus(
    provisioned: json['provisioned'] == true,
    branchId: json['branchId'] as String?,
    branchName: json['branchName'] as String?,
    suspended: json['suspended'] as String?,
    pendingOutbox: ((json['sync'] as Map?)?['pendingOutbox'] as num?)?.toInt(),
    handoverNeedsManager: json['handoverNeedsManager'] == true,
  );
}

/// One of the branches an owner runs, when their account runs more than one
/// and the box has to be told which of them it is.
class BranchChoice {
  const BranchChoice({required this.id, required this.name, this.tenantName});

  final String id;
  final String name;
  final String? tenantName;

  factory BranchChoice.fromJson(Map<String, dynamic> json) => BranchChoice(
    id: (json['id'] as String?) ?? (json['branchId'] as String?) ?? '',
    name: (json['name'] as String?) ?? (json['branchName'] as String?) ?? '',
    tenantName: (json['tenantName'] as String?) ?? (json['tenant'] as String?),
  );
}

/// What came back from an attempt to bind this box to a branch.
///
/// Either the box is bound, or the owner runs several branches and has to say
/// which one — the same request again, with the branch named.
class ProvisionResult {
  const ProvisionResult({
    required this.needsBranch,
    this.branches = const [],
    this.branchId,
    this.branchName,
    this.tenantName,
  });

  final bool needsBranch;
  final List<BranchChoice> branches;
  final String? branchId;
  final String? branchName;
  final String? tenantName;

  factory ProvisionResult.fromJson(Map<String, dynamic> json) {
    final needs = json['needsBranch'] == true;
    return ProvisionResult(
      needsBranch: needs,
      branches: (json['branches'] as List<dynamic>? ?? const [])
          .map(
            (e) => BranchChoice.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(),
      branchId: json['branchId'] as String?,
      branchName: json['branchName'] as String?,
      tenantName: json['tenantName'] as String?,
    );
  }
}
