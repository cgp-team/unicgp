
import { FlutterAbility, FlutterEngine, MethodChannel, StandardMethodCodec } from '@ohos/flutter_ohos';
import { GeneratedPluginRegistrant } from '../plugins/GeneratedPluginRegistrant';
import HarmonyDialogs from '../nativeui/HarmonyDialogs';
import HarmonyServices from '../nativeui/HarmonyServices';
import HarmonyShare from '../nativeui/HarmonyShare';
import { AbilityConstant, Want } from '@kit.AbilityKit';
import '../intents/CargoIntents';

export default class EntryAbility extends FlutterAbility {
  private harmonyChannel: MethodChannel | null = null;
  private intentChannel: MethodChannel | null = null;
  private shareChannel: MethodChannel | null = null;

  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    super.onCreate(want, launchParam);
    HarmonyServices.handleWant(want);
  }

  onNewWant(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    super.onNewWant(want, launchParam);
    HarmonyServices.handleWant(want);
  }

  configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    GeneratedPluginRegistrant.registerWith(flutterEngine)
    this.harmonyChannel = new MethodChannel(
      flutterEngine.dartExecutor,
      'com.shanxiang.buspost/harmony_dialogs',
      StandardMethodCodec.INSTANCE
    )
    this.harmonyChannel.setMethodCallHandler(new HarmonyDialogs())
    HarmonyDialogs.setChannel(this.harmonyChannel)
    this.intentChannel = new MethodChannel(
      flutterEngine.dartExecutor,
      'com.shanxiang.buspost/harmony_intents',
      StandardMethodCodec.INSTANCE
    )
    this.intentChannel.setMethodCallHandler(new HarmonyServices(this.context))
    HarmonyServices.setChannel(this.intentChannel)
    this.shareChannel = new MethodChannel(
      flutterEngine.dartExecutor,
      'com.shanxiang.buspost/share',
      StandardMethodCodec.INSTANCE
    )
    this.shareChannel.setMethodCallHandler(new HarmonyShare(this.context))
  }

  onDestroy() {
    HarmonyDialogs.setChannel(null)
    this.harmonyChannel?.setMethodCallHandler(null)
    this.harmonyChannel = null
    HarmonyServices.setChannel(null)
    this.intentChannel?.setMethodCallHandler(null)
    this.intentChannel = null
    this.shareChannel?.setMethodCallHandler(null)
    this.shareChannel = null
    super.onDestroy()
  }
}
