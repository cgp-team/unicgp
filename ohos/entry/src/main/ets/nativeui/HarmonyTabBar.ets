import HarmonyDialogs from './HarmonyDialogs';

@Component
export struct HarmonyTabBar {
  @Prop selectedIndex: number = 0;
  @Prop material: SystemUiMaterial | null = null;
  @StorageLink('nativeDarkMode') nativeDarkMode: boolean = false;

  private label(index: number): string {
    return ['首页', '商城', '包裹', '我的'][index];
  }

  private icon(index: number): Resource {
    return [
      $r('app.media.ic_home'),
      $r('app.media.ic_mall'),
      $r('app.media.ic_parcel'),
      $r('app.media.ic_account')
    ][index];
  }

  private itemColor(index: number): string {
    if (this.selectedIndex === index) {
      return this.nativeDarkMode ? '#74D5A7' : '#0B6B4F';
    }
    return this.nativeDarkMode ? '#A7B4AC' : '#66736B';
  }

  @Builder
  tabItem(index: number) {
    Column() {
      Image(this.icon(index))
        .width(22)
        .height(22)
        .fillColor(this.itemColor(index))
      Text(this.label(index))
        .fontSize(11)
        .fontColor(this.itemColor(index))
        .margin({ top: 3 })
    }
    .width('100%')
    .padding({ top: 6, bottom: 5 })
  }

  @Builder
  tabsContent() {
    TabContent() {
      Column().height(0)
    }.tabBar(this.tabItem(0))
    TabContent() {
      Column().height(0)
    }.tabBar(this.tabItem(1))
    TabContent() {
      Column().height(0)
    }.tabBar(this.tabItem(2))
    TabContent() {
      Column().height(0)
    }.tabBar(this.tabItem(3))
  }

  build() {
    if (this.material !== null) {
      Tabs({ index: this.selectedIndex }) {
        this.tabsContent()
      }
      .barPosition(BarPosition.End)
      .barBackgroundColor(this.nativeDarkMode ? '#D918261F' : '#DFF8FAF7')
      .barOverlap(true)
      .barFloatingStyle({ barBottomMargin: 16, barSideMargin: 16 })
      .height(104)
      .onChange((index: number) => HarmonyDialogs.selectTab(index))
      .systemMaterial(this.material)
    } else {
      Tabs({ index: this.selectedIndex }) {
        this.tabsContent()
      }
      .barPosition(BarPosition.End)
      .barBackgroundColor(this.nativeDarkMode ? '#E618261F' : '#E6F8FAF7')
      .height(72)
      .padding({ bottom: 12 })
      .onChange((index: number) => HarmonyDialogs.selectTab(index))
    }
  }
}
