import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unicgp/core/widgets/responsive.dart';
import 'package:unicgp/features/auth/application/auth_controller.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';

class FarmerProductEditScreen extends ConsumerStatefulWidget {
  const FarmerProductEditScreen({super.key, this.productId, this.variantId});

  final int? productId;
  final String? variantId;

  @override
  ConsumerState<FarmerProductEditScreen> createState() =>
      _FarmerProductEditScreenState();
}

class _FarmerProductEditScreenState
    extends ConsumerState<FarmerProductEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController();
  late final _origin = TextEditingController();
  late final _specification = TextEditingController();
  late final _price = TextEditingController();
  late final _unit = TextEditingController();
  late final _stock = TextEditingController();
  late final _batchId = TextEditingController();
  late final _batchLabel = TextEditingController();
  late final _description = TextEditingController();
  late String _routeId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final store = ref.read(demoStoreProvider);
    final product =
        store.products.where((item) => item.id == widget.productId).firstOrNull;
    final variant = product?.variantById(
          widget.variantId ?? product.availableVariants.first.id,
        ) ??
        product?.availableVariants.firstOrNull;
    _routeId = product?.routeId ?? 'JJ-NP';
    _name.text = product?.name ?? '';
    _origin.text = product?.fromVillage ?? '';
    _specification.text = variant?.label ?? '';
    _price.text = variant?.price.toStringAsFixed(2) ?? '';
    _unit.text = variant?.unit ?? '份';
    _stock.text = '${variant?.stock ?? 0}';
    _batchId.text = variant?.batchId ?? 'B-NEW-001';
    _batchLabel.text = product?.batches.firstOrNull?.label ?? '新采摘批次（演示）';
    _description.text = product?.description ?? '';
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _origin,
      _specification,
      _price,
      _unit,
      _stock,
      _batchId,
      _batchLabel,
      _description,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (_saving || !_formKey.currentState!.validate()) return;
    final session = ref.read(authControllerProvider).session;
    if (session == null) return;
    setState(() => _saving = true);
    try {
      final product = ref.read(demoStoreProvider).saveFarmerProduct(
            farmerId: session.userId,
            productId: widget.productId,
            variantId: widget.variantId,
            name: _name.text,
            origin: _origin.text,
            specification: _specification.text,
            price: double.parse(_price.text),
            unit: _unit.text,
            stock: int.parse(_stock.text),
            routeId: _routeId,
            batchId: _batchId.text,
            batchLabel: _batchLabel.text,
            farmerName: session.userId == 3 ? '李师傅家庭农场' : '陈姐生态农场',
            description: _description.text,
          );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${product.name}已保存')),
      );
      Navigator.of(context).pop();
    } on StateError catch (error) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final routes = ref.watch(demoStoreProvider).deliveryRoutes;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.productId == null ? '上架商品' : '编辑商品'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: AppBreakpoints.contentPadding(context, maxWidth: 720),
          children: [
            Text('商品信息', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: '商品名称'),
              validator: (value) =>
                  value?.trim().isEmpty == true ? '请填写商品名称' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _origin,
              decoration: const InputDecoration(labelText: '产地'),
              validator: (value) =>
                  value?.trim().isEmpty == true ? '请填写产地' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _specification,
              decoration: const InputDecoration(labelText: '规格（如500克/份）'),
              validator: (value) =>
                  value?.trim().isEmpty == true ? '请填写规格' : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _price,
                    decoration: const InputDecoration(labelText: '价格（元）'),
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                          RegExp(r'^\d+\.?\d{0,2}')),
                    ],
                    validator: (value) {
                      final price = double.tryParse(value ?? '');
                      return price == null || price <= 0 ? '请输入有效价格' : null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _unit,
                    decoration: const InputDecoration(labelText: '计价单位'),
                    validator: (value) =>
                        value?.trim().isEmpty == true ? '请填写单位' : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _stock,
              decoration: const InputDecoration(labelText: '可售库存'),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              validator: (value) {
                final stock = int.tryParse(value ?? '');
                return stock == null || stock < 0 ? '请输入有效库存' : null;
              },
            ),
            const SizedBox(height: 20),
            DropdownButtonFormField<String>(
              // ignore: deprecated_member_use
              value: _routeId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: '承运班次（演示）'),
              items: [
                for (final route in routes)
                  DropdownMenuItem(
                    value: route.id,
                    child: Text(
                      '${route.id} · ${route.origin} → ${route.destination}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _routeId = value);
              },
            ),
            const SizedBox(height: 20),
            Text('采摘批次', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            TextFormField(
              controller: _batchId,
              decoration: const InputDecoration(labelText: '批次编号'),
              validator: (value) =>
                  value?.trim().isEmpty == true ? '请填写批次编号' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _batchLabel,
              decoration: const InputDecoration(labelText: '批次说明'),
              validator: (value) =>
                  value?.trim().isEmpty == true ? '请填写批次说明' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _description,
              minLines: 3,
              maxLines: 5,
              decoration: const InputDecoration(labelText: '商品介绍'),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.save_outlined),
              label: Text(_saving ? '保存中…' : '保存商品'),
            ),
            const SizedBox(height: 8),
            Text(
              '这是本机演示商品，不代表已经核验的真实供给。',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
