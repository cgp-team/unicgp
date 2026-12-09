import common from '@ohos.app.ability.common';
import { MethodCall, MethodCallHandler, MethodChannel, MethodResult } from '@ohos/flutter_ohos';
import Want from '@ohos.app.ability.Want';
import HarmonyCardStore from './HarmonyCardStore';
import HarmonyLiveView from './HarmonyLiveView';
import { BusinessError } from '@ohos.base';

class PendingRoute {
  uri: string = '';
  target: string = '';
  orderNo: string = '';
}

export default class HarmonyServices implements MethodCallHandler {
  private static channel: MethodChannel | null = null;
  private static pendingRoute: PendingRoute | null = null;
  private static dartReady: boolean = false;

  private context: common.UIAbilityContext;
  private liveView: HarmonyLiveView;

  constructor(context: common.UIAbilityContext) {
    this.context = context;
    this.liveView = new HarmonyLiveView(context);
  }

  static setChannel(channel: MethodChannel | null): void {
    HarmonyServices.channel = channel;
    if (channel === null) HarmonyServices.dartReady = false;
  }

  static handleWant(want: Want): void {
    const route = new PendingRoute();
    route.uri = want.uri ?? '';
    route.target = want.parameters?.['target']?.toString() ?? '';
    route.orderNo = want.parameters?.['orderNo']?.toString() ?? '';
    if (route.uri.length === 0 && route.target.length === 0) return;
    const channel = HarmonyServices.channel;
    if (channel === null || !HarmonyServices.dartReady) {
      HarmonyServices.pendingRoute = route;
    } else {
      HarmonyServices.sendRoute(channel, route);
    }
  }

  private static sendRoute(channel: MethodChannel, route: PendingRoute): void {
    channel.invokeMethod('openRoute', {
      'uri': route.uri,
      'target': route.target,
      'orderNo': route.orderNo
    });
  }

  onMethodCall(call: MethodCall, result: MethodResult): void {
    if (call.method === 'ready') {
      HarmonyServices.dartReady = true;
      result.success(null);
      const channel = HarmonyServices.channel;
      if (channel !== null && HarmonyServices.pendingRoute !== null) {
        const route = HarmonyServices.pendingRoute;
        HarmonyServices.pendingRoute = null;
        HarmonyServices.sendRoute(channel, route);
      }
      return;
    }
    if (call.method === 'syncParcelCard') {
      HarmonyCardStore.update(this.context, call.args as Map<string, Object>)
        .then(() => result.success(true))
        .catch((error: Error) => result.error('card_error', error.message, null));
      return;
    }
    if (call.method === 'syncLiveView') {
      this.liveView.sync(call, result).catch((error: BusinessError) => {
        this.liveView.errorResult(result, error);
      });
      return;
    }
    result.notImplemented();
  }
}
