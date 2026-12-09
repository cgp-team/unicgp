import { MethodCall, MethodCallHandler, MethodChannel, MethodResult } from '@ohos/flutter_ohos';
import deviceInfo from '@ohos.deviceInfo';

export class HarmonyPanelOption {
  label: string = '';
  route: string = '';
}

export class HarmonyPanelRequest {
  kind: string = 'toggle';
  label: string = '';
  value: boolean = false;
  options: HarmonyPanelOption[] = [];
  material: SystemUiMaterial | null = null;
  result: MethodResult | null = null;
}

export default class HarmonyDialogs implements MethodCallHandler {
  private static channel: MethodChannel | null = null;
  private static panelHost: ((request: HarmonyPanelRequest | null) => void) | null = null;
  private static activePanel: HarmonyPanelRequest | null = null;

  static setChannel(channel: MethodChannel | null): void {
    HarmonyDialogs.channel = channel;
  }

  static setPanelHost(host: ((request: HarmonyPanelRequest | null) => void) | null): void {
    HarmonyDialogs.panelHost = host;
    if (host === null) HarmonyDialogs.closePanel(null);
  }

  static closePanel(value: Object | null): void {
    const panel = HarmonyDialogs.activePanel;
    if (panel === null) return;
    HarmonyDialogs.activePanel = null;
    panel.result?.success(value);
    HarmonyDialogs.panelHost?.(null);
  }

  static selectTab(index: number): void {
    HarmonyDialogs.channel?.invokeMethod('selectTab', { 'index': index });
  }

  onMethodCall(call: MethodCall, result: MethodResult): void {
    if (call.method === 'setTabState') {
      AppStorage.setOrCreate('showTabs', call.args.get('visible') as boolean);
      AppStorage.setOrCreate('selectedTab', call.args.get('index') as number);
      AppStorage.setOrCreate('nativeDarkMode', call.args.get('dark') as boolean);
      result.success(null);
      return;
    }
    if (call.method === 'showPanel') {
      this.presentPanel(call, result).catch((error: Error) => {
        result.error('panel_error', error.message, null);
      });
      return;
    }
    if (call.method === 'vibrate') {
      this.vibrate(call, result).catch((error: Error) => {
        result.success(false);
      });
      return;
    }
    if (call.method !== 'showConfirmation') {
      result.notImplemented();
      return;
    }
    this.present(call, result).catch((error: Error) => {
      result.error('dialog_error', error.message, null);
    });
  }

  private async presentPanel(call: MethodCall, result: MethodResult): Promise<void> {
    if (deviceInfo.sdkApiVersion < 26) {
      result.error('unsupported', 'Native panels require API 26', null);
      return;
    }
    const material = await import('@ohos.arkui.uiMaterial');
    if (!material.default.isImmersiveMaterialSupported()) {
      result.error('unsupported', 'Immersive material is unavailable', null);
      return;
    }
    const request = new HarmonyPanelRequest();
    request.kind = call.args.get('kind') as string;
    request.label = call.args.get('label') as string;
    request.value = call.args.get('value') === true;
    const rawOptions = call.args.get('options') as Map<string, Object>[];
    for (const raw of rawOptions) {
      const option = new HarmonyPanelOption();
      option.label = raw.get('label') as string ?? '';
      option.route = raw.get('route') as string ?? '';
      if (option.label.length > 0 && option.route.length > 0) {
        request.options.push(option);
      }
    }
    request.material = new material.default.ImmersiveMaterial({
      style: material.default.ImmersiveStyle.THICK,
      interactive: true
    });
    request.result = result;
    const host = HarmonyDialogs.panelHost;
    if (host === null) {
      result.error('unsupported', 'Native panel host is unavailable', null);
      return;
    }
    HarmonyDialogs.closePanel(null);
    HarmonyDialogs.activePanel = request;
    host(request);
  }

  private async vibrate(call: MethodCall, result: MethodResult): Promise<void> {
    if (deviceInfo.deviceType === 'tablet' || deviceInfo.sdkApiVersion < 19) {
      result.success(false);
      return;
    }
    const vibrator = await import('@ohos.vibrator');
    const devices = vibrator.default.getVibratorInfoSync();
    const target = devices.find((item) => item.isLocalVibrator) ?? devices[0];
    if (target === undefined) {
      result.success(false);
      return;
    }
    await vibrator.default.startVibration(
      { type: 'time', duration: call.args.get('duration') as number },
      { deviceId: target.deviceId, id: target.vibratorId, usage: 'touch' }
    );
    result.success(true);
  }

  private async present(call: MethodCall, result: MethodResult): Promise<void> {
    if (deviceInfo.sdkApiVersion < 26) {
      result.error('unsupported', 'Immersive material requires API 26', null);
      return;
    }
    const material = await import('@ohos.arkui.uiMaterial');
    if (!material.default.isImmersiveMaterialSupported()) {
      result.error('unsupported', 'Immersive material is unavailable', null);
      return;
    }
    let completed = false;
    const complete = (confirmed: boolean): void => {
      if (!completed) {
        completed = true;
        result.success(confirmed);
      }
    };
    const options: AlertDialogParamWithButtons = {
      title: call.args.get('title') as string,
      message: call.args.get('message') as string,
      autoCancel: true,
      cancel: () => complete(false),
      primaryButton: {
        value: call.args.get('cancelLabel') as string,
        fontColor: '#425C50',
        action: () => complete(false)
      },
      secondaryButton: {
        value: call.args.get('confirmLabel') as string,
        fontColor: '#0B6B4F',
        action: () => complete(true)
      }
    };
    const level = material.default.getGlobalMaterialLevel();
    options.systemMaterial = new material.default.ImmersiveMaterial({
      style: level === material.default.MaterialLevel.SMOOTH
        ? material.default.ImmersiveStyle.REGULAR
        : material.default.ImmersiveStyle.THICK,
      interactive: level !== material.default.MaterialLevel.SMOOTH
    });
    AlertDialog.show(options);
  }
}
