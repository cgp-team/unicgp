import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:unicgp/core/widgets/responsive.dart';
import 'package:unicgp/features/assistant/data/evidence_picker.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key, this.picker = const EvidencePicker()});

  final EvidencePicker picker;

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _profileForm = GlobalKey<FormState>();
  final _passwordForm = GlobalKey<FormState>();
  late final TextEditingController _nickname;
  final _currentPassword = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirmPassword = TextEditingController();
  String? _avatar;
  bool _picking = false;
  bool _changingPassword = false;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(demoStoreProvider).customerProfile;
    _nickname = TextEditingController(text: profile.nickname);
    _avatar = profile.avatar;
  }

  @override
  void dispose() {
    _nickname.dispose();
    _currentPassword.dispose();
    _newPassword.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final path = await widget.picker.pickImage();
      if (!mounted) return;
      setState(() {
        if (path != null) _avatar = path;
        _picking = false;
      });
    } on EvidencePickerException {
      if (!mounted) return;
      setState(() => _picking = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('头像选择失败，请重试')),
      );
    }
  }

  void _saveProfile() {
    if (!_profileForm.currentState!.validate()) return;
    ref.read(demoStoreProvider).saveProfile(
          nickname: _nickname.text.trim(),
          avatar: _avatar,
        );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('资料已保存')),
    );
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/account');
    }
  }

  void _changePassword() {
    if (!_passwordForm.currentState!.validate() || _changingPassword) return;
    setState(() => _changingPassword = true);
    try {
      final store = ref.read(demoStoreProvider);
      store.changePassword(
        store.customerProfile.mobile ?? '',
        _currentPassword.text,
        _newPassword.text,
      );
      _currentPassword.clear();
      _newPassword.clear();
      _confirmPassword.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('密码已更新')),
      );
    } on StateError catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message.toString())),
      );
    } finally {
      if (mounted) setState(() => _changingPassword = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(demoStoreProvider).customerProfile;
    return Scaffold(
      appBar: AppBar(title: const Text('个人资料')),
      body: ListView(
        padding: AppBreakpoints.contentPadding(context, maxWidth: 680),
        children: [
          Center(
            child: CircleAvatar(
              radius: 46,
              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
              child: _ProfileAvatar(name: profile.nickname, path: _avatar),
            ),
          ),
          if (widget.picker.supported) ...[
            const SizedBox(height: 8),
            Center(
              child: TextButton.icon(
                onPressed: _picking ? null : _pickAvatar,
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('更换头像'),
              ),
            ),
          ],
          const SizedBox(height: 20),
          Form(
            key: _profileForm,
            child: TextFormField(
              controller: _nickname,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(labelText: '昵称'),
              validator: (value) =>
                  value?.trim().isEmpty == true ? '请输入昵称' : null,
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            enabled: false,
            decoration:
                InputDecoration(labelText: '手机号 ${profile.mobile ?? ''}'),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _saveProfile,
            icon: const Icon(Icons.check),
            label: const Text('保存资料'),
          ),
          const SizedBox(height: 32),
          Text('修改密码', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          Form(
            key: _passwordForm,
            child: Column(
              children: [
                TextFormField(
                  controller: _currentPassword,
                  obscureText: true,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.password],
                  decoration: const InputDecoration(labelText: '当前密码'),
                  validator: (value) =>
                      value?.isEmpty == true ? '请输入当前密码' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _newPassword,
                  obscureText: true,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.newPassword],
                  decoration: const InputDecoration(labelText: '新密码'),
                  validator: (value) =>
                      value == null || value.length < 4 || value.length > 16
                          ? '密码长度应为 4–16 位'
                          : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _confirmPassword,
                  obscureText: true,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.newPassword],
                  decoration: const InputDecoration(labelText: '再次输入新密码'),
                  validator: (value) =>
                      value != _newPassword.text ? '两次输入的密码不一致' : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _changingPassword ? null : _changePassword,
            icon: const Icon(Icons.lock_outline),
            label: const Text('更新密码'),
          ),
        ],
      ),
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({required this.name, required this.path});

  final String name;
  final String? path;

  @override
  Widget build(BuildContext context) {
    if (path != null) {
      return ClipOval(
        child: Image.file(
          File(path!),
          width: 92,
          height: 92,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) =>
              Text(name.characters.firstOrNull ?? '客'),
        ),
      );
    }
    return Text(
      name.characters.firstOrNull ?? '客',
      style: Theme.of(context).textTheme.headlineSmall,
    );
  }
}
