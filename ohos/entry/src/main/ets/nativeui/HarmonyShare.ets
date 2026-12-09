import { common } from '@kit.AbilityKit';
import { systemShare } from '@kit.ShareKit';
import { uniformTypeDescriptor as utd } from '@kit.ArkData';
import { BusinessError } from '@ohos.base';
import { MethodCall, MethodCallHandler, MethodResult } from '@ohos/flutter_ohos';

export default class HarmonyShare implements MethodCallHandler {
  private context: common.UIAbilityContext;

  constructor(context: common.UIAbilityContext) {
    this.context = context;
  }

  onMethodCall(call: MethodCall, result: MethodResult): void {
    if (call.method !== 'shareText') {
      result.notImplemented();
      return;
    }
    const text = call.args.get('text') as string;
    if (text.trim().length === 0) {
      result.error('empty_content', 'Nothing to share', null);
      return;
    }
    const data = new systemShare.SharedData({
      utd: utd.UniformDataType.PLAIN_TEXT,
      content: text
    });
    const controller = new systemShare.ShareController(data);
    controller.show(this.context, {})
      .then(() => result.success(true))
      .catch((error: BusinessError) => {
        result.error('share_error', error.message, null);
      });
  }
}
