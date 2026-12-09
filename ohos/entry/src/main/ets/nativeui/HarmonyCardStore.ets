import common from '@ohos.app.ability.common';
import preferences from '@ohos.data.preferences';
import { formBindingData, formInfo, formProvider } from '@kit.FormKit';
import Want from '@ohos.app.ability.Want';

export class HarmonyCardData {
  title: string = '掌上客货邮';
  subtitle: string = '暂无进行中的运单';
  status: string = '查看包裹';
  nextStop: string = '有新的寄件后，可在这里查看进度';
  eta: string = '';
  route: string = 'parcel';
  orderNo: string = '';
  hasTask: boolean = false;

  static fromArguments(args: Map<string, Object>): HarmonyCardData {
    const data = new HarmonyCardData();
    data.title = args.get('title') as string ?? data.title;
    data.subtitle = args.get('subtitle') as string ?? data.subtitle;
    data.status = args.get('status') as string ?? data.status;
    data.nextStop = args.get('nextStop') as string ?? data.nextStop;
    data.eta = args.get('eta') as string ?? '';
    data.route = args.get('route') as string === 'driver' ? 'driver' : 'parcel';
    data.orderNo = args.get('orderNo') as string ?? '';
    data.hasTask = args.get('hasTask') === true;
    return data;
  }
}

export default class HarmonyCardStore {
  private static store(context: common.Context): preferences.Preferences {
    return preferences.getPreferencesSync(context, { name: 'harmony_card' });
  }

  static bindingData(context: common.Context): formBindingData.FormBindingData {
    const payload = HarmonyCardStore.store(context)
      .getSync('payload', JSON.stringify(new HarmonyCardData())) as string;
    return formBindingData.createFormBindingData(payload);
  }

  static registerForm(context: common.Context, want: Want): void {
    const id = want.parameters?.[formInfo.FormParam.IDENTITY_KEY]?.toString();
    if (id === undefined || id.length === 0) return;
    const store = HarmonyCardStore.store(context);
    const ids = store.getSync('formIds', []) as string[];
    if (!ids.includes(id)) ids.push(id);
    store.putSync('formIds', ids);
    store.flush();
  }

  static removeForm(context: common.Context, formId: string): void {
    const store = HarmonyCardStore.store(context);
    const ids = store.getSync('formIds', []) as string[];
    store.putSync('formIds', ids.filter((id: string) => id !== formId));
    store.flush();
  }

  static async update(context: common.Context, args: Map<string, Object>): Promise<void> {
    const store = HarmonyCardStore.store(context);
    const payload = JSON.stringify(HarmonyCardData.fromArguments(args));
    store.putSync('payload', payload);
    await store.flush();
    const ids = store.getSync('formIds', []) as string[];
    for (const id of ids) {
      try {
        await formProvider.updateForm(id, formBindingData.createFormBindingData(payload));
      } catch (_) {
      }
    }
  }
}
