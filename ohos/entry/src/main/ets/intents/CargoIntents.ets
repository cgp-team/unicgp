import { InsightIntentLink, LinkParamCategory } from '@ohos.app.ability.InsightIntentDecorator';

@InsightIntentLink({
  intentName: 'QueryCargoParcel',
  domain: 'cargo_post',
  intentVersion: '1.0.0',
  displayName: '查包裹',
  displayDescription: '按运单号查询货物位置与运输进度',
  uri: 'cgp://parcel',
  icon: $r('app.media.ic_parcel'),
  keywords: ['查包裹', '查快递', '运单查询', '货物到哪里了'],
  paramMappings: [{
    paramName: 'orderNo',
    paramMappingName: 'orderNo',
    paramCategory: LinkParamCategory.LINK
  }]
})
export class QueryCargoParcelIntent {
}

@InsightIntentLink({
  intentName: 'SendCargo',
  domain: 'cargo_post',
  intentVersion: '1.0.0',
  displayName: '我要寄货',
  displayDescription: '填写货物和收寄信息，提交寄件',
  uri: 'cgp://send',
  icon: $r('app.media.ic_parcel'),
  keywords: ['寄货', '寄快递', '发货', '寄件']
})
export class SendCargoIntent {
}

@InsightIntentLink({
  intentName: 'TodayDriverShift',
  domain: 'cargo_post',
  intentVersion: '1.0.0',
  displayName: '今日班次',
  displayDescription: '查看司机今天的班次和运输任务',
  uri: 'cgp://driver',
  icon: $r('app.media.ic_home'),
  keywords: ['今日班次', '司机排班', '我的班次', '发车任务']
})
export class TodayDriverShiftIntent {
}
