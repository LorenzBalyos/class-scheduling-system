import 'package:flutter/material.dart';

import '../db/database.dart';
import 'motion.dart';

/// Palette: charcoal, graphite, silver, blush and coral.
class AppColors {
  static const charcoal = Color(0xFF2C2B30);
  static const graphite = Color(0xFF4F4F51);
  static const silver = Color(0xFFD6D6D6);
  static const blush = Color(0xFFF2C4CE);
  static const coral = Color(0xFFF58F7C);

  /// Card surfaces, a step lighter than the background.
  static const surface = Color(0xFF353439);
  static const surfaceHigh = Color(0xFF403F45);

  // Roles used throughout the app.
  static const navy = coral; // primary accent
  static const navyDark = charcoal;
  static const amber = blush; // secondary accent
  static const bg = charcoal;
  static const ink = Color(0xFFEDEDEE);
  static const muted = Color(0xFF9E9DA4);
  static const line = Color(0xFF4A494F);
  static const danger = Color(0xFFFF6B7A);
  static const dangerSoft = Color(0x26FF6B7A);
  static const success = Color(0xFF7ED6B2);

  static const gradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [coral, blush],
  );
}

/// A distinct pastel for each subject (same code → same color), tuned to
/// read well on charcoal.
Color subjectColor(String code) {
  const palette = [
    Color(0xFFF58F7C),
    Color(0xFFF2C4CE),
    Color(0xFFFFB38A),
    Color(0xFFC9B6E4),
    Color(0xFF8FD3C0),
    Color(0xFFF6D58E),
    Color(0xFF9CC9F5),
    Color(0xFFE8A0BF),
    Color(0xFFB5E48C),
    Color(0xFFFF9AA2),
    Color(0xFFA0E7E5),
    Color(0xFFD4A5FF),
  ];
  var h = 0;
  for (final c in code.codeUnits) {
    h = (h * 31 + c) & 0x7fffffff;
  }
  return palette[h % palette.length];
}

/// Standard page: title, subtitle, action buttons and content.
class PageScaffold extends StatelessWidget {
  const PageScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.actions = const [],
  });

  final String title;
  final String subtitle;
  final List<Widget> actions;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 700;
    return Padding(
      padding: EdgeInsets.fromLTRB(narrow ? 14 : 30, 24, narrow ? 14 : 30, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PopIn(
            from: const Offset(-24, 0),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 16,
              runSpacing: 12,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ],
                ),
                if (actions.isNotEmpty)
                  Wrap(spacing: 10, runSpacing: 10, children: actions),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Expanded(child: child),
        ],
      ),
    );
  }
}

/// Bubbly rounded panel with a soft inner sheen.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
  });
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: bubbleDecoration(),
      child: child,
    );
  }
}

BoxDecoration bubbleDecoration({Color? border, double radius = 28}) =>
    BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF3B3A40), AppColors.surface],
      ),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: border ?? Colors.white.withValues(alpha: 0.06)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x40000000),
          blurRadius: 24,
          offset: Offset(0, 10),
        ),
      ],
    );

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message = '',
  });
  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: PopIn(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  const PulseRings(size: 110, color: AppColors.blush),
                  Icon(icon, size: 34, color: AppColors.charcoal),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              if (message.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.muted),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Pill-shaped search box.
class SearchBox extends StatelessWidget {
  const SearchBox({
    super.key,
    required this.onChanged,
    this.hint = 'Search…',
    this.width = 280,
    this.controller,
  });
  final ValueChanged<String> onChanged;
  final String hint;
  final double width;
  final TextEditingController? controller;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: const TextStyle(fontSize: 14),
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: const Icon(
            Icons.search_rounded,
            size: 20,
            color: AppColors.coral,
          ),
          isDense: true,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(40),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(40),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}

/// Coral → blush gradient pill button with a glow and a squishy press.
class BubbleButton extends StatelessWidget {
  const BubbleButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.danger = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: HoverLift(
        radius: 40,
        glow: danger ? AppColors.danger : AppColors.coral,
        onTap: onPressed,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            gradient: danger
                ? const LinearGradient(
                    colors: [AppColors.danger, Color(0xFFFF9AA2)],
                  )
                : AppColors.gradient,
            borderRadius: BorderRadius.circular(40),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 19, color: AppColors.charcoal),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.charcoal,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void showSnack(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        width: 420,
        shape: const StadiumBorder(),
        backgroundColor: error ? AppColors.danger : AppColors.blush,
        content: Row(
          children: [
            Icon(
              error ? Icons.error_outline : Icons.check_circle_outline,
              color: AppColors.charcoal,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: AppColors.charcoal,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
}

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Delete',
  bool danger = true,
}) async {
  final ok = await showBubbleDialog<bool>(
    context,
    (context) => Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Heartbeat(
                active: danger,
                child: _IconBubble(
                  icon: danger
                      ? Icons.delete_outline_rounded
                      : Icons.help_outline_rounded,
                  danger: danger,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                style: const TextStyle(color: AppColors.muted, height: 1.5),
              ),
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  BubbleButton(
                    label: confirmLabel,
                    danger: danger,
                    onPressed: () => Navigator.pop(context, true),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
  return ok ?? false;
}

class _IconBubble extends StatelessWidget {
  const _IconBubble({required this.icon, this.danger = false});
  final IconData icon;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        gradient: danger
            ? const LinearGradient(
                colors: [AppColors.danger, Color(0xFFFF9AA2)],
              )
            : AppColors.gradient,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Icon(icon, color: AppColors.charcoal),
    );
  }
}

/// Dialog with a form. Validates the fields, runs [onSave] and shows any
/// database error (like a duplicate code) inside the dialog.
class FormDialog extends StatefulWidget {
  const FormDialog({
    super.key,
    required this.title,
    required this.icon,
    required this.fields,
    required this.onSave,
    this.extra,
    this.width = 500,
    this.saveLabel = 'Save',
  });

  final String title;
  final IconData icon;
  final List<Widget> fields;
  final Future<void> Function() onSave;
  final Widget? extra;
  final double width;
  final String saveLabel;

  @override
  State<FormDialog> createState() => _FormDialogState();
}

class _FormDialogState extends State<FormDialog> {
  final _formKey = GlobalKey<FormState>();
  bool _saving = false;
  String? _error;

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave();
      if (mounted) Navigator.of(context).pop(true);
    } on ValidationException catch (e) {
      setState(() => _error = e.message);
    } on _Cancelled {
      // The user backed out of a confirmation; keep the dialog open.
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: widget.width),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(26),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    _IconBubble(icon: widget.icon),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        widget.title,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: _saving
                          ? null
                          : () => Navigator.of(context).pop(false),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                for (final (i, f) in widget.fields.indexed) ...[
                  PopIn(
                    delay: PopIn.stagger(i, stepMs: 45),
                    from: const Offset(0, 12),
                    child: f,
                  ),
                  const SizedBox(height: 14),
                ],
                if (widget.extra != null) ...[
                  widget.extra!,
                  const SizedBox(height: 14),
                ],
                AnimatedSize(
                  duration: const Duration(milliseconds: 250),
                  child: _error == null
                      ? const SizedBox(width: double.infinity)
                      : Container(
                          margin: const EdgeInsets.only(bottom: 14),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.dangerSoft,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.error_outline,
                                color: AppColors.danger,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _error!,
                                  style: const TextStyle(
                                    color: AppColors.danger,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: _saving
                          ? null
                          : () => Navigator.of(context).pop(false),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 8),
                    BubbleButton(
                      key: const Key('form_save'),
                      label: _saving ? 'Saving…' : widget.saveLabel,
                      icon: Icons.check_rounded,
                      onPressed: _saving ? null : _save,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Throw from a FormDialog's onSave to stay in the dialog silently.
class _Cancelled implements Exception {
  const _Cancelled();
}

const cancelSave = _Cancelled();

/// Text field with the app's look.
TextFormField textField(
  TextEditingController controller,
  String label, {
  bool required = true,
  TextInputType? keyboard,
  String? Function(String)? validate,
  Key? key,
  int maxLines = 1,
}) {
  return TextFormField(
    key: key,
    controller: controller,
    keyboardType: keyboard,
    maxLines: maxLines,
    decoration: InputDecoration(labelText: label),
    validator: (v) {
      final value = v?.trim() ?? '';
      if (required && value.isEmpty) return '$label is required';
      return validate?.call(value);
    },
  );
}

/// Dropdown with the app's look.
DropdownButtonFormField<T> dropdown<T>({
  required String label,
  required T? value,
  required List<(T, String)> items,
  required ValueChanged<T?> onChanged,
  Key? key,
}) {
  return DropdownButtonFormField<T>(
    key: key,
    initialValue: value,
    isExpanded: true,
    borderRadius: BorderRadius.circular(18),
    decoration: InputDecoration(labelText: label),
    items: [
      for (final (v, text) in items)
        DropdownMenuItem(
          value: v,
          child: Text(text, overflow: TextOverflow.ellipsis),
        ),
    ],
    onChanged: onChanged,
    validator: (v) => v == null ? 'Choose a ${label.toLowerCase()}' : null,
  );
}

/// Big rounded stat bubble with a counting number and a ring decoration.
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.onTap,
  });

  final String label;
  final int value;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return HoverLift(
      onTap: onTap,
      glow: color,
      child: Container(
        width: 190,
        height: 112,
        decoration: bubbleDecoration(),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            // Decorative rings peeking from the corner.
            Positioned(
              right: -26,
              bottom: -26,
              child: Container(
                width: 92,
                height: 92,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: color.withValues(alpha: 0.18),
                    width: 10,
                  ),
                ),
              ),
            ),
            Positioned(
              right: 10,
              bottom: 10,
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, color: color, size: 20),
                  ),
                  const Spacer(),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      CountUp(
                        value,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          height: 1,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
