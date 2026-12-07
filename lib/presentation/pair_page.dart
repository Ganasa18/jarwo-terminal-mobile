import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../bloc/terminal_cubit.dart';
import '../domain/pairing.dart';
import '../l10n/interface_language.dart';
import 'widgets.dart';

class PairPage extends StatefulWidget {
  const PairPage({super.key});
  @override
  State<PairPage> createState() => _PairPageState();
}

class _PairPageState extends State<PairPage> {
  final _form = GlobalKey<FormState>();
  final _url = TextEditingController();
  final _code = TextEditingController();
  late final _name = TextEditingController(
    text: context.uiText('HP saya', 'My phone'),
  );
  bool _pending = false;
  bool _submitted = false;
  String? _error;
  @override
  void dispose() {
    _url.dispose();
    _code.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _scan() async {
    final raw = await Navigator.of(
      context,
    ).push<String>(MaterialPageRoute(builder: (_) => const _ScannerPage()));
    if (raw == null || !mounted) return;
    try {
      final pairing = PairingCode.fromQr(raw);
      _url.text = pairing.url.toString();
      _code.text = pairing.code;
      setState(() => _error = null);
    } on FormatException catch (e) {
      setState(() => _error = e.message);
    }
  }

  Future<void> _pair() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _pending = true;
      _submitted = true;
      _error = null;
    });
    await context.read<TerminalCubit>().pair(
      PairingCode.parse(_url.text, _code.text),
      _name.text,
    );
    if (mounted) setState(() => _pending = false);
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocListener<TerminalCubit, TerminalState>(
    listenWhen: (a, b) => a.phase != b.phase,
    listener: (context, state) {
      if (_submitted && state.connected) Navigator.of(context).pop();
    },
    child: Scaffold(
      appBar: AppBar(title: Text(context.uiText('Pasangkan PC', 'Pair PC'))),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  context.uiText(
                    'Terminal PC, di mana saja',
                    'Your PC terminal, anywhere',
                  ),
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  context.uiText(
                    'Aktifkan Tailscale di HP dan PC. Di Buddy, buka Jarwo Terminal → Remote HP → Nyalakan → Aktifkan → Buat kode.',
                    'Turn on Tailscale on your phone and PC. In Buddy, go to Jarwo Terminal → Remote HP → Nyalakan → Aktifkan → Buat kode to generate a code.',
                  ),
                ),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed: _scan,
                  icon: const Icon(Icons.qr_code_scanner),
                  label: Text(
                    context.uiText(
                      'Pindai QR dari Buddy',
                      'Scan Buddy QR code',
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _url,
                  autocorrect: false,
                  keyboardType: TextInputType.url,
                  decoration: InputDecoration(
                    labelText: context.uiText('Alamat PC', 'PC address'),
                    hintText: context.uiText(
                      'wss://nama-pc.tailnet.ts.net/',
                      'wss://pc-name.tailnet.ts.net/',
                    ),
                  ),
                  validator: (v) {
                    try {
                      validatePcUrl(v ?? '');
                      return null;
                    } on FormatException catch (e) {
                      return uiErrorText(context, e);
                    }
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _code,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(8),
                  ],
                  decoration: InputDecoration(
                    labelText: context.uiText('Kode 8 digit', '8-digit code'),
                  ),
                  validator: (v) => RegExp(r'^\d{8}$').hasMatch(v ?? '')
                      ? null
                      : context.uiText(
                          'Masukkan 8 digit dari PC.',
                          'Enter the 8-digit code from your PC.',
                        ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _name,
                  maxLength: 80,
                  decoration: InputDecoration(
                    labelText: context.uiText('Nama HP', 'Phone name'),
                  ),
                ),
                const SizedBox(height: 8),
                BlocBuilder<TerminalCubit, TerminalState>(
                  builder: (context, state) {
                    final busy =
                        _pending ||
                        state.phase == ConnectionPhase.connecting ||
                        state.phase == ConnectionPhase.authenticating;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_error ?? state.error case final String error)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Text(
                              uiErrorText(context, error),
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ),
                        FilledButton(
                          onPressed: busy ? null : _pair,
                          child: Text(
                            busy
                                ? context.uiText(
                                    'Menyambungkan…',
                                    'Connecting…',
                                  )
                                : context.uiText('Pasangkan', 'Pair'),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),
                Text(
                  context.uiText(
                    'Kode berlaku 10 menit dan hanya sekali pakai. Akun CLI tetap memakai akun di PC.',
                    'The code expires after 10 minutes and can be used once. Your CLI keeps using the account on your PC.',
                  ),
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _ScannerPage extends StatefulWidget {
  const _ScannerPage();
  @override
  State<_ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends State<_ScannerPage> {
  bool _read = false;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(context.uiText('Pindai QR Buddy', 'Scan Buddy QR code')),
    ),
    body: MobileScanner(
      errorBuilder: (context, error) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            context.uiText(
              'Kamera tidak tersedia. Izinkan kamera di Pengaturan HP, atau kembali dan ketik alamat serta kode.',
              'Camera unavailable. Allow camera access in your phone settings, or go back and enter the address and code.',
            ),
          ),
        ),
      ),
      onDetect: (capture) {
        if (_read) return;
        for (final barcode in capture.barcodes) {
          if (barcode.rawValue != null) {
            _read = true;
            Navigator.of(context).pop(barcode.rawValue);
            break;
          }
        }
      },
    ),
  );
}
