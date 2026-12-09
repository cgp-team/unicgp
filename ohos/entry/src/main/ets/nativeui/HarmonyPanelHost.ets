import HarmonyDialogs, { HarmonyPanelOption, HarmonyPanelRequest } from './HarmonyDialogs';

@Component
export struct HarmonyPanelHost {
  request: HarmonyPanelRequest = new HarmonyPanelRequest();
  @StorageLink('nativeDarkMode') nativeDarkMode: boolean = false;

  @Builder
  panelContent() {
    Text(this.request.label)
      .width('100%')
      .fontSize(20)
      .fontWeight(FontWeight.Medium)
      .fontColor(this.nativeDarkMode ? '#F2F7F3' : '#15251D')
      .margin({ bottom: 12 })
    if (this.request.kind === 'menu') {
      ForEach(this.request.options, (option: HarmonyPanelOption) => {
        Row() {
          Text(option.label)
            .fontSize(17)
            .fontColor(this.nativeDarkMode ? '#F2F7F3' : '#15251D')
          Blank()
          Image($r('app.media.ic_chevron_right'))
            .width(18)
            .height(18)
            .fillColor(this.nativeDarkMode ? '#A7B4AC' : '#66736B')
        }
        .width('100%')
        .height(52)
        .padding({ left: 12, right: 12 })
        .borderRadius(12)
        .clickEffect({ level: ClickEffectLevel.LIGHT })
        .onClick(() => HarmonyDialogs.closePanel(option.route))
      }, (option: HarmonyPanelOption) => option.route)
    } else {
      Row() {
        Blank()
        Toggle({ type: ToggleType.Switch, isOn: this.request.value })
          .selectedColor(this.nativeDarkMode ? '#74D5A7' : '#0B6B4F')
          .onChange((value: boolean) => HarmonyDialogs.closePanel(value))
      }
      .width('100%')
      .height(52)
    }
  }

  build() {
    Column() {
      this.panelContent()
    }
    .width('100%')
    .padding({ left: 20, right: 20, top: 4, bottom: 20 })
    .backgroundColor(Color.Transparent)
  }
}
