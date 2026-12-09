import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:unicgp/core/theme/app_theme.dart';
import 'package:unicgp/core/widgets/responsive.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';

class SendScreen extends ConsumerStatefulWidget {
  const SendScreen({super.key});

  @override
  ConsumerState<SendScreen> createState() => _SendScreenState();
}

class _SendScreenState extends ConsumerState<SendScreen> {
  final _formKey = GlobalKey<FormState>();
  final _cargoController = TextEditingController();
  final _receiverController = TextEditingController();
  final _mobileController = TextEditingController();
  final _weightController = TextEditingController(text: '1');
  final _countController = TextEditingController(text: '1');
  final _stations = ['云山村服务站', '竹林乡服务站', '青山镇服务站', '南山换乘站', '重庆中心城区站'];
  String _pickup = '云山村服务站';
  String _delivery = '重庆中心城区站';
  bool _submitting = false;
  double _swapTurns = 0;

  @override
  void dispose() {
    _cargoController.dispose();
    _receiverController.dispose();
    _mobileController.dispose();
    _weightController.dispose();
    _countController.dispose();
    super.dispose();
  }

  double get _fee => (int.tryParse(_countController.text) ?? 1) * 8 + 4;

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    if (_pickup == _delivery) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('请选择不同的站点')));
      return;
    }
    setState(() => _submitting = true);
    final order = ref.read(demoStoreProvider).createCargoOrder(
          cargoName: _cargoController.text.trim(),
          receiver: _receiverController.text.trim(),
          mobile: _mobileController.text.trim(),
          pickup: _pickup,
          delivery: _delivery,
          weight: double.parse(_weightController.text),
          itemCount: int.parse(_countController.text),
        );
    await context.push('/parcel/${order.orderNo}');
    if (mounted) setState(() => _submitting = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('我要寄货')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: AppBreakpoints.contentPadding(context, maxWidth: 720),
          children: [
            TextFormField(
              controller: _cargoController,
              decoration: const InputDecoration(
                  labelText: '货物名称',
                  prefixIcon: Icon(Icons.inventory_2_outlined)),
              validator: (value) =>
                  value?.trim().isEmpty == true ? '请填写货物名称' : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _weightController,
                    decoration: const InputDecoration(labelText: '重量（kg）'),
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    validator: (value) {
                      final weight = double.tryParse(value ?? '');
                      return weight == null || weight <= 0 || weight > 30
                          ? '单件限重1–30kg'
                          : null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _countController,
                    decoration: const InputDecoration(labelText: '件数'),
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (_) => setState(() {}),
                    validator: (value) =>
                        (int.tryParse(value ?? '') ?? 0) < 1 ? '至少1件' : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            DropdownButtonFormField<String>(
              value: _pickup,
              decoration: const InputDecoration(labelText: '取货站点'),
              items: [
                for (final station in _stations)
                  DropdownMenuItem(value: station, child: Text(station))
              ],
              onChanged: (value) => setState(() => _pickup = value ?? _pickup),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                tooltip: '交换站点',
                onPressed: () => setState(() {
                  final previous = _pickup;
                  _pickup = _delivery;
                  _delivery = previous;
                  _swapTurns += 0.5;
                }),
                icon: AnimatedRotation(
                  turns: _swapTurns,
                  duration: AppMotion.duration(context, AppMotion.state),
                  child: const Icon(Icons.swap_vert),
                ),
              ),
            ),
            DropdownButtonFormField<String>(
              value: _delivery,
              decoration: const InputDecoration(labelText: '送达站点'),
              items: [
                for (final station in _stations)
                  DropdownMenuItem(value: station, child: Text(station))
              ],
              onChanged: (value) =>
                  setState(() => _delivery = value ?? _delivery),
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _receiverController,
              decoration: const InputDecoration(labelText: '收件人'),
              validator: (value) =>
                  value?.trim().isEmpty == true ? '请填写收件人' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _mobileController,
              decoration: const InputDecoration(labelText: '收件人手机号'),
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.done,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(11),
              ],
              validator: (value) => !RegExp(r'^1\d{10}$').hasMatch(value ?? '')
                  ? '请输入11位手机号'
                  : null,
            ),
            const SizedBox(height: 24),
            Card(
              child: ListTile(
                leading: const Icon(Icons.payments_outlined),
                title: const Text('预估运费'),
                trailing: Text('¥${_fee.toStringAsFixed(2)}',
                    style: Theme.of(context).textTheme.titleLarge),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _submitting ? null : _submit,
              icon: const Icon(Icons.local_shipping_outlined),
              label: const Text('提交寄件'),
            ),
          ],
        ),
      ),
    );
  }
}
