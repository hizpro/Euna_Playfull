import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/database/database.dart';
import '../../core/errors/app_exceptions.dart';
import '../../core/platform/platform_channels.dart';
import '../../core/security/pin_hasher.dart';
import '../../core/security/secure_storage.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/dimensions.dart';

/// 4-digit numeric keypad PIN gate. The PIN is verified against the salted
/// SHA-256 hash in [AppSettings]. On success the parent-unlock latch is set in
/// secure storage and we navigate to /parent.
class PinGateScreen extends ConsumerStatefulWidget {
  const PinGateScreen({super.key});

  @override
  ConsumerState<PinGateScreen> createState() => _PinGateScreenState();
}

class _PinGateScreenState extends ConsumerState<PinGateScreen> {
  final List<String> _entry = [];
  String? _error;
  bool _busy = false;
  bool _showDefaultHint = true;

  @override
  void initState() {
    super.initState();
    // Show the "default PIN" hint exactly once (cleared after first attempt).
  }

  Future<void> _submit() async {
    if (_entry.length != 4) return;
    setState(() {
      _busy = true;
      _error = null;
      _showDefaultHint = false;
    });
    final pin = _entry.join();
    try {
      final settingsDao = ref.read(settingsDaoProvider);
      final hash = await settingsDao.getPinHash();
      final secureStorage = ref.read(secureStorageProvider);
      if (hash == null) {
        // No PIN set yet (shouldn't happen post-setup) - treat 1234 as default.
        if (pin == '1234') {
          await _onSuccess(secureStorage);
          return;
        }
        throw const InvalidPinException();
      }
      final ok = PinHasher.verify(pin, hash.hash, hash.salt);
      if (!ok) throw const InvalidPinException();
      await _onSuccess(secureStorage);
    } on InvalidPinException {
      setState(() {
        _entry.clear();
        _error = 'PIN salah. Coba lagi.';
        _busy = false;
      });
    } catch (e) {
      setState(() {
        _entry.clear();
        _error = e.toString();
        _busy = false;
      });
    }
  }

  Future<void> _onSuccess(SecureStorage secureStorage) async {
    await secureStorage.markParentUnlocked();
    if (!mounted) return;
    context.go('/parent');
  }

  Future<void> _tryBiometric() async {
    try {
      final platform = ref.read(platformChannelsProvider);
      final ok = await platform.authenticateBiometric();
      if (ok) {
        await _onSuccess(ref.read(secureStorageProvider));
      }
    } catch (_) {
      setState(() => _error = 'Biometrik gagal. Masukkan PIN.');
    }
  }

  void _onKey(String digit) {
    if (_entry.length >= 4 || _busy) return;
    setState(() {
      _entry.add(digit);
      _error = null;
    });
    if (_entry.length == 4) {
      _submit();
    }
  }

  void _onBackspace() {
    if (_entry.isEmpty) return;
    setState(() {
      _entry.removeLast();
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: EunaColors.warmCream,
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 24),
            Text(
              'Masuk Parent Mode',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            if (_showDefaultHint)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  'PIN default: 1234 (ubah di setup).',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            const SizedBox(height: 24),
            _dots(),
            const SizedBox(height: 16),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  _error!,
                  style: const TextStyle(color: EunaColors.coralDeep),
                ),
              ),
            const Spacer(),
            _keypad(),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                TextButton(
                  onPressed: () => context.go('/child'),
                  child: const Text('Kembali'),
                ),
                TextButton.icon(
                  onPressed: _tryBiometric,
                  icon: const Icon(Icons.fingerprint),
                  label: const Text('Biometrik'),
                ),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _dots() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(4, (i) {
        final filled = i < _entry.length;
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 8),
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: filled ? EunaColors.skyBlueDeep : Colors.transparent,
            border: Border.all(
                color: EunaColors.skyBlueDeep, width: 2),
          ),
        );
      }),
    );
  }

  Widget _keypad() {
    const keys = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['', '0', 'back'],
    ];
    return Column(
      children: keys.map((row) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: row.map((k) {
              if (k.isEmpty) {
                return SizedBox(
                    width: EunaDimensions.pinKeySize,
                    height: EunaDimensions.pinKeySize);
              }
              if (k == 'back') {
                return SizedBox(
                  width: EunaDimensions.pinKeySize,
                  height: EunaDimensions.pinKeySize,
                  child: IconButton(
                    iconSize: 28,
                    icon: const Icon(Icons.backspace_outlined),
                    onPressed: _onBackspace,
                  ),
                );
              }
              return SizedBox(
                width: EunaDimensions.pinKeySize,
                height: EunaDimensions.pinKeySize,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    shape: const CircleBorder(),
                    padding: EdgeInsets.zero,
                    backgroundColor: EunaColors.warmCreamDeep,
                    foregroundColor: EunaColors.softNavy,
                    elevation: 0,
                  ),
                  onPressed: () => _onKey(k),
                  child: Text(
                    k,
                    style: const TextStyle(
                        fontSize: 24, fontWeight: FontWeight.w800),
                  ),
                ),
              );
            }).toList(),
          ),
        );
      }).toList(),
    );
  }
}
