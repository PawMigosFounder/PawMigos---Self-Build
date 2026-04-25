import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/api/auth_api.dart';
import '../../design_system/tokens/colors.dart';
import '../../design_system/tokens/radii.dart';
import '../../design_system/tokens/spacing.dart';
import '../../design_system/tokens/typography.dart';
import 'auth_controller.dart';

/// Collects a 10-digit Indian mobile number, requests an OTP from the
/// backend, and hands off to the OTP screen on success.
class PhoneScreen extends ConsumerStatefulWidget {
  const PhoneScreen({super.key, required this.role});

  /// Carried through from the role selection screen so verify-otp knows
  /// which role to assign on first login.
  final UserRole role;

  @override
  ConsumerState<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends ConsumerState<PhoneScreen> {
  final _controller = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _submitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    // qa-debugger P1: a stale error from a previous attempt was visible
    // when the screen was re-entered after a back-navigation. Reset on
    // mount so each entry starts clean.
    _errorMessage = null;
    // Clear a server-side error (e.g. "OTP send failed") as soon as the
    // user starts editing the field again. The form-validator error
    // (e.g. "Enter 10 digits") clears on its own once the field becomes
    // valid because of the autovalidateMode set on the TextFormField.
    _controller.addListener(_onPhoneChanged);
  }

  void _onPhoneChanged() {
    if (_errorMessage != null) {
      setState(() => _errorMessage = null);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onPhoneChanged);
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    // Defensive normalization. The input formatter keeps `_controller.text`
    // to bare digits, but a programmatic setText (autofill plugin, test
    // harness, future controller injection) could bypass the formatter
    // chain, so re-strip non-digits here before sending to the backend.
    // The wire format the backend expects is the bare 10-digit subscriber
    // number; see backend/src/modules/auth/auth.service.ts normalizePhone().
    final phone = _controller.text.replaceAll(RegExp(r'\D'), '').trim();
    try {
      final result = await ref.read(authControllerProvider.notifier).sendOtp(phone);
      if (!mounted) return;
      final query = <String, String>{
        'phone': phone,
        'role': widget.role.wire,
        if (result.devOtp != null) 'devOtp': result.devOtp!,
      };
      final uri = Uri(path: '/otp', queryParameters: query);
      context.go(uri.toString());
    } on AuthApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Could not send OTP. $e');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.appBg,
      appBar: AppBar(
        backgroundColor: AppColors.appBg,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
        title: const Text('Sign in'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: AppSpacing.md),
                const Text('Your mobile number',
                    style: AppText.headlineMedium),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'We\'ll text you a 6-digit code to verify.',
                  style: AppText.bodyMedium
                      .copyWith(color: AppColors.textMuted),
                ),
                const SizedBox(height: AppSpacing.lg),
                _PhoneInputField(
                  controller: _controller,
                  enabled: !_submitting,
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    _errorMessage!,
                    style: AppText.bodyMedium
                        .copyWith(color: AppColors.danger),
                  ),
                ],
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.brandOrange,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.md + 2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadii.xl),
                      ),
                    ),
                    onPressed: _submitting ? null : _submit,
                    child: _submitting
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : const Text('Send code', style: AppText.labelLarge),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PhoneInputField extends StatelessWidget {
  const _PhoneInputField({required this.controller, required this.enabled});

  final TextEditingController controller;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      keyboardType: TextInputType.phone,
      autofocus: true,
      // Re-run the form validator on every keystroke after the first
      // user interaction, so the inline "Enter 10 digits" error vanishes
      // the moment the field becomes valid. Without this, an error raised
      // by an earlier `_formKey.currentState!.validate()` call would
      // linger even after the user typed a correct number.
      autovalidateMode: AutovalidateMode.onUserInteraction,
      inputFormatters: [
        // Single normalizer that strips formatting, peels a +91 / leading
        // 0 off the front when paste or autofill includes it, and caps
        // the field at 10 subscriber-number digits. See class doc below.
        _IndianMobileNumberFormatter(),
      ],
      decoration: InputDecoration(
        labelText: 'Mobile number',
        prefixText: '+91  ',
        hintText: '9876543210',
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: BorderSide.none,
        ),
      ),
      style: AppText.titleMedium,
      validator: (value) {
        // Validate against bare digits only — never against the displayed
        // "+91" prefix (which is render-only via InputDecoration.prefixText
        // and is not part of `value`) and never against any spaces, dashes,
        // or punctuation a paste might have introduced. This is defensive:
        // the formatter above should already have stripped them, but a
        // programmatic setText could bypass the formatter chain.
        final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
        if (digits.length != 10) return 'Enter 10 digits';
        final first = digits.codeUnitAt(0) - 0x30;
        if (first < 6 || first > 9) {
          return 'Indian mobiles start with 6, 7, 8, or 9';
        }
        return null;
      },
    );
  }
}

/// Keeps the field's value as exactly the 10-digit Indian subscriber
/// number — no country code, no STD-zero, no spaces or punctuation.
///
/// Why a custom formatter instead of `digitsOnly` + `LengthLimitingTextInputFormatter(10)`:
/// the previous combination silently corrupted pasted numbers. A paste of
/// "+91 9876543210" became "919876543210" after digitsOnly, then the
/// length limiter truncated from the *end* to "9198765432", passing
/// validation as a fake "valid" number that lost the real last two
/// digits. iOS contacts autofill is the most common path into this.
///
/// This formatter:
///   1. Strips every non-digit (handles spaces, hyphens, parentheses,
///      NBSPs from contacts, the literal "+" of an E.164 paste).
///   2. Peels a leading "91" country code (12-digit total) or a leading
///      "0" STD prefix (11-digit total) so the controller ends up with
///      just the subscriber number.
///   3. Caps the result at 10 digits as a final safety net.
class _IndianMobileNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');

    if (digits.length > 10) {
      if (digits.length >= 12 && digits.startsWith('91')) {
        digits = digits.substring(2);
      } else if (digits.length >= 11 && digits.startsWith('0')) {
        digits = digits.substring(1);
      }
    }

    if (digits.length > 10) {
      digits = digits.substring(0, 10);
    }

    return TextEditingValue(
      text: digits,
      selection: TextSelection.collapsed(offset: digits.length),
    );
  }
}
