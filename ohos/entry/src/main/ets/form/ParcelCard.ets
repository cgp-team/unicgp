@Entry
@Component
struct ParcelCard {
  @LocalStorageProp('title') title: string = '掌上客货邮';
  @LocalStorageProp('subtitle') subtitle: string = '暂无进行中的运单';
  @LocalStorageProp('status') status: string = '查看包裹';
  @LocalStorageProp('nextStop') nextStop: string = '有新的寄件后，可在这里查看进度';
  @LocalStorageProp('eta') eta: string = '';
  @LocalStorageProp('route') route: string = 'parcel';
  @LocalStorageProp('orderNo') orderNo: string = '';
  @LocalStorageProp('hasTask') hasTask: boolean = false;

  build() {
    Column() {
      Row() {
        Image($r('app.media.ic_parcel'))
          .width(24)
          .height(24)
          .fillColor('#D8F3E5')
        Text(this.title)
          .fontSize(17)
          .fontWeight(FontWeight.Medium)
          .fontColor('#FFFFFF')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
          .margin({ left: 10 })
      }
      .width('100%')
      Blank()
      Text(this.subtitle)
        .fontSize(20)
        .fontWeight(FontWeight.Medium)
        .fontColor('#FFFFFF')
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      Text(this.hasTask ? `下一站 · ${this.nextStop}` : this.nextStop)
        .fontSize(13)
        .fontColor('#D8E9E0')
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .margin({ top: 8 })
      Row() {
        Text(this.hasTask ? this.eta : '点击查看')
          .fontSize(12)
          .fontColor('#D8E9E0')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
        Text(this.status)
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor('#FFFFFF')
          .backgroundColor('#337C64')
          .borderRadius(12)
          .padding({ left: 10, right: 10, top: 5, bottom: 5 })
      }
      .width('100%')
      .margin({ top: 12 })
    }
    .width('100%')
    .height('100%')
    .padding(18)
    .alignItems(HorizontalAlign.Start)
    .backgroundColor('#0B6B4F')
    .borderRadius(20)
    .onClick(() => {
      postCardAction(this, {
        action: 'router',
        abilityName: 'EntryAbility',
        params: {
          target: this.route,
          orderNo: this.orderNo
        }
      });
    })
  }
}
