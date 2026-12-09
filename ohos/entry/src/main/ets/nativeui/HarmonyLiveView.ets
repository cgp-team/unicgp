import common from '@ohos.app.ability.common';
import { BusinessError } from '@ohos.base';
import deviceInfo from '@ohos.deviceInfo';
import wantAgent from '@ohos.wantAgent';
import Want from '@ohos.app.ability.Want';
import { liveViewManager } from '@kit.LiveViewKit';
import hilog from '@ohos.hilog';
import { MethodCall, MethodResult } from '@ohos/flutter_ohos';

export default class HarmonyLiveView {
  private activeId: number = 0;
  private sequence: number = 0;
  private context: common.UIAbilityContext;

  constructor(context: common.UIAbilityContext) {
    this.context = context;
  }

  async sync(call: MethodCall, result: MethodResult): Promise<void> {
    const enabled = call.args.get('enabled') === true;
    if (!enabled) {
      await this.stop();
      result.success({ 'enabled': false });
      return;
    }
    const id = call.args.get('id') as number ?? 0;
    if (id === 0) {
      await this.stop();
      result.success({ 'enabled': false, 'message': '发车后，运单实况会显示在这里' });
      return;
    }
    if (!await liveViewManager.isLiveViewEnabled()) {
      result.success({ 'enabled': false, 'message': '请先在系统设置中允许掌上客货邮使用实况窗' });
      return;
    }
    if (this.activeId !== 0 && this.activeId !== id) await this.stop();
    const view = await this.buildView(call);
    if (this.activeId === id) {
      this.sequence += 1;
      view.sequence = this.sequence;
      const outcome = await liveViewManager.updateLiveView(view);
      if (outcome.resultCode !== 0) throw new Error(outcome.message.toString());
    } else {
      this.sequence = 1;
      view.sequence = this.sequence;
      const outcome = await liveViewManager.startLiveView(view);
      if (outcome.resultCode !== 0) throw new Error(outcome.message.toString());
      this.activeId = id;
    }
    result.success({ 'enabled': true });
  }

  async stop(): Promise<void> {
    if (this.activeId === 0) return;
    try {
      this.sequence += 1;
      await liveViewManager.stopLiveView({ id: this.activeId, sequence: this.sequence } as liveViewManager.LiveView);
    } catch (error) {
      const code = (error as BusinessError).code;
      if (code !== 1003500009 && code !== 1003500010) throw error as Error;
    } finally {
      this.activeId = 0;
      this.sequence = 0;
    }
  }

  private async buildView(call: MethodCall): Promise<liveViewManager.LiveView> {
    const id = call.args.get('id') as number ?? 0;
    const route = call.args.get('route') as string ?? 'parcel';
    const orderNo = call.args.get('orderNo') as string ?? '';
    const want: Want = {
      bundleName: this.context.abilityInfo.bundleName,
      abilityName: 'EntryAbility',
      parameters: { 'target': route, 'orderNo': orderNo }
    };
    const agent = await wantAgent.getWantAgent({
      wants: [want],
      actionType: wantAgent.OperationType.START_ABILITIES,
      requestCode: id,
      actionFlags: [wantAgent.WantAgentFlags.UPDATE_PRESENT_FLAG]
    });
    const content: liveViewManager.RichText[] = [
      { text: call.args.get('text') as string ?? '', textColor: '#FF425C50' }
    ];
    const view: liveViewManager.LiveView = {
      id: id,
      event: 'EXPRESS',
      isMute: true,
      liveViewData: {
        primary: {
          title: call.args.get('title') as string ?? '运单运输中',
          content: content,
          keepTime: 0,
          clickAction: agent,
          aliveTime: 28800,
          layoutData: {
            layoutType: liveViewManager.LayoutType.LAYOUT_TYPE_PICKUP,
            title: '下一站',
            content: call.args.get('nextStop') as string ?? '查看进度',
            descPic: 'liveview_icon.png'
          }
        },
        capsule: {
          type: liveViewManager.CapsuleType.CAPSULE_TYPE_TEXT,
          status: 1,
          icon: 'liveview_icon.png',
          title: call.args.get('capsule') as string ?? '运输中',
          content: call.args.get('nextStop') as string ?? '查看进度',
          backgroundColor: '#FF0B6B4F'
        }
      }
    };
    if (deviceInfo.sdkApiVersion >= 26) {
      view.lifeCycleMode = liveViewManager.LifeCycleMode.AUTO_STOP_WHEN_APP_TERMINATE;
    }
    return view;
  }

  errorResult(result: MethodResult, error: BusinessError): void {
    hilog.error(0x0000, 'LiveView', 'Code: %{public}d, message: %{public}s', error.code, error.message);
    const message = error.code === 1003500005
      ? '实况窗服务尚未对当前应用开放'
      : error.code === 801
        ? '当前系统不支持运单实况'
        : '暂时无法开启运单实况，请稍后重试';
    result.success({ 'enabled': false, 'message': message });
  }
}
