import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:unicgp/core/network/api_exception.dart';
import 'package:unicgp/core/session/auth_session.dart';
import 'package:unicgp/core/theme/app_theme.dart';
import 'package:unicgp/features/auth/application/auth_controller.dart';
import 'package:unicgp/features/auth/data/auth_repository.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';

enum _LoginMode { password, sms }

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _mobileController = TextEditingController();
  final _passwordController = TextEditingController();
  final _codeController = TextEditingController();
  _LoginMode _mode = _LoginMode.password;
  bool _obscurePassword = true;
  bool _submitting = false;
  bool _sendingCode = false;
  int _countdown = 0;
  Timer? _timer;
  String? _error;

  @override
  void dispose() {
    _timer?.cancel();
    _mobileController.dispose();
    _passwordController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  String? _validateMobile(String? value) {
    final mobile = value?.trim() ?? '';
    if (!RegExp(r'^1\d{10}$').hasMatch(mobile)) return '请输入 11 位手机号码';
    return null;
  }

  Future<void> _sendCode() async {
    final mobileError = _validateMobile(_mobileController.text);
    if (mobileError != null) {
      setState(() => _error = mobileError);
      return;
    }
    if (_sendingCode || _countdown > 0) return;
    setState(() {
      _sendingCode = true;
      _error = null;
    });
    try {
      await ref
          .read(authControllerProvider.notifier)
          .sendSmsCode(_mobileController.text.trim());
      if (!mounted) return;
      setState(() {
        _codeController.text = DemoAccounts.smsCode;
        _countdown = 60;
      });
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        setState(() => _countdown--);
        if (_countdown <= 0) timer.cancel();
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on Object {
      if (mounted) setState(() => _error = '验证码发送失败，请稍后重试');
    } finally {
      if (mounted) setState(() => _sendingCode = false);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _submitting) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final auth = ref.read(authControllerProvider.notifier);
      final mobile = _mobileController.text.trim();
      if (_mode == _LoginMode.password) {
        await auth.passwordLogin(mobile, _passwordController.text);
      } else {
        await auth.smsLogin(mobile, _codeController.text.trim());
      }
      _goAfterLogin();
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on Object {
      if (mounted) setState(() => _error = '登录未能完成，请稍后重试');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _goAfterLogin() {
    if (!mounted) return;
    final session = ref.read(authControllerProvider).session;
    if (session?.role == AppRole.driver) {
      context.go('/driver');
      return;
    }
    if (session?.role == AppRole.farmer) {
      context.go('/farmer');
      return;
    }
    if (session?.role == AppRole.station) {
      context.go('/station');
      return;
    }
    final routeState = GoRouterState.of(context);
    final from = routeState.uri.queryParameters['from'];
    if (from == null || !from.startsWith('/')) {
      context.go('/home');
      return;
    }
    final parent = switch (from) {
      '/checkout' => '/cart',
      '/bundle-checkout' => '/mall',
      '/send' => '/home',
      _ when from.startsWith('/product/') => '/mall',
      _ when from.startsWith('/parcel/') => '/parcel',
      _ when from.startsWith('/shopping-order/') => '/orders',
      _ => null,
    };
    if (parent != null) {
      context.go(parent);
      context.push(from, extra: routeState.extra);
    } else {
      context.go(from);
    }
  }

  Future<void> _quickLogin(String mobile) async {
    if (_submitting) return;
    FocusScope.of(context).unfocus();
    final password = ref.read(demoStoreProvider).passwordFor(mobile);
    setState(() {
      _submitting = true;
      _mode = _LoginMode.password;
      _mobileController.text = mobile;
      _passwordController.text = password;
      _error = null;
    });
    try {
      await ref
          .read(authControllerProvider.notifier)
          .passwordLogin(mobile, password);
      _goAfterLogin();
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on Object {
      if (mounted) setState(() => _error = '登录未能完成，请稍后重试');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: AutofillGroup(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          width: 64,
                          height: 64,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: colors.primary,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Icon(
                            Icons.route,
                            color: colors.onPrimary,
                            size: 34,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        '乡邮智联',
                        style: Theme.of(context)
                            .textTheme
                            .headlineMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.6,
                            ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        '农户卖得出，居民买得到，班车送得达',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      SegmentedButton<_LoginMode>(
                        segments: const [
                          ButtonSegment(
                            value: _LoginMode.password,
                            label: Text('密码登录'),
                            icon: Icon(Icons.lock_outline),
                          ),
                          ButtonSegment(
                            value: _LoginMode.sms,
                            label: Text('短信登录'),
                            icon: Icon(Icons.sms_outlined),
                          ),
                        ],
                        selected: {_mode},
                        onSelectionChanged: (selection) {
                          setState(() {
                            _mode = selection.first;
                            _error = null;
                          });
                        },
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      TextFormField(
                        controller: _mobileController,
                        decoration: const InputDecoration(
                          labelText: '手机号码',
                          hintText: '请输入 11 位手机号码',
                          prefixIcon: Icon(Icons.phone_iphone),
                        ),
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.telephoneNumber],
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(11),
                        ],
                        validator: _validateMobile,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (_mode == _LoginMode.password)
                        TextFormField(
                          controller: _passwordController,
                          decoration: InputDecoration(
                            labelText: '密码',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              tooltip: _obscurePassword ? '显示密码' : '隐藏密码',
                              onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.password],
                          onFieldSubmitted: (_) => _submit(),
                          validator: (value) {
                            if (value == null ||
                                value.length < 4 ||
                                value.length > 16) {
                              return '密码长度应为 4–16 位';
                            }
                            return null;
                          },
                        )
                      else
                        TextFormField(
                          controller: _codeController,
                          decoration: InputDecoration(
                            labelText: '短信验证码',
                            prefixIcon: const Icon(Icons.pin_outlined),
                            suffixIconConstraints:
                                const BoxConstraints(minWidth: 116),
                            suffixIcon: Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: TextButton(
                                onPressed: _countdown > 0 || _sendingCode
                                    ? null
                                    : _sendCode,
                                child: Text(
                                  _sendingCode
                                      ? '发送中'
                                      : _countdown > 0
                                          ? '$_countdown 秒后重发'
                                          : '获取验证码',
                                ),
                              ),
                            ),
                          ),
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _submit(),
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(6),
                          ],
                          validator: (value) {
                            if (!RegExp(r'^\d{4,6}$').hasMatch(value ?? '')) {
                              return '请输入 4–6 位数字验证码';
                            }
                            return null;
                          },
                        ),
                      if (_error != null) ...[
                        const SizedBox(height: AppSpacing.md),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: colors.errorContainer,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.error_outline,
                                  color: colors.onErrorContainer),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _error!,
                                  style:
                                      TextStyle(color: colors.onErrorContainer),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      FilledButton(
                        onPressed: _submitting ? null : _submit,
                        child: _submitting
                            ? SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.4,
                                  color: colors.onPrimary,
                                ),
                              )
                            : const Text('登录'),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final width = (constraints.maxWidth - 12) / 2;
                          return Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              _QuickRoleButton(
                                width: width,
                                label: '客户登录',
                                icon: Icons.person_outline,
                                onPressed: _submitting
                                    ? null
                                    : () => _quickLogin(
                                        DemoAccounts.customerMobile),
                              ),
                              _QuickRoleButton(
                                width: width,
                                label: '农户登录',
                                icon: Icons.agriculture_outlined,
                                onPressed: _submitting
                                    ? null
                                    : () =>
                                        _quickLogin(DemoAccounts.farmerMobile),
                              ),
                              _QuickRoleButton(
                                width: width,
                                label: '站点登录',
                                icon: Icons.storefront_outlined,
                                onPressed: _submitting
                                    ? null
                                    : () =>
                                        _quickLogin(DemoAccounts.stationMobile),
                              ),
                              _QuickRoleButton(
                                width: width,
                                label: '司机登录',
                                icon: Icons.local_shipping_outlined,
                                onPressed: _submitting
                                    ? null
                                    : () =>
                                        _quickLogin(DemoAccounts.driverMobile),
                              ),
                              _QuickRoleButton(
                                width: constraints.maxWidth,
                                label: '合作农户登录',
                                icon: Icons.group_outlined,
                                onPressed: _submitting
                                    ? null
                                    : () =>
                                        _quickLogin(DemoAccounts.partnerMobile),
                              ),
                            ],
                          );
                        },
                      ),
                      ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        title: const Text('演示账号与密码'),
                        children: const [
                          Padding(
                            padding: EdgeInsets.fromLTRB(0, 0, 0, 12),
                            child: Text(
                              '密码均为 123456，短信验证码 123456。\n'
                              '客户 13800138000 · 司机 13900139000\n'
                              '农户 13700137000 · 站点 13600136000\n'
                              '合作农户 13500135000',
                            ),
                          ),
                        ],
                      ),
                    ],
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

class _QuickRoleButton extends StatelessWidget {
  const _QuickRoleButton({
    required this.width,
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final double width;
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(label),
      ),
    );
  }
}
