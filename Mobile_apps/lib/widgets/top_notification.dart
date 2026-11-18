import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

enum TopNotificationType {
  success,
  error,
  info,
  warning,
}

class TopNotification {
  static OverlayEntry? _currentEntry;
  static Timer? _autoDismissTimer;
  static GlobalKey<NavigatorState>? navigatorKey;

  /// Tampilkan notifikasi estetik di bagian ATAS layar
  static void show(
    BuildContext? context, {
    required String message,
    String? title,
    TopNotificationType type = TopNotificationType.success,
    Duration duration = const Duration(milliseconds: 3200),
  }) {
    // Cari overlay yang valid (dari context atau dari navigatorKey)
    OverlayState? overlayState;
    if (context != null && context.mounted) {
      overlayState = Overlay.maybeOf(context, rootOverlay: true);
    }
    overlayState ??= navigatorKey?.currentState?.overlay;

    if (overlayState == null) return;

    // Bersihkan notifikasi sebelumnya jika sedang aktif
    dismiss();

    final overlay = overlayState;
    late OverlayEntry entry;

    entry = OverlayEntry(
      builder: (ctx) => _TopNotificationWidget(
        title: title ?? _defaultTitle(type),
        message: message,
        type: type,
        duration: duration,
        onDismiss: () {
          dismiss();
        },
      ),
    );

    _currentEntry = entry;
    overlay.insert(entry);

    _autoDismissTimer = Timer(duration, () {
      dismiss();
    });
  }

  static void success(
    BuildContext? context,
    String message, {
    String? title,
    Duration duration = const Duration(milliseconds: 3200),
  }) {
    show(
      context,
      message: message,
      title: title ?? 'Berhasil',
      type: TopNotificationType.success,
      duration: duration,
    );
  }

  static void error(
    BuildContext? context,
    String message, {
    String? title,
    Duration duration = const Duration(milliseconds: 3800),
  }) {
    show(
      context,
      message: message,
      title: title ?? 'Peringatan',
      type: TopNotificationType.error,
      duration: duration,
    );
  }

  static void info(
    BuildContext? context,
    String message, {
    String? title,
    Duration duration = const Duration(milliseconds: 3200),
  }) {
    show(
      context,
      message: message,
      title: title ?? 'Informasi',
      type: TopNotificationType.info,
      duration: duration,
    );
  }

  static void warning(
    BuildContext? context,
    String message, {
    String? title,
    Duration duration = const Duration(milliseconds: 3600),
  }) {
    show(
      context,
      message: message,
      title: title ?? 'Perhatian',
      type: TopNotificationType.warning,
      duration: duration,
    );
  }

  static void dismiss() {
    _autoDismissTimer?.cancel();
    _autoDismissTimer = null;
    try {
      _currentEntry?.remove();
    } catch (_) {}
    _currentEntry = null;
  }

  static String _defaultTitle(TopNotificationType type) {
    switch (type) {
      case TopNotificationType.success:
        return 'Berhasil';
      case TopNotificationType.error:
        return 'Perhatian';
      case TopNotificationType.warning:
        return 'Pemberitahuan';
      case TopNotificationType.info:
        return 'Informasi';
    }
  }
}

class _TopNotificationWidget extends StatefulWidget {
  final String title;
  final String message;
  final TopNotificationType type;
  final Duration duration;
  final VoidCallback onDismiss;

  const _TopNotificationWidget({
    required this.title,
    required this.message,
    required this.type,
    required this.duration,
    required this.onDismiss,
  });

  @override
  State<_TopNotificationWidget> createState() => _TopNotificationWidgetState();
}

class _TopNotificationWidgetState extends State<_TopNotificationWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _animCtrl;
  late Animation<Offset> _slideAnim;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );

    _slideAnim = Tween<Offset>(
      begin: const Offset(0, -1.1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animCtrl,
      curve: Curves.easeOutCubic,
    ));

    _fadeAnim = CurvedAnimation(
      parent: _animCtrl,
      curve: Curves.easeOut,
    );

    _animCtrl.forward();
  }

  Future<void> _hideAndDismiss() async {
    if (!mounted) return;
    await _animCtrl.reverse();
    widget.onDismiss();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    Color iconBg;
    Color iconColor;
    Color borderColor;
    Color glowColor;
    IconData iconData;

    switch (widget.type) {
      case TopNotificationType.success:
        iconBg = AppColors.primaryLight;
        iconColor = AppColors.primary;
        borderColor = AppColors.primaryBorder;
        glowColor = AppColors.primary.withValues(alpha: 0.14);
        iconData = Icons.check_circle_rounded;
        break;
      case TopNotificationType.error:
        iconBg = const Color(0xFFFFF1F2);
        iconColor = const Color(0xFFE11D48);
        borderColor = const Color(0xFFFECDD3);
        glowColor = const Color(0xFFE11D48).withValues(alpha: 0.14);
        iconData = Icons.error_rounded;
        break;
      case TopNotificationType.warning:
        iconBg = const Color(0xFFFFFBEB);
        iconColor = const Color(0xFFD97706);
        borderColor = const Color(0xFFFDE68A);
        glowColor = const Color(0xFFD97706).withValues(alpha: 0.14);
        iconData = Icons.warning_rounded;
        break;
      case TopNotificationType.info:
        iconBg = const Color(0xFFF1F5F9);
        iconColor = const Color(0xFF475569);
        borderColor = const Color(0xFFE2E8F0);
        glowColor = Colors.black.withValues(alpha: 0.08);
        iconData = Icons.info_rounded;
        break;
    }

    return Positioned(
      top: topPadding + 10,
      left: 16,
      right: 16,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Material(
            color: Colors.transparent,
            child: Dismissible(
              key: UniqueKey(),
              direction: DismissDirection.up,
              onDismissed: (_) => widget.onDismiss(),
              child: SlideTransition(
                position: _slideAnim,
                child: FadeTransition(
                  opacity: _fadeAnim,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: borderColor, width: 1.4),
                      boxShadow: [
                        BoxShadow(
                          color: glowColor,
                          blurRadius: 22,
                          offset: const Offset(0, 8),
                        ),
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Left Icon Badge
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: iconBg,
                            shape: BoxShape.circle,
                            border: Border.all(color: borderColor, width: 1.2),
                          ),
                          child: Icon(
                            iconData,
                            color: iconColor,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),

                        // Title & Message Content
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.title,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.dark,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                widget.message,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textMain,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(width: 6),

                        // Close / Dismiss Button
                        InkWell(
                          onTap: _hideAndDismiss,
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.grey.shade100,
                            ),
                            child: const Icon(
                              Icons.close_rounded,
                              size: 15,
                              color: AppColors.lightText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
