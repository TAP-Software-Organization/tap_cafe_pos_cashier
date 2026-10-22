import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import 'ds_button.dart';

/// The kit's `.panel`: a white card with a hairline ring, an optional titled
/// head and a body.
class DsPanel extends StatelessWidget {
  const DsPanel({
    super.key,
    required this.child,
    this.title,
    this.subtitle,
    this.trailing,
    this.padding = const EdgeInsets.all(18),
    this.radius = AppRadius.r14,
    this.shadow,
  });

  final Widget child;
  final String? title;
  final String? subtitle;

  /// Actions pinned to the right of the head.
  final Widget? trailing;

  final EdgeInsets padding;
  final double radius;
  final List<BoxShadow>? shadow;

  bool get _hasHead => title != null || subtitle != null || trailing != null;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: panelDecoration(radius: radius, shadow: shadow),
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_hasHead) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (title != null)
                        Text(
                          title!,
                          style: AppStyle.labelMd.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: AppStyle.paraXs.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: AppSpace.s3),
                  trailing!,
                ],
              ],
            ),
            const SizedBox(height: AppSpace.s4),
          ],
          Flexible(child: child),
        ],
      ),
    );
  }
}

/// A single row inside a settings list: a white strip with a hairline ring.
///
/// Rows are their own surface in this design rather than dividers inside one
/// big panel, which is what lets a row carry its own actions without the list
/// turning into a grid.
class DsRow extends StatelessWidget {
  const DsRow({
    super.key,
    required this.children,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppSpace.s4,
      vertical: AppSpace.s3,
    ),
    this.tint,
    this.minHeight = 64,
  });

  final List<Widget> children;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  /// Overrides the white fill — used for the header strip of a grouped list.
  final Color? tint;

  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final body = Container(
      constraints: BoxConstraints(minHeight: minHeight),
      padding: padding,
      child: Row(children: children),
    );

    return Material(
      color: tint ?? AppColors.backgroundTertiary,
      borderRadius: BorderRadius.circular(AppRadius.r12),
      child: onTap == null
          ? Ink(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.r12),
                border: Border.all(color: AppColors.borderDefault),
              ),
              child: body,
            )
          : InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(AppRadius.r12),
              child: Ink(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.r12),
                  border: Border.all(color: AppColors.borderDefault),
                ),
                child: body,
              ),
            ),
    );
  }
}

/// A bordered search field — the kit's `.table-search`.
class DsSearchField extends StatelessWidget {
  const DsSearchField({
    super.key,
    required this.controller,
    this.hintText,
    this.onChanged,
    this.onSubmitted,
    this.width = 260,
  });

  final TextEditingController controller;
  final String? hintText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: AppLayout.touchTarget,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        style: AppStyle.paraSm.copyWith(color: AppColors.textPrimary),
        cursorColor: AppColors.accentBrand,
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: AppColors.backgroundTertiary,
          hintText: hintText,
          hintStyle: AppStyle.paraSm.copyWith(color: AppColors.textFaint),
          prefixIcon: const Icon(
            Icons.search,
            size: 18,
            color: AppColors.textFaint,
          ),
          prefixIconConstraints: const BoxConstraints(minWidth: 38),
          suffixIcon: controller.text.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(
                    Icons.close,
                    size: 16,
                    color: AppColors.textFaint,
                  ),
                  onPressed: () {
                    controller.clear();
                    onChanged?.call('');
                  },
                ),
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          border: _border(AppColors.borderDefault),
          enabledBorder: _border(AppColors.borderDefault),
          focusedBorder: _border(AppColors.accentBrand),
        ),
      ),
    );
  }

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadius.r10),
    borderSide: BorderSide(color: color),
  );
}

/// A labelled text input, as used in the edit and add-staff forms.
class DsField extends StatelessWidget {
  const DsField({
    super.key,
    required this.label,
    required this.controller,
    this.hintText,
    this.keyboardType,
    this.onChanged,
    this.errorText,
    this.maxLength,
    this.enabled = true,
    this.inputFormatters,
    this.minLines,
    this.maxLines = 1,
  });

  final String label;
  final TextEditingController controller;
  final String? hintText;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;
  final String? errorText;
  final int? maxLength;
  final bool enabled;

  /// What the box refuses while it is being typed into — digits only, two
  /// decimals. Kept here rather than in the caller so a price field looks and
  /// behaves the same wherever it turns up.
  final List<TextInputFormatter>? inputFormatters;

  /// Room for more than one line, for the few fields that are prose: what is
  /// in a dish, a note on a write-off.
  final int? minLines;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // A caller that has already said what the box is for — a row with
        // the name and a switch on it — passes no label, and gets no empty
        // line where one would have been.
        if (label.isNotEmpty) ...[
          Text(
            label,
            style: AppStyle.labelXs.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 6),
        ],
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          onChanged: onChanged,
          enabled: enabled,
          maxLength: maxLength,
          inputFormatters: inputFormatters,
          minLines: minLines,
          maxLines: maxLines,
          style: AppStyle.paraSm.copyWith(color: AppColors.textPrimary),
          cursorColor: AppColors.accentBrand,
          decoration: InputDecoration(
            isDense: true,
            counterText: '',
            filled: true,
            fillColor: enabled
                ? AppColors.backgroundTertiary
                : AppColors.backgroundSecondary,
            hintText: hintText,
            hintStyle: AppStyle.paraSm.copyWith(color: AppColors.textFaint),
            errorText: errorText,
            errorStyle: AppStyle.b4Regular.copyWith(color: AppColors.textError),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpace.s3,
              vertical: 14,
            ),
            border: _border(AppColors.borderDefault),
            enabledBorder: _border(AppColors.borderDefault),
            disabledBorder: _border(AppColors.borderDefault),
            focusedBorder: _border(AppColors.accentBrand),
            errorBorder: _border(AppColors.borderError),
            focusedErrorBorder: _border(AppColors.borderError),
          ),
        ),
      ],
    );
  }

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadius.r10),
    borderSide: BorderSide(color: color),
  );
}

/// The empty state used inside panels and drawers.
class DsEmptyState extends StatelessWidget {
  const DsEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.backgroundSecondary,
                borderRadius: BorderRadius.circular(AppRadius.r16),
              ),
              child: Icon(icon, size: 26, color: AppColors.textFaint),
            ),
            const SizedBox(height: AppSpace.s4),
            Text(
              title,
              style: AppStyle.labelMd.copyWith(color: AppColors.textPrimary),
              textAlign: TextAlign.center,
            ),
            if (message != null) ...[
              const SizedBox(height: 6),
              Text(
                message!,
                style: AppStyle.paraSm.copyWith(color: AppColors.textTertiary),
                textAlign: TextAlign.center,
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: AppSpace.s5),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Shared chrome for the right-hand drawers: scrim, sheet, head with a close
/// button, scrolling body and a pinned footer.
class DsDrawerSheet extends StatelessWidget {
  const DsDrawerSheet({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.footer,
    this.width = AppLayout.drawerWidth,
    this.onClose,
    this.headTrailing,
    this.bodyPadding = const EdgeInsets.all(AppSpace.s5),
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? footer;
  final double width;
  final VoidCallback? onClose;

  /// Extra actions next to the close button.
  final Widget? headTrailing;

  final EdgeInsets bodyPadding;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        width: width,
        height: double.infinity,
        decoration: const BoxDecoration(
          color: AppColors.backgroundTertiary,
          boxShadow: AppShadow.overlay,
        ),
        // The ink surface sits inside the painted box, not around it. A
        // ListTile draws its selection and its tap ripple on the nearest
        // Material above it, so a Material outside this decoration would
        // have the decoration paint straight over both — rows that do not
        // answer the finger, and an assertion in a debug build.
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.s5,
                  AppSpace.s4,
                  AppSpace.s3,
                  AppSpace.s4,
                ),
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: AppColors.borderDefault),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            title,
                            style: AppStyle.labelMd.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                          if (subtitle != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              subtitle!,
                              style: AppStyle.paraXs.copyWith(
                                color: AppColors.textTertiary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (headTrailing != null) headTrailing!,
                    DsIconButton(
                      icon: Icons.close,
                      onPressed:
                          onClose ?? () => Navigator.of(context).maybePop(),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: bodyPadding,
                  child: child,
                ),
              ),
              if (footer != null)
                Container(
                  padding: const EdgeInsets.all(AppSpace.s5),
                  decoration: const BoxDecoration(
                    color: AppColors.backgroundTertiary,
                    border: Border(
                      top: BorderSide(color: AppColors.borderDefault),
                    ),
                  ),
                  child: footer!,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens [sheet] as a right-hand drawer over a dimmed page.
Future<T?> showDsDrawer<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: AppLayout.scrim,
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (context, _, _) => builder(context),
    transitionBuilder: (context, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(1, 0),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      );
    },
  );
}
