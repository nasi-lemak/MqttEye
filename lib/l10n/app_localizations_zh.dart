// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get importConnections => '导入连接';

  @override
  String get scanQrCode => '扫描二维码';

  @override
  String get pasteJson => '从剪贴板导入';

  @override
  String get importFile => '从文件导入';

  @override
  String get importFileFormats => 'MqttEye、MQTT Explorer 或 MQTTX';

  @override
  String get importHint =>
      '粘贴导出的 MqttEye JSON、MQTT Explorer 的 settings.json 或 MQTTX 导出内容';

  @override
  String get recordings => '录制文件';

  @override
  String get settings => '设置';

  @override
  String get newConnection => '新建连接';

  @override
  String get addConnection => '添加连接';

  @override
  String get cancel => '取消';

  @override
  String get import => '导入';

  @override
  String get ok => '确定';

  @override
  String get delete => '删除';

  @override
  String get edit => '编辑';

  @override
  String get duplicate => '复制';

  @override
  String get checkConnection => '检查连接';

  @override
  String get shareAsQr => '以二维码分享';

  @override
  String get copyAsJson => '复制为 JSON';

  @override
  String get disconnect => '断开连接';

  @override
  String deleteConnectionTitle(String name) {
    return '删除“$name”？';
  }

  @override
  String importedCount(int count) {
    return '已导入 $count 个连接';
  }

  @override
  String importedCountFrom(int count, String source) {
    return '已从 $source 导入 $count 个连接';
  }

  @override
  String get welcomeTitle => '探索您的 MQTT Broker';

  @override
  String get welcomeMessage => '以实时树形结构查看每个主题，检查设备发送的内容并绘制图表，还可发布消息进行测试。';

  @override
  String get tabTopics => '主题';

  @override
  String get tabStream => '消息流';

  @override
  String get tabPublish => '发布';

  @override
  String get tabDashboard => '仪表板';

  @override
  String get clearAllData => '清除所有数据';

  @override
  String get compareTopics => '对比主题';

  @override
  String get quietTopics => '静默主题';

  @override
  String get payloadChecks => '载荷校验';

  @override
  String get autoResponders => '自动应答';

  @override
  String get mapView => '地图';

  @override
  String get snapshots => '快照';

  @override
  String get tableView => '表格视图';

  @override
  String get setUpDevices => '配置设备';

  @override
  String get payloadDecoders => '载荷解码器';

  @override
  String get editConnection => '编辑连接';

  @override
  String get tabTools => '工具';

  @override
  String get connect => '连接';

  @override
  String get pauseView => '暂停显示';

  @override
  String get resumeView => '继续显示';

  @override
  String get switchBroker => '切换 Broker';

  @override
  String get allConnections => '所有连接';

  @override
  String get subscriptions => '订阅';

  @override
  String get startRecording => '录制消息';

  @override
  String get stopRecording => '停止录制';

  @override
  String get alerts => '告警';

  @override
  String get statistics => '统计';

  @override
  String get sequences => '序列';

  @override
  String get exportMessages => '导出消息';

  @override
  String get toolsInvestigate => '排查';

  @override
  String get toolsRecord => '录制和回放';

  @override
  String get toolsWatch => '监视';

  @override
  String get toolsSimulate => '模拟';

  @override
  String get toolsConfigure => '配置';

  @override
  String get statisticsHint => '流量、最繁忙的主题、Broker 负载、连接日志';

  @override
  String get quietTopicsHint => '哪些设备停止了发送';

  @override
  String get compareTopicsHint => '在一张图表上显示多个数值';

  @override
  String get tableViewHint => '每个设备一行';

  @override
  String get snapshotsHint => '与保存的时刻相比有哪些变化';

  @override
  String get mapViewHint => '包含位置的主题';

  @override
  String get recordingHint => '将收到的所有内容保存到文件';

  @override
  String get recordingsHint => '打开、分享或回放已保存的流量';

  @override
  String get alertsHint => '数值越过阈值时通知我';

  @override
  String get payloadChecksHint => '查找格式错误或超出范围的载荷';

  @override
  String get sequencesHint => '依次发布多条消息';

  @override
  String get autoRespondersHint => '像设备一样回复消息';

  @override
  String get subscriptionsHint => '接收哪些主题';

  @override
  String get payloadDecodersHint => '将二进制载荷转换为数值';

  @override
  String get setUpDevicesHint =>
      '为 Home Assistant、Zigbee2MQTT 和 Tasmota 设置仪表板卡片';

  @override
  String get exportMessagesHint => '将消息流导出为 JSON 或 CSV';

  @override
  String get checkConnectionHint => '从 DNS 到发布逐步测试';

  @override
  String get demoTitle => '试用演示';

  @override
  String get demoHint => '应用内的模拟设备。无需网络，无需设置。';

  @override
  String get publicBrokers => '公共测试 Broker';

  @override
  String get publicBrokersHint => '与所有人共享，请勿用于私密数据。';

  @override
  String get more => '更多';

  @override
  String get nowShort => '刚刚';

  @override
  String unitSeconds(Object n) {
    return '$n 秒';
  }

  @override
  String unitMinutes(Object n) {
    return '$n 分钟';
  }

  @override
  String unitHours(Object n) {
    return '$n 小时';
  }

  @override
  String unitDays(Object n) {
    return '$n 天';
  }

  @override
  String topicCount(num count, Object shown) {
    return '$shown 个主题';
  }

  @override
  String messageCount(num count, Object shown) {
    return '$shown 条消息';
  }

  @override
  String sequenceRound(Object round) {
    return '，第 $round 轮';
  }

  @override
  String sequenceRoundOf(Object round, Object rounds) {
    return '，第 $round 轮，共 $rounds 轮';
  }

  @override
  String get emptyPlaceholder => '（空）';

  @override
  String get language => '语言';

  @override
  String get languageSystem => '跟随系统';

  @override
  String activeRules(num count) {
    return '$count 条启用的规则';
  }

  @override
  String checkCount(num count) {
    return '$count 项校验';
  }

  @override
  String sequenceCount(num count) {
    return '$count 个序列';
  }

  @override
  String activeCount(Object count) {
    return '$count 个启用';
  }

  @override
  String decoderCount(num count) {
    return '$count 个解码器';
  }

  @override
  String decoderNamed(Object name) {
    return '解码器：$name';
  }

  @override
  String get kindText => '文本';

  @override
  String get kindBinary => '二进制';

  @override
  String get wholeValue => '（值）';

  @override
  String get statLast => '最新';

  @override
  String get statMin => '最低';

  @override
  String get statMax => '最高';

  @override
  String get offShort => '已关闭';

  @override
  String get recordingState => '正在录制';

  @override
  String get repeatOnce => '一次';

  @override
  String get pageNameHint => '例如 车库';

  @override
  String get bytesLabel => '字节';

  @override
  String get fileLabel => '文件';

  @override
  String get reconnecting => '正在重新连接';

  @override
  String inTime(Object time) {
    return '$time后';
  }

  @override
  String get backgroundEndedTitle => '后台连接已结束';

  @override
  String get backgroundEndedByAndroid =>
      'Android 已将其结束：从 Android 15 起每天只允许 6 小时。在您打开 MqttEye 之前，不会收到任何消息，也不会触发告警。';

  @override
  String get backgroundNotStarted => 'Android 不允许后台连接。MqttEye 只有在打开时才会接收消息。';

  @override
  String backgroundReconnecting(Object name) {
    return '正在重新连接到 $name';
  }

  @override
  String backgroundConnectedOf(Object n, Object count) {
    return '已连接到 $count 个 Broker 中的 $n 个';
  }

  @override
  String get alertsOnlyWhileOpenIos => '只有在打开 MqttEye 时才会触发告警：iOS 会暂停后台应用。';

  @override
  String get alertsOnlyWhileOpen => '只有在打开 MqttEye 时才会触发告警。';

  @override
  String get stayConnectedAction => '保持连接';

  @override
  String get alertsNotificationsOff =>
      'MqttEye 的通知已关闭，因此告警只显示在应用内。请在系统设置中允许通知。';

  @override
  String get automationStoppedBySettings => '由于连接设置已更改，自动发布已停止。';

  @override
  String get brokerDoesNotAnswer => 'Broker 不再响应';

  @override
  String get checkUsedOwnClientId => '检查时使用了单独的 Client ID，因此不影响您的连接及其存储的消息。';

  @override
  String get checkUsedOwnClientIdRefused =>
      '为了不影响您的连接，检查使用了单独的 Client ID，但被 Broker 拒绝。有些 Broker 只接受已注册的 Client ID。这并不说明您自己的连接有问题。要使用它的 Client ID 进行检查，请先断开连接。';

  @override
  String get checkInconclusive => '未检查登录';

  @override
  String get checkInconclusiveDetail => '可以连接到 Broker。为了不影响您当前的连接，未检查登录。';

  @override
  String get passwordsAndKeysAreKept => '备份中没有密码或密钥；此设备上已有的保持不变。';

  @override
  String get passphraseTooShort => '请至少使用 10 个字符，例如几个单词。';

  @override
  String get importedRepliesAreOff => '该连接带有自动应答，会自行发布消息。它们已被关闭；请先检查再启用。';

  @override
  String connectionsUnreadable(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 个已保存的连接',
    );
    return '$_temp0无法读取。没有删除任何内容：数据会保留，以便新版本可能读取。如果有备份，请在设置中恢复。';
  }

  @override
  String copyOf(Object name) {
    return '$name（副本）';
  }

  @override
  String get qrContents =>
      '用 MqttEye 扫描（更多，然后扫描二维码）。其中包含地址、用户名和已保存的消息。密码和私钥不包含在内；在已保存消息中发现的密码也已去除。';

  @override
  String get exportContents =>
      '将 JSON 复制到剪贴板：地址、用户名、仪表板和已保存的消息。密码和密钥会被去除，包括在已保存消息中识别出的。请自行检查备注和文本。';

  @override
  String get backupContents =>
      '密码和密钥只有在使用口令加密后才会包含在内。恢复时需要该口令，且无法找回。其他内容（如地址、用户名和已保存的消息）在文件中始终可读。';

  @override
  String get discard => '丢弃';

  @override
  String get discardUnreadable => '要丢弃无法读取的连接吗？';

  @override
  String get discardUnreadableDetail => '它们将从此设备上永久删除。';

  @override
  String get connectionLostNoAlerts => '连接已断开';

  @override
  String connectionLostNoAlertsDetail(Object name) {
    return '在重新连接之前，$name 不会发出告警。';
  }

  @override
  String get alertHiddenContent => '有告警触发。请打开 MqttEye 查看。';

  @override
  String get checkingPassphrase => '正在验证口令…';

  @override
  String pausedAtStillReceiving(Object time) {
    return '已于 $time 暂停。仍在接收消息。';
  }

  @override
  String get retainedDeleteRequested => '是，且为空：已请求 Broker 删除存储的消息';

  @override
  String get yourTextWasReplaced => '您之前输入的内容已被替换。';

  @override
  String get connectingWorksPublishingNotTried => '连接正常。未尝试发布。如有警告，列在下方。';

  @override
  String get hostNameNotFound => '找不到该主机名。请检查拼写和网络。';

  @override
  String get nothingAnswersOnThisPort => '连接被拒绝：此端口没有服务响应。';

  @override
  String get brokerClosedTheConnection => 'Broker 关闭了连接。';

  @override
  String get brokerCannotBeReached => '无法从当前网络访问该 Broker。';

  @override
  String get portMayExpectTls => '此端口可能要求加密连接：请尝试使用 TLS 的 MQTT。';

  @override
  String get receivedAt => '接收时间';

  @override
  String get repliesPausedAfterBreak =>
      '已暂停自动回复：与此生产环境 Broker 的连接曾中断。请在自动应答中重新允许。';

  @override
  String get backgroundEndedNote => '应用在后台时，Android 结束了后台连接。此后的消息和告警可能缺失。';

  @override
  String importedPlaceholders(Object mark) {
    return '部分消息中的密码或代码已被 $mark 取代。发送前请先填写。';
  }

  @override
  String passwordsNotStored(num count) {
    return '$count 个连接的密码或密钥无法保存，关闭应用后将丢失。';
  }

  @override
  String get resetSecureStorage => '重置安全存储';

  @override
  String get resetSecureStorageDetail =>
      '设备已无法读写保存密码和密钥的存储，例如在更改锁屏方式之后。重置会删除其中的内容。应用仍掌握的密码会重新保存，其余的请在各连接中重新输入。';

  @override
  String get reset => '重置';

  @override
  String get secureStorageStillFails => '安全存储仍然无法使用。';

  @override
  String get brokerDoesNotAnswerLogin =>
      'Broker 接受了连接，但没有响应登录。它可能过载，或者并非 MQTT Broker。';

  @override
  String get sendPlaceholderTitle => '在缺少密码的情况下发送？';

  @override
  String sendPlaceholderDetail(Object mark) {
    return '消息包含 $mark，它代表分享时省略的密码或代码。消息将按此原样发送。';
  }

  @override
  String get publishAnyway => '仍然发送';

  @override
  String get sameValuesOtherFormat => '值相同，仅书写方式不同。';

  @override
  String get deleteRetainedLocalToo => '此设备上该主题的历史记录也会被删除。';

  @override
  String get messageTooLarge => 'MQTT 无法传输这么大的消息。';

  @override
  String get compactRows => '紧凑显示';

  @override
  String get compactRowsHint => '每个主题和消息只占一行，屏幕上能显示更多';

  @override
  String get formatShort => '格式化';

  @override
  String get placeholderShort => '占位符';

  @override
  String get repeatMenu => '重复发送…';

  @override
  String get repeatTitle => '重复发送此消息';

  @override
  String get repeatExplained => '会一直重复发送，直到您停止。之后的修改不会生效。';

  @override
  String get savedMessagesEmpty => '保存消息后，以后轻点一下即可再次发送。';

  @override
  String get toolsNow => '当前';

  @override
  String get toolsFindProblem => '排查问题';

  @override
  String get toolsLookAtData => '查看数据';

  @override
  String get toolsWatchRecord => '监视与录制';

  @override
  String get toolsAutomate => '自动发送';

  @override
  String get exportEmpty => '消息流为空';

  @override
  String get payloadEncoding => '载荷格式';

  @override
  String get terms => '十一个词了解 MQTT';

  @override
  String get termsHint => '初次接触 MQTT？了解本应用中各个词的含义。';

  @override
  String get termsLink => '这些词是什么意思？';

  @override
  String get termBroker => '处于中间的服务器。设备把消息发给它，它再转发给所有订阅者。';

  @override
  String get termTopic =>
      '消息的地址，各层级以 / 分隔，例如 hall/pump/pressure。主题无需事先创建，直接发布即可。';

  @override
  String get termSubscriptionTitle => '订阅与通配符';

  @override
  String get termSubscription =>
      '告诉 Broker 您需要哪些主题。+ 代表一个层级，# 代表其下所有层级：hall/+/pressure、hall/#';

  @override
  String get termPayload => '消息的内容，通常是数字、文字或 JSON。MQTT 本身不解读其中的内容。';

  @override
  String get termQos =>
      '消息在客户端与 Broker 之间交接时的可靠程度。0：只发送一次，从不确认。1：会确认，可能重复送达。2：会确认，只送达一次。无论哪一级，都不表示设备已收到或执行了消息。';

  @override
  String get termRetainedTitle => '保留消息（Retain）';

  @override
  String get termRetained =>
      'Broker 会保存每个主题最后一条保留消息，并发给之后的订阅者，因此内容可能较旧。发布一条空的保留消息即可删除它。';

  @override
  String get termClientId =>
      '连接在 Broker 上的名称。如果两个连接使用同一个 Client ID，Broker 会关闭较早的那个。';

  @override
  String get termSessionTitle => '会话与全新开始';

  @override
  String get termSession =>
      '关闭“全新开始”（清除会话）后，Broker 可以在您离线时记住您的订阅，并为您保存 QoS 1 和 2 的消息。';

  @override
  String get termKeepAlive =>
      '空闲的连接多久报告一次自己仍然在线。如果 Broker 在 1.5 倍的时间内没有收到任何内容，就会断开连接。';

  @override
  String get termWill =>
      '事先交给 Broker 的消息。当连接异常中断时，Broker 会将其发布；许多设备用这种方式报告“离线”。';

  @override
  String get termSys => '部分 Broker 在这些主题中发布自身的统计数据。并非所有 Broker 都有，也有不少会将其隐藏。';

  @override
  String get theDeviceKeyIsNotValid => '设备密钥不是有效的 Base64';

  @override
  String get version => '版本';

  @override
  String get uptime => '运行时间';

  @override
  String get clientsConnected => '已连接的客户端';

  @override
  String get clientsTotal => '客户端总数';

  @override
  String get retainedMessages => '保留消息';

  @override
  String get messagesIn => '接收消息速率';

  @override
  String get messagesOut => '发送消息速率';

  @override
  String get dataIn => '接收流量';

  @override
  String get dataOut => '发送流量';

  @override
  String get messagesReceived => '已接收消息';

  @override
  String get messagesSent => '已发送消息';

  @override
  String get heap => '堆内存';

  @override
  String get thisIsNotPemTextIt => '这不是 PEM 文本。它应以 -----BEGIN 开头。';

  @override
  String get thisIsAPrivateKeyNot => '这是私钥，不是证书。';

  @override
  String get thisIsACertificateNotA => '这是证书，不是私钥。';

  @override
  String get theEndIsMissing => '缺少结尾部分。';

  @override
  String get thisKeyDoesNotBelongTo => '此私钥与客户端证书不匹配。';

  @override
  String get theKeyIsEncryptedEnterIts => '私钥已加密，请在下方输入其密码。';

  @override
  String get theKeyCouldNotBeRead => '无法读取私钥。内容是否完整？是否需要密码？';

  @override
  String get theCertificateCouldNotBeRead => '无法读取证书。内容是否完整？';

  @override
  String get noCertificateOrPrivateKeyFound => '文件中没有找到证书或私钥';

  @override
  String get unrecognisedCertificateFormat => '无法识别的证书格式';

  @override
  String get zigbeeDevice => 'Zigbee 设备';

  @override
  String ago(Object s) {
    return '$s前';
  }

  @override
  String couldNotReadLoadItAgain(Object name, Object what) {
    return '$name：无法读取$what，请在编辑页面重新加载。';
  }

  @override
  String get aCertificate => '证书';

  @override
  String mqttIsNotSupportedUsing(Object name) {
    return '$name：不支持 MQTT 3.1，改用 3.1.1。';
  }

  @override
  String get caCertificate => 'CA 证书';

  @override
  String get clientCertificate => '客户端证书';

  @override
  String get clientKey => '客户端私钥';

  @override
  String theIsAFileOnAnother(Object name, Object label, Object v) {
    return '$name：$label是另一台电脑上的文件（$v），请在编辑页面重新加载。';
  }

  @override
  String sAgo(Object inSeconds) {
    return '$inSeconds 秒前';
  }

  @override
  String mAgo(Object inMinutes) {
    return '$inMinutes 分钟前';
  }

  @override
  String hAgo(Object inHours) {
    return '$inHours 小时前';
  }

  @override
  String dAgo(Object inDays) {
    return '$inDays 天前';
  }

  @override
  String get auto => '自动';

  @override
  String get text => '文本';

  @override
  String moreBytes(Object count) {
    return '… 另有 $count 字节';
  }

  @override
  String get notAValidProtobufMessage => '（不是有效的 Protobuf 消息）';

  @override
  String get notValidCbor => '（不是有效的 CBOR）';

  @override
  String get notValidMessagepack => '（不是有效的 MessagePack）';

  @override
  String image(Object f, Object count) {
    return '[$f 图片 · $count]';
  }

  @override
  String invalidJson(Object e) {
    return 'JSON 无效：$e';
  }

  @override
  String get invalidHexString => '十六进制字符串无效';

  @override
  String get invalidBase64String => 'Base64 字符串无效';

  @override
  String expected(Object r) {
    return '格式应为 $r';
  }

  @override
  String metricMustBeANumberBool(Object name) {
    return '指标“$name”必须是数字、布尔值或字符串';
  }

  @override
  String get seqMustBeANumber => '\"seq\" 必须是数字';

  @override
  String placeholders(Object value) {
    return '占位符：$value';
  }

  @override
  String get boolean => '布尔值';

  @override
  String invalidSparkplugPayload(Object e) {
    return 'Sparkplug 载荷无效：$e';
  }

  @override
  String get topicFilterCannotBeEmpty => '主题过滤器不能为空';

  @override
  String get topicFilterCannotContainNul => '主题过滤器不能包含 NUL';

  @override
  String get mustOccupyAnEntireLevel => '“#”必须独占一个层级';

  @override
  String get mustBeTheLastLevel => '“#”必须是最后一个层级';

  @override
  String get mustOccupyAnEntireLevel2 => '“+”必须独占一个层级';

  @override
  String get topicCannotBeEmpty => '主题不能为空';

  @override
  String get wildcardsAreNotAllowedWhenPublishing => '发布时不能使用通配符';

  @override
  String get topicCannotContainNul => '主题不能包含 NUL';

  @override
  String get name => '名称';

  @override
  String get recentlyUpdated => '最近更新';

  @override
  String get mostMessages => '消息最多';

  @override
  String get anyMessage => '任意消息';

  @override
  String get valueChanged => '值发生变化';

  @override
  String get equals => '等于';

  @override
  String get doesNotEqual => '不等于';

  @override
  String get contains => '包含';

  @override
  String get greaterThan => '大于';

  @override
  String get lessThan => '小于';

  @override
  String get noMessageFor => '多久没有消息';

  @override
  String anyMessageOn(Object subject) {
    return '$subject 上的任意消息';
  }

  @override
  String changed(Object subject) {
    return '$subject 发生变化';
  }

  @override
  String contains2(Object subject, Object value) {
    return '$subject 包含“$value”';
  }

  @override
  String noMessageForMin(Object topicFilter, Object value) {
    return '$topicFilter：$value 分钟没有消息';
  }

  @override
  String get genericMqtt => '通用 MQTT';

  @override
  String get anyBrokerOverTcpTlsOr => '任何使用 TCP、TLS 或 WebSocket 的 Broker';

  @override
  String get mutualTlsWithADeviceCertificate => '使用设备证书的双向 TLS';

  @override
  String get hostYourAccountEndpointEG =>
      '主机：您账户的终端节点，例如 abc123-ats.iot.eu-west-1.amazonaws.com（AWS IoT 控制台 → 设置）。\n加载创建事物（thing）时下载的设备证书和私钥。Amazon Root CA 1 默认受信任。\n标准端口是 8883；端口 443 通过 ALPN \"x-amzn-mqtt-ca\"（已设置）可穿过防火墙。\nClient ID 必须得到该事物的 IoT 策略允许，通常就是事物名称。AWS 不接受对 \"#\" 的订阅。';

  @override
  String get deviceIdSasTokenGeneratedFrom => '设备 ID + 由设备密钥生成的 SAS 令牌';

  @override
  String get hostYourHubAzureDevicesNet =>
      '主机：<您的 hub>.azure-devices.net。Client ID：设备 ID。\n粘贴设备的主密钥（IoT Hub → 设备 → 您的设备）。每次连接时都会生成新的 SAS 令牌。\n设备到云的消息发布到 devices/<设备 ID>/messages/events/。云到设备的消息、孪生响应和直接方法通过预填的订阅接收。IoT Hub 不允许 \"#\"。';

  @override
  String get tlsWithUsernamePassword => '使用用户名和密码的 TLS';

  @override
  String get hostTheClusterUrlFromThe =>
      '主机：HiveMQ Cloud 控制台中的集群 URL，例如 abc123.s1.eu.hivemq.cloud。在 Access Management 中创建凭据。';

  @override
  String get hostTheDeploymentAddressFromThe =>
      '主机：EMQX Cloud 控制台中的部署地址。在 Access Control（访问控制）中添加认证凭据。Serverless 部署只接受 TLS（8883）或安全 WebSocket（8084）。';

  @override
  String get mosquittoAddOnOnYourLocal => '局域网中的 Mosquitto 加载项';

  @override
  String get hostYourHomeAssistantAddressE =>
      '主机：您的 Home Assistant 地址，例如 homeassistant.local 或其 IP。使用 Home Assistant 用户（或加载项中设置的登录）作为用户名和密码。';

  @override
  String get localMosquitto => '本地 Mosquitto';

  @override
  String get plainTcpOnYourLan => '局域网内的普通 TCP';

  @override
  String get mosquittoOnlyAllowsAnonymousClientsWhen =>
      'Mosquitto 2 只有在配置了 \"allow_anonymous true\" 时才允许匿名客户端；否则请设置用户名和密码。';

  @override
  String get secureWebsocket => '安全 WebSocket';

  @override
  String get usernamePassword => '用户名和密码';

  @override
  String get azureIotHubSasToken => 'Azure IoT Hub SAS 令牌';

  @override
  String get sendRetainedOnSubscribe => '订阅时发送保留消息';

  @override
  String get sendRetainedOnlyIfNewSubscription => '仅在新订阅时发送保留消息';

  @override
  String get neverSendRetained => '从不发送保留消息';

  @override
  String get simulatedOnThisDevice => '在本机上模拟';

  @override
  String get connection => '连接';

  @override
  String get demoWorkspace => '演示工作区';

  @override
  String get livingRoom => '客厅';

  @override
  String get lamp => '灯';

  @override
  String get pumpPressure => '水泵压力';

  @override
  String get hivemqPublicBroker => 'HiveMQ 公共 Broker';

  @override
  String get eclipseMosquittoTest => 'Eclipse Mosquitto 测试';

  @override
  String get emqxPublicBroker => 'EMQX 公共 Broker';

  @override
  String get binaryStruct => '二进制结构';

  @override
  String get fixedLayoutOfIntegersFloatsSensors => '整数/浮点数的固定布局（传感器、LoRaWAN）';

  @override
  String get delimitedText => '分隔文本';

  @override
  String get eG2345OkSplit => '例如将 23.5,45,OK 拆分为命名字段';

  @override
  String get regularExpression => '正则表达式';

  @override
  String get namedGroupsBecomeFields => '命名分组成为字段';

  @override
  String get keyValue => '键 = 值';

  @override
  String get eGTemp21Hum40 => '例如 temp=21.5;hum=40';

  @override
  String get rawPayloadBytes => '原始载荷字节';

  @override
  String get payloadIsHexText => '载荷是十六进制文本';

  @override
  String get payloadIsBase64Text => '载荷是 Base64 文本';

  @override
  String get base64InAJsonField => 'JSON 字段中的 Base64';

  @override
  String get hexInAJsonField => 'JSON 字段中的十六进制';

  @override
  String onLabel(Object label, Object topicFilter) {
    return '$topicFilter 上的$label';
  }

  @override
  String get invalidHex => '十六进制无效';

  @override
  String get value => '值';

  @override
  String get latestValueWithTrend => '最新值及趋势';

  @override
  String get gauge => '仪表';

  @override
  String get dialBetweenMinAndMax => '最小值与最大值之间的表盘';

  @override
  String get switchLabel => '开关';

  @override
  String get onOffStateWithASwitch => '带开关的开/关状态';

  @override
  String get button => '按钮';

  @override
  String get publishesAFixedPayload => '发布固定载荷';

  @override
  String get slider => '滑块';

  @override
  String get publishesANumber => '发布一个数字';

  @override
  String get textInput => '文本输入';

  @override
  String get typeAndSendAPayload => '输入并发送载荷';

  @override
  String get chart => '图表';

  @override
  String get historyOfANumericValue => '数值的历史记录';

  @override
  String get image2 => '图片';

  @override
  String get latestPictureEGACamera => '最新图片，例如摄像头快照';

  @override
  String get any => '任意';

  @override
  String get number => '数字';

  @override
  String get object => '对象';

  @override
  String get list => '列表';

  @override
  String sizeIsOver(Object size, Object maxBytes) {
    return '大小 $size 超过 $maxBytes';
  }

  @override
  String get notValidJson => '不是有效的 JSON';

  @override
  String missing(Object path) {
    return '$path：缺失';
  }

  @override
  String expectedGot(Object path, Object toLowerCase, Object toLowerCase2) {
    return '$path：应为$toLowerCase，实际为$toLowerCase2';
  }

  @override
  String isBelow(Object path, Object v, Object min) {
    return '$path：$v 低于 $min';
  }

  @override
  String isAbove(Object path, Object v, Object max) {
    return '$path：$v 高于 $max';
  }

  @override
  String isNotOneOf(Object path, Object v, Object join) {
    return '$path：“$v”不在允许值 $join 之中';
  }

  @override
  String get newSequence => '新建序列';

  @override
  String get responseTopic => '响应主题';

  @override
  String get view => '查看';

  @override
  String get alertsFromYourMqttRules => '来自您的 MQTT 规则的告警';

  @override
  String get unlockMqtteye => '解锁 MqttEye';

  @override
  String get setUpAFingerprintFaceUnlock => '请先在此手机上设置指纹、面部解锁或屏幕锁。';

  @override
  String get turnOnAppLock => '开启应用锁';

  @override
  String get notVerifiedAppLockStaysOff => '未通过验证，应用锁保持关闭。';

  @override
  String dashboard(Object host) {
    return '仪表板 · $host';
  }

  @override
  String get notAnMqtteyeBackup => '不是 MqttEye 备份';

  @override
  String get backupFromANewerVersionOf => '备份来自更新版本的 MqttEye';

  @override
  String get wrongPassphrase => '口令错误';

  @override
  String get theEncryptedPartOfTheBackup => '备份的加密部分已损坏';

  @override
  String get productionConnectionConfirmFirstNothingWas =>
      '生产环境连接：需先确认。未发送任何内容。';

  @override
  String reconnectingConnectingToAsMqtt(
    Object uri,
    Object clientId,
    Object label,
    String isReconnect,
  ) {
    String _temp0 = intl.Intl.selectLogic(isReconnect, {
      'yes': '重新',
      'other': '',
    });
    return '正在以“$clientId”$_temp0连接到 $uri（MQTT $label）';
  }

  @override
  String skippedAPacketThatIsNot(Object error) {
    return '跳过了一个无效的数据包：$error';
  }

  @override
  String get connected => '已连接';

  @override
  String repeatingStoppedAfterMessageMessagesThe(Object topic, num sent) {
    return '重复发布 $topic 已在 $sent 条消息后停止：连接已断开。不会自动重新开始。';
  }

  @override
  String reconnectingInS(Object delay) {
    return '$delay 秒后重新连接';
  }

  @override
  String get disconnected => '已断开连接';

  @override
  String checkFailed(Object displayName) {
    return '校验未通过：$displayName';
  }

  @override
  String autoResponderPausedMoreThanReplies(
    Object displayName,
    Object responderBurstLimit,
  ) {
    return '自动应答“$displayName”已暂停：每秒回复超过 $responderBurstLimit 次（是否形成回复循环？）';
  }

  @override
  String autoResponderNoValidReplyTopic(Object displayName, Object topic) {
    return '自动应答“$displayName”：$topic 没有有效的回复主题';
  }

  @override
  String autoResponderReplyFailed(Object e) {
    return '自动应答回复失败：$e';
  }

  @override
  String get aResponseTopicIsRequired => '需要响应主题';

  @override
  String get theResponseTopicMustNotContain => '响应主题不能包含通配符';

  @override
  String theBrokerRefusedASubscriptionTo(Object responseTopic) {
    return 'Broker 拒绝了对 $responseTopic 的订阅';
  }

  @override
  String recordingStoppedTheDeviceCouldNot(Object writeError, num messages) {
    return '录制已停止：设备无法继续存储（$writeError）。已保存 $messages 条消息。';
  }

  @override
  String get writeError => '写入错误';

  @override
  String recordingTo(Object name) {
    return '正在录制到 $name';
  }

  @override
  String recordingStoppedMessageMessagesIn(num messages, Object name) {
    return '录制已停止：$name 中有 $messages 条消息';
  }

  @override
  String recordingStoppedAtItsSizeLimit(num messages) {
    return '录制已达到大小上限并停止。已保存 $messages 条消息。';
  }

  @override
  String loadedMessageMessagesFrom(num n, Object last) {
    return '已从 $last 加载 $n 条消息';
  }

  @override
  String alert(Object displayName, Object value) {
    return '告警：$displayName（$value）';
  }

  @override
  String get nothingReceivedSinceConnecting => '连接后未收到任何消息';

  @override
  String silentSince(Object last) {
    return '自 $last 起无消息';
  }

  @override
  String get notConnected => '未连接';

  @override
  String brokerRefusedTheMessageTo(Object topic, Object reason) {
    return 'Broker 拒绝了发往 $topic 的消息：$reason';
  }

  @override
  String repeatingStoppedTheBrokerRefusedThe(Object topic) {
    return '重复发布 $topic 已停止：Broker 拒绝了消息。';
  }

  @override
  String publishedMessagePublishedMessagesHadNo(num count) {
    return '连接断开时，有 $count 条已发布的消息尚未得到 Broker 答复';
  }

  @override
  String repeatingStopped(Object topic, Object e) {
    return '重复发布 $topic 已停止：$e';
  }

  @override
  String repeatingEveryMs(Object topic, Object every) {
    return '每 $every 毫秒重复发布 $topic';
  }

  @override
  String repeatingStoppedAfterMessageMessages(num sent) {
    return '重复发布已在 $sent 条消息后停止';
  }

  @override
  String repeatingSent(Object topic, Object sent) {
    return '正在重复发布 $topic · 已发送 $sent';
  }

  @override
  String sequence(Object name) {
    return '序列“$name”';
  }

  @override
  String autoRespondersOnSent(Object b) {
    return '自动应答已开启 · 已发送 $b';
  }

  @override
  String clearedRetainedMessageOn(Object topic) {
    return '已清除 $topic 的保留消息';
  }

  @override
  String restoredTopicValueTopicValuesFrom(num n) {
    return '已恢复上次会话的 $n 个主题值';
  }

  @override
  String subscribingToQos(Object filter, Object qos) {
    return '正在订阅 $filter（QoS $qos）';
  }

  @override
  String subscribeToFailed(Object filter, Object e) {
    return '订阅 $filter 失败：$e';
  }

  @override
  String subscribedTo(Object filter) {
    return '已订阅 $filter';
  }

  @override
  String brokerRejectedSubscription(Object filter) {
    return 'Broker 拒绝了订阅 $filter';
  }

  @override
  String unsubscribedFrom(Object filter) {
    return '已取消订阅 $filter';
  }

  @override
  String unsubscribeFromFailed(Object filter, Object e) {
    return '取消订阅 $filter 失败：$e';
  }

  @override
  String sequenceStarted(Object name) {
    return '序列“$name”已开始';
  }

  @override
  String sequenceStopped(Object name) {
    return '序列“$name”已停止';
  }

  @override
  String sequenceFinished(Object name) {
    return '序列“$name”已完成';
  }

  @override
  String sequenceStopped2(Object name, Object sequenceError) {
    return '序列“$name”已停止：$sequenceError';
  }

  @override
  String get dashboard2 => '仪表板';

  @override
  String get page => '页面';

  @override
  String get thisTileHasNoCommandTopic => '此卡片没有命令主题';

  @override
  String get dnsLookup => 'DNS 查询';

  @override
  String get tcpConnection => 'TCP 连接';

  @override
  String get tlsHandshake => 'TLS 握手';

  @override
  String get websocketUpgrade => 'WebSocket 升级';

  @override
  String get mqttConnect => 'MQTT 连接';

  @override
  String get publishSubscribeRoundTrip => '发布/订阅往返';

  @override
  String notUsedPlain(Object label) {
    return '未使用（普通 $label）';
  }

  @override
  String notUsed(Object label) {
    return '未使用（$label）';
  }

  @override
  String notRunTheConnectionIsMarked(String readOnly) {
    String _temp0 = intl.Intl.selectLogic(readOnly, {
      'readOnly': '只读',
      'other': '生产环境',
    });
    return '未执行：此连接标记为$_temp0，而此步骤会发布一条测试消息';
  }

  @override
  String get skipped => '已跳过';

  @override
  String get noHostConfigured => '未配置主机';

  @override
  String isAnIpAddressNoLookup(Object host) {
    return '$host 是 IP 地址，无需查询';
  }

  @override
  String connectedTo(Object address, Object port) {
    return '已连接到 $address:$port';
  }

  @override
  String handshakeFailed(Object e) {
    return '握手失败：$e';
  }

  @override
  String get theCertificateIsNotTrustedBut =>
      '证书不受信任，但“接受任何证书”已开启。为确保连接安全，请改为加载 CA 证书。';

  @override
  String theServerCertificateExpiresInDay(num days) {
    return '服务器证书将在 $days 天后过期。';
  }

  @override
  String subject(Object subject) {
    return '主体：$subject';
  }

  @override
  String issuer(Object issuer) {
    return '颁发者：$issuer';
  }

  @override
  String certificateValidity(
    Object startValidity,
    Object endValidity,
    num days,
    String expired,
  ) {
    String _temp0 = intl.Intl.selectLogic(expired, {
      'yes': '（已过期）',
      'other': '（剩余 $days 天）',
    });
    return '有效期 $startValidity → $endValidity$_temp0';
  }

  @override
  String upgradedProtocol(Object url, Object protocol) {
    return '已升级 $url（协议：$protocol）';
  }

  @override
  String theServerDidNotAcceptA(Object path) {
    return '服务器在 $path 未接受 WebSocket 升级。请检查 WebSocket 路径（通常为 /mqtt 或 /），并确认该端口提供的是 WebSocket 而不是普通 MQTT。';
  }

  @override
  String connackAcceptedMqtt(Object label) {
    return 'CONNACK 已接受（MQTT $label）';
  }

  @override
  String subscriptionToWasNotAcknowledged(Object topic) {
    return '对 $topic 的订阅未得到确认';
  }

  @override
  String get theBrokerMayRestrictTopicsWith =>
      'Broker 可能通过 ACL 限制主题（常见于 AWS IoT、Azure IoT Hub 和托管 Broker）。连接正常；请检查您的凭据可以使用哪些主题。';

  @override
  String echoReceivedInMs(Object elapsedMilliseconds) {
    return '$elapsedMilliseconds 毫秒后收到回显';
  }

  @override
  String get publishedButNoEchoWithinS => '已发布，但 5 秒内没有收到回显';

  @override
  String publishingMayBeDeniedByThe(Object topic) {
    return 'Broker 的 ACL 可能禁止向 $topic 发布。';
  }

  @override
  String mqtteyeConnectionCheck(Object dateTime) {
    return 'MqttEye 连接检查 · $dateTime';
  }

  @override
  String get enterTheBrokerHostNameOr => '请输入 Broker 的主机名或 IP 地址。';

  @override
  String get theHostNameCouldNotBe =>
      '无法解析主机名。请检查拼写和网络连接，以及该 Broker 是否只能在局域网或 VPN 中访问。';

  @override
  String theHostIsReachableButNothing(Object port) {
    return '主机可达，但端口 $port 没有接受连接。请检查端口（常见：1883 TCP、8883 TLS、8080/8083 WS、8084/443 WSS），以及 Broker 是否在运行。';
  }

  @override
  String get noResponseCheckInTheIos =>
      '没有响应。请在 iOS 设置中确认 MqttEye 可以使用本地网络（隐私与安全性 → 本地网络），并确认手机与 Broker 在同一 Wi-Fi 下。';

  @override
  String noResponseAFirewallVpnOr(Object port) {
    return '没有响应。防火墙、VPN 或移动网络可能阻止了端口 $port，或者主机已停机。请尝试其他网络，或使用端口 443 的安全 WebSocket。';
  }

  @override
  String get theCertificateWasIssuedForA =>
      '证书是为另一个主机名颁发的。请使用证书中的名称（见“主体”）连接，而不是 IP 地址。';

  @override
  String get theServerCertificateHasExpiredRenew => '服务器证书已过期。请在 Broker 上更新证书。';

  @override
  String get theServerCertificateIsNotTrusted =>
      '服务器证书不受信任。请加载签发它的 CA 证书（连接设置中的“证书”），或在测试时开启“接受任何证书”。';

  @override
  String get theServerIsNotSpeakingTls =>
      '服务器在此端口不使用 TLS。请使用普通 TCP（通常是端口 1883）或 Broker 的 TLS 端口（通常是 8883）。';

  @override
  String get theTlsHandshakeWasRejectedIf =>
      'TLS 握手被拒绝。如果 Broker 要求客户端证书（双向 TLS），请加载证书及其私钥。';

  @override
  String get theBrokerRejectedTheCredentialsCheck =>
      'Broker 拒绝了凭据。请检查用户名和密码（云 Broker 则检查 SAS 密钥或客户端证书）。';

  @override
  String get theBrokerRejectedTheClientId =>
      'Broker 拒绝了 Client ID。有些 Broker 要求特定的 ID（例如设备或事物名称）或限制其长度。';

  @override
  String theBrokerDoesNotSupportMqtt(Object label) {
    return 'Broker 不支持 MQTT $label。请在连接设置中尝试另一个 MQTT 版本。';
  }

  @override
  String get theBrokerClosedTheConnectionCommon =>
      'Broker 关闭了连接。常见原因：缺少必需的客户端证书、Client ID 已被使用，或 Broker 不接受该协议版本。';

  @override
  String get seeTheErrorDetailsAbove => '请查看上面的错误详情。';

  @override
  String get backgroundConnection => '后台连接';

  @override
  String get shownWhileMqtteyeKeepsBrokerConnections =>
      'MqttEye 在后台保持 Broker 连接时显示。';

  @override
  String connectedTo2(Object name) {
    return '已连接到 $name';
  }

  @override
  String connectedToBrokers(Object count) {
    return '已连接到 $count 个 Broker';
  }

  @override
  String get mqtteyeIsWatching => 'MqttEye 正在监视';

  @override
  String get thisConnectionIsReadOnlyNothing => '此连接为只读。未发送任何内容。';

  @override
  String invalidTlsCertificateOrKey(Object e) {
    return 'TLS 证书或密钥无效：$e';
  }

  @override
  String get connectionLost => '连接已断开';

  @override
  String get connectionTimedOut => '连接超时';

  @override
  String networkError(Object e) {
    return '网络错误：$e';
  }

  @override
  String get theCertificateOfTheBrokerIs =>
      '本机不信任此 Broker 的证书。“诊断”会显示该证书以及解决方法。';

  @override
  String get thisPortDoesNotUseTls => '此端口不使用 TLS。请检查端口和传输方式。';

  @override
  String get theSecureConnectionCouldNotBe => '无法建立安全连接（TLS 握手失败）。“诊断”会显示详情。';

  @override
  String tlsError(Object e) {
    return 'TLS 错误：$e';
  }

  @override
  String websocketError(Object e) {
    return 'WebSocket 错误：$e';
  }

  @override
  String get moreArrivesThanThisDeviceCan => '到达的消息超出本机的处理能力。请减少订阅的主题。';

  @override
  String get connectionRefused => '连接被拒绝';

  @override
  String get brokerRefusedConnectionUnacceptableProtocolVersion =>
      'Broker 拒绝连接：不接受该协议版本';

  @override
  String get brokerRefusedConnectionClientIdentifierRejected =>
      'Broker 拒绝连接：Client ID 被拒绝';

  @override
  String get brokerRefusedConnectionServerUnavailable => 'Broker 拒绝连接：服务器不可用';

  @override
  String get brokerRefusedConnectionBadUsernameOr => 'Broker 拒绝连接：用户名或密码错误';

  @override
  String get brokerRefusedConnectionNotAuthorized => 'Broker 拒绝连接：未授权';

  @override
  String brokerRefusedConnection(Object name) {
    return 'Broker 拒绝连接（$name）';
  }

  @override
  String get anotherClientConnectedWithTheSame => '另一个客户端使用相同的 Client ID 连接';

  @override
  String brokerDisconnected(Object name) {
    return 'Broker 断开了连接：$name';
  }

  @override
  String brokerRefusedConnection2(Object reason) {
    return 'Broker 拒绝连接：$reason';
  }

  @override
  String get savedMessages => '已保存的消息';

  @override
  String get unrecognizedProfileFormat => '无法识别的配置格式';

  @override
  String get imported => '已导入';

  @override
  String get notAnMqtteyeRecording => '不是 MqttEye 录制文件';

  @override
  String get emptyRecording => '录制文件为空';

  @override
  String get replayingARecording => '正在回放录制';

  @override
  String get targetDisconnected => '目标已断开连接';

  @override
  String replayStoppedAfterOfMessages(Object sent, Object total, Object error) {
    return '回放在 $sent/$total 条消息后停止：$error';
  }

  @override
  String rules(Object count) {
    return '规则（$count）';
  }

  @override
  String history(Object count) {
    return '历史（$count）';
  }

  @override
  String get newRule => '新建规则';

  @override
  String get noAlertRules => '没有告警规则';

  @override
  String get getNotifiedWhenAValueCrosses => '当数值越过阈值、传感器停止上报，或某个主题收到任意消息时通知您。';

  @override
  String alert2(Object displayName) {
    return '告警 $displayName';
  }

  @override
  String get oncePerSilence => '每次静默提醒一次';

  @override
  String atMostEvery(Object cooldownSeconds) {
    return '最多每 $cooldownSeconds 一次';
  }

  @override
  String get inAppOnly => ' · 仅应用内';

  @override
  String get nothingHasFiredYet => '尚未触发任何告警';

  @override
  String get clearHistory => '清除历史';

  @override
  String get newAlertRule => '新建告警规则';

  @override
  String get editAlertRule => '编辑告警规则';

  @override
  String get topicOrFilter => '主题或过滤器';

  @override
  String get jsonFieldOptional => 'JSON 字段（可选）';

  @override
  String get eGTemperatureOrStatusOnline => '例如 temperature 或 status.online';

  @override
  String get whenLabel => '条件';

  @override
  String get minutes => '分钟';

  @override
  String get requiredLabel => '必填';

  @override
  String get above => '须大于 0';

  @override
  String get nameOptional => '名称（可选）';

  @override
  String get freezerTooWarm => '冷冻柜温度过高';

  @override
  String get reportsEachSilenceOnceOnlyTime =>
      '每次静默只报告一次。只计算本应用处于连接状态的时间。使用通配符时，监视自连接以来出现过的主题。';

  @override
  String get cooldownSeconds => '冷却时间（秒）';

  @override
  String get minimumTimeBetweenAlertsForThe => '同一主题两次告警之间的最短时间';

  @override
  String get wholeNumber => '请输入整数';

  @override
  String get systemNotification => '系统通知';

  @override
  String get whenTheAppIsInThe => '当应用在后台时';

  @override
  String get ignoreRetainedMessages => '忽略保留消息';

  @override
  String get skipOldStateReplayedWhenSubscribing => '跳过订阅时重放的旧状态';

  @override
  String get save => '保存';

  @override
  String get passphrase => '口令';

  @override
  String get repeatPassphrase => '重复口令';

  @override
  String get withoutPasswords => '不含密码';

  @override
  String get skipPasswords => '跳过密码';

  @override
  String get enterAPassphrase => '请输入口令';

  @override
  String get thePassphrasesDiffer => '两次输入的口令不一致';

  @override
  String get backUpEverything => '备份全部内容';

  @override
  String get passwordsAndKeysAreIncludedOnly =>
      '密码和密钥只有在使用口令加密后才会包含在内。恢复时需要此口令，且口令无法找回。';

  @override
  String get creatingBackup => '正在创建备份…';

  @override
  String get mqtteyeBackup => 'MqttEye 备份';

  @override
  String backupFailed(Object e) {
    return '备份失败：$e';
  }

  @override
  String get backupPassphrase => '备份口令';

  @override
  String get enterThePassphraseUsedForThis => '请输入创建此备份时使用的口令，以恢复密码和密钥。';

  @override
  String get restoreBackup => '恢复备份？';

  @override
  String connectionConnectionsFrom(num count, String toLocal) {
    String _temp0 = intl.Intl.selectLogic(toLocal, {
      'none': '',
      'other': '，创建于 $toLocal',
    });
    return '$count 个连接$_temp0。';
  }

  @override
  String withTheSameIdWillBe(Object replaced) {
    return '其中 $replaced 个 ID 相同，将被替换。';
  }

  @override
  String get passwordsAndKeysAreNotRestored => '密码和密钥不会恢复。';

  @override
  String get appSettingsAreRestoredToo => '应用设置也会恢复。';

  @override
  String get restore => '恢复';

  @override
  String restoredConnectionConnections(num count) {
    return '已恢复 $count 个连接';
  }

  @override
  String snapshot(Object dateTime) {
    return '快照 $dateTime';
  }

  @override
  String get takeSnapshot => '创建快照';

  @override
  String get aFilterSuchAsOrDevices => '过滤器，例如 # 或 devices/#';

  @override
  String get retainedTopicsOnly => '仅保留消息的主题';

  @override
  String get theBrokersStoredState => 'Broker 存储的状态';

  @override
  String get snapshot2 => '快照';

  @override
  String savedTopicValueTopicValues(num count) {
    return '已保存 $count 个主题值';
  }

  @override
  String get noSnapshotsYet => '还没有快照';

  @override
  String get saveTheValueOfEveryTopic =>
      '现在保存每个主题的值，在固件升级、配置更改或重启之后再回来查看究竟哪些内容发生了变化、新增或消失。';

  @override
  String topicTopics(Object created, num count, Object filter) {
    return '$created · $count 个主题 · $filter';
  }

  @override
  String delete2(Object name) {
    return '删除“$name”？';
  }

  @override
  String since(Object name) {
    return '自 $name 以来';
  }

  @override
  String changed2(Object count) {
    return '$count 个有变化';
  }

  @override
  String newLabel(Object count) {
    return '$count 个新增';
  }

  @override
  String gone(Object count) {
    return '$count 个消失';
  }

  @override
  String unchanged(Object unchanged) {
    return '$unchanged 个未变';
  }

  @override
  String get comparedWithTheLatestValueOf =>
      '与应用中每个主题的最新值比较。此后没有收到（或恢复）的主题视为消失。';

  @override
  String get nothingChanged => '没有变化';

  @override
  String get changed3 => '有变化';

  @override
  String get newLabel2 => '新增';

  @override
  String get gone2 => '消失';

  @override
  String get clearResults => '清除结果';

  @override
  String get newCheck => '新建校验';

  @override
  String get noPayloadChecks => '没有载荷校验';

  @override
  String get describeWhatPayloadsOnATopic =>
      '描述某个主题的载荷应有的样子（有效的 JSON、必填字段、类型、范围、允许值、最大大小），每条消息到达时都会校验。可发现设备发送的损坏或超出范围的数据。“从数据学习”会为您填写字段。';

  @override
  String fieldFields(num count) {
    return '$count 个字段';
  }

  @override
  String checkedFailed(Object n, Object bad) {
    return '已校验 $n，未通过 $bad';
  }

  @override
  String get noMessageYet => '尚无消息';

  @override
  String get recentProblems => '最近的问题';

  @override
  String get enterAValidTopicFilterFirst => '请先输入有效的主题过滤器';

  @override
  String get noJsonPayloadsOnMatchingTopics => '匹配的主题上还没有 JSON 载荷';

  @override
  String foundFieldFieldsInMessageMessages(num count, num count2) {
    return '在 $count2 条消息中找到 $count 个字段';
  }

  @override
  String get editCheck => '编辑校验';

  @override
  String get eGThermostatTelemetry => '例如 恒温器遥测';

  @override
  String get topicFilter => '主题过滤器';

  @override
  String get onLabel2 => '开启';

  @override
  String get mustBeValidJson => '必须是有效的 JSON';

  @override
  String get maximumSizeKbOptional => '最大大小（KB，可选）';

  @override
  String get alertMeAboutProblems => '有问题时提醒我';

  @override
  String get systemNotificationAtMostOnceA => '系统通知，每个主题每分钟最多一次';

  @override
  String get fields => '字段';

  @override
  String get learnFromData => '从数据学习';

  @override
  String get noFieldRulesOnlyJsonValidity => '没有字段规则：只校验 JSON 有效性和大小。';

  @override
  String get addField => '添加字段';

  @override
  String get jsonField => 'JSON 字段';

  @override
  String get remove => '移除';

  @override
  String get type => '类型';

  @override
  String get min => '最小';

  @override
  String get max => '最大';

  @override
  String get allowedValuesOptional => '允许值（可选）';

  @override
  String get all => '全部';

  @override
  String get min2 => '5 分钟';

  @override
  String get n15Min => '15 分钟';

  @override
  String get comparison => '对比';

  @override
  String get addedToDashboard => '已添加到仪表板';

  @override
  String get compare => '对比';

  @override
  String get addToDashboard => '添加到仪表板';

  @override
  String get addTopic => '添加主题';

  @override
  String get ownScaleEach => '各用独立刻度';

  @override
  String get stretchEveryLineToTheFull => '将每条曲线拉伸到整个高度，以便比较不同单位数值的形状';

  @override
  String get pickTopicsToCompare => '选择要对比的主题';

  @override
  String get addTwoOrMoreNumericTopics => '添加两个或更多数值主题或 JSON 字段。';

  @override
  String get waitingForNumericData => '正在等待数值数据…';

  @override
  String get noNumericDataInTheSelected => '所选时间范围内没有数值数据';

  @override
  String pts(Object count) {
    return '$count 个点';
  }

  @override
  String remove2(Object label) {
    return '移除 $label';
  }

  @override
  String get typeOrPickATopicThat => '输入或选择一个包含数字的主题。';

  @override
  String get theLatestValueOnThisTopic => '此主题的最新值不是数字。';

  @override
  String couldNotRead(Object name, Object e) {
    return '无法读取 $name：$e';
  }

  @override
  String importFailed(Object e) {
    return '导入失败：$e';
  }

  @override
  String get encrypted => '已加密';

  @override
  String get notEncrypted => '未加密';

  @override
  String lastUsed(Object dateTime) {
    return '上次使用：$dateTime';
  }

  @override
  String get publishingAutomatically => '正在自动发布';

  @override
  String get theSavedPasswordCouldNotBe => '无法读取已保存的密码。请编辑连接并重新输入。';

  @override
  String get connectionCopiedToClipboardWithoutSecrets =>
      '连接已复制到剪贴板。已去除密码；请检查已保存的消息。';

  @override
  String get itsSettingsPasswordAndKeysDashboard =>
      '其设置、密码和密钥、仪表板、规则、已保存的消息、最新值和快照都会从本机移除。Broker 上不会有任何变化。';

  @override
  String alsoDeleteRecordingRecordings(num count) {
    return '同时删除 $count 个录制';
  }

  @override
  String get theseAreRunByOtherCompanies =>
      '这些 Broker 由其他公司运营，对所有人开放。任何人都能读取您在那里发布的内容，您也可能收到陌生人的消息。连接未加密。\n\n选择后会添加到您的列表。只有当您打开它时，MqttEye 才会连接。';

  @override
  String get added => '已添加';

  @override
  String get newDashboardPage => '新建仪表板页面';

  @override
  String get add => '添加';

  @override
  String get buildYourDashboard => '搭建您的仪表板';

  @override
  String get addTilesToWatchValuesGauges =>
      '添加卡片来查看数值、仪表和图表，或用开关、按钮和滑块控制设备。也可以从主题树中固定主题。';

  @override
  String get addTile => '添加卡片';

  @override
  String tileTiles(num count) {
    return '$count 个卡片';
  }

  @override
  String get addPage => '添加页面';

  @override
  String get fullScreenKiosk => '全屏（展示模式）';

  @override
  String get done => '完成';

  @override
  String get noTilesOnThisPage => '此页面没有卡片';

  @override
  String get noTilesOnThisPageYet => '此页面还没有卡片。点击上方的 + 添加。';

  @override
  String rename(Object name) {
    return '重命名“$name”';
  }

  @override
  String get deletePage => '删除页面';

  @override
  String get itsTilesMoveToTheFirst => '其卡片会移到第一页';

  @override
  String get renamePage => '重命名页面';

  @override
  String get notCoveredByAnyActiveSubscription => '没有任何生效的订阅覆盖此主题，因此不会收到状态';

  @override
  String get moveEarlier => '前移';

  @override
  String get moveLater => '后移';

  @override
  String get nothingReceivedYet => '尚未收到任何消息';

  @override
  String get ago2 => '前';

  @override
  String publishFrom(Object displayTitle) {
    return '从“$displayTitle”发布？';
  }

  @override
  String get anEmptyRetainedMessageRemovesThe =>
      '空的保留消息会移除 Broker 为此主题存储的值，对所有人生效。';

  @override
  String sendTo(Object anEmptyMessage, Object effectiveCommandTopic) {
    return '将$anEmptyMessage发送到 $effectiveCommandTopic？';
  }

  @override
  String get anEmptyMessage => '空消息';

  @override
  String get send => '发送';

  @override
  String publishFailed(Object e) {
    return '发布失败：$e';
  }

  @override
  String get sent => '已发送…';

  @override
  String get unknown => '未知';

  @override
  String get off => '关闭';

  @override
  String get noNewStateReported => '未上报新状态';

  @override
  String get outsideTheSlider => '（超出滑块范围）';

  @override
  String get waitingForNumericData2 => '正在等待数值数据';

  @override
  String get waitingForAnImage => '正在等待图片';

  @override
  String get notAnImage => '不是图片';

  @override
  String get decoders => '解码器';

  @override
  String get newDecoder => '新建解码器';

  @override
  String get noCustomDecoders => '没有自定义解码器';

  @override
  String get turnBinarySensorPayloadsLorawanUplinks =>
      '将二进制传感器载荷、LoRaWAN 上行数据、CSV 行或 key=value 文本转换为 JSON，以便绘图、监视和告警。';

  @override
  String get editDecoder => '编辑解码器';

  @override
  String get preview => '预览';

  @override
  String get noMessageReceivedOnAMatching => '匹配的主题尚未收到消息。';

  @override
  String get theLatestPayloadDoesNotFit => '最新的载荷不适用于此解码器。';

  @override
  String get bytesComeFrom => '字节来源';

  @override
  String get littleEndian => '小端序';

  @override
  String get leastSignificantByteFirst => '最低有效字节在前';

  @override
  String get scale => '× 比例';

  @override
  String get offset => '+ 偏移';

  @override
  String get delimiter => '分隔符';

  @override
  String get fieldNamesCommaSeparated => '字段名称（逗号分隔）';

  @override
  String get pattern => '模式';

  @override
  String get namedGroupsNameBecomeFields => '命名分组 (?<name>...) 成为字段';

  @override
  String get pairSeparator => '键值对分隔符';

  @override
  String get keyValueSeparator => '键/值分隔符';

  @override
  String get subscribedDevicesAppearAsTheirDescriptions => '已订阅；设备描述到达后会显示设备';

  @override
  String addedTileTilesAndNameAnd(num count, num count2) {
    String _temp0 = intl.Intl.pluralLogic(
      count2,
      locale: localeName,
      other: '和 $count2 个名称',
      zero: '',
    );
    return '已添加 $count 个卡片$_temp0';
  }

  @override
  String get listenForDeviceDescriptions => '监听设备描述';

  @override
  String subscribesTo(Object join) {
    return '订阅 $join';
  }

  @override
  String get subscribe => '订阅';

  @override
  String get noDeviceDescriptionsYet => '还没有设备描述';

  @override
  String get homeAssistantMqttDiscoveryHomeassistantZigbee2mqtt =>
      'Home Assistant MQTT 发现（homeassistant/…）、Zigbee2MQTT（zigbee2mqtt/bridge/devices）和 Tasmota（tasmota/discovery/…）会发布每个设备的功能。收到后，可在此一次性为您的设备设置卡片和名称。';

  @override
  String get nameTopicsAfterDevices => '按设备命名主题';

  @override
  String get eGShowZigbee2mqtt0x00158dAs =>
      '例如将 zigbee2mqtt/0x00158d… 显示为“厨房传感器”。您自己起的名称会保留。';

  @override
  String get applyNames => '应用名称';

  @override
  String addTileTiles(num selected) {
    return '添加 $selected 个卡片';
  }

  @override
  String get alreadyOnTheDashboard => '已在仪表板上';

  @override
  String get connectionCheck => '连接检查';

  @override
  String get copyReport => '复制报告';

  @override
  String get reportCopiedWithAddresses => '报告已复制，包含地址';

  @override
  String get reportCopiedAddressesHidden => '报告已复制，地址已隐藏';

  @override
  String get copyReportAddressesHidden => '复制报告，隐藏地址';

  @override
  String get copyReportWithAddresses => '复制报告，包含地址';

  @override
  String get checking => '正在检查…';

  @override
  String get runAgain => '重新运行';

  @override
  String get connectionWorks => '连接正常';

  @override
  String get connectionFailed => '连接失败';

  @override
  String get allChecksPassedWarningsIfAny => '所有检查均已通过。如有警告，列在下方。';

  @override
  String get seeTheFailedStepBelowFor => '请查看下方失败的步骤了解原因。';

  @override
  String get copiedWithSensitiveInformationHidden => '已复制，敏感信息已隐藏';

  @override
  String get copiedAsReceived => '已按原样复制';

  @override
  String get passwordsTokensAndKeys => '密码、令牌和密钥';

  @override
  String get peopleAndAccounts => '人员和账户';

  @override
  String get placesAndCoordinates => '地点和坐标';

  @override
  String get ipMacAndNetworkNames => 'IP、MAC 和网络名称';

  @override
  String get serialNumbersAndDeviceIds => '序列号和设备 ID';

  @override
  String get yourOwnWords => '您自定义的词语';

  @override
  String get binaryContentThatCannotBeChecked => '无法检查的二进制内容';

  @override
  String get copyBranch => '复制分支';

  @override
  String get shareMessages => '分享消息';

  @override
  String get hideSensitiveInformation => '隐藏敏感信息';

  @override
  String get passwordsPeoplePlacesAndAddressesAre => '副本中的密码、人员、地点和地址会被替换';

  @override
  String get original => '原始内容';

  @override
  String get everythingAsReceivedIncludingAnythingSensitive =>
      '完全按收到的内容，包括任何敏感信息';

  @override
  String get whatToHide => '隐藏哪些内容';

  @override
  String found(Object n) {
    return '找到 $n 处';
  }

  @override
  String get connectionNameAndBrokerAddress => '连接名称和 Broker 地址';

  @override
  String get alsoHideTheseWords => '同时隐藏这些词语';

  @override
  String get customerNameSiteRecipe => '客户名称、地点、配方';

  @override
  String get separatedByCommasAlsoMatchesTopic => '用逗号分隔。也匹配主题和字段名称。';

  @override
  String get format => '格式';

  @override
  String get theFileCouldNotBeWritten => '无法写入文件。设备存储空间可能已满。';

  @override
  String thisCouldNotBePrepared(Object error) {
    return '无法准备导出：$error';
  }

  @override
  String get lookingForSensitiveInformation => '正在查找敏感信息';

  @override
  String get theSearchCanMissThingsLook => '查找可能有遗漏。请浏览预览，也要查看未发现敏感信息的消息。';

  @override
  String get messagesInTheAppAndRecordings => '应用中的消息和本机上的录制保持不变。';

  @override
  String get withFindings => '含敏感信息';

  @override
  String get withoutFindings => '未发现敏感信息';

  @override
  String thePreviewEndsHereTheFile(Object messages) {
    return '预览到此为止。文件包含 $messages 条消息。';
  }

  @override
  String get shareRedactedCopy => '分享脱敏副本';

  @override
  String get shareOriginal => '分享原始内容';

  @override
  String get copyRedacted => '复制脱敏内容';

  @override
  String get copyOriginal => '复制原始内容';

  @override
  String nothingSensitiveWasFoundInMessage(num messages) {
    return '在 $messages 条消息中未发现敏感内容。';
  }

  @override
  String noSensitiveInformationWasRecognisedIn(num messages) {
    return '在 $messages 条消息中未识别出敏感信息。';
  }

  @override
  String hiddenInOfMessages(Object changed, Object messages) {
    return '已在 $messages 条消息中的 $changed 条隐藏内容。';
  }

  @override
  String sensitiveInformationInOfMessagesWill(Object changed, Object messages) {
    return '$messages 条消息中有 $changed 条的敏感信息将可被读取。';
  }

  @override
  String get before => '之前';

  @override
  String get after => '之后';

  @override
  String get holdTheClockToLeaveKiosk => '长按时钟退出展示模式';

  @override
  String get offline => '离线';

  @override
  String get showAll => '显示全部';

  @override
  String withAPositionLooksForLat(Object count) {
    return '$count 个有位置 · 查找 lat/lon（lng、latitude…）和 GeoJSON 点';
  }

  @override
  String mapWithPositions(Object count) {
    return '包含 $count 个位置的地图';
  }

  @override
  String get openstreetmapContributors => 'OpenStreetMap 贡献者';

  @override
  String get showStreets => '显示街道？';

  @override
  String get theImagesComeFromOpenstreetmapOrg =>
      '图片来自 openstreetmap.org，对方因此会知道您查看的区域。主题和数值不会发送。';

  @override
  String get showLabel => '显示';

  @override
  String get noTopicsWithCoordinatesYet => '还没有包含坐标的主题';

  @override
  String trackOfPoints(Object count) {
    return ' · $count 个点的轨迹';
  }

  @override
  String get open => '打开';

  @override
  String get copyTopic => '复制主题';

  @override
  String get topicCopied => '主题已复制';

  @override
  String get openTopic => '打开主题';

  @override
  String get reply => '回复';

  @override
  String get showInTopics => '在主题中显示';

  @override
  String get editAndPublish => '编辑并发布';

  @override
  String get details => '详情';

  @override
  String get checkTheMarkedFields => '请检查标记的字段';

  @override
  String get passwordNotSaved => '密码未保存';

  @override
  String get theSecureStorageOfThisDevice =>
      '本机的安全存储拒绝了密码或密钥。连接目前可以使用，但关闭应用后需要重新输入。';

  @override
  String get discardChanges => '放弃更改？';

  @override
  String get whatYouEnteredHereIsNot => '您在此输入的内容尚未保存。';

  @override
  String get discard2 => '放弃';

  @override
  String get signIn => '登录';

  @override
  String get safety => '安全';

  @override
  String get readOnly => '只读';

  @override
  String get neverPublishOnThisConnectionFrom => '不从任何界面向此连接发布';

  @override
  String get productionBroker => '生产环境 Broker';

  @override
  String get markedInRedAndPublishingAsks => '以红色标记，发布前需要确认';

  @override
  String get certificates => '证书';

  @override
  String get noneNothingWillBeReceived => '无：不会收到任何消息';

  @override
  String get protocolAndSession => '协议和会话';

  @override
  String mqttClientId(Object label, Object value) {
    return 'MQTT $label，Client ID $value';
  }

  @override
  String get lastWill => '遗嘱消息';

  @override
  String get colour => '颜色';

  @override
  String get shownInTheList => '显示在列表中';

  @override
  String get mqttNotEncrypted => 'MQTT，未加密';

  @override
  String get mqttWithTls => '使用 TLS 的 MQTT';

  @override
  String get websocketNotEncrypted => 'WebSocket，未加密';

  @override
  String get websocketWithTls => '使用 TLS 的 WebSocket';

  @override
  String get broker => 'Broker';

  @override
  String get hostOrUrl => '主机或 URL';

  @override
  String get enterTheNameOrIpAddress => '请输入 Broker 的名称或 IP 地址';

  @override
  String get thisAddressWasNotUnderstood => '无法识别此地址';

  @override
  String get onlyTheHostNameOrIp => '只需主机名或 IP 地址';

  @override
  String get transport => '传输方式';

  @override
  String get port => '端口';

  @override
  String get to65535 => '1 到 65535';

  @override
  String get websocketPath => 'WebSocket 路径';

  @override
  String get sameAsTheHost => '与主机相同';

  @override
  String get thePasswordTravelsUnencryptedToThis =>
      '密码以未加密方式传输到此主机。如果 Broker 支持，请使用 TLS。';

  @override
  String get hideLabel => '隐藏';

  @override
  String get usernameOptional => '用户名（可选）';

  @override
  String get passwordOptional => '密码（可选）';

  @override
  String get keptInThisDevicesSecureStorage => '保存在本机的安全存储中';

  @override
  String get azureIotHubToken => 'Azure IoT Hub 令牌';

  @override
  String get signInWithADeviceKey => '改用设备密钥登录';

  @override
  String get mqttVersion => 'MQTT 版本';

  @override
  String get deviceId => '设备 ID';

  @override
  String get clientId => 'Client ID';

  @override
  String get generate => '生成';

  @override
  String get addARandomEnding => '添加随机后缀';

  @override
  String get aBrokerAllowsEachClientId =>
      'Broker 同一时间只允许每个 Client ID 有一个连接。如果其他设备可能使用此 ID，请开启；如果 Broker 要求固定的 ID，请保持关闭。';

  @override
  String get cleanStart => '全新开始（Clean Start）';

  @override
  String get cleanSession => '清除会话（Clean Session）';

  @override
  String get offTheBrokerKeepsMessagesFor =>
      '关闭时：此 Client ID 离线期间，Broker 会为其保留消息';

  @override
  String get reconnectAutomatically => '自动重新连接';

  @override
  String get keepAliveInSeconds => '心跳间隔 Keep Alive（秒）';

  @override
  String get giveUpConnectingAfterSeconds => '连接超时（秒）';

  @override
  String get sessionExpiryInSeconds => '会话过期时间（秒）';

  @override
  String get registerALastWill => '设置遗嘱消息';

  @override
  String get notUsedWhileTheConnectionIs => '连接为只读时不使用';

  @override
  String get theBrokerPublishesThisIfThe => '连接意外断开时由 Broker 发布';

  @override
  String get willTopic => '遗嘱主题';

  @override
  String get willPayload => '遗嘱载荷';

  @override
  String get retainTheWill => '保留遗嘱消息';

  @override
  String get addSubscription => '添加订阅';

  @override
  String colour2(Object i) {
    return '颜色 $i';
  }

  @override
  String get notChecked => '不验证';

  @override
  String get checked => '验证';

  @override
  String get ownCa => '自有 CA';

  @override
  String loadedPkcs12Bundle(Object name) {
    return '已加载 PKCS#12 文件 $name';
  }

  @override
  String loaded(Object name) {
    return '已加载 $name';
  }

  @override
  String get anyMqttBroker => '任意 MQTT Broker';

  @override
  String get pickAServiceToFillIn => '选择一项服务以填入其常用设置';

  @override
  String get devicePrimaryKey => '设备主密钥';

  @override
  String get base64KeyFromIotHubDevices =>
      '来自 IoT Hub“设备”的 Base64 密钥。保存在本机的安全存储中';

  @override
  String get requiredForSasAuthentication => 'SAS 认证必填';

  @override
  String get notValidBase64 => '不是有效的 Base64';

  @override
  String get tokenLifetimeMinutes => '令牌有效期（分钟）';

  @override
  String get usernameIsGeneratedAsHostDevice =>
      '用户名按 <host>/<device ID>/?api-version=… 生成，每次连接时创建新的 SAS 令牌。';

  @override
  String get acceptAnyCertificate => '接受任何证书';

  @override
  String get skipsTheCheckThatThisIs =>
      '跳过对 Broker 身份的验证。对于使用自签名证书的 Broker，在下方添加其 CA 证书更安全。';

  @override
  String get alpnProtocolsOptional => 'ALPN 协议（可选）';

  @override
  String get commaSeparatedAwsIotCoreOn =>
      '用逗号分隔。AWS IoT Core 使用端口 443 时需要 x-amzn-mqtt-ca';

  @override
  String get forBrokersWithAPrivateOr => '用于使用私有或自签名证书的 Broker';

  @override
  String get clientCertificate2 => '客户端证书';

  @override
  String get ifTheBrokerAsksClientsFor =>
      '如果 Broker 要求客户端提供证书。也可读取 .p12 和 .pfx';

  @override
  String get clientPrivateKey => '客户端私钥';

  @override
  String get pkcs12ClientCertificate => 'PKCS#12 客户端证书';

  @override
  String kbKeptInSecureStorage(Object count) {
    return '$count KB · 保存在安全存储中';
  }

  @override
  String get pkcs12KeyPassword => 'PKCS#12 / 私钥密码';

  @override
  String get privateKeyPassword => '私钥密码';

  @override
  String get pastePemOrLoadAFile => '粘贴 PEM 或加载文件';

  @override
  String get loadFromFile => '从文件加载';

  @override
  String to(Object min, Object max) {
    return '$min 到 $max';
  }

  @override
  String get thisIsARecording => '这是一个录制';

  @override
  String get toPublishItsMessagesOpenRecordings =>
      '要发布其中的消息，请从连接列表打开“录制”，然后选择“回放到 Broker”。';

  @override
  String get readOnlyConnection => '只读连接';

  @override
  String get mqtteyePublishesNothingHereFromAny =>
      'MqttEye 不会从任何界面向此处发布。可在“编辑连接”中更改。';

  @override
  String get deleteTheRetainedMessage => '删除保留消息？';

  @override
  String get publishToAProductionBroker => '发布到生产环境 Broker？';

  @override
  String nothingWasSent(Object e) {
    return '未发送任何内容：$e';
  }

  @override
  String noReplyOnWithin10S(Object responseTopic, Object topic) {
    return '10 秒内 $responseTopic 上没有回复。是否有应答方在监听 $topic？';
  }

  @override
  String get waitingForReply => '正在等待回复…';

  @override
  String replyInMs(Object replyAfter, Object size) {
    return '$replyAfter 毫秒后收到回复 · $size';
  }

  @override
  String get theIntervalMustBeAtLeast => '间隔至少为 0.05 秒';

  @override
  String get saveMessage => '保存消息';

  @override
  String replace(Object label) {
    return '替换“$label”？';
  }

  @override
  String get anotherSavedMessageHasThisName => '已有同名的保存消息。';

  @override
  String get replace2 => '替换';

  @override
  String saved(Object label) {
    return '已保存“$label”';
  }

  @override
  String get millisecondsSince1970 => '自 1970 年起的毫秒数';

  @override
  String get secondsSince1970 => '自 1970 年起的秒数';

  @override
  String get dateAndTime => '日期和时间';

  @override
  String get countsUpWithEveryMessage => '每条消息加一';

  @override
  String get randomId => '随机 ID';

  @override
  String get randomNumberBetweenAnd10 => '0 到 10 之间的随机数';

  @override
  String get randomWholeNumber => '随机整数';

  @override
  String get oneOfTheseWords => '其中一个词';

  @override
  String get trueOrFalse => 'true 或 false';

  @override
  String get waveBetween18And25Every => '每 60 秒在 18 到 25 之间波动';

  @override
  String get climbsFromTo100Every30 => '每 30 秒从 0 升到 100';

  @override
  String get wandersFrom50InStepsUp => '从 50 开始随机游走，步长不超过 1';

  @override
  String get filledInAnewForEveryMessage => '每发送一条消息都会重新填入，配合“重复”很方便。';

  @override
  String publishTo(Object name) {
    return '发布到 $name';
  }

  @override
  String isNotConnected(Object name) {
    return '$name 未连接';
  }

  @override
  String get yourUnsentTextFromBefore => '您之前未发送的内容。';

  @override
  String get useLatestValue => '使用最新值';

  @override
  String get payload => '载荷';

  @override
  String writeAs(Object label) {
    return '按$label编写';
  }

  @override
  String get formatJson => '格式化 JSON';

  @override
  String get prettyPrint => '美化';

  @override
  String get minify => '压缩';

  @override
  String get insertPlaceholder => '插入占位符';

  @override
  String get retain => '保留';

  @override
  String get qosSentOnceNeverConfirmed => 'QoS 0：只发送一次，从不确认。';

  @override
  String get qosTheBrokerConfirmsMayArrive => 'QoS 1：Broker 会确认；可能送达两次。';

  @override
  String get qosTheBrokerConfirmsArrivesOnce => 'QoS 2：Broker 会确认；只送达一次。';

  @override
  String get retainTheBrokerKeepsItFor => ' 保留（Retain）：Broker 会为新订阅者保存此消息。';

  @override
  String get propertiesResponseTopicAndRequestsNeed =>
      '属性、响应主题和请求需要 MQTT 5。此连接使用 MQTT 3.1.1；可在连接设置中更改版本。';

  @override
  String get publish => '发布';

  @override
  String get saveThisMessage => '保存此消息';

  @override
  String repeatingEverySent(Object every, Object sent) {
    return '每 $every 重复一次，已发送 $sent';
  }

  @override
  String editsAboveAreNotPickedUp(Object topic) {
    return '$topic。上方的修改不会生效。';
  }

  @override
  String get stop => '停止';

  @override
  String get repeatEvery => '重复间隔';

  @override
  String get start => '开始';

  @override
  String get topic => '主题';

  @override
  String get mqttProperties => 'MQTT 5 属性';

  @override
  String get contentType => '内容类型';

  @override
  String get expiryInSeconds => '过期时间（秒）';

  @override
  String get never => '永不';

  @override
  String get responseTopic2 => '响应主题';

  @override
  String get correlationData => '关联数据';

  @override
  String get sendAndWaitForReply => '发送并等待回复';

  @override
  String get key => '键';

  @override
  String get removeProperty => '移除属性';

  @override
  String get userProperty => '用户属性';

  @override
  String get savedMessages2 => '已保存的消息';

  @override
  String get saveAMessageWithTheBookmark => '用书签按钮保存消息，以便日后再次发送。';

  @override
  String get retained => ' · 保留';

  @override
  String get sendNow => '立即发送';

  @override
  String get openInTheForm => '在表单中打开';

  @override
  String playing(Object name) {
    return '正在运行“$name”';
  }

  @override
  String get publishSeveralMessagesWithPausesIn => '按间隔依次发布多条消息';

  @override
  String saved2(Object count) {
    return '已保存 $count 个';
  }

  @override
  String get publishedThisSession => '本次会话已发布';

  @override
  String deleted(Object name) {
    return '已删除“$name”';
  }

  @override
  String get undo => '撤销';

  @override
  String get tooMuchDataForAQr => '数据过多，无法生成二维码';

  @override
  String get scanWithMqtteyeMoreThenScan =>
      '使用 MqttEye 扫描（更多 → 扫描二维码）。不包含密码和私钥。';

  @override
  String leftOutToFitUseCopy(Object join) {
    return '因空间不足未包含：$join。使用“复制为 JSON”可分享全部内容。';
  }

  @override
  String get jsonCopied => 'JSON 已复制';

  @override
  String get copyJson => '复制 JSON';

  @override
  String get notAnMqtteyeConnectionQrCode => '不是 MqttEye 连接二维码';

  @override
  String couldNotImport(Object e) {
    return '无法导入：$e';
  }

  @override
  String get scanConnectionQrCode => '扫描连接二维码';

  @override
  String get cameraUnavailable => '相机不可用';

  @override
  String get allowCameraAccessInSystemSettings => '请在系统设置中允许访问相机以扫描二维码。';

  @override
  String get overdue => '已超时';

  @override
  String get quietMin => '静默 > 5 分钟';

  @override
  String get quietH => '静默 > 1 小时';

  @override
  String notSelectSinceNothingCanArrive(String offlineSince) {
    String _temp0 = intl.Intl.selectLogic(offlineSince, {
      'none': '未连接。',
      'other': '自 $offlineSince 起未连接。',
    });
    return '$_temp0不会收到任何消息，因此不视为超时。';
  }

  @override
  String topicsSilentForMoreThanTheir(Object overdueFactor) {
    return '静默时间超过平时间隔 $overdueFactor 倍的主题，以及只在上次会话中出现过的值。';
  }

  @override
  String get longestSilentFirst => '静默最久的排在最前。';

  @override
  String get staticRetained => '静态保留消息';

  @override
  String get includeRetainedTopicsThatWereOnly => '包括只发送过一次的保留主题，例如配置';

  @override
  String get noTopicsYet => '还没有主题';

  @override
  String get nothingOverdue => '没有超时的主题';

  @override
  String get noTopicsThisQuiet => '没有静默这么久的主题';

  @override
  String get everyTopicWithARegularRhythm => '所有有固定节奏的主题都已按时上报。';

  @override
  String get notSeenSinceTheLastSession => '上次会话之后未再出现';

  @override
  String usuallyEvery(Object usual) {
    return '平时每 $usual 一次';
  }

  @override
  String get retainedSentOnce => '保留消息，只发送过一次';

  @override
  String get notEnoughMessagesToKnowIts => '消息太少，无法判断其节奏';

  @override
  String get noRecordingsYet => '还没有录制';

  @override
  String get openAConnectionAndChooseTools =>
      '打开一个连接，选择“工具”→“录制消息”。消息会保存到文件中，之后可以查看、分享或回放到 Broker。';

  @override
  String msgs(Object started, Object value, Object messages, Object bytes) {
    return '$started · $value$messages 条消息 · $bytes';
  }

  @override
  String replay(Object connection) {
    return '回放 · $connection';
  }

  @override
  String replayMessageMessages(num n) {
    return '回放 $n 条消息？';
  }

  @override
  String theyArePublishedToOnTheir(Object uri) {
    return '它们会按原主题发布到 $uri，包括保留消息。监听这些主题的设备可能会作出反应。';
  }

  @override
  String get replay2 => '回放';

  @override
  String sentMessageMessagesTo(num sent, Object name) {
    return '已向 $name 发送 $sent 条消息';
  }

  @override
  String get deleteRecording => '删除录制？';

  @override
  String theFileWithMessageMessagesIs(num messages) {
    return '包含 $messages 条消息的文件将被永久移除。';
  }

  @override
  String get recording => '录制';

  @override
  String get share => '分享';

  @override
  String get started => '开始时间';

  @override
  String get duration => '时长';

  @override
  String get messages => '消息数';

  @override
  String get size => '大小';

  @override
  String get filter => '过滤器';

  @override
  String get openInExplorer => '以主题树查看';

  @override
  String get replayToABroker => '回放到 Broker';

  @override
  String get rePublishesTheReceivedMessagesWith =>
      '按原有时间间隔将收到的消息重新发布到已连接的 Broker（保留主题、QoS 和 Retain 标志）。离开此页面时停止。';

  @override
  String sent2(Object sent, Object total) {
    return '已发送 $sent / $total';
  }

  @override
  String get resume => '继续';

  @override
  String get pause => '暂停';

  @override
  String get connectToABrokerFirstTo => '请先连接到 Broker 再回放。';

  @override
  String replayTo(Object name) {
    return '回放到 $name';
  }

  @override
  String get newResponder => '新建应答';

  @override
  String get noAutoResponders => '没有自动应答';

  @override
  String get letTheAppPlayADevice =>
      '测试时让应用扮演设备或服务：收到匹配的消息后发布回复。例如用设备状态回复 \"devices/+/get\"、确认命令，或回复 MQTT 5 请求。';

  @override
  String get sendReplies => '发送回复';

  @override
  String get thisConnectionIsReadOnly => '此连接为只读。';

  @override
  String onlyWhileThisConnectionIsOpen(String production) {
    String _temp0 = intl.Intl.selectLogic(production, {
      'yes': '在生产环境 Broker 上默认关闭。',
      'other': '',
    });
    return '仅在此连接打开时有效。$_temp0';
  }

  @override
  String get sendAutomaticReplies => '发送自动回复？';

  @override
  String get allow => '允许';

  @override
  String repliesOnSent(Object describe, Object replyTopic, num id) {
    String _temp0 = intl.Intl.pluralLogic(
      id,
      locale: localeName,
      other: ' · 已发送 $id',
      zero: '',
    );
    return '$describe\n回复到 $replyTopic$_temp0';
  }

  @override
  String get theMqtt5ResponseTopic => 'MQTT 5 响应主题';

  @override
  String get editResponder => '编辑应答';

  @override
  String get eGFakeThermostat => '例如 模拟恒温器';

  @override
  String get eGCmd => '例如 cmd';

  @override
  String get condition => '条件';

  @override
  String get oldStateReplayedWhenSubscribing => '订阅时重放的旧状态';

  @override
  String get replyTopic => '回复主题';

  @override
  String emptyTheRequestsMqttResponseTopic(Object value, Object value2) {
    return '留空：使用请求的 MQTT 5 响应主题。此处可使用 $value 和 $value2（第 N 级，-1 = 最后一级）。';
  }

  @override
  String get replyPayload => '回复载荷';

  @override
  String get retainReplies => '保留回复（Retain）';

  @override
  String get delayBeforeReplyingSeconds => '回复前延迟（秒）';

  @override
  String get to3600 => '0 到 3600';

  @override
  String repliesToTheAppsOwnReplies(Object responderBurstLimit) {
    return '应用自己的回复会被忽略；每秒触发超过 $responderBurstLimit 次的规则会暂停，以避免循环。';
  }

  @override
  String get repeatsUntilStopped => '重复直到停止';

  @override
  String get runsOnce => '运行一次';

  @override
  String runs(Object n) {
    return '运行 $n 次';
  }

  @override
  String get noSequencesYet => '还没有序列';

  @override
  String get aSequencePublishesSeveralMessagesWith =>
      '序列会按间隔依次发布多条消息，例如“设置模式，等待 2 秒，触发，等待 5 秒，复位”，用于可重复的设备测试。';

  @override
  String playing2(Object name) {
    return '正在运行“$name”';
  }

  @override
  String stepOf(Object sequenceStep, Object count, Object sequenceRound) {
    return '第 $sequenceStep 步，共 $count 步$sequenceRound';
  }

  @override
  String get lastRunStopped => '上次运行已停止';

  @override
  String stepSteps(num count, Object duration, Object s) {
    return '$count 步 · $duration · $s';
  }

  @override
  String get run => '运行';

  @override
  String run2(Object name) {
    return '运行“$name”？';
  }

  @override
  String get editSequence => '编辑序列';

  @override
  String delete3(Object name) {
    return '删除“$name”？';
  }

  @override
  String get sequence2 => '序列';

  @override
  String get untilStopped => '直到停止';

  @override
  String get addStep => '添加步骤';

  @override
  String step(Object index) {
    return '第 $index 步';
  }

  @override
  String get moveUp => '上移';

  @override
  String get moveDown => '下移';

  @override
  String get thenWaitSeconds => '然后等待（秒）';

  @override
  String get secondsOrMore => '秒数，0 或以上';

  @override
  String get pausedMessagesAreStillBeingReceived => '已暂停。消息仍在接收。';

  @override
  String get production => '生产环境';

  @override
  String get simulated => '模拟';

  @override
  String newAlertNewAlerts(num unseen) {
    return '$unseen 条新告警';
  }

  @override
  String get clearAllData2 => '清除所有数据？';

  @override
  String get removesTheTopicsMessagesAndStatistics =>
      '移除此处显示的主题、消息和统计信息。Broker 上不会删除任何内容。Broker 存储的值会在重新连接时恢复，其他值会随下一条消息出现。';

  @override
  String get clear => '清除';

  @override
  String savedMessageMessagesFindThemUnder(num messages) {
    return '已保存 $messages 条消息。可在“工具”→“录制”中找到。';
  }

  @override
  String get writesEveryMessageToAFile =>
      '将每条消息写入本机上的文件，直到您停止（最多 200 MB）。载荷按原样存储，不加密。';

  @override
  String get onlyTopicsMatching => '仅匹配的主题';

  @override
  String couldNotStartRecording(Object e) {
    return '无法开始录制：$e';
  }

  @override
  String recordingMessageMessages(Object filter, num messages, Object bytes) {
    return '正在录制 $filter· $messages 条消息 · $bytes';
  }

  @override
  String recordingWithMessageMessagesNotConnected(num streamLength) {
    return '包含 $streamLength 条消息的录制。未连接。';
  }

  @override
  String get theChangedConnectionSettingsApplyAfter => '更改后的连接设置将在重新连接后生效。';

  @override
  String get reconnect => '重新连接';

  @override
  String get moreMessagesArriveThanThisDevice =>
      '到达的消息超出本机的处理能力。数值显示有延迟；减少订阅会有帮助。';

  @override
  String anotherClientConnectedWithTheClient(Object connectedClientId) {
    return '另一个客户端使用 Client ID“$connectedClientId”连接，因此 Broker 关闭了此连接。';
  }

  @override
  String theBrokerKeepsClosingThisConnection(Object connectedClientId) {
    return 'Broker 在接受此连接后总是立即将其关闭。通常是另一个客户端正在使用相同的 Client ID“$connectedClientId”。';
  }

  @override
  String get useANewId => '使用新的 ID';

  @override
  String get reconnecting2 => '正在重新连接…';

  @override
  String connectionLostCouldNotConnectTrying(String value, Object secs) {
    String _temp0 = intl.Intl.selectLogic(value, {
      'yes': '连接已断开',
      'other': '无法连接',
    });
    return '$_temp0。$secs 秒后重试。';
  }

  @override
  String get couldNotConnect => '无法连接';

  @override
  String get now => '立即';

  @override
  String get diagnose => '诊断';

  @override
  String get retry => '重试';

  @override
  String get notConnected2 => '未连接。';

  @override
  String get notConnectedShowingTheLastValues => '未连接。显示的是最后收到的值。';

  @override
  String get checkTheUsernameAndPasswordSome =>
      '。请检查用户名和密码；有些 Broker 还限制可以连接的 Client ID。';

  @override
  String get tryAnotherClientId => '。请尝试其他 Client ID。';

  @override
  String get tryTheOtherMqttVersion => '。请尝试另一个 MQTT 版本。';

  @override
  String get appearance => '外观';

  @override
  String get system => '跟随系统';

  @override
  String get light => '浅色';

  @override
  String get dark => '深色';

  @override
  String get highlightUpdates => '突出显示更新';

  @override
  String get flashTopicsInTheTreeWhen => '主题变化时在主题树中闪烁';

  @override
  String get readableTimestamps => '可读的时间戳';

  @override
  String get showTheDateNextToNumbers => '在类似 Unix 时间戳的数字旁显示日期';

  @override
  String get showSysTopics => '显示 \$SYS 主题';

  @override
  String get brokerStatisticsTopicsInTheTree => '在主题树中显示 Broker 统计主题';

  @override
  String get defaultPayloadView => '默认载荷视图';

  @override
  String get keepScreenOn => '保持屏幕常亮';

  @override
  String get whileABrokerSessionIsOpen => '当 Broker 会话打开时';

  @override
  String get stayConnectedInBackground => '在后台保持连接';

  @override
  String get keepsReceivingWhileTheAppIs =>
      '应用在后台时继续接收，并显示常驻通知。耗电更多。从 Android 15 起每天最多 6 小时。将应用从最近任务中划掉后即停止。';

  @override
  String get iosPausesAppsInTheBackground =>
      'iOS 会暂停后台应用，因此连接会关闭，并在您返回时自动重新连接。';

  @override
  String get privacy => '隐私';

  @override
  String get appLock => '应用锁';

  @override
  String get askForFingerprintFaceOrScreen => '打开 MqttEye 时要求指纹、面部或屏幕锁验证。默认关闭。';

  @override
  String get lockAgainAfter => '重新锁定时间';

  @override
  String get timeInTheBackgroundBeforeIt => '在后台多久后锁定';

  @override
  String get immediately => '立即';

  @override
  String get min3 => '1 分钟';

  @override
  String get hideContentInTheAppSwitcher => '在应用切换界面隐藏内容';

  @override
  String get showsABlankPageThereScreenshots => '在那里显示空白页。仍可截屏。';

  @override
  String get alsoBlocksScreenshotsAndScreenSharing => '同时阻止截屏和屏幕共享。';

  @override
  String get streetImagesInTheMap => '地图街道图片';

  @override
  String get fromOpenstreetmapOrgWhichSeesThe =>
      '来自 openstreetmap.org，对方会知道您查看的区域';

  @override
  String get rememberLastValues => '记住最新值';

  @override
  String get keepsTheLatestValueOfEvery =>
      '在本机保存每个主题的最新值，以便打开应用后立即显示。关闭此项会删除这些值。';

  @override
  String get memory => '内存';

  @override
  String get historyPerTopic => '每个主题的历史';

  @override
  String get messagesKeptForHistoryChartsDiffs => '为历史、图表和差异保留的消息数';

  @override
  String get dashboardHistory => '仪表板历史';

  @override
  String get howFarBackValueGaugeAnd =>
      '数值、仪表和图表卡片保留多久的历史（每个主题最多 10,000 个点），重启后仍保留';

  @override
  String get days => '3 天';

  @override
  String get streamBuffer => '消息流缓冲';

  @override
  String get messagesKeptInTheLiveStream => '实时消息流中保留的消息数';

  @override
  String get confirmDestructiveActions => '确认破坏性操作';

  @override
  String get askBeforeDeletingRetainedMessagesOr => '删除保留消息或清除数据前询问';

  @override
  String get backupAndExport => '备份和导出';

  @override
  String get connectionsDashboardsRulesAndSettingsIn =>
      '将连接、仪表板、规则和设置保存到一个文件；密码只在使用口令加密后包含';

  @override
  String get restoreFromBackup => '从备份恢复';

  @override
  String get forExampleOnANewPhone => '例如在新手机上';

  @override
  String get exportAllConnections => '导出所有连接';

  @override
  String get copiesJsonToTheClipboardNo => '将 JSON 复制到剪贴板（不含密码）';

  @override
  String connectionConnectionsCopied(num count) {
    return '已复制 $count 个连接';
  }

  @override
  String get about => '关于';

  @override
  String get mqttAndOverTcpTlsAnd =>
      '支持通过 TCP、TLS 和 WebSocket 使用 MQTT 3.1.1 和 5.0。无需账户，没有分析统计：应用只与您添加的 Broker 通信；如果您允许地图图片，还会访问 openstreetmap.org。';

  @override
  String get nothingStored => '没有存储任何内容';

  @override
  String onThisDevice(Object bytes) {
    return '本机占用 $bytes';
  }

  @override
  String delete4(Object toLowerCase) {
    return '删除$toLowerCase？';
  }

  @override
  String get forAllConnectionsThisCannotBe => '对所有连接生效。此操作无法撤销。';

  @override
  String get lastValues => '最新值';

  @override
  String get protocol => '协议';

  @override
  String get pingLatency => 'Ping 延迟';

  @override
  String get reconnects => '重新连接次数';

  @override
  String get received => '已接收';

  @override
  String get published => '已发布';

  @override
  String get retained2 => '保留消息';

  @override
  String historyInMemoryOfAtMost(
    Object historyCost,
    Object maxHistoryCost,
    String memoryTrims,
  ) {
    String _temp0 = intl.Intl.selectLogic(memoryTrims, {
      'yes': '已达到上限，较旧的消息已丢弃。每个主题仍保留最新值。',
      'other': '',
    });
    return '内存中的历史：$historyCost，上限 $maxHistoryCost。$_temp0';
  }

  @override
  String get messagesPerSecond => '每秒消息数';

  @override
  String sPeakMsgSInLast(Object round, Object round2) {
    return '$round/秒 · 过去 60 秒峰值 $round2 条/秒';
  }

  @override
  String get busiestTopics => '最繁忙的主题';

  @override
  String get connectionLog => '连接日志';

  @override
  String get noEvents => '没有事件';

  @override
  String get seeTheBrokersOwnStatistics => '查看 Broker 自身的统计信息';

  @override
  String get manyBrokersMosquittoEmqxPublishVersion =>
      '许多 Broker（Mosquitto、EMQX…）在 \$SYS 下发布版本、运行时间、客户端和负载，而 \"#\" 不包含这些主题。';

  @override
  String get noMessagesYet => '还没有消息';

  @override
  String get noMessagesMatchTheFilter => '没有消息符合筛选条件';

  @override
  String get messagesAppearHereAsTheyArrive => '消息到达后显示在这里，最新的在最前。';

  @override
  String get newest => '最新';

  @override
  String newLabel3(Object newWhileHeld) {
    return '$newWhileHeld 条新消息';
  }

  @override
  String get selectAMessageToInspectIt => '选择一条消息以查看';

  @override
  String olderMessageOlderMessagesLeftThe(
    Object dropped,
    Object streamLimit,
    Object maxStreamCost,
    num dropped2,
  ) {
    return '$dropped 条较旧的消息已离开消息流；消息流最多保留 $streamLimit 条消息或 $maxStreamCost。要保留全部内容，请录制到文件。';
  }

  @override
  String get publishedOnly => '仅已发布';

  @override
  String get receivedOnly => '仅已接收';

  @override
  String get retainedOnly => '仅保留消息';

  @override
  String get searchingPayloads => '搜索载荷';

  @override
  String get textOrWildcardEGHome => '文本或通配符，例如 home/#';

  @override
  String get publishedHere => '在此发布的';

  @override
  String get retainedOnly2 => '仅保留消息';

  @override
  String get searchInPayloads => '在载荷中搜索';

  @override
  String get clearStream => '清除消息流';

  @override
  String messageMessages(Object total, num total2) {
    return '$total 条消息';
  }

  @override
  String ofMessages(Object shown, Object total) {
    return '$total 条消息中的 $shown 条';
  }

  @override
  String get emptyDeletesTheRetainedMessage => '（空：删除保留消息）';

  @override
  String get editSubscription => '编辑订阅';

  @override
  String get matchesOneLevelMatchesAllRemaining => '+ 匹配一个层级，# 匹配其余所有层级';

  @override
  String get maxQos => '最大 QoS';

  @override
  String get noLocal => '不接收自己的消息（No Local）';

  @override
  String get dontReceiveMessagesYouPublish => '不接收您自己发布的消息';

  @override
  String get retainAsPublished => '保持发布时的 Retain 标志';

  @override
  String get keepTheOriginalRetainFlag => '保留原始的 Retain 标志';

  @override
  String get retainHandling => '保留消息处理方式';

  @override
  String get noSubscriptions => '没有订阅';

  @override
  String get subscribeToATopicFilterSuch => '订阅一个主题过滤器（例如 #）以开始接收消息。';

  @override
  String receive(Object filter) {
    return '接收 $filter';
  }

  @override
  String topicTopics2(num matched) {
    return '$matched 个主题';
  }

  @override
  String get unsubscribe => '取消订阅';

  @override
  String unsubscribedFrom2(Object filter) {
    return '已取消订阅 $filter';
  }

  @override
  String get receiving => '正在接收';

  @override
  String get waitingForBroker => '正在等待 Broker';

  @override
  String get refusedByBroker => '被 Broker 拒绝';

  @override
  String get updated => '更新时间';

  @override
  String get matchesOneLevelEverythingBelow => '+ 匹配一个层级，# 匹配其下所有层级';

  @override
  String get jsonFieldsColumns => 'JSON 字段（列）';

  @override
  String get emptyShowsTheWholePayload => '留空则显示整个载荷';

  @override
  String get enterAFilterToCompareTopics => '输入过滤器以并排比较主题。';

  @override
  String matchingTopicMatchingTopics(num count) {
    return '$count 个匹配的主题';
  }

  @override
  String get noMatchingTopicsYet => '还没有匹配的主题';

  @override
  String get editTile => '编辑卡片';

  @override
  String get close => '关闭';

  @override
  String get title => '标题';

  @override
  String get stateTopic => '状态主题';

  @override
  String get whereTheCurrentValueIsRead => '从何处读取当前值';

  @override
  String get whereCommandsArePublished => '命令发布到何处';

  @override
  String get eGStateOrSensorTemperature => '例如 state 或 sensor.temperature';

  @override
  String get unit => '单位';

  @override
  String get step2 => '步长';

  @override
  String get onPayload => '开启载荷';

  @override
  String get offPayload => '关闭载荷';

  @override
  String get stateWhenOn => '开启时的状态';

  @override
  String get sameAsOnPayload => '与开启载荷相同';

  @override
  String get stateWhenOff => '关闭时的状态';

  @override
  String get sameAsOffPayload => '与关闭载荷相同';

  @override
  String get command => '命令';

  @override
  String get commandTopic => '命令主题';

  @override
  String get leaveEmptyToPublishToThe => '留空则发布到状态主题';

  @override
  String get payloadTemplate => '载荷模板';

  @override
  String isReplacedEmptySendsTheValue(Object value) {
    return '$value 会被替换；留空则按原样发送该值';
  }

  @override
  String get askBeforeSending => '发送前询问';

  @override
  String get forThingsLikeDoorsLocksOr => '适用于门、锁或水泵等误触会造成影响的设备';

  @override
  String get look => '外观';

  @override
  String get fullWidth => '整行宽度';

  @override
  String get conversion => '换算';

  @override
  String get shownValueReportedMultiplyAddFor =>
      '显示值 = 上报值 × 乘数 + 加数。用于原始读数、其他单位或百分比。';

  @override
  String get multiply => '乘数';

  @override
  String get decimals => '小数位数';

  @override
  String get cToF => '°C 转 °F';

  @override
  String get fToC => '°F 转 °C';

  @override
  String get to2 => '0–1 转 %';

  @override
  String get noConversion => '不换算';

  @override
  String newLabel4(Object unseenAlerts) {
    return '$unseenAlerts 条新告警';
  }

  @override
  String topicTopicsFailing(num failing) {
    return '$failing 个主题未通过校验';
  }

  @override
  String messageMessages2(num messages, Object bytes) {
    return '$messages 条消息，$bytes';
  }

  @override
  String messagesJsonOrCsv(Object streamLength) {
    return '$streamLength 条消息，JSON 或 CSV';
  }

  @override
  String running(Object name) {
    return '正在运行“$name”';
  }

  @override
  String pausedReady(Object responders) {
    return '已暂停，$responders 个就绪';
  }

  @override
  String refusedByTheBroker(Object refused) {
    return '$refused 个被 Broker 拒绝';
  }

  @override
  String get noMessagesToExport => '没有可导出的消息';

  @override
  String olderMessagesAreNoLongerIn(Object streamDropped) {
    return '$streamDropped 条较旧的消息已不在内存中，未包含在内。';
  }

  @override
  String get publishToThisTopic => '发布到此主题';

  @override
  String get history2 => '历史';

  @override
  String get diff => '差异';

  @override
  String notSelectSinceNoNewMessages(String offlineSince) {
    String _temp0 = intl.Intl.selectLogic(offlineSince, {
      'none': '未连接。',
      'other': '自 $offlineSince 起未连接。',
    });
    return '$_temp0无法收到新消息。';
  }

  @override
  String pausedAtNewer(Object timestamp, num node) {
    String _temp0 = intl.Intl.pluralLogic(
      node,
      locale: localeName,
      other: '，有 $node 条更新',
      zero: '',
    );
    return '已暂停于 $timestamp$_temp0';
  }

  @override
  String fails(Object displayName, Object join) {
    return '未通过“$displayName”：$join';
  }

  @override
  String get noValue => '没有值';

  @override
  String get theRetainedMessageWasDeletedFrom => '保留消息已从 Broker 上删除。';

  @override
  String get theDataWasClearedInThis => '数据已在此应用中清除。收到消息后主题会再次显示。';

  @override
  String get nothingWasReceivedOnThisTopic => '此主题本身没有收到任何消息，只有其下级主题收到。';

  @override
  String get showInStream => '在消息流中显示';

  @override
  String get removeFromDashboard => '从仪表板移除';

  @override
  String get designADashboardTile => '设计仪表板卡片…';

  @override
  String get createAlert => '创建告警…';

  @override
  String get createDecoder => '创建解码器…';

  @override
  String get friendlyName => '显示名称…';

  @override
  String get exportHistory => '导出历史…';

  @override
  String get requestSparkplugRebirth => '请求 Sparkplug Rebirth';

  @override
  String get deleteRetainedMessage => '删除保留消息';

  @override
  String get holdTwoMessagesToCompareThem => '长按两条消息进行比较。';

  @override
  String get nowPickTheSecondOne => '现在选择第二条。';

  @override
  String get twoPickedTheDiffTabCompares => '已选择两条。“差异”标签页会进行比较。';

  @override
  String olderMessagesAreNoLongerIn2(Object gone) {
    return '$gone 条较旧的消息已不在内存中。可在“设置”中调整每个主题的上限。';
  }

  @override
  String get thatIsEverythingReceivedSinceConnecting => '以上是连接后收到的全部消息。';

  @override
  String get fromAnEarlierSession => '来自较早的会话';

  @override
  String get nothingToCompareYet => '暂无可比较的内容';

  @override
  String get theDiffAppearsOnceThisTopic => '此主题收到至少两条消息后才会显示差异。';

  @override
  String toApart(Object timestamp, Object timestamp2, Object timestamp3) {
    return '$timestamp 到 $timestamp2，相隔 $timestamp3';
  }

  @override
  String get latestTwo => '最新两条';

  @override
  String get sameAsBefore => '与之前相同';

  @override
  String removed(Object path) {
    return '$path 已移除';
  }

  @override
  String wasNow(Object path, Object before, Object after) {
    return '$path 之前为 $before，现在为 $after';
  }

  @override
  String more2(Object more) {
    return '，另有 $more 项';
  }

  @override
  String get chartThisField => '绘制此字段的图表';

  @override
  String get sameAsTheMessageBefore => '与上一条消息相同。';

  @override
  String before2(Object maxLength, Object changed) {
    return '之前：$maxLength$changed';
  }

  @override
  String get message => '消息';

  @override
  String get timing => '消息间隔';

  @override
  String get justNow => '刚刚';

  @override
  String ago3(Object age) {
    return '$age前';
  }

  @override
  String savedFromAnEarlierSessionNothing(Object ago) {
    return '上次使用时保存的值（$ago）。此后没有收到新消息。';
  }

  @override
  String publishedFromThisApp(Object ago) {
    return '$ago由此应用发布';
  }

  @override
  String storedByTheBrokerDeliveredWhen(Object ago) {
    return '由 Broker 保存的消息，$ago送达。无法得知最初的发布时间。';
  }

  @override
  String receivedMessagesUsuallyComeEverySo(Object ago, Object usual) {
    return '$ago收到。平时每 $usual 一次，这次间隔更长。';
  }

  @override
  String receivedUsuallyEvery(Object ago, String usual) {
    String _temp0 = intl.Intl.selectLogic(usual, {
      'none': '',
      'other': '，平时每 $usual 一次',
    });
    return '$ago收到$_temp0';
  }

  @override
  String get usualInterval => '平时间隔';

  @override
  String get shortest => '最短';

  @override
  String get longest => '最长';

  @override
  String get basedOn => '依据';

  @override
  String theLastLiveMessages(Object count) {
    return '最近 $count 条实时消息';
  }

  @override
  String get nothingToChart => '没有可绘制的内容';

  @override
  String get numbersOnOffValuesAndNumeric =>
      '可以绘制数字、开/关值以及 JSON 中的数值字段。此主题没有这些内容。';

  @override
  String get field => '字段';

  @override
  String get latest => '最新';

  @override
  String get lowest => '最低';

  @override
  String get highest => '最高';

  @override
  String get average => '平均';

  @override
  String get oneValueSoFar => '目前只有一个值。';

  @override
  String selectTheLineBreaksWhereNothing(Object count, String gaps) {
    String _temp0 = intl.Intl.selectLogic(gaps, {
      'yes': '。长时间没有消息的地方曲线会断开。',
      'other': '',
    });
    return '$count 个值$_temp0';
  }

  @override
  String get holdEachValueUntilTheNext => '保持每个值直到下一个值';

  @override
  String get forTopicsThatOnlySendChanges => '适用于只在变化时发送的主题';

  @override
  String get compareWithOtherTopics => '与其他主题对比';

  @override
  String get selectATopicToSeeIts => '选择一个主题以查看其值、历史和图表';

  @override
  String theBrokerRefusedTheSubscriptionTo(Object single) {
    return 'Broker 拒绝了对 $single 的订阅。可能缺少部分主题。';
  }

  @override
  String theBrokerRefusedSubscriptionsTopicsMay(Object count) {
    return 'Broker 拒绝了 $count 个订阅。可能缺少部分主题。';
  }

  @override
  String get review => '查看';

  @override
  String get findATopic => '查找主题';

  @override
  String get sortAndExpand => '排序和展开';

  @override
  String get expandAll => '全部展开';

  @override
  String get collapseAll => '全部折叠';

  @override
  String topicLimitReachedMessagesOnOther(
    Object maxTopics,
    Object messagesOnIgnoredTopics,
  ) {
    return '已达到主题上限（$maxTopics）。其他主题的 $messagesOnIgnoredTopics 条消息只显示在消息流中。减少订阅的主题即可在此看到它们。';
  }

  @override
  String noTopicsMatch(Object query) {
    return '没有主题匹配“$query”';
  }

  @override
  String get onlyTopicsAndFriendlyNamesAre => '此处只搜索主题和显示名称。';

  @override
  String get searchPayloadsInStream => '在消息流中搜索载荷';

  @override
  String get addASubscriptionToChooseWhich => '添加订阅以选择要接收的主题。';

  @override
  String subscribedToTopicsAppearAsSoon(Object filters) {
    return '已订阅 $filters。一旦有内容发布到这些主题，主题就会出现。';
  }

  @override
  String get connectToTheBrokerToBuild => '连接到 Broker 以建立主题树。';

  @override
  String get copyValue => '复制值';

  @override
  String get valueCopied => '值已复制';

  @override
  String get giveItAFriendlyName => '设置显示名称';

  @override
  String rename2(Object path) {
    return '重命名“$path”';
  }

  @override
  String get showAsTable => '以表格显示';

  @override
  String get copyBranchAsJson => '将分支复制为 JSON…';

  @override
  String get expandEverythingBelow => '展开其下所有内容';

  @override
  String requestRebirthFrom(Object e) {
    return '向 $e 请求 Rebirth';
  }

  @override
  String sparkplugNcmdToGroup(Object g) {
    return '向组 $g 发送 Sparkplug NCMD';
  }

  @override
  String deleteRetainedBelow(Object retainedBelow) {
    return '删除其下的 $retainedBelow 条保留消息';
  }

  @override
  String get noLongerInMemory => '（已不在内存中）';

  @override
  String get collapse => '折叠';

  @override
  String get expand => '展开';

  @override
  String get onDashboard => '在仪表板上';

  @override
  String ago4(Object value) {
    return '$value前';
  }

  @override
  String savedBeforeThisSessionNothingNewer(Object ago) {
    return '上次使用时保存的值（$ago）。本次还没有收到新消息。';
  }

  @override
  String retainedStoredByTheBrokerAnd(Object ago) {
    return '保留消息：由 Broker 保存，$ago送达。无法得知最初的发布时间。';
  }

  @override
  String lastMessageTheyUsuallyComeEvery(Object ago, Object usual) {
    return '最后一条消息：$ago；平时每 $usual 到达一次。';
  }

  @override
  String received2(Object ago) {
    return '$ago收到';
  }

  @override
  String get topic2 => '1 个主题';

  @override
  String topics(Object n) {
    return '$n 个主题';
  }

  @override
  String get mqtteyeIsLocked => 'MqttEye 已锁定';

  @override
  String get unlock => '解锁';

  @override
  String get connecting => '正在连接…';

  @override
  String get publishingAsksForConfirmation => '发布前需要确认';

  @override
  String get thisAppNeverPublishesOnThis => '此应用不会向此连接发布';

  @override
  String get demo => '演示';

  @override
  String get simulatedOnThisDeviceNoNetwork => '在本机上模拟，不使用网络';

  @override
  String get certificateNotChecked => '未验证证书';

  @override
  String get anyoneOnTheNetworkCouldImpersonate => '网络上的任何人都可能冒充此 Broker';

  @override
  String qualityOfService(Object qos) {
    return '服务质量 $qos';
  }

  @override
  String get deliveredAsARetainedMessageThe => '这是 Broker 保存的保留消息，可能是较早发布的';

  @override
  String get removedFromDashboard => '已从仪表板移除';

  @override
  String get copied => '已复制';

  @override
  String get whatYouEnteredHereHasNot => '您在此输入的内容尚未保存。';

  @override
  String requestRebirthFrom2(Object edge) {
    return '向 $edge 请求 Rebirth？';
  }

  @override
  String get thisIsACommandToThe =>
      '这是发给设备的命令：\"Node Control/Rebirth = true\"。设备应重新发送其包含所有指标名称和值的 Birth 证书。';

  @override
  String get sendCommand => '发送命令';

  @override
  String rebirthRequestSentToWatchFor(Object t) {
    return 'Rebirth 请求已发送到 $t。请留意新的 NBIRTH 消息。';
  }

  @override
  String deleteRetainedMessages(Object n) {
    return '删除 $n 条保留消息？';
  }

  @override
  String ifTheBrokerHasStoredA(num n, String subtree) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '这些主题',
      one: '此主题',
    );
    String _temp1 = intl.Intl.selectLogic(subtree, {
      'yes': '\n\n以上是已知有保留消息的主题。可能还有更多：Broker 不会标记实时消息是否已存储。',
      'other': '',
    });
    return '如果 Broker 为$_temp0存储了消息，删除后所有人都无法再收到它；在有新消息发布之前，新的订阅者也收不到任何内容。$_temp1';
  }

  @override
  String deleteRequestSentTheTopicDisappears(num n) {
    return '已发送 $n 个删除请求。Broker 确认后主题会消失。';
  }

  @override
  String get friendlyName2 => '显示名称';

  @override
  String get eGKitchenSensor => '例如 厨房传感器';

  @override
  String shownInsteadOfInTheTree(Object topic) {
    return '在主题树、消息流、图表和告警中代替“$topic”显示。留空即可移除。';
  }

  @override
  String get payloadsAreIdentical => '载荷完全相同';

  @override
  String lines(Object added, Object removed) {
    return '+$added  −$removed 行';
  }

  @override
  String get showMore => '显示更多';

  @override
  String get fold => '折叠';

  @override
  String get unfold => '展开';

  @override
  String get newLabel5 => '  新增';

  @override
  String was(Object before) {
    return '  之前 $before';
  }

  @override
  String get changed4 => '  已变化';

  @override
  String get wholePayload => '整个载荷';

  @override
  String get copyPath => '复制路径';

  @override
  String get pathCopied => '路径已复制';

  @override
  String get emptyPayload => '（空载荷）';

  @override
  String text2(Object d) {
    return '已解码$d';
  }

  @override
  String asLabel(Object label) {
    return '按$label显示';
  }

  @override
  String get doNotWrapLines => '不自动换行';

  @override
  String get wrapLines => '自动换行';

  @override
  String get copyPayload => '复制载荷';

  @override
  String get copiedThePartShown => '已复制显示的部分';

  @override
  String get payloadCopied => '载荷已复制';

  @override
  String asATimestamp(Object plainDate, Object dateTime) {
    return '作为时间戳：$plainDate（$dateTime）';
  }

  @override
  String showingTheFirstExportTheMessage(Object renderLimit) {
    return '只显示前 $renderLimit。导出消息可获得全部内容。';
  }

  @override
  String get direction => '方向';

  @override
  String get publishedFromThisApp2 => '由此应用发布';

  @override
  String get delivery => '送达状态';

  @override
  String get yesTheBrokerWasAskedTo => '是，已要求 Broker 保存';

  @override
  String get no => '否';

  @override
  String get yesItMayHaveBeenPublished => '是，可能在送达之前很久就已发布';

  @override
  String get notMarkedBrokersLeaveTheMark => '未标记。Broker 不会标记实时消息。';

  @override
  String get yes => '是';

  @override
  String get messageExpiry => '消息过期时间';

  @override
  String get payloadFormat => '载荷格式';

  @override
  String couldNotDecodeThisImage(Object format) {
    return '无法解码此 $format 图片';
  }

  @override
  String imageSentAsBase64TapTo(Object format, Object count, String base64) {
    String _temp0 = intl.Intl.selectLogic(base64, {
      'yes': ' · 以 Base64 发送',
      'other': '',
    });
    return '$format 图片 · $count$_temp0 · 点击缩放';
  }

  @override
  String get thisIsARecordingNotA => '这是录制，不是 Broker';

  @override
  String get notConnectedNothingWasSent => '未连接。未发送任何内容。';

  @override
  String get sentWith => '发送方式';

  @override
  String qosRetainedTheBrokerKeepsIt(Object qos, String retain) {
    String _temp0 = intl.Intl.selectLogic(retain, {
      'yes': '保留：Broker 会为之后的订阅者保存',
      'other': '不保留',
    });
    return 'QoS $qos，$_temp0';
  }

  @override
  String get keepsPublishingUntilYouStopIt => '会持续发布，直到您停止。';

  @override
  String get dontAskForSingleMessagesFor => '5 分钟内发送单条消息不再询问';

  @override
  String get noDeliveryInformationWasRecordedFor => '没有记录此消息的送达信息。';

  @override
  String get sent3 => '已发送';

  @override
  String get handedToTheConnectionMqttNever =>
      '已交给连接发送。MQTT 从不确认 QoS 0，因此无法得知 Broker 是否收到。使用 QoS 1 可以确认。';

  @override
  String sentWithQosTheBrokerHas(Object qos) {
    return '已以 QoS $qos 发送。Broker 尚未答复。';
  }

  @override
  String get acknowledgedByBroker => 'Broker 已确认';

  @override
  String theBrokerTookTheSelectAfter(String value, String noSubscribers) {
    String _temp0 = intl.Intl.selectLogic(value, {
      'none': '',
      'other': '在 $value 毫秒后',
    });
    String _temp1 = intl.Intl.selectLogic(noSubscribers, {
      'yes': 'Broker 报告没有人订阅此主题。',
      'other': '',
    });
    return 'Broker $_temp0接收了消息。$_temp1这并不表示有设备收到或执行了它；Broker 也可能确认之后又丢弃消息。';
  }

  @override
  String reasonGiven(Object reason) {
    return '给出的原因：$reason。';
  }

  @override
  String get noAnswerFromBroker => 'Broker 没有答复';

  @override
  String noAcknowledgementWithinSTheMessage(Object inSeconds) {
    return '$inSeconds 秒内没有确认。消息仍可能已送达。';
  }

  @override
  String get outcomeUnknown => '结果未知';

  @override
  String get theConnectionEndedBeforeTheBroker =>
      '连接在 Broker 答复之前断开。消息可能已送达，也可能没有。再次发送前请检查该主题。';

  @override
  String publishingToProductionWithoutAskingLeft(Object value) {
    return '发布到生产环境不再询问，剩余 $value';
  }

  @override
  String get askAgain => '恢复询问';

  @override
  String automationsArePublishing(Object count) {
    return '$count 个自动任务正在发布';
  }

  @override
  String get stopAll => '全部停止';

  @override
  String disconnectFrom(Object name) {
    return '断开与 $name 的连接？';
  }

  @override
  String get automatedPublishingStops => '自动发布会停止。';

  @override
  String messageIsStillWaitingForThe(num waiting) {
    return '仍有 $waiting 条消息在等待 Broker，其结果将无法得知。';
  }

  @override
  String get theRecordingStaysOpenButReceives => '录制保持打开，但在您重新连接之前不会收到任何内容。';

  @override
  String chartFromToLatestLowestHighest(
    Object time,
    Object time2,
    Object value,
    Object first,
    Object first2,
  ) {
    return '$time 到 $time2 的图表，最新 $value，最低 $first，最高 $first2';
  }
}
