
import common from '@ohos.app.ability.common';
import { FlutterPage } from '@ohos/flutter_ohos'
import deviceInfo from '@ohos.deviceInfo';
import { HarmonyTabBar } from '../nativeui/HarmonyTabBar';
import { HarmonyPanelHost } from '../nativeui/HarmonyPanelHost';
import HarmonyDialogs, { HarmonyPanelRequest } from '../nativeui/HarmonyDialogs';

let storage = LocalStorage.getShared()
const EVENT_BACK_PRESS = 'EVENT_BACK_PRESS'

@Entry(storage)
@Component
struct Index {
  private context = getContext(this) as common.UIAbilityContext
  @LocalStorageLink('viewId') viewId: string = "";
  @StorageLink('showTabs') showTabs: boolean = false;
  @StorageLink('selectedTab') selectedTab: number = 0;
  @StorageLink('nativeDarkMode') nativeDarkMode: boolean = false;
  @State tabMaterial: SystemUiMaterial | null = null;
  @State panelRequest: HarmonyPanelRequest | null = null;

  aboutToAppear() {
    HarmonyDialogs.setPanelHost((request: HarmonyPanelRequest | null) => {
      this.panelRequest = request;
    });
    this.loadMaterial();
  }

  aboutToDisappear() {
    HarmonyDialogs.setPanelHost(null);
  }

  private async loadMaterial(): Promise<void> {
    if (deviceInfo.sdkApiVersion < 26) return;
    const material = await import('@ohos.arkui.uiMaterial');
    if (material.default.isImmersiveMaterialSupported()) {
      this.tabMaterial = new material.default.ImmersiveMaterial({
        style: material.default.ImmersiveStyle.THIN,
        interactive: true
      });
      AppStorage.setOrCreate('controlMaterial', this.tabMaterial);
    }
  }

  @Builder
  panelContent() {
    if (this.panelRequest !== null) {
      HarmonyPanelHost({ request: this.panelRequest })
    }
  }

  build() {
    Stack() {
      Column() {
        FlutterPage({ viewId: this.viewId })
          .width('100%')
          .layoutWeight(1)
        if (this.showTabs) {
          HarmonyTabBar({ selectedIndex: this.selectedTab, material: this.tabMaterial })
        }
      }
    }
    .bindSheet(this.panelRequest !== null, this.panelContent(), {
      height: SheetSize.FIT_CONTENT,
      dragBar: true,
      showClose: true,
      preferType: SheetType.BOTTOM,
      blurStyle: BlurStyle.COMPONENT_THICK,
      backgroundColor: this.nativeDarkMode ? '#F218261F' : '#F2F8FAF7',
      onDisappear: () => HarmonyDialogs.closePanel(null)
    })
  }

  onBackPress(): boolean {
    if (this.panelRequest !== null) {
      HarmonyDialogs.closePanel(null)
      return true
    }
    this.context.eventHub.emit(EVENT_BACK_PRESS)
    return true
  }
}
