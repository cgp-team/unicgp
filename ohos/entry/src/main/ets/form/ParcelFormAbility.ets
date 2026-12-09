import { FormExtensionAbility, formBindingData, formProvider } from '@kit.FormKit';
import Want from '@ohos.app.ability.Want';
import HarmonyCardStore from '../nativeui/HarmonyCardStore';

export default class ParcelFormAbility extends FormExtensionAbility {
  onAddForm(want: Want): formBindingData.FormBindingData {
    HarmonyCardStore.registerForm(this.context, want);
    return HarmonyCardStore.bindingData(this.context);
  }

  onUpdateForm(formId: string): void {
    formProvider.updateForm(formId, HarmonyCardStore.bindingData(this.context))
      .catch((_: Error) => {});
  }

  onRemoveForm(formId: string): void {
    HarmonyCardStore.removeForm(this.context, formId);
  }
}
