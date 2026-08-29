/// Moved to `package:pos_ui`, re-exported here so the hundred imports that
/// name this path keep working.
///
/// Both apps kept their own copy of the design layer and drifted apart — the
/// brand fill ended up #B75310 in one and #FA7319 in the other. There is one
/// copy now; add new tokens to the package, not here.
export 'package:pos_ui/pos_ui.dart'
    show AppRadius, AppShadow, AppSpace, AppLayout, kScrimColor, panelDecoration;
