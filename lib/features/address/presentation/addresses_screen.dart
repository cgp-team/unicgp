import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unicgp/core/widgets/responsive.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';

class AddressesScreen extends ConsumerWidget {
  const AddressesScreen({super.key});

  void _addAddress(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (_) => const _AddressEditor(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(demoStoreProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('收货地址')),
      body: ListView.separated(
        padding: AppBreakpoints.contentPadding(context),
        itemCount: store.addresses.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final item = store.addresses[index];
          return Card(
            child: ListTile(
              leading: Icon(
                item.isDefault
                    ? Icons.check_circle
                    : Icons.location_on_outlined,
              ),
              title: Text('${item.name} ${item.mobile}'),
              subtitle: Text(item.fullAddress),
              trailing: item.isDefault ? const Text('默认') : const Text('设为默认'),
              onTap: item.isDefault
                  ? null
                  : () {
                      store.setDefaultAddress(item.id);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('已设为默认地址')),
                      );
                    },
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'address-add',
        onPressed: () => _addAddress(context),
        icon: const Icon(Icons.add),
        label: const Text('新增地址'),
      ),
    );
  }
}

class _AddressEditor extends ConsumerStatefulWidget {
  const _AddressEditor();

  @override
  ConsumerState<_AddressEditor> createState() => _AddressEditorState();
}

class _AddressEditorState extends ConsumerState<_AddressEditor> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _mobile = TextEditingController();
  final _region = TextEditingController(text: '重庆市南岸区');
  final _detail = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _mobile.dispose();
    _region.dispose();
    _detail.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    ref.read(demoStoreProvider).addAddress(
          _name.text.trim(),
          _mobile.text.trim(),
          _region.text.trim(),
          _detail.text.trim(),
        );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('地址已保存')),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        0,
        24,
        MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('新增收货地址', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 20),
              TextFormField(
                controller: _name,
                autofocus: true,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: '收货人'),
                validator: (value) =>
                    value?.trim().isEmpty == true ? '请填写收货人' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _mobile,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(11),
                ],
                decoration: const InputDecoration(labelText: '手机号'),
                validator: (value) =>
                    !RegExp(r'^1\d{10}$').hasMatch(value ?? '')
                        ? '请输入 11 位手机号码'
                        : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _region,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: '地区'),
                validator: (value) =>
                    value?.trim().isEmpty == true ? '请填写地区' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _detail,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(labelText: '详细地址'),
                validator: (value) =>
                    value?.trim().isEmpty == true ? '请填写详细地址' : null,
                onFieldSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _submit,
                icon: const Icon(Icons.check),
                label: const Text('保存地址'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
