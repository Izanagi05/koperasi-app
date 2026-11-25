import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../providers/app_state.dart';
import '../theme/app_theme.dart';
import 'top_notification.dart';

const MethodChannel _deviceNativeChannel =
    MethodChannel('com.koperasi.indramayu/device_accounts');

/// Membuka halaman pembayaran DOKU Checkout (WebView in-app utama + sheet kontrol status).
/// Mengembalikan `true` apabila pembayaran terverifikasi SUCCESS di DOKU.
Future<bool?> showDokuCheckoutSheet({
  required BuildContext context,
  required AppState appState,
  required String invoiceNumber,
  required String checkoutUrl,
  required int amount,
  required String title,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _DokuCheckoutSheet(
      appState: appState,
      invoiceNumber: invoiceNumber,
      checkoutUrl: checkoutUrl,
      amount: amount,
      title: title,
    ),
  );
}

class _DokuCheckoutSheet extends StatefulWidget {
  final AppState appState;
  final String invoiceNumber;
  final String checkoutUrl;
  final int amount;
  final String title;

  const _DokuCheckoutSheet({
    required this.appState,
    required this.invoiceNumber,
    required this.checkoutUrl,
    required this.amount,
    required this.title,
  });

  @override
  State<_DokuCheckoutSheet> createState() => _DokuCheckoutSheetState();
}

class _DokuCheckoutSheetState extends State<_DokuCheckoutSheet> {
  bool _checkingStatus = false;
  bool _isPaid = false;
  bool _showQrCode = false;
  String _gatewayStatus = 'PENDING';
  String? _channel;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    // Langsung buka halaman WebView resmi DOKU begitu tagihan dibuat
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.checkoutUrl.trim().isNotEmpty) {
        _openCheckoutUrl(autoLaunch: true);
      }
    });
  }

  String _formatRupiah(int amount) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(amount);
  }

  void _copyText(String value, String message) {
    Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    setState(() {
      _statusMessage = message;
    });
    TopNotification.info(context, message, title: 'Tersalin');
  }

  Future<bool> _launchCheckoutInBrowser(String url) async {
    final uri = Uri.parse(url);
    for (final mode in [
      LaunchMode.inAppBrowserView,
      LaunchMode.externalApplication,
      LaunchMode.platformDefault,
    ]) {
      try {
        final ok = await launchUrl(uri, mode: mode);
        if (ok) return true;
      } catch (e) {
        debugPrint('url_launcher ($mode) error: $e');
      }
    }

    // Fallback ke channel native MainActivity yang sudah ada di APK Android
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        final ok = await _deviceNativeChannel.invokeMethod<bool>(
          'openExternalUrl',
          {'url': url},
        );
        if (ok == true) return true;
      } catch (e) {
        debugPrint('MainActivity openExternalUrl fallback error: $e');
      }
    }
    return false;
  }

  Future<void> _openCheckoutUrl({bool autoLaunch = false}) async {
    final trimmed = widget.checkoutUrl.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _statusMessage = 'Link checkout DOKU kosong dari server.';
      });
      TopNotification.error(context, 'Link checkout DOKU tidak tersedia.');
      return;
    }

    // 1. Buka halaman DOKU Checkout langsung di in-app WebView jika plugin aktif
    if (!kIsWeb) {
      WebViewController? webController;
      try {
        webController = WebViewController();
        await webController.setJavaScriptMode(JavaScriptMode.unrestricted);
        await webController.setBackgroundColor(Colors.white);
        await webController.setUserAgent(
          'Mozilla/5.0 (Linux; Android 13; Mobile) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Mobile Safari/537.36',
        );
      } catch (e) {
        debugPrint('WebView belum siap di build aktif (butuh cold run): $e');
        webController = null;
      }

      if (webController != null && mounted) {
        final paidFromWebView = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => _DokuWebViewScreen(
              appState: widget.appState,
              controller: webController!,
              invoiceNumber: widget.invoiceNumber,
              checkoutUrl: trimmed,
              amount: widget.amount,
              title: widget.title,
              onLaunchBrowser: () => _launchCheckoutInBrowser(trimmed),
            ),
          ),
        );

        if (!mounted) return;
        if (paidFromWebView == true) {
          setState(() {
            _isPaid = true;
            _gatewayStatus = 'SUCCESS';
            _statusMessage = 'Pembayaran DOKU berhasil diverifikasi lunas!';
          });
          Navigator.pop(context, true);
          return;
        }
        await _checkStatus(silentIfPending: true);
        return;
      }
    }

    // 2. Bila APK saat ini belum di-rebuild dengan webview_flutter, coba browser Chrome / MainActivity
    if (await _launchCheckoutInBrowser(trimmed)) {
      if (mounted) {
        setState(() {
          _statusMessage =
              'Halaman DOKU Checkout terbuka di browser. Setelah bayar / selesai simulator, kembali ke sini dan tekan "Cek Status Bayar Otomatis".';
        });
      }
      return;
    }

    if (!mounted) return;
    Clipboard.setData(ClipboardData(text: trimmed));
    setState(() {
      _showQrCode = true;
      _statusMessage =
          'Untuk menampilkan WebView DOKU langsung di dalam aplikasi, hentikan lalu jalankan "flutter run" ulang 1x. Tautan & QR Checkout sementara disiapkan di sini.';
    });
    if (!autoLaunch) {
      TopNotification.info(
        context,
        'Link Checkout disalin. Lakukan Stop & "flutter run" ulang 1x untuk WebView in-app.',
        title: 'Link DOKU Disalin',
      );
    }
  }

  Future<void> _checkStatus({bool silentIfPending = false}) async {
    setState(() {
      _checkingStatus = true;
      if (!silentIfPending) _statusMessage = null;
    });

    final res = await widget.appState.verifyDokuPayment(widget.invoiceNumber);
    if (!mounted) return;

    if (res['success'] == true && res['data'] is Map) {
      final data = Map<String, dynamic>.from(res['data'] as Map);
      final paid = data['paid'] == true;
      final gwStatus = (data['gateway_status'] ?? 'PENDING').toString();
      final channel = data['channel']?.toString();

      setState(() {
        _checkingStatus = false;
        _isPaid = paid;
        _gatewayStatus = gwStatus;
        _channel = (channel != null && channel.isNotEmpty) ? channel : null;
        if (paid) {
          _statusMessage =
              'Pembayaran lunas melalui ${_channel ?? 'DOKU Gateway'} & langsung dibukukan ke kas koperasi!';
        } else if (!silentIfPending) {
          _statusMessage =
              'Status masih $gwStatus. Selesaikan pembayaran di halaman Checkout DOKU atau DOKU Simulator lalu cek kembali.';
        }
      });

      if (paid) {
        TopNotification.success(
          context,
          'Pembayaran DOKU LUNAS & sudah masuk ke buku kas koperasi!',
          title: 'Pembayaran Berhasil',
        );
        await Future.delayed(const Duration(milliseconds: 900));
        if (mounted) {
          Navigator.pop(context, true);
        }
      } else if (!silentIfPending) {
        TopNotification.info(
          context,
          'Status DOKU saat ini: $gwStatus',
          title: 'Menunggu Pembayaran',
        );
      }
    } else {
      final err = res['message']?.toString() ?? 'Gagal memeriksa status DOKU.';
      setState(() {
        _checkingStatus = false;
        _statusMessage = err;
      });
      if (!silentIfPending) {
        TopNotification.error(context, err, title: 'Gagal Cek Status');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.of(context).viewInsets.bottom + 24;
    final maxH = MediaQuery.of(context).size.height * 0.9;

    return Container(
      constraints: BoxConstraints(maxHeight: maxH),
      padding: EdgeInsets.fromLTRB(20, 14, 20, bottomPad),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _isPaid
                        ? AppColors.primaryLight
                        : const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    _isPaid
                        ? Icons.verified_rounded
                        : Icons.qr_code_scanner_rounded,
                    color:
                        _isPaid ? AppColors.primary : const Color(0xFFD97706),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: AppColors.dark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'DOKU Checkout • WebView & Simulator',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.mutedText,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: _isPaid
                        ? AppColors.primaryLight
                        : const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _isPaid ? 'LUNAS' : _gatewayStatus,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      color: _isPaid
                          ? AppColors.primary
                          : const Color(0xFFB45309),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Nominal Tagihan DOKU',
                        style: TextStyle(
                            fontSize: 11.5, color: AppColors.mutedText),
                      ),
                      Text(
                        _formatRupiah(widget.amount),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Nomor Invoice DOKU',
                              style: TextStyle(
                                  fontSize: 10, color: AppColors.lightText),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              widget.invoiceNumber,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                fontFamily: 'monospace',
                                color: AppColors.dark,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => _copyText(
                          widget.invoiceNumber,
                          'Nomor invoice ${widget.invoiceNumber} disalin.',
                        ),
                        icon: const Icon(Icons.copy_rounded,
                            size: 18, color: AppColors.primary),
                        tooltip: 'Salin Invoice',
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Tautan Checkout DOKU',
                    style: TextStyle(fontSize: 10, color: AppColors.lightText),
                  ),
                  const SizedBox(height: 2),
                  SelectableText(
                    widget.checkoutUrl,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 2,
                  ),
                ],
              ),
            ),

            if (_showQrCode && widget.checkoutUrl.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.primaryBorder),
                ),
                child: Column(
                  children: [
                    QrImageView(
                      data: widget.checkoutUrl.trim(),
                      version: QrVersions.auto,
                      size: 156,
                      backgroundColor: Colors.white,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'QR Tautan Checkout (${_formatRupiah(widget.amount)})',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.dark,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            if (_statusMessage != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _isPaid
                      ? AppColors.primaryLight
                      : const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _isPaid
                        ? AppColors.primaryBorder
                        : const Color(0xFFFCD34D),
                  ),
                ),
                child: Text(
                  _statusMessage!,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color:
                        _isPaid ? AppColors.primary : const Color(0xFF92400E),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _copyText(
                      widget.checkoutUrl,
                      'Link Checkout DOKU disalin ke clipboard!',
                    ),
                    icon: const Icon(Icons.link_rounded, size: 17),
                    label:
                        const Text('Salin Link', style: TextStyle(fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(46),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: () => _openCheckoutUrl(),
                    icon: const Icon(Icons.open_in_browser_rounded,
                        size: 18, color: Colors.white),
                    label: const Text(
                      'Buka WebView DOKU',
                      style:
                          TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      iconColor: Colors.white,
                      minimumSize: const Size.fromHeight(46),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () => setState(() => _showQrCode = !_showQrCode),
              icon: Icon(
                _showQrCode
                    ? Icons.keyboard_arrow_up_rounded
                    : Icons.qr_code_2_rounded,
                size: 16,
              ),
              label: Text(
                _showQrCode ? 'Sembunyikan Kode QR' : 'Tampilkan Kode QR Link',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 4),
            ElevatedButton.icon(
              onPressed:
                  (_checkingStatus || _isPaid) ? null : () => _checkStatus(),
              icon: _checkingStatus
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : Icon(
                      _isPaid ? Icons.check_circle_rounded : Icons.sync_rounded,
                      size: 18,
                      color: Colors.white,
                    ),
              label: Text(
                _checkingStatus
                    ? 'Memeriksa ke Server DOKU...'
                    : (_isPaid
                        ? 'Terverifikasi Lunas'
                        : 'Cek Status Bayar Otomatis'),
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.dark,
                foregroundColor: Colors.white,
                iconColor: Colors.white,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Layar in-app WebView agar halaman DOKU Checkout tampil langsung tanpa meninggalkan aplikasi.
class _DokuWebViewScreen extends StatefulWidget {
  final AppState appState;
  final WebViewController controller;
  final String invoiceNumber;
  final String checkoutUrl;
  final int amount;
  final String title;
  final Future<bool> Function() onLaunchBrowser;

  const _DokuWebViewScreen({
    required this.appState,
    required this.controller,
    required this.invoiceNumber,
    required this.checkoutUrl,
    required this.amount,
    required this.title,
    required this.onLaunchBrowser,
  });

  @override
  State<_DokuWebViewScreen> createState() => _DokuWebViewScreenState();
}

class _DokuWebViewScreenState extends State<_DokuWebViewScreen> {
  int _progress = 0;
  bool _checking = false;
  bool _isBlankSpa = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _bootstrapWebView();
  }

  Future<void> _bootstrapWebView() async {
    try {
      await widget.controller.setOnConsoleMessage((msg) {
        debugPrint('DOKU WebView JS [${msg.level.name}]: ${msg.message}');
      });
    } catch (_) {}

    await widget.controller.setNavigationDelegate(
      NavigationDelegate(
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
        onPageStarted: (_) {
          if (mounted) {
            setState(() {
              _errorText = null;
              _isBlankSpa = false;
            });
          }
        },
        onPageFinished: (_) async {
          await Future.delayed(const Duration(milliseconds: 2200));
          if (!mounted) return;
          try {
            final res = await widget.controller.runJavaScriptReturningResult(
              "(document.querySelector('app-root')?.children.length ?? 0) + '|' + (document.body?.innerText?.trim().length ?? 0)",
            );
            final raw = res.toString().replaceAll('"', '');
            final parts = raw.split('|');
            final childCount =
                int.tryParse(parts.isNotEmpty ? parts[0] : '0') ?? 0;
            final textLen = int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0;
            if (childCount == 0 && textLen == 0 && mounted) {
              setState(() => _isBlankSpa = true);
            }
          } catch (_) {}
        },
        onWebResourceError: (err) {
          if (err.isForMainFrame == true && mounted) {
            setState(() {
              _errorText =
                  'Halaman DOKU gagal dimuat (${err.description}). Coba Muat Ulang atau Buka di Browser Chrome.';
            });
          }
        },
      ),
    );

    await widget.controller.loadRequest(Uri.parse(widget.checkoutUrl));
  }

  Future<void> _openExternalBrowser() async {
    final launched = await widget.onLaunchBrowser();
    if (!launched && mounted) {
      Clipboard.setData(ClipboardData(text: widget.checkoutUrl));
      TopNotification.info(
        context,
        'Link Checkout disalin. Tempel di Chrome/browser Anda.',
      );
    }
  }

  Future<void> _verifyAndFinish() async {
    setState(() => _checking = true);
    final res = await widget.appState.verifyDokuPayment(widget.invoiceNumber);
    if (!mounted) return;
    setState(() => _checking = false);

    if (res['success'] == true &&
        res['data'] is Map &&
        (res['data'] as Map)['paid'] == true) {
      Navigator.pop(context, true);
    } else {
      final gwStatus = (res['data'] is Map)
          ? ((res['data'] as Map)['gateway_status'] ?? 'PENDING').toString()
          : 'PENDING';
      TopNotification.info(
        context,
        'Status masih $gwStatus. Selesaikan pembayaran terlebih dahulu lalu cek kembali.',
        title: 'Menunggu Pembayaran',
      );
    }
  }

  String _formatRupiah(int amount) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(amount);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
            ),
            Text(
              '${widget.invoiceNumber} • ${_formatRupiah(widget.amount)}',
              style: const TextStyle(
                fontSize: 10.5,
                color: AppColors.mutedText,
                fontFamily: 'monospace',
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () {
              setState(() {
                _isBlankSpa = false;
                _errorText = null;
              });
              widget.controller.reload();
            },
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Muat Ulang',
          ),
          IconButton(
            onPressed: _openExternalBrowser,
            icon: const Icon(Icons.open_in_new_rounded),
            tooltip: 'Buka di Browser Chrome',
          ),
        ],
        bottom: _progress < 100
            ? PreferredSize(
                preferredSize: const Size.fromHeight(3),
                child: LinearProgressIndicator(
                  value: _progress / 100.0,
                  color: AppColors.primary,
                  backgroundColor: AppColors.primaryLight,
                ),
              )
            : null,
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: widget.controller),
          if (_isBlankSpa && _errorText == null)
            Container(
              color: Colors.white,
              padding: const EdgeInsets.all(24),
              child: Center(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.language_rounded,
                          size: 44, color: AppColors.primary),
                      const SizedBox(height: 12),
                      Text(
                        _formatRupiah(widget.amount),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'WebView belum menampilkan halaman Angular DOKU. Buka langsung di Chrome atau muat ulang:',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: AppColors.mutedText),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: _openExternalBrowser,
                        icon: const Icon(Icons.open_in_new_rounded,
                            size: 18, color: Colors.white),
                        label: const Text(
                          'Buka di Browser Chrome',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          iconColor: Colors.white,
                          minimumSize: const Size.fromHeight(46),
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () {
                          setState(() => _isBlankSpa = false);
                          widget.controller.reload();
                        },
                        icon: const Icon(Icons.refresh_rounded, size: 17),
                        label: const Text('Muat Ulang WebView'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(44),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (_errorText != null)
            Center(
              child: Container(
                margin: const EdgeInsets.all(24),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.wifi_off_rounded,
                        size: 36, color: Color(0xFFD97706)),
                    const SizedBox(height: 10),
                    Text(
                      _errorText!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _openExternalBrowser,
                      icon: const Icon(Icons.open_in_new_rounded,
                          size: 16, color: Colors.white),
                      label: const Text('Buka di Browser Chrome'),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: AppColors.cardBorder)),
          ),
          child: ElevatedButton.icon(
            onPressed: _checking ? null : _verifyAndFinish,
            icon: _checking
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.sync_rounded, size: 18, color: Colors.white),
            label: Text(
              _checking
                  ? 'Memverifikasi ke Server DOKU...'
                  : 'Sudah Bayar? Cek Status Otomatis',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              iconColor: Colors.white,
              minimumSize: const Size.fromHeight(46),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
      ),
    );
  }
}
