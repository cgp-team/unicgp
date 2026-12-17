import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:unicgp/core/theme/app_theme.dart';
import 'package:unicgp/core/widgets/responsive.dart';
import 'package:unicgp/features/assistant/data/evidence_picker.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';
import 'package:unicgp/features/demo/domain/demo_models.dart';

class SendScreen extends ConsumerStatefulWidget {
  const SendScreen({super.key, this.picker = const EvidencePicker()});

  final EvidencePicker picker;

  @override
  ConsumerState<SendScreen> createState() => _SendScreenState();
}

class _SendScreenState extends ConsumerState<SendScreen> {
  late final DemoStore _store;
  final _formKey = GlobalKey<FormState>();
  final _cargoController = TextEditingController();
  final _receiverController = TextEditingController();
  final _mobileController = TextEditingController();
  final _weightController = TextEditingController(text: '1');
  final _countController = TextEditingController(text: '1');
  final _volumeController = TextEditingController();
  final _stations = ['云山村服务站', '竹林乡服务站', '青山镇服务站', '南山换乘站', '重庆中心城区站'];
  final _types = const ['普通货物', '生鲜农品', '文件物品', '其他'];
  String _pickup = '云山村服务站';
  String _delivery = '重庆中心城区站';
  String _cargoType = '普通货物';
  bool _isFresh = false;
  bool _submitting = false;
  bool _suppressDraft = false;
  bool _draftDirty = false;
  bool _picking = false;
  double _swapTurns = 0;
  String? _photoPath;
  Timer? _draftTimer;

  @override
  void initState() {
    super.initState();
    _store = ref.read(demoStoreProvider);
    _restoreDraft(_store.sendDraft);
    _store.addListener(_restoreAvailableDraft);
    for (final controller in [
      _cargoController,
      _receiverController,
      _mobileController,
      _weightController,
      _countController,
      _volumeController,
    ]) {
      controller.addListener(_queueDraftSave);
    }
  }

  @override
  void dispose() {
    _store.removeListener(_restoreAvailableDraft);
    _draftTimer?.cancel();
    if (!_suppressDraft && _draftDirty) {
      final store = _store;
      if (_hasContent) {
        unawaited(store.saveSendDraft(_draftData(), notify: false));
      } else {
        unawaited(store.clearSendDraft(notify: false));
      }
    }
    _cargoController.dispose();
    _receiverController.dispose();
    _mobileController.dispose();
    _weightController.dispose();
    _countController.dispose();
    _volumeController.dispose();
    super.dispose();
  }

  Map<String, dynamic> _draftData() => {
        'cargo': _cargoController.text,
        'receiver': _receiverController.text,
        'mobile': _mobileController.text,
        'weight': _weightController.text,
        'count': _countController.text,
        'volume': _volumeController.text,
        'pickup': _pickup,
        'delivery': _delivery,
        'type': _cargoType,
        'fresh': _isFresh,
        'photo': _photoPath,
      };

  bool get _hasContent =>
      _cargoController.text.trim().isNotEmpty ||
      _receiverController.text.trim().isNotEmpty ||
      _mobileController.text.trim().isNotEmpty ||
      _volumeController.text.trim().isNotEmpty ||
      _weightController.text != '1' ||
      _countController.text != '1' ||
      _pickup != '云山村服务站' ||
      _delivery != '重庆中心城区站' ||
      _cargoType != '普通货物' ||
      _isFresh ||
      _photoPath != null;

  void _restoreDraft(Map<String, dynamic>? draft) {
    if (draft == null) return;
    _cargoController.text = draft['cargo']?.toString() ?? '';
    _receiverController.text = draft['receiver']?.toString() ?? '';
    _mobileController.text = draft['mobile']?.toString() ?? '';
    _weightController.text = draft['weight']?.toString() ?? '1';
    _countController.text = draft['count']?.toString() ?? '1';
    _volumeController.text = draft['volume']?.toString() ?? '';
    final pickup = draft['pickup']?.toString();
    final delivery = draft['delivery']?.toString();
    if (_stations.contains(pickup)) _pickup = pickup!;
    if (_stations.contains(delivery)) _delivery = delivery!;
    final type = draft['type']?.toString();
    if (_types.contains(type)) _cargoType = type!;
    _isFresh = draft['fresh'] == true;
    final photo = draft['photo']?.toString();
    _photoPath = photo?.isEmpty == false ? photo : null;
  }

  void _restoreAvailableDraft() {
    if (!_draftDirty && mounted && _store.sendDraft != null) {
      setState(() => _restoreDraft(_store.sendDraft));
    }
  }

  void _queueDraftSave() {
    if (_suppressDraft) return;
    _draftDirty = true;
    _draftTimer?.cancel();
    _draftTimer = Timer(const Duration(milliseconds: 450), _saveDraft);
  }

  Future<void> _saveDraft() async {
    if (!mounted) return;
    final saved = await _store.saveSendDraft(_draftData());
    if (!saved && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('草稿保存失败，请重试')),
      );
    }
  }

  Future<void> _pickPhoto() async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final path = await widget.picker.pickImage();
      if (!mounted) return;
      setState(() {
        if (path != null) _photoPath = path;
        _picking = false;
      });
      _queueDraftSave();
    } on EvidencePickerException {
      if (!mounted) return;
      setState(() => _picking = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('图片选择失败，请重试')),
      );
    }
  }

  void _selectAddress(AddressEntry address) {
    setState(() {
      _receiverController.text = address.name;
      _mobileController.text = address.mobile;
      _delivery = address.region.contains('巴南') ? '南山换乘站' : '重庆中心城区站';
    });
    Navigator.of(context).pop();
    _queueDraftSave();
  }

  Future<void> _clearDraft() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('清除寄件草稿？'),
        content: const Text('已填写的内容和货物照片引用将被移除。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('继续填写'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('清除草稿'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    _resetFields();
    await _store.clearSendDraft();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('草稿已清除')),
    );
  }

  void _resetFields() {
    _suppressDraft = true;
    _cargoController.clear();
    _receiverController.clear();
    _mobileController.clear();
    _weightController.text = '1';
    _countController.text = '1';
    _volumeController.clear();
    setState(() {
      _pickup = '云山村服务站';
      _delivery = '重庆中心城区站';
      _cargoType = '普通货物';
      _isFresh = false;
      _photoPath = null;
    });
    _suppressDraft = false;
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    if (_pickup == _delivery) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('请选择不同的站点')));
      return;
    }
    setState(() => _submitting = true);
    final store = _store;
    final order = store.createCargoOrder(
      cargoName: _cargoController.text.trim(),
      receiver: _receiverController.text.trim(),
      mobile: _mobileController.text.trim(),
      pickup: _pickup,
      delivery: _delivery,
      weight: double.parse(_weightController.text),
      itemCount: int.parse(_countController.text),
      cargoType: _cargoType,
      volumeM3: double.tryParse(_volumeController.text),
      isFresh: _isFresh,
      photoPath: _photoPath,
    );
    _resetFields();
    await store.clearSendDraft();
    if (!mounted) return;
    await context.push('/parcel/${order.orderNo}');
    if (mounted) setState(() => _submitting = false);
  }

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(demoStoreProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('我要寄货'),
        actions: [
          if (store.sendDraft != null)
            IconButton(
              tooltip: '清除草稿',
              onPressed: _clearDraft,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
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
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              // ignore: deprecated_member_use
              value: _cargoType,
              decoration: const InputDecoration(labelText: '货物类型'),
              items: [
                for (final type in _types)
                  DropdownMenuItem(value: type, child: Text(type)),
              ],
              onChanged: (value) {
                setState(() {
                  _cargoType = value ?? _cargoType;
                  if (_cargoType == '生鲜农品') _isFresh = true;
                });
                _queueDraftSave();
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _volumeController,
              decoration: const InputDecoration(labelText: '体积（m³，可选）'),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              validator: (value) {
                if (value?.trim().isEmpty != false) return null;
                final volume = double.tryParse(value!);
                return volume == null || volume <= 0 ? '请输入正确体积' : null;
              },
            ),
            Card(
              child: SwitchListTile(
                secondary: const Icon(Icons.eco_outlined),
                title: const Text('生鲜优先配载'),
                subtitle: const Text('显示取货与保鲜提醒'),
                value: _isFresh,
                onChanged: (value) {
                  setState(() => _isFresh = value);
                  _queueDraftSave();
                },
              ),
            ),
            if (widget.picker.supported) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _picking ? null : _pickPhoto,
                icon: const Icon(Icons.photo_library_outlined),
                label: Text(_photoPath == null ? '添加货物照片' : '更换货物照片'),
              ),
              if (_photoPath != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.file(
                      File(_photoPath!),
                      height: 160,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const SizedBox(
                        height: 100,
                        child: Center(child: Icon(Icons.broken_image_outlined)),
                      ),
                    ),
                  ),
                ),
            ],
            const SizedBox(height: 24),
            DropdownButtonFormField<String>(
              // ignore: deprecated_member_use
              value: _pickup,
              decoration: const InputDecoration(labelText: '取货站点'),
              items: [
                for (final station in _stations)
                  DropdownMenuItem(value: station, child: Text(station)),
              ],
              onChanged: (value) {
                setState(() => _pickup = value ?? _pickup);
                _queueDraftSave();
              },
            ),
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                tooltip: '交换站点',
                onPressed: () {
                  setState(() {
                    final previous = _pickup;
                    _pickup = _delivery;
                    _delivery = previous;
                    _swapTurns += 0.5;
                  });
                  _queueDraftSave();
                },
                icon: AnimatedRotation(
                  turns: _swapTurns,
                  duration: AppMotion.duration(context, AppMotion.state),
                  child: const Icon(Icons.swap_vert),
                ),
              ),
            ),
            DropdownButtonFormField<String>(
              // ignore: deprecated_member_use
              value: _delivery,
              decoration: const InputDecoration(labelText: '送达站点'),
              items: [
                for (final station in _stations)
                  DropdownMenuItem(value: station, child: Text(station)),
              ],
              onChanged: (value) {
                setState(() => _delivery = value ?? _delivery);
                _queueDraftSave();
              },
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                showDragHandle: true,
                useSafeArea: true,
                constraints: const BoxConstraints(maxWidth: 640),
                builder: (_) => SafeArea(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final address in store.addresses)
                        ListTile(
                          leading: const Icon(Icons.person_outline),
                          title: Text('${address.name} ${address.mobile}'),
                          subtitle: Text(address.fullAddress),
                          onTap: () => _selectAddress(address),
                        ),
                    ],
                  ),
                ),
              ),
              icon: const Icon(Icons.contact_page_outlined),
              label: const Text('从地址簿选择'),
            ),
            const SizedBox(height: 12),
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

  double get _fee => (int.tryParse(_countController.text) ?? 1) * 8 + 4;
}
