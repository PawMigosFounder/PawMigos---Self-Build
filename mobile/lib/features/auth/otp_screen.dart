import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/env.dart';
import '../../data/api/auth_api.dart';
import '../../design_system/tokens/colors.dart';
import '../../design_system/tokens/radii.dart';
import '../../design_system/tokens/spacing.dart';
import '../../design_system/tokens/typography.dart';
import 'auth_controller.dart';

/// Collects the 6-digit code, verifies it, and lets the router redirect
/// to the correct home based on the authenticated user's role.
class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({
    super.key,
    required this.phone,
    required this.role,
    this.devOtp,
  });

  final String phone;
  final UserRole role;

  /// Dev-only pre-fill, surfaced by the backend in non-production.
  final String? devOtp;

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  final _controller = TextEditingController();
  bool _verifying = false;
  bool _resending = false;
  String? _errorMessage;
  String? _infoMessage;

  @override
  void initState() {
    super.initState();
    if (!AppEnv.isProduction && widget.devOtp != null) {
      _controller.text = widget.devOtp!;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (_verifying) return;
    final code = _controller.text.trim();
    if (code.length != 6) {
      setState(() => _errorMessage = 'Enter the 6-digit code.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _verifying = true;
      _errorMessage = null;
      _infoMessage = null;
    });
    try {
      await ref.read(authControllerProvider.notifier).verifyOtp(
            phone: widget.phone,
            code: code,
            role: widget.role,
          );
      // On success the auth state flips to authenticated and the router
      // redirect carries the user to their home. Nothing else to do.
    } on AuthApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = _friendlyMessage(e));
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Could not verify. $e');
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  Future<void> _resend() async {
    if (_resending) return;
    setState(() {
      _resending = true;
      _errorMessage = null;
      _infoMessage = null;
    });
    try {
      final res = await ref
          .read(authControllerProvider.notifier)
          .sendOtp(widget.phone);
      if (!mounted) return;
      setState(() {
        _infoMessage = 'A new code has been sent.';
        if (!AppEnv.isProduction && res.devOtp != null) {
          _controller.text = res.devOtp!;
        }
      });
    } on AuthApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Could not resend. $e');
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  String _friendlyMessage(AuthApiException e) {
    switch (e.code) {
      case 'INVALID_OTP':
        return 'That code is not correct. Try again.';
      case 'EXPIRED_OTP':
        return 'That code has expired. Tap Resend to get a new one.';
      case 'TOO_MANY_ATTEMPTS':
        return 'Too many attempts. Tap Resend to get a new code.';
      case 'NO_ACTIVE_OTP':
        return 'No active code. Tap Resend to get a new one.';
      case 'NETWORK_ERROR':
        return 'Network error. Check your connection and try again.';
      default:
        return e.message;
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
        title: const Text('Enter code'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: AppSpacing.md),
              const Text('Verify your number',
                  style: AppText.headlineMedium),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'We sent a 6-digit code to +91 ${widget.phone}.',
                style:
                    AppText.bodyMedium.copyWith(color: AppColors.textMuted),
              ),
              const SizedBox(height: AppSpacing.lg),
              TextField(
                controller: _controller,
                enabled: !_verifying,
                autofocus: true,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                style: AppText.headlineMedium.copyWith(letterSpacing: 10),
                decoration: InputDecoration(
                  hintText: '••••••',
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    borderSide: BorderSide.none,
                  ),
                ),
                onSubmitted: (_) => _verify(),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  _errorMessage!,
                  style:
                      AppText.bodyMedium.copyWith(color: AppColors.danger),
                ),
              ],
              if (_infoMessage != null) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  _infoMessage!,
                  style:
                      AppText.bodyMedium.copyWith(color: AppColors.success),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: (_resending || _verifying) ? null : _resend,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.brandOrange,
                    padding: EdgeInsets.zero,
                  ),
                  child: Text(
                    _resending ? 'Resending…' : 'Resend code',
                    style: AppText.labelLarge.copyWith(
                      color: AppColors.brandOrange,
                    ),
                  ),
                ),
              ),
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
                  onPressed: _verifying ? null : _verify,
                  child: _verifying
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Text('Verify', style: AppText.labelLarge),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        ),
      ),
    );
  }
}
