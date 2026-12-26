// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Malay (`ms`).
class AppLocalizationsMs extends AppLocalizations {
  AppLocalizationsMs([String locale = 'ms']) : super(locale);

  @override
  String get importConnections => 'Import sambungan';

  @override
  String get scanQrCode => 'Imbas kod QR';

  @override
  String get pasteJson => 'Import daripada papan keratan';

  @override
  String get importFile => 'Import daripada fail';

  @override
  String get importFileFormats => 'MqttEye, MQTT Explorer atau MQTTX';

  @override
  String get importHint =>
      'Tampal JSON MqttEye yang dieksport, settings.json MQTT Explorer atau eksport MQTTX';

  @override
  String get recordings => 'Rakaman';

  @override
  String get settings => 'Tetapan';

  @override
  String get newConnection => 'Sambungan baharu';

  @override
  String get addConnection => 'Tambah sambungan';

  @override
  String get cancel => 'Batal';

  @override
  String get import => 'Import';

  @override
  String get ok => 'OK';

  @override
  String get delete => 'Padam';

  @override
  String get edit => 'Edit';

  @override
  String get duplicate => 'Gandakan';

  @override
  String get checkConnection => 'Semak sambungan';

  @override
  String get shareAsQr => 'Kongsi sebagai kod QR';

  @override
  String get copyAsJson => 'Salin sebagai JSON';

  @override
  String get disconnect => 'Putuskan';

  @override
  String deleteConnectionTitle(String name) {
    return 'Padam \"$name\"?';
  }

  @override
  String importedCount(int count) {
    return '$count sambungan diimport';
  }

  @override
  String importedCountFrom(int count, String source) {
    return '$count sambungan diimport daripada $source';
  }

  @override
  String get welcomeTitle => 'Terokai broker MQTT anda';

  @override
  String get welcomeMessage =>
      'Lihat setiap topik sebagai pepohon langsung, periksa dan cartakan apa yang dihantar peranti, dan terbitkan mesej untuk mengujinya.';

  @override
  String get tabTopics => 'Topik';

  @override
  String get tabStream => 'Strim';

  @override
  String get tabPublish => 'Terbit';

  @override
  String get tabDashboard => 'Papan';

  @override
  String get clearAllData => 'Kosongkan semua data';

  @override
  String get compareTopics => 'Bandingkan topik';

  @override
  String get quietTopics => 'Topik senyap';

  @override
  String get payloadChecks => 'Semakan payload';

  @override
  String get autoResponders => 'Penjawab automatik';

  @override
  String get mapView => 'Peta';

  @override
  String get snapshots => 'Snapshot';

  @override
  String get tableView => 'Paparan jadual';

  @override
  String get setUpDevices => 'Sediakan peranti';

  @override
  String get payloadDecoders => 'Penyahkod payload';

  @override
  String get editConnection => 'Edit sambungan';

  @override
  String get tabTools => 'Alat';

  @override
  String get connect => 'Sambung';

  @override
  String get pauseView => 'Jeda paparan';

  @override
  String get resumeView => 'Sambung semula paparan';

  @override
  String get switchBroker => 'Tukar broker';

  @override
  String get allConnections => 'Semua sambungan';

  @override
  String get subscriptions => 'Langganan';

  @override
  String get startRecording => 'Rakam mesej';

  @override
  String get stopRecording => 'Hentikan rakaman';

  @override
  String get alerts => 'Amaran';

  @override
  String get statistics => 'Statistik';

  @override
  String get sequences => 'Urutan';

  @override
  String get exportMessages => 'Eksport mesej';

  @override
  String get toolsInvestigate => 'Siasat';

  @override
  String get toolsRecord => 'Rakam dan main semula';

  @override
  String get toolsWatch => 'Pantau';

  @override
  String get toolsSimulate => 'Simulasi';

  @override
  String get toolsConfigure => 'Persediaan';

  @override
  String get statisticsHint =>
      'Trafik, topik paling sibuk, beban broker, log sambungan';

  @override
  String get quietTopicsHint => 'Peranti yang berhenti menghantar';

  @override
  String get compareTopicsHint => 'Beberapa nilai pada satu carta';

  @override
  String get tableViewHint => 'Satu baris bagi setiap peranti';

  @override
  String get snapshotsHint => 'Apa yang berubah sejak saat yang disimpan';

  @override
  String get mapViewHint => 'Topik yang mengandungi kedudukan';

  @override
  String get recordingHint => 'Simpan semua yang diterima ke dalam fail';

  @override
  String get recordingsHint =>
      'Buka, kongsi atau main semula trafik yang disimpan';

  @override
  String get alertsHint => 'Maklumkan saya apabila nilai melepasi had';

  @override
  String get payloadChecksHint => 'Cari payload yang rosak atau di luar julat';

  @override
  String get sequencesHint => 'Terbitkan beberapa mesej mengikut turutan';

  @override
  String get autoRespondersHint => 'Jawab mesej seperti peranti';

  @override
  String get subscriptionsHint => 'Topik yang diterima';

  @override
  String get payloadDecodersHint => 'Tukar payload binari kepada nilai';

  @override
  String get setUpDevicesHint =>
      'Jubin papan pemuka untuk Home Assistant, Zigbee2MQTT dan Tasmota';

  @override
  String get exportMessagesHint => 'JSON atau CSV bagi strim';

  @override
  String get checkConnectionHint =>
      'Uji setiap langkah daripada DNS hingga penerbitan';

  @override
  String get demoTitle => 'Cuba demo';

  @override
  String get demoHint =>
      'Peranti simulasi dalam aplikasi. Tiada rangkaian, tiada persediaan.';

  @override
  String get publicBrokers => 'Broker ujian awam';

  @override
  String get publicBrokersHint =>
      'Dikongsi dengan semua orang. Bukan untuk data peribadi.';

  @override
  String get more => 'Lagi';

  @override
  String get nowShort => 'kini';

  @override
  String unitSeconds(Object n) {
    return '$n s';
  }

  @override
  String unitMinutes(Object n) {
    return '$n min';
  }

  @override
  String unitHours(Object n) {
    return '$n jam';
  }

  @override
  String unitDays(Object n) {
    return '$n hari';
  }

  @override
  String topicCount(num count, Object shown) {
    return '$shown topik';
  }

  @override
  String messageCount(num count, Object shown) {
    return '$shown mesej';
  }

  @override
  String sequenceRound(Object round) {
    return ', pusingan $round';
  }

  @override
  String sequenceRoundOf(Object round, Object rounds) {
    return ', pusingan $round daripada $rounds';
  }

  @override
  String get emptyPlaceholder => '(kosong)';

  @override
  String get language => 'Bahasa';

  @override
  String get languageSystem => 'Bahasa sistem';

  @override
  String activeRules(num count) {
    return '$count peraturan aktif';
  }

  @override
  String checkCount(num count) {
    return '$count semakan';
  }

  @override
  String sequenceCount(num count) {
    return '$count urutan';
  }

  @override
  String activeCount(Object count) {
    return '$count aktif';
  }

  @override
  String decoderCount(num count) {
    return '$count penyahkod';
  }

  @override
  String decoderNamed(Object name) {
    return 'Penyahkod: $name';
  }

  @override
  String get kindText => 'teks';

  @override
  String get kindBinary => 'binari';

  @override
  String get wholeValue => '(nilai)';

  @override
  String get statLast => 'terkini';

  @override
  String get statMin => 'min';

  @override
  String get statMax => 'maks';

  @override
  String get offShort => 'dimatikan';

  @override
  String get recordingState => 'Merakam';

  @override
  String get repeatOnce => 'sekali';

  @override
  String get pageNameHint => 'cth. Garaj';

  @override
  String get bytesLabel => 'Bait';

  @override
  String get fileLabel => 'Fail';

  @override
  String get reconnecting => 'Menyambung semula';

  @override
  String inTime(Object time) {
    return 'dalam $time';
  }

  @override
  String get backgroundEndedTitle => 'Sambungan latar belakang telah tamat';

  @override
  String get backgroundEndedByAndroid =>
      'Android menamatkannya: mulai versi 15, ia hanya membenarkan 6 jam sehari. Tiada apa-apa diterima dan tiada amaran dicetuskan sehingga anda membuka MqttEye.';

  @override
  String get backgroundNotStarted =>
      'Android tidak membenarkan sambungan latar belakang. MqttEye hanya menerima semasa ia dibuka.';

  @override
  String backgroundReconnecting(Object name) {
    return 'Menyambung semula ke $name';
  }

  @override
  String backgroundConnectedOf(Object n, Object count) {
    return 'Bersambung ke $n daripada $count broker';
  }

  @override
  String get alertsOnlyWhileOpenIos =>
      'Amaran hanya dicetuskan semasa MqttEye dibuka: iOS menjeda aplikasi di latar belakang.';

  @override
  String get alertsOnlyWhileOpen =>
      'Amaran hanya dicetuskan semasa MqttEye dibuka.';

  @override
  String get stayConnectedAction => 'Kekal bersambung';

  @override
  String get alertsNotificationsOff =>
      'Pemberitahuan dimatikan untuk MqttEye, jadi amaran hanya dipaparkan dalam aplikasi. Benarkannya dalam tetapan sistem.';

  @override
  String get automationStoppedBySettings =>
      'Penerbitan automatik dihentikan kerana tetapan sambungan telah berubah.';

  @override
  String get brokerDoesNotAnswer => 'Broker tidak lagi menjawab';

  @override
  String get checkUsedOwnClientId =>
      'Disemak dengan Client ID tersendiri supaya sambungan anda dan mesej yang tersimpan tidak terganggu.';

  @override
  String get checkUsedOwnClientIdRefused =>
      'Semakan menggunakan Client ID tersendiri supaya sambungan anda tidak terganggu, tetapi broker menolaknya. Sesetengah broker hanya menerima Client ID yang berdaftar. Ini tidak bermakna sambungan anda bermasalah. Untuk menyemak dengan Client ID sambungan itu, putuskan sambungan dahulu.';

  @override
  String get checkInconclusive => 'Log masuk tidak disemak';

  @override
  String get checkInconclusiveDetail =>
      'Broker boleh dihubungi. Log masuk tidak disemak supaya sambungan anda yang sedang dibuka tidak terganggu.';

  @override
  String get passwordsAndKeysAreKept =>
      'Sandaran ini tidak mengandungi kata laluan atau kunci; yang ada pada peranti ini dikekalkan.';

  @override
  String get passphraseTooShort =>
      'Gunakan sekurang-kurangnya 10 aksara, misalnya beberapa patah perkataan.';

  @override
  String get importedRepliesAreOff =>
      'Sambungan ini mempunyai penjawab automatik yang menerbitkan mesej sendiri. Ia dimatikan; semak dahulu sebelum menghidupkannya.';

  @override
  String connectionsUnreadable(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sambungan yang disimpan',
    );
    return '$_temp0 tidak dapat dibaca. Tiada apa-apa dipadamkan: data disimpan sekiranya versi yang lebih baharu dapat membacanya. Jika anda ada sandaran, pulihkannya dalam Tetapan.';
  }

  @override
  String copyOf(Object name) {
    return '$name (salinan)';
  }

  @override
  String get qrContents =>
      'Imbas dengan MqttEye (Lagi, kemudian Imbas kod QR). Ia mengandungi alamat, nama pengguna dan mesej yang disimpan. Kata laluan dan kunci peribadi tidak disertakan, termasuk yang ditemui dalam mesej yang disimpan.';

  @override
  String get exportContents =>
      'Menyalin JSON ke papan klip: alamat, nama pengguna, papan pemuka dan mesej yang disimpan. Kata laluan dan kunci ditinggalkan, termasuk yang dikenal pasti dalam mesej yang disimpan. Semak sendiri nota dan teks.';

  @override
  String get backupContents =>
      'Kata laluan dan kunci hanya disertakan jika disulitkan dengan frasa laluan. Anda memerlukannya untuk memulihkannya; ia tidak boleh didapatkan semula. Selebihnya, seperti alamat, nama pengguna dan mesej yang disimpan, boleh dibaca dalam fail itu.';

  @override
  String get discard => 'Buang';

  @override
  String get discardUnreadable => 'Buang sambungan yang tidak dapat dibaca?';

  @override
  String get discardUnreadableDetail =>
      'Ia akan dipadamkan daripada peranti ini selama-lamanya.';

  @override
  String get connectionLostNoAlerts => 'Sambungan terputus';

  @override
  String connectionLostNoAlertsDetail(Object name) {
    return 'Tiada amaran daripada $name sehingga ia bersambung semula.';
  }

  @override
  String get alertHiddenContent =>
      'Satu amaran telah dicetuskan. Buka MqttEye untuk melihatnya.';

  @override
  String get checkingPassphrase => 'Menyemak frasa laluan…';

  @override
  String pausedAtStillReceiving(Object time) {
    return 'Dijeda pada $time. Mesej masih diterima.';
  }

  @override
  String get retainedDeleteRequested =>
      'Ya, dan kosong: broker diminta memadam mesej yang disimpannya';

  @override
  String get yourTextWasReplaced => 'Teks yang anda taip telah digantikan.';

  @override
  String get connectingWorksPublishingNotTried =>
      'Sambungan berfungsi. Penerbitan tidak dicuba. Amaran (jika ada) disenaraikan di bawah.';

  @override
  String get hostNameNotFound =>
      'Nama hos tidak ditemui. Semak ejaan dan rangkaian anda.';

  @override
  String get nothingAnswersOnThisPort =>
      'Sambungan ditolak: tiada apa-apa menjawab pada port ini.';

  @override
  String get brokerClosedTheConnection => 'Broker menutup sambungan.';

  @override
  String get brokerCannotBeReached =>
      'Broker tidak dapat dicapai daripada rangkaian ini.';

  @override
  String get portMayExpectTls =>
      'Port ini mungkin memerlukan sambungan yang disulitkan: cuba MQTT dengan TLS.';

  @override
  String get receivedAt => 'Masa terima';

  @override
  String get repliesPausedAfterBreak =>
      'Balasan dijeda: sambungan ke broker pengeluaran ini terputus. Benarkan semula dalam Pembalas automatik.';

  @override
  String get backgroundEndedNote =>
      'Android menamatkan sambungan latar belakang semasa aplikasi ditutup. Mesej dan amaran sejak itu mungkin tiada.';

  @override
  String importedPlaceholders(Object mark) {
    return 'Sesetengah mesej mengandungi $mark di tempat kata laluan atau kod yang ditinggalkan. Isikannya sebelum menghantar.';
  }

  @override
  String passwordsNotStored(num count) {
    return 'Kata laluan atau kunci bagi $count sambungan tidak dapat disimpan. Ia kekal sehingga aplikasi ditutup.';
  }

  @override
  String get resetSecureStorage => 'Tetapkan semula storan selamat';

  @override
  String get resetSecureStorageDetail =>
      'Peranti tidak lagi dapat membaca atau menulis storan yang menyimpan kata laluan dan kunci, contohnya selepas kunci skrin ditukar. Tetapan semula memadamkan kandungannya. Apa yang masih diketahui oleh aplikasi disimpan semula; masukkan selebihnya dalam setiap sambungan.';

  @override
  String get reset => 'Tetapkan semula';

  @override
  String get secureStorageStillFails => 'Storan selamat masih tidak berfungsi.';

  @override
  String get brokerDoesNotAnswerLogin =>
      'Broker menerima sambungan tetapi tidak menjawab log masuk. Ia mungkin terlalu sibuk, atau bukan broker MQTT.';

  @override
  String get sendPlaceholderTitle => 'Hantar tanpa kata laluan?';

  @override
  String sendPlaceholderDetail(Object mark) {
    return 'Mesej mengandungi $mark, yang menggantikan kata laluan atau kod yang ditinggalkan semasa dikongsi. Ia akan dihantar begini.';
  }

  @override
  String get publishAnyway => 'Hantar juga';

  @override
  String get sameValuesOtherFormat => 'Nilai sama, cuma ditulis berbeza.';

  @override
  String get deleteRetainedLocalToo =>
      'Sejarah topik pada peranti ini juga dipadamkan.';

  @override
  String get messageTooLarge =>
      'MQTT tidak dapat menghantar mesej sebesar ini.';

  @override
  String get compactRows => 'Baris padat';

  @override
  String get compactRowsHint =>
      'Satu baris bagi setiap topik dan mesej supaya lebih banyak muat pada skrin';

  @override
  String get formatShort => 'Format';

  @override
  String get placeholderShort => 'Pemegang tempat';

  @override
  String get repeatMenu => 'Ulang…';

  @override
  String get repeatTitle => 'Ulang mesej ini';

  @override
  String get repeatExplained =>
      'Menghantarnya berulang kali sehingga anda berhentikannya. Perubahan selepas itu tidak diambil kira.';

  @override
  String get savedMessagesEmpty =>
      'Simpan mesej untuk menghantarnya semula kemudian dengan satu ketikan.';

  @override
  String get toolsNow => 'Sekarang';

  @override
  String get toolsFindProblem => 'Cari masalah';

  @override
  String get toolsLookAtData => 'Lihat data';

  @override
  String get toolsWatchRecord => 'Pantau dan rakam';

  @override
  String get toolsAutomate => 'Hantar secara automatik';

  @override
  String get exportEmpty => 'Strim kosong';

  @override
  String get payloadEncoding => 'Format payload';

  @override
  String get terms => 'MQTT dalam sebelas istilah';

  @override
  String get termsHint =>
      'Baharu dengan MQTT? Maksud istilah dalam aplikasi ini.';

  @override
  String get termsLink => 'Apakah maksud istilah ini?';

  @override
  String get termBroker =>
      'Pelayan di tengah. Peranti menghantar mesej kepadanya, dan ia menyampaikannya kepada semua yang melanggan.';

  @override
  String get termTopic =>
      'Alamat sesuatu mesej. Aras dipisahkan dengan /, seperti hall/pump/pressure. Topik tidak perlu dicipta dahulu: terbitkan sahaja.';

  @override
  String get termSubscriptionTitle => 'Langganan dan aksara bebas';

  @override
  String get termSubscription =>
      'Memberitahu broker topik yang anda mahu. + mewakili satu aras, # mewakili semua di bawahnya: hall/+/pressure, hall/#';

  @override
  String get termPayload =>
      'Kandungan mesej, selalunya nombor, perkataan atau JSON. MQTT sendiri tidak melihat isinya.';

  @override
  String get termQos =>
      'Tahap jaminan semasa mesej diserahkan antara klien dengan broker. 0: dihantar sekali, tidak pernah disahkan. 1: disahkan, mungkin tiba dua kali. 2: disahkan, tiba sekali sahaja. Tiada satu pun bermaksud peranti telah menerima atau melaksanakannya.';

  @override
  String get termRetainedTitle => 'Mesej retained';

  @override
  String get termRetained =>
      'Broker menyimpan mesej retained terakhir bagi setiap topik dan memberikannya kepada sesiapa yang melanggan kemudian, jadi ia mungkin sudah lama. Mesej retained yang kosong memadamkannya.';

  @override
  String get termClientId =>
      'Nama sesuatu sambungan pada broker. Jika dua sambungan menggunakan nama yang sama, broker menutup yang lebih lama.';

  @override
  String get termSessionTitle => 'Sesi dan mula bersih';

  @override
  String get termSession =>
      'Apabila mula bersih (sesi bersih) dimatikan, broker boleh mengingati langganan anda dan menyimpan mesej QoS 1 dan 2 semasa anda tiada.';

  @override
  String get termKeepAlive =>
      'Kekerapan sambungan yang senyap menunjukkan bahawa ia masih ada. Jika broker tidak menerima apa-apa selama satu setengah kali tempoh itu, ia menamatkan sambungan.';

  @override
  String get termWill =>
      'Mesej yang ditinggalkan lebih awal kepada broker. Ia diterbitkan apabila sambungan terputus tanpa pemberitahuan; banyak peranti melaporkan \"luar talian\" dengan cara ini.';

  @override
  String get termSys =>
      'Topik tempat sesetengah broker menerbitkan statistik tentang dirinya. Tidak semua broker memilikinya, dan banyak yang menyembunyikannya.';

  @override
  String get theDeviceKeyIsNotValid => 'Kunci peranti bukan Base64 yang sah';

  @override
  String get version => 'Versi';

  @override
  String get uptime => 'Masa beroperasi';

  @override
  String get clientsConnected => 'Klien bersambung';

  @override
  String get clientsTotal => 'Jumlah klien';

  @override
  String get retainedMessages => 'Mesej retained';

  @override
  String get messagesIn => 'Mesej masuk';

  @override
  String get messagesOut => 'Mesej keluar';

  @override
  String get dataIn => 'Data masuk';

  @override
  String get dataOut => 'Data keluar';

  @override
  String get messagesReceived => 'Mesej diterima';

  @override
  String get messagesSent => 'Mesej dihantar';

  @override
  String get heap => 'Memori heap';

  @override
  String get thisIsNotPemTextIt =>
      'Ini bukan teks PEM. Teks itu sepatutnya bermula dengan -----BEGIN.';

  @override
  String get thisIsAPrivateKeyNot => 'Ini kunci peribadi, bukan sijil.';

  @override
  String get thisIsACertificateNotA => 'Ini sijil, bukan kunci peribadi.';

  @override
  String get theEndIsMissing => 'Bahagian akhirnya tiada.';

  @override
  String get thisKeyDoesNotBelongTo =>
      'Kunci ini bukan milik sijil klien tersebut.';

  @override
  String get theKeyIsEncryptedEnterIts =>
      'Kunci ini disulitkan; masukkan kata laluannya di bawah.';

  @override
  String get theKeyCouldNotBeRead =>
      'Kunci tidak dapat dibaca. Adakah ia lengkap, dan adakah ia perlukan kata laluan?';

  @override
  String get theCertificateCouldNotBeRead =>
      'Sijil tidak dapat dibaca. Adakah ia lengkap?';

  @override
  String get noCertificateOrPrivateKeyFound =>
      'Tiada sijil atau kunci peribadi dalam fail itu';

  @override
  String get unrecognisedCertificateFormat => 'Format sijil tidak dikenali';

  @override
  String get zigbeeDevice => 'Peranti Zigbee';

  @override
  String ago(Object s) {
    return '$s lalu';
  }

  @override
  String couldNotReadLoadItAgain(Object name, Object what) {
    return '$name: $what tidak dapat dibaca, muatkan semula dalam editor.';
  }

  @override
  String get aCertificate => 'sijil';

  @override
  String mqttIsNotSupportedUsing(Object name) {
    return '$name: MQTT 3.1 tidak disokong, 3.1.1 digunakan.';
  }

  @override
  String get caCertificate => 'sijil CA';

  @override
  String get clientCertificate => 'sijil klien';

  @override
  String get clientKey => 'kunci klien';

  @override
  String theIsAFileOnAnother(Object name, Object label, Object v) {
    return '$name: $label ialah fail pada komputer lain ($v); muatkan semula dalam editor.';
  }

  @override
  String sAgo(Object inSeconds) {
    return '$inSeconds saat lalu';
  }

  @override
  String mAgo(Object inMinutes) {
    return '$inMinutes minit lalu';
  }

  @override
  String hAgo(Object inHours) {
    return '$inHours jam lalu';
  }

  @override
  String dAgo(Object inDays) {
    return '$inDays hari lalu';
  }

  @override
  String get auto => 'Auto';

  @override
  String get text => 'Teks';

  @override
  String moreBytes(Object count) {
    return '… $count bait lagi';
  }

  @override
  String get notAValidProtobufMessage => '(bukan mesej protobuf yang sah)';

  @override
  String get notValidCbor => '(bukan CBOR yang sah)';

  @override
  String get notValidMessagepack => '(bukan MessagePack yang sah)';

  @override
  String image(Object f, Object count) {
    return '[imej $f · $count]';
  }

  @override
  String invalidJson(Object e) {
    return 'JSON tidak sah: $e';
  }

  @override
  String get invalidHexString => 'Teks hex tidak sah';

  @override
  String get invalidBase64String => 'Teks Base64 tidak sah';

  @override
  String expected(Object r) {
    return 'Format yang dijangka: $r';
  }

  @override
  String metricMustBeANumberBool(Object name) {
    return 'Metrik \"$name\" mesti nombor, bool atau teks';
  }

  @override
  String get seqMustBeANumber => '\"seq\" mesti nombor';

  @override
  String placeholders(Object value) {
    return 'Pemegang tempat: $value';
  }

  @override
  String get boolean => 'Boolean';

  @override
  String invalidSparkplugPayload(Object e) {
    return 'Payload Sparkplug tidak sah: $e';
  }

  @override
  String get topicFilterCannotBeEmpty => 'Penapis topik tidak boleh kosong';

  @override
  String get topicFilterCannotContainNul =>
      'Penapis topik tidak boleh mengandungi NUL';

  @override
  String get mustOccupyAnEntireLevel => '\'#\' mesti mengisi satu aras penuh';

  @override
  String get mustBeTheLastLevel => '\'#\' mesti berada di aras terakhir';

  @override
  String get mustOccupyAnEntireLevel2 => '\'+\' mesti mengisi satu aras penuh';

  @override
  String get topicCannotBeEmpty => 'Topik tidak boleh kosong';

  @override
  String get wildcardsAreNotAllowedWhenPublishing =>
      'Aksara bebas tidak dibenarkan semasa menerbitkan';

  @override
  String get topicCannotContainNul => 'Topik tidak boleh mengandungi NUL';

  @override
  String get name => 'Nama';

  @override
  String get recentlyUpdated => 'Baru dikemas kini';

  @override
  String get mostMessages => 'Mesej terbanyak';

  @override
  String get anyMessage => 'Sebarang mesej';

  @override
  String get valueChanged => 'Nilai berubah';

  @override
  String get equals => 'Sama dengan';

  @override
  String get doesNotEqual => 'Tidak sama dengan';

  @override
  String get contains => 'Mengandungi';

  @override
  String get greaterThan => 'Lebih daripada';

  @override
  String get lessThan => 'Kurang daripada';

  @override
  String get noMessageFor => 'Tiada mesej selama';

  @override
  String anyMessageOn(Object subject) {
    return 'Sebarang mesej pada $subject';
  }

  @override
  String changed(Object subject) {
    return '$subject berubah';
  }

  @override
  String contains2(Object subject, Object value) {
    return '$subject mengandungi \"$value\"';
  }

  @override
  String noMessageForMin(Object topicFilter, Object value) {
    return '$topicFilter: tiada mesej selama $value minit';
  }

  @override
  String get genericMqtt => 'MQTT umum';

  @override
  String get anyBrokerOverTcpTlsOr =>
      'Sebarang broker melalui TCP, TLS atau WebSocket';

  @override
  String get mutualTlsWithADeviceCertificate =>
      'TLS dua hala dengan sijil peranti';

  @override
  String get hostYourAccountEndpointEG =>
      'Hos: titik akhir akaun anda, cth. abc123-ats.iot.eu-west-1.amazonaws.com (konsol AWS IoT → Settings).\nMuatkan sijil peranti dan kunci peribadi yang dimuat turun semasa anda mencipta \"thing\" itu. Amazon Root CA 1 dipercayai secara lalai.\nPort 8883 ialah port biasa; port 443 dapat melepasi tembok api dengan ALPN \"x-amzn-mqtt-ca\" (sudah ditetapkan).\nClient ID mesti dibenarkan oleh dasar IoT, biasanya nama \"thing\" itu. AWS tidak menerima langganan kepada \"#\".';

  @override
  String get deviceIdSasTokenGeneratedFrom =>
      'ID peranti + token SAS yang dijana daripada kunci peranti';

  @override
  String get hostYourHubAzureDevicesNet =>
      'Hos: <hub-anda>.azure-devices.net. Client ID: ID peranti.\nTampal kunci utama peranti (IoT Hub → Devices → peranti anda). Token SAS baharu dijana setiap kali menyambung.\nTerbitkan mesej peranti-ke-awan ke devices/<id-peranti>/messages/events/. Mesej awan-ke-peranti, respons twin dan kaedah terus tiba melalui langganan yang telah diisi. IoT Hub tidak membenarkan \"#\".';

  @override
  String get tlsWithUsernamePassword =>
      'TLS dengan nama pengguna dan kata laluan';

  @override
  String get hostTheClusterUrlFromThe =>
      'Hos: URL kluster daripada konsol HiveMQ Cloud, cth. abc123.s1.eu.hivemq.cloud. Cipta kelayakan di bawah Access Management.';

  @override
  String get hostTheDeploymentAddressFromThe =>
      'Hos: alamat deployment daripada konsol EMQX Cloud. Tambah kelayakan di bawah Access Control. Deployment Serverless hanya menerima TLS (8883) atau WebSocket selamat (8084).';

  @override
  String get mosquittoAddOnOnYourLocal =>
      'Add-on Mosquitto pada rangkaian tempatan anda';

  @override
  String get hostYourHomeAssistantAddressE =>
      'Hos: alamat Home Assistant anda, cth. homeassistant.local atau IP-nya. Gunakan pengguna Home Assistant (atau log masuk add-on) sebagai nama pengguna dan kata laluan.';

  @override
  String get localMosquitto => 'Mosquitto tempatan';

  @override
  String get plainTcpOnYourLan => 'TCP biasa pada LAN anda';

  @override
  String get mosquittoOnlyAllowsAnonymousClientsWhen =>
      'Mosquitto 2 hanya membenarkan klien tanpa nama jika dikonfigurasikan dengan \"allow_anonymous true\"; jika tidak, tetapkan nama pengguna dan kata laluan.';

  @override
  String get secureWebsocket => 'WebSocket selamat';

  @override
  String get usernamePassword => 'Nama pengguna & kata laluan';

  @override
  String get azureIotHubSasToken => 'Token SAS Azure IoT Hub';

  @override
  String get sendRetainedOnSubscribe =>
      'Hantar mesej retained semasa melanggan';

  @override
  String get sendRetainedOnlyIfNewSubscription =>
      'Hantar mesej retained hanya untuk langganan baharu';

  @override
  String get neverSendRetained => 'Jangan hantar mesej retained';

  @override
  String get simulatedOnThisDevice => 'Disimulasikan pada peranti ini';

  @override
  String get connection => 'Sambungan';

  @override
  String get demoWorkspace => 'Ruang kerja demo';

  @override
  String get livingRoom => 'Ruang tamu';

  @override
  String get lamp => 'Lampu';

  @override
  String get pumpPressure => 'Tekanan pam';

  @override
  String get hivemqPublicBroker => 'Broker awam HiveMQ';

  @override
  String get eclipseMosquittoTest => 'Ujian Eclipse Mosquitto';

  @override
  String get emqxPublicBroker => 'Broker awam EMQX';

  @override
  String get binaryStruct => 'Struktur binari';

  @override
  String get fixedLayoutOfIntegersFloatsSensors =>
      'Susun atur tetap integer/float (sensor, LoRaWAN)';

  @override
  String get delimitedText => 'Teks dengan pemisah';

  @override
  String get eG2345OkSplit => 'cth. 23.5,45,OK dipecahkan kepada medan bernama';

  @override
  String get regularExpression => 'Ungkapan nalar (regex)';

  @override
  String get namedGroupsBecomeFields => 'Kumpulan bernama menjadi medan';

  @override
  String get keyValue => 'Kunci = nilai';

  @override
  String get eGTemp21Hum40 => 'cth. temp=21.5;hum=40';

  @override
  String get rawPayloadBytes => 'Bait payload mentah';

  @override
  String get payloadIsHexText => 'Payload ialah teks hex';

  @override
  String get payloadIsBase64Text => 'Payload ialah teks Base64';

  @override
  String get base64InAJsonField => 'Base64 dalam medan JSON';

  @override
  String get hexInAJsonField => 'Hex dalam medan JSON';

  @override
  String onLabel(Object label, Object topicFilter) {
    return '$label pada $topicFilter';
  }

  @override
  String get invalidHex => 'Hex tidak sah';

  @override
  String get value => 'Nilai';

  @override
  String get latestValueWithTrend => 'Nilai terkini dengan trend';

  @override
  String get gauge => 'Tolok';

  @override
  String get dialBetweenMinAndMax => 'Dail antara min dan maks';

  @override
  String get switchLabel => 'Suis';

  @override
  String get onOffStateWithASwitch => 'Keadaan hidup/mati dengan suis';

  @override
  String get button => 'Butang';

  @override
  String get publishesAFixedPayload => 'Menerbitkan payload tetap';

  @override
  String get slider => 'Gelangsar';

  @override
  String get publishesANumber => 'Menerbitkan nombor';

  @override
  String get textInput => 'Input teks';

  @override
  String get typeAndSendAPayload => 'Taip dan hantar payload';

  @override
  String get chart => 'Carta';

  @override
  String get historyOfANumericValue => 'Sejarah nilai angka';

  @override
  String get image2 => 'Imej';

  @override
  String get latestPictureEGACamera => 'Gambar terkini, cth. petikan kamera';

  @override
  String get any => 'Apa-apa';

  @override
  String get number => 'Nombor';

  @override
  String get object => 'Objek';

  @override
  String get list => 'Senarai';

  @override
  String sizeIsOver(Object size, Object maxBytes) {
    return 'Saiz $size melebihi $maxBytes';
  }

  @override
  String get notValidJson => 'Bukan JSON yang sah';

  @override
  String missing(Object path) {
    return '$path: tiada';
  }

  @override
  String expectedGot(Object path, Object toLowerCase, Object toLowerCase2) {
    return '$path: dijangka $toLowerCase, diterima $toLowerCase2';
  }

  @override
  String isBelow(Object path, Object v, Object min) {
    return '$path: $v di bawah $min';
  }

  @override
  String isAbove(Object path, Object v, Object max) {
    return '$path: $v melebihi $max';
  }

  @override
  String isNotOneOf(Object path, Object v, Object join) {
    return '$path: \"$v\" bukan salah satu daripada $join';
  }

  @override
  String get newSequence => 'Urutan baharu';

  @override
  String get responseTopic => 'topik respons';

  @override
  String get view => 'Lihat';

  @override
  String get alertsFromYourMqttRules => 'Amaran daripada peraturan MQTT anda';

  @override
  String get unlockMqtteye => 'Buka kunci MqttEye';

  @override
  String get setUpAFingerprintFaceUnlock =>
      'Sediakan dahulu cap jari, buka kunci muka atau kunci skrin pada telefon ini.';

  @override
  String get turnOnAppLock => 'Hidupkan kunci aplikasi';

  @override
  String get notVerifiedAppLockStaysOff =>
      'Tidak disahkan; kunci aplikasi kekal dimatikan.';

  @override
  String dashboard(Object host) {
    return 'Papan pemuka · $host';
  }

  @override
  String get notAnMqtteyeBackup => 'Bukan sandaran MqttEye';

  @override
  String get backupFromANewerVersionOf =>
      'Sandaran daripada versi MqttEye yang lebih baharu';

  @override
  String get wrongPassphrase => 'Frasa laluan salah';

  @override
  String get theEncryptedPartOfTheBackup =>
      'Bahagian sandaran yang disulitkan telah rosak';

  @override
  String get productionConnectionConfirmFirstNothingWas =>
      'Sambungan pengeluaran: sahkan dahulu. Tiada apa-apa dihantar.';

  @override
  String reconnectingConnectingToAsMqtt(
    Object uri,
    Object clientId,
    Object label,
    String isReconnect,
  ) {
    String _temp0 = intl.Intl.selectLogic(isReconnect, {
      'yes': 'Menyambung semula',
      'other': 'Menyambung',
    });
    return '$_temp0 ke $uri sebagai \"$clientId\" (MQTT $label)';
  }

  @override
  String skippedAPacketThatIsNot(Object error) {
    return 'Paket yang tidak sah dilangkau: $error';
  }

  @override
  String get connected => 'Bersambung';

  @override
  String repeatingStoppedAfterMessageMessagesThe(Object topic, num sent) {
    return 'Ulangan $topic berhenti selepas $sent mesej: sambungan terputus. Ia tidak bermula semula dengan sendirinya.';
  }

  @override
  String reconnectingInS(Object delay) {
    return 'Menyambung semula dalam $delay s';
  }

  @override
  String get disconnected => 'Terputus';

  @override
  String checkFailed(Object displayName) {
    return 'Semakan gagal: $displayName';
  }

  @override
  String autoResponderPausedMoreThanReplies(
    Object displayName,
    Object responderBurstLimit,
  ) {
    return 'Penjawab automatik \"$displayName\" dijeda: lebih daripada $responderBurstLimit jawapan sesaat (gelung jawapan?)';
  }

  @override
  String autoResponderNoValidReplyTopic(Object displayName, Object topic) {
    return 'Penjawab automatik \"$displayName\": tiada topik jawapan yang sah untuk $topic';
  }

  @override
  String autoResponderReplyFailed(Object e) {
    return 'Jawapan automatik gagal: $e';
  }

  @override
  String get aResponseTopicIsRequired => 'Topik respons diperlukan';

  @override
  String get theResponseTopicMustNotContain =>
      'Topik respons tidak boleh mengandungi aksara bebas';

  @override
  String theBrokerRefusedASubscriptionTo(Object responseTopic) {
    return 'Broker menolak langganan kepada $responseTopic';
  }

  @override
  String recordingStoppedTheDeviceCouldNot(Object writeError, num messages) {
    return 'Rakaman berhenti: peranti tidak dapat menyimpan lagi ($writeError). $messages mesej telah disimpan.';
  }

  @override
  String get writeError => 'ralat menulis';

  @override
  String recordingTo(Object name) {
    return 'Merakam ke $name';
  }

  @override
  String recordingStoppedMessageMessagesIn(num messages, Object name) {
    return 'Rakaman berhenti: $messages mesej dalam $name';
  }

  @override
  String recordingStoppedAtItsSizeLimit(num messages) {
    return 'Rakaman berhenti pada had saiznya. $messages mesej telah disimpan.';
  }

  @override
  String loadedMessageMessagesFrom(num n, Object last) {
    return '$n mesej dimuatkan daripada $last';
  }

  @override
  String alert(Object displayName, Object value) {
    return 'Amaran: $displayName ($value)';
  }

  @override
  String get nothingReceivedSinceConnecting =>
      'tiada apa-apa diterima sejak bersambung';

  @override
  String silentSince(Object last) {
    return 'senyap sejak $last';
  }

  @override
  String get notConnected => 'Tidak bersambung';

  @override
  String brokerRefusedTheMessageTo(Object topic, Object reason) {
    return 'Broker menolak mesej ke $topic: $reason';
  }

  @override
  String repeatingStoppedTheBrokerRefusedThe(Object topic) {
    return 'Ulangan $topic berhenti: broker menolak mesej itu.';
  }

  @override
  String publishedMessagePublishedMessagesHadNo(num count) {
    return '$count mesej yang diterbitkan belum dijawab oleh broker apabila sambungan tamat';
  }

  @override
  String repeatingStopped(Object topic, Object e) {
    return 'Ulangan $topic berhenti: $e';
  }

  @override
  String repeatingEveryMs(Object topic, Object every) {
    return 'Mengulang $topic setiap $every ms';
  }

  @override
  String repeatingStoppedAfterMessageMessages(num sent) {
    return 'Ulangan berhenti selepas $sent mesej';
  }

  @override
  String repeatingSent(Object topic, Object sent) {
    return 'Mengulang $topic · $sent dihantar';
  }

  @override
  String sequence(Object name) {
    return 'Urutan \"$name\"';
  }

  @override
  String autoRespondersOnSent(Object b) {
    return 'Penjawab automatik hidup · $b dihantar';
  }

  @override
  String clearedRetainedMessageOn(Object topic) {
    return 'Mesej retained pada $topic dikosongkan';
  }

  @override
  String restoredTopicValueTopicValuesFrom(num n) {
    return '$n nilai topik dipulihkan daripada sesi lalu';
  }

  @override
  String subscribingToQos(Object filter, Object qos) {
    return 'Melanggan $filter (QoS $qos)';
  }

  @override
  String subscribeToFailed(Object filter, Object e) {
    return 'Gagal melanggan $filter: $e';
  }

  @override
  String subscribedTo(Object filter) {
    return 'Telah melanggan $filter';
  }

  @override
  String brokerRejectedSubscription(Object filter) {
    return 'Broker menolak langganan $filter';
  }

  @override
  String unsubscribedFrom(Object filter) {
    return 'Langganan $filter dihentikan';
  }

  @override
  String unsubscribeFromFailed(Object filter, Object e) {
    return 'Gagal menghentikan langganan $filter: $e';
  }

  @override
  String sequenceStarted(Object name) {
    return 'Urutan \"$name\" bermula';
  }

  @override
  String sequenceStopped(Object name) {
    return 'Urutan \"$name\" dihentikan';
  }

  @override
  String sequenceFinished(Object name) {
    return 'Urutan \"$name\" selesai';
  }

  @override
  String sequenceStopped2(Object name, Object sequenceError) {
    return 'Urutan \"$name\" berhenti: $sequenceError';
  }

  @override
  String get dashboard2 => 'Papan pemuka';

  @override
  String get page => 'Halaman';

  @override
  String get thisTileHasNoCommandTopic => 'Jubin ini tiada topik arahan';

  @override
  String get dnsLookup => 'Carian DNS';

  @override
  String get tcpConnection => 'Sambungan TCP';

  @override
  String get tlsHandshake => 'Jabat tangan TLS';

  @override
  String get websocketUpgrade => 'Naik taraf WebSocket';

  @override
  String get mqttConnect => 'Sambungan MQTT';

  @override
  String get publishSubscribeRoundTrip => 'Ulang-alik terbit / langgan';

  @override
  String notUsedPlain(Object label) {
    return 'Tidak digunakan ($label biasa)';
  }

  @override
  String notUsed(Object label) {
    return 'Tidak digunakan ($label)';
  }

  @override
  String notRunTheConnectionIsMarked(String readOnly) {
    String _temp0 = intl.Intl.selectLogic(readOnly, {
      'readOnly': 'baca sahaja',
      'other': 'pengeluaran',
    });
    return 'Tidak dijalankan: sambungan ini ditandai $_temp0, dan langkah ini menerbitkan mesej ujian';
  }

  @override
  String get skipped => 'Dilangkau';

  @override
  String get noHostConfigured => 'Hos belum ditetapkan';

  @override
  String isAnIpAddressNoLookup(Object host) {
    return '$host ialah alamat IP, carian tidak diperlukan';
  }

  @override
  String connectedTo(Object address, Object port) {
    return 'Bersambung ke $address:$port';
  }

  @override
  String handshakeFailed(Object e) {
    return 'Jabat tangan gagal: $e';
  }

  @override
  String get theCertificateIsNotTrustedBut =>
      'Sijil ini tidak dipercayai, tetapi \"Terima sebarang sijil\" dihidupkan. Untuk sambungan selamat, muatkan sijil CA.';

  @override
  String theServerCertificateExpiresInDay(num days) {
    return 'Sijil pelayan tamat tempoh dalam $days hari.';
  }

  @override
  String subject(Object subject) {
    return 'Subjek: $subject';
  }

  @override
  String issuer(Object issuer) {
    return 'Pengeluar: $issuer';
  }

  @override
  String certificateValidity(
    Object startValidity,
    Object endValidity,
    num days,
    String expired,
  ) {
    String _temp0 = intl.Intl.selectLogic(expired, {
      'yes': ' (TAMAT TEMPOH)',
      'other': ' ($days hari lagi)',
    });
    return 'Sah $startValidity → $endValidity$_temp0';
  }

  @override
  String upgradedProtocol(Object url, Object protocol) {
    return 'Dinaik taraf $url (protokol: $protocol)';
  }

  @override
  String theServerDidNotAcceptA(Object path) {
    return 'Pelayan tidak menerima naik taraf WebSocket di $path. Semak laluan WebSocket (biasanya /mqtt atau /) dan pastikan port ini menyediakan WebSocket, bukan MQTT biasa.';
  }

  @override
  String connackAcceptedMqtt(Object label) {
    return 'CONNACK diterima (MQTT $label)';
  }

  @override
  String subscriptionToWasNotAcknowledged(Object topic) {
    return 'Langganan kepada $topic tidak disahkan';
  }

  @override
  String get theBrokerMayRestrictTopicsWith =>
      'Broker mungkin mengehadkan topik dengan ACL (biasa pada AWS IoT, Azure IoT Hub dan broker terurus). Sambungan berfungsi; semak topik yang boleh digunakan oleh kelayakan anda.';

  @override
  String echoReceivedInMs(Object elapsedMilliseconds) {
    return 'Gema diterima dalam $elapsedMilliseconds ms';
  }

  @override
  String get publishedButNoEchoWithinS =>
      'Diterbitkan tetapi tiada gema dalam 5 s';

  @override
  String publishingMayBeDeniedByThe(Object topic) {
    return 'Penerbitan ke $topic mungkin dihalang oleh ACL broker.';
  }

  @override
  String mqtteyeConnectionCheck(Object dateTime) {
    return 'Semakan sambungan MqttEye · $dateTime';
  }

  @override
  String get enterTheBrokerHostNameOr =>
      'Masukkan nama hos atau alamat IP broker.';

  @override
  String get theHostNameCouldNotBe =>
      'Nama hos tidak dapat dicari. Semak ejaan, sambungan rangkaian anda, dan sama ada broker hanya boleh dicapai pada rangkaian tempatan atau VPN.';

  @override
  String theHostIsReachableButNothing(Object port) {
    return 'Hos boleh dicapai tetapi tiada apa-apa menerima sambungan pada port $port. Semak port (biasanya 1883 TCP, 8883 TLS, 8080/8083 WS, 8084/443 WSS) dan pastikan broker sedang berjalan.';
  }

  @override
  String get noResponseCheckInTheIos =>
      'Tiada respons. Semak dalam tetapan iOS bahawa MqttEye boleh menggunakan rangkaian setempat (Privasi & Keselamatan, Rangkaian Setempat), dan telefon berada pada Wi-Fi yang sama dengan broker.';

  @override
  String noResponseAFirewallVpnOr(Object port) {
    return 'Tiada respons. Tembok api, VPN atau rangkaian mudah alih mungkin menyekat port $port, atau hos tidak berfungsi. Cuba rangkaian lain, atau port 443 dengan WebSocket selamat.';
  }

  @override
  String get theCertificateWasIssuedForA =>
      'Sijil ini dikeluarkan untuk nama hos lain. Sambung dengan nama dalam sijil (lihat Subjek), bukan alamat IP.';

  @override
  String get theServerCertificateHasExpiredRenew =>
      'Sijil pelayan telah tamat tempoh. Perbaharui sijil itu pada broker.';

  @override
  String get theServerCertificateIsNotTrusted =>
      'Sijil pelayan tidak dipercayai. Muatkan sijil CA yang menandatanganinya (Sijil, dalam tetapan sambungan), atau hidupkan \"Terima sebarang sijil\" untuk ujian.';

  @override
  String get theServerIsNotSpeakingTls =>
      'Pelayan tidak menggunakan TLS pada port ini. Gunakan TCP biasa (biasanya port 1883) atau port TLS broker (biasanya 8883).';

  @override
  String get theTlsHandshakeWasRejectedIf =>
      'Jabat tangan TLS ditolak. Jika broker memerlukan sijil klien (TLS dua hala), muatkannya bersama kunci peribadinya.';

  @override
  String get theBrokerRejectedTheCredentialsCheck =>
      'Broker menolak kelayakan ini. Semak nama pengguna/kata laluan (atau kunci SAS / sijil klien bagi broker awan).';

  @override
  String get theBrokerRejectedTheClientId =>
      'Broker menolak client ID. Sesetengah broker memerlukan ID tertentu (cth. nama peranti) atau mengehadkan panjangnya.';

  @override
  String theBrokerDoesNotSupportMqtt(Object label) {
    return 'Broker tidak menyokong MQTT $label. Cuba versi MQTT yang satu lagi dalam tetapan sambungan.';
  }

  @override
  String get theBrokerClosedTheConnectionCommon =>
      'Broker menutup sambungan. Punca biasa: sijil klien yang diperlukan tiada, client ID sedang digunakan, atau broker menolak versi protokol itu.';

  @override
  String get seeTheErrorDetailsAbove => 'Lihat butiran ralat di atas.';

  @override
  String get backgroundConnection => 'Sambungan latar belakang';

  @override
  String get shownWhileMqtteyeKeepsBrokerConnections =>
      'Dipaparkan semasa MqttEye mengekalkan sambungan broker di latar belakang.';

  @override
  String connectedTo2(Object name) {
    return 'Bersambung ke $name';
  }

  @override
  String connectedToBrokers(Object count) {
    return 'Bersambung ke $count broker';
  }

  @override
  String get mqtteyeIsWatching => 'MqttEye sedang memantau';

  @override
  String get thisConnectionIsReadOnlyNothing =>
      'Sambungan ini baca sahaja. Tiada apa-apa dihantar.';

  @override
  String invalidTlsCertificateOrKey(Object e) {
    return 'Sijil atau kunci TLS tidak sah: $e';
  }

  @override
  String get connectionLost => 'Sambungan terputus';

  @override
  String get connectionTimedOut => 'Sambungan tamat masa';

  @override
  String networkError(Object e) {
    return 'Ralat rangkaian: $e';
  }

  @override
  String get theCertificateOfTheBrokerIs =>
      'Sijil broker ini tidak dipercayai oleh peranti anda. \"Diagnos\" menunjukkan sijil itu dan apa yang perlu dibuat.';

  @override
  String get thisPortDoesNotUseTls =>
      'Port ini tidak menggunakan TLS. Semak port dan pengangkutan.';

  @override
  String get theSecureConnectionCouldNotBe =>
      'Sambungan selamat tidak dapat dibuat (jabat tangan TLS gagal). \"Diagnos\" menunjukkan butirannya.';

  @override
  String tlsError(Object e) {
    return 'Ralat TLS: $e';
  }

  @override
  String websocketError(Object e) {
    return 'Ralat WebSocket: $e';
  }

  @override
  String get moreArrivesThanThisDeviceCan =>
      'Lebih banyak yang tiba daripada yang mampu diproses oleh peranti ini. Langgan topik yang lebih sedikit.';

  @override
  String get connectionRefused => 'Sambungan ditolak';

  @override
  String get brokerRefusedConnectionUnacceptableProtocolVersion =>
      'Broker menolak sambungan: versi protokol tidak diterima';

  @override
  String get brokerRefusedConnectionClientIdentifierRejected =>
      'Broker menolak sambungan: client ID ditolak';

  @override
  String get brokerRefusedConnectionServerUnavailable =>
      'Broker menolak sambungan: pelayan tidak tersedia';

  @override
  String get brokerRefusedConnectionBadUsernameOr =>
      'Broker menolak sambungan: nama pengguna atau kata laluan salah';

  @override
  String get brokerRefusedConnectionNotAuthorized =>
      'Broker menolak sambungan: tidak dibenarkan';

  @override
  String brokerRefusedConnection(Object name) {
    return 'Broker menolak sambungan ($name)';
  }

  @override
  String get anotherClientConnectedWithTheSame =>
      'Klien lain bersambung dengan client ID yang sama';

  @override
  String brokerDisconnected(Object name) {
    return 'Broker memutuskan sambungan: $name';
  }

  @override
  String brokerRefusedConnection2(Object reason) {
    return 'Broker menolak sambungan: $reason';
  }

  @override
  String get savedMessages => 'mesej disimpan';

  @override
  String get unrecognizedProfileFormat => 'Format profil tidak dikenali';

  @override
  String get imported => 'Diimport';

  @override
  String get notAnMqtteyeRecording => 'Bukan rakaman MqttEye';

  @override
  String get emptyRecording => 'Rakaman kosong';

  @override
  String get replayingARecording => 'Memainkan semula rakaman';

  @override
  String get targetDisconnected => 'Sasaran terputus';

  @override
  String replayStoppedAfterOfMessages(Object sent, Object total, Object error) {
    return 'Main semula berhenti selepas $sent daripada $total mesej: $error';
  }

  @override
  String rules(Object count) {
    return 'Peraturan ($count)';
  }

  @override
  String history(Object count) {
    return 'Sejarah ($count)';
  }

  @override
  String get newRule => 'Peraturan baharu';

  @override
  String get noAlertRules => 'Tiada peraturan amaran';

  @override
  String get getNotifiedWhenAValueCrosses =>
      'Terima pemberitahuan apabila nilai melepasi had, sensor berhenti melapor, atau sebarang mesej tiba pada sesuatu topik.';

  @override
  String alert2(Object displayName) {
    return 'Amaran $displayName';
  }

  @override
  String get oncePerSilence => 'sekali bagi setiap senyap';

  @override
  String atMostEvery(Object cooldownSeconds) {
    return 'paling kerap setiap $cooldownSeconds';
  }

  @override
  String get inAppOnly => ' · dalam aplikasi sahaja';

  @override
  String get nothingHasFiredYet => 'Belum ada amaran';

  @override
  String get clearHistory => 'Kosongkan sejarah';

  @override
  String get newAlertRule => 'Peraturan amaran baharu';

  @override
  String get editAlertRule => 'Edit peraturan amaran';

  @override
  String get topicOrFilter => 'Topik atau penapis';

  @override
  String get jsonFieldOptional => 'Medan JSON (pilihan)';

  @override
  String get eGTemperatureOrStatusOnline =>
      'cth. temperature atau status.online';

  @override
  String get whenLabel => 'Apabila';

  @override
  String get minutes => 'Minit';

  @override
  String get requiredLabel => 'Diperlukan';

  @override
  String get above => 'Mesti lebih daripada 0';

  @override
  String get nameOptional => 'Nama (pilihan)';

  @override
  String get freezerTooWarm => 'Peti sejuk beku terlalu panas';

  @override
  String get reportsEachSilenceOnceOnlyTime =>
      'Setiap senyap dilaporkan sekali. Hanya masa aplikasi ini bersambung dikira. Dengan aksara bebas, topik yang dilihat sejak bersambung dipantau.';

  @override
  String get cooldownSeconds => 'Tempoh jeda (saat)';

  @override
  String get minimumTimeBetweenAlertsForThe =>
      'Masa minimum antara amaran untuk topik yang sama';

  @override
  String get wholeNumber => 'Nombor bulat';

  @override
  String get systemNotification => 'Pemberitahuan sistem';

  @override
  String get whenTheAppIsInThe => 'Apabila aplikasi berada di latar belakang';

  @override
  String get ignoreRetainedMessages => 'Abaikan mesej retained';

  @override
  String get skipOldStateReplayedWhenSubscribing =>
      'Langkau keadaan lama yang dihantar semula semasa melanggan';

  @override
  String get save => 'Simpan';

  @override
  String get passphrase => 'Frasa laluan';

  @override
  String get repeatPassphrase => 'Ulang frasa laluan';

  @override
  String get withoutPasswords => 'Tanpa kata laluan';

  @override
  String get skipPasswords => 'Langkau kata laluan';

  @override
  String get enterAPassphrase => 'Masukkan frasa laluan';

  @override
  String get thePassphrasesDiffer => 'Frasa laluan tidak sama';

  @override
  String get backUpEverything => 'Sandarkan semuanya';

  @override
  String get passwordsAndKeysAreIncludedOnly =>
      'Kata laluan dan kunci hanya disertakan secara disulitkan dengan frasa laluan. Anda memerlukannya untuk memulihkan; ia tidak boleh didapatkan semula.';

  @override
  String get creatingBackup => 'Mencipta sandaran…';

  @override
  String get mqtteyeBackup => 'Sandaran MqttEye';

  @override
  String backupFailed(Object e) {
    return 'Sandaran gagal: $e';
  }

  @override
  String get backupPassphrase => 'Frasa laluan sandaran';

  @override
  String get enterThePassphraseUsedForThis =>
      'Masukkan frasa laluan yang digunakan untuk sandaran ini bagi memulihkan kata laluan dan kunci.';

  @override
  String get restoreBackup => 'Pulihkan sandaran?';

  @override
  String connectionConnectionsFrom(num count, String toLocal) {
    String _temp0 = intl.Intl.selectLogic(toLocal, {
      'none': '',
      'other': ' dari $toLocal',
    });
    return '$count sambungan$_temp0.';
  }

  @override
  String withTheSameIdWillBe(Object replaced) {
    return '$replaced dengan ID yang sama akan diganti.';
  }

  @override
  String get passwordsAndKeysAreNotRestored =>
      'Kata laluan dan kunci tidak dipulihkan.';

  @override
  String get appSettingsAreRestoredToo => 'Tetapan aplikasi turut dipulihkan.';

  @override
  String get restore => 'Pulihkan';

  @override
  String restoredConnectionConnections(num count) {
    return '$count sambungan dipulihkan';
  }

  @override
  String snapshot(Object dateTime) {
    return 'Snapshot $dateTime';
  }

  @override
  String get takeSnapshot => 'Ambil snapshot';

  @override
  String get aFilterSuchAsOrDevices => 'Penapis seperti # atau devices/#';

  @override
  String get retainedTopicsOnly => 'Topik dengan mesej retained sahaja';

  @override
  String get theBrokersStoredState => 'Keadaan yang disimpan oleh broker';

  @override
  String get snapshot2 => 'Snapshot';

  @override
  String savedTopicValueTopicValues(num count) {
    return '$count nilai topik disimpan';
  }

  @override
  String get noSnapshotsYet => 'Belum ada snapshot';

  @override
  String get saveTheValueOfEveryTopic =>
      'Simpan nilai setiap topik sekarang, kemudian kembali selepas kemas kini perisian tegar, perubahan konfigurasi atau mula semula untuk melihat dengan tepat apa yang berubah, muncul atau hilang.';

  @override
  String topicTopics(Object created, num count, Object filter) {
    return '$created · $count topik · $filter';
  }

  @override
  String delete2(Object name) {
    return 'Padam \"$name\"?';
  }

  @override
  String since(Object name) {
    return 'Sejak $name';
  }

  @override
  String changed2(Object count) {
    return '$count berubah';
  }

  @override
  String newLabel(Object count) {
    return '$count baharu';
  }

  @override
  String gone(Object count) {
    return '$count hilang';
  }

  @override
  String unchanged(Object unchanged) {
    return '$unchanged tidak berubah';
  }

  @override
  String get comparedWithTheLatestValueOf =>
      'Dibandingkan dengan nilai terkini setiap topik dalam aplikasi. Topik yang tidak diterima (atau dipulihkan) sejak itu dikira hilang.';

  @override
  String get nothingChanged => 'Tiada perubahan';

  @override
  String get changed3 => 'Berubah';

  @override
  String get newLabel2 => 'Baharu';

  @override
  String get gone2 => 'Hilang';

  @override
  String get clearResults => 'Kosongkan keputusan';

  @override
  String get newCheck => 'Semakan baharu';

  @override
  String get noPayloadChecks => 'Tiada semakan payload';

  @override
  String get describeWhatPayloadsOnATopic =>
      'Terangkan rupa payload yang sepatutnya pada sesuatu topik (JSON sah, medan wajib, jenis, julat, nilai dibenarkan, saiz maksimum) dan setiap mesej disemak sebaik sahaja tiba. Mengesan peranti yang menghantar data rosak atau di luar julat. \"Belajar daripada data\" mengisi medan untuk anda.';

  @override
  String fieldFields(num count) {
    return '$count medan';
  }

  @override
  String checkedFailed(Object n, Object bad) {
    return '$n disemak, $bad gagal';
  }

  @override
  String get noMessageYet => 'belum ada mesej';

  @override
  String get recentProblems => 'Masalah terkini';

  @override
  String get enterAValidTopicFilterFirst =>
      'Masukkan penapis topik yang sah dahulu';

  @override
  String get noJsonPayloadsOnMatchingTopics =>
      'Belum ada payload JSON pada topik yang sepadan';

  @override
  String foundFieldFieldsInMessageMessages(num count, num count2) {
    return '$count medan ditemui dalam $count2 mesej';
  }

  @override
  String get editCheck => 'Edit semakan';

  @override
  String get eGThermostatTelemetry => 'cth. Telemetri termostat';

  @override
  String get topicFilter => 'Penapis topik';

  @override
  String get onLabel2 => 'Hidup';

  @override
  String get mustBeValidJson => 'Mesti JSON yang sah';

  @override
  String get maximumSizeKbOptional => 'Saiz maksimum (KB, pilihan)';

  @override
  String get alertMeAboutProblems => 'Maklumkan saya tentang masalah';

  @override
  String get systemNotificationAtMostOnceA =>
      'Pemberitahuan sistem, paling kerap sekali seminit bagi setiap topik';

  @override
  String get fields => 'Medan';

  @override
  String get learnFromData => 'Belajar daripada data';

  @override
  String get noFieldRulesOnlyJsonValidity =>
      'Tiada peraturan medan: hanya kesahan JSON dan saiz disemak.';

  @override
  String get addField => 'Tambah medan';

  @override
  String get jsonField => 'Medan JSON';

  @override
  String get remove => 'Buang';

  @override
  String get type => 'Jenis';

  @override
  String get min => 'Min';

  @override
  String get max => 'Maks';

  @override
  String get allowedValuesOptional => 'Nilai dibenarkan (pilihan)';

  @override
  String get all => 'Semua';

  @override
  String get min2 => '5 min';

  @override
  String get n15Min => '15 min';

  @override
  String get comparison => 'Perbandingan';

  @override
  String get addedToDashboard => 'Ditambah ke papan pemuka';

  @override
  String get compare => 'Bandingkan';

  @override
  String get addToDashboard => 'Tambah ke papan pemuka';

  @override
  String get addTopic => 'Tambah topik';

  @override
  String get ownScaleEach => 'Skala sendiri';

  @override
  String get stretchEveryLineToTheFull =>
      'Regangkan setiap garis ke tinggi penuh, untuk membandingkan bentuk nilai yang berlainan unit';

  @override
  String get pickTopicsToCompare => 'Pilih topik untuk dibandingkan';

  @override
  String get addTwoOrMoreNumericTopics =>
      'Tambah dua atau lebih topik berangka atau medan JSON.';

  @override
  String get waitingForNumericData => 'Menunggu data berangka…';

  @override
  String get noNumericDataInTheSelected =>
      'Tiada data berangka dalam tempoh yang dipilih';

  @override
  String pts(Object count) {
    return '$count titik';
  }

  @override
  String remove2(Object label) {
    return 'Buang $label';
  }

  @override
  String get typeOrPickATopicThat =>
      'Taip atau pilih topik yang membawa nombor.';

  @override
  String get theLatestValueOnThisTopic =>
      'Nilai terkini pada topik ini bukan nombor.';

  @override
  String couldNotRead(Object name, Object e) {
    return '$name tidak dapat dibaca: $e';
  }

  @override
  String importFailed(Object e) {
    return 'Import gagal: $e';
  }

  @override
  String get encrypted => 'Disulitkan';

  @override
  String get notEncrypted => 'Tidak disulitkan';

  @override
  String lastUsed(Object dateTime) {
    return 'terakhir digunakan $dateTime';
  }

  @override
  String get publishingAutomatically => 'menerbitkan secara automatik';

  @override
  String get theSavedPasswordCouldNotBe =>
      'Kata laluan yang disimpan tidak dapat dibaca. Edit sambungan untuk memasukkannya semula.';

  @override
  String get connectionCopiedToClipboardWithoutSecrets =>
      'Sambungan disalin. Kata laluannya ditinggalkan; semak mesej yang disimpan.';

  @override
  String get itsSettingsPasswordAndKeysDashboard =>
      'Tetapan, kata laluan dan kunci, papan pemuka, peraturan, mesej disimpan, nilai terakhir dan snapshotnya dibuang daripada peranti ini. Tiada apa-apa berubah pada broker.';

  @override
  String alsoDeleteRecordingRecordings(num count) {
    return 'Padam juga $count rakaman';
  }

  @override
  String get theseAreRunByOtherCompanies =>
      'Broker ini dikendalikan oleh syarikat lain dan terbuka kepada semua orang. Sesiapa sahaja boleh membaca apa yang anda terbitkan di sana, dan anda mungkin menerima mesej daripada orang yang tidak dikenali. Sambungan ini tidak disulitkan.\n\nMemilih satu akan menambahnya ke senarai anda. MqttEye hanya menyambung apabila anda membukanya.';

  @override
  String get added => 'Ditambah';

  @override
  String get newDashboardPage => 'Halaman papan pemuka baharu';

  @override
  String get add => 'Tambah';

  @override
  String get buildYourDashboard => 'Bina papan pemuka anda';

  @override
  String get addTilesToWatchValuesGauges =>
      'Tambah jubin untuk memantau nilai, tolok dan carta, atau mengawal peranti dengan suis, butang dan gelangsar. Anda juga boleh menyemat topik daripada pepohon.';

  @override
  String get addTile => 'Tambah jubin';

  @override
  String tileTiles(num count) {
    return '$count jubin';
  }

  @override
  String get addPage => 'Tambah halaman';

  @override
  String get fullScreenKiosk => 'Skrin penuh (kiosk)';

  @override
  String get done => 'Selesai';

  @override
  String get noTilesOnThisPage => 'Tiada jubin pada halaman ini';

  @override
  String get noTilesOnThisPageYet =>
      'Belum ada jubin pada halaman ini. Ketik + di atas untuk menambah.';

  @override
  String rename(Object name) {
    return 'Namakan semula \"$name\"';
  }

  @override
  String get deletePage => 'Padam halaman';

  @override
  String get itsTilesMoveToTheFirst =>
      'Jubinnya dipindahkan ke halaman pertama';

  @override
  String get renamePage => 'Namakan semula halaman';

  @override
  String get notCoveredByAnyActiveSubscription =>
      'Tidak diliputi oleh sebarang langganan aktif, jadi tiada keadaan akan tiba';

  @override
  String get moveEarlier => 'Gerak ke depan';

  @override
  String get moveLater => 'Gerak ke belakang';

  @override
  String get nothingReceivedYet => 'Belum menerima apa-apa';

  @override
  String get ago2 => ' lalu';

  @override
  String publishFrom(Object displayTitle) {
    return 'Terbitkan daripada \"$displayTitle\"?';
  }

  @override
  String get anEmptyRetainedMessageRemovesThe =>
      'Mesej retained yang kosong membuang nilai yang disimpan broker untuk topik ini, bagi semua orang.';

  @override
  String sendTo(Object anEmptyMessage, Object effectiveCommandTopic) {
    return 'Hantar $anEmptyMessage ke $effectiveCommandTopic?';
  }

  @override
  String get anEmptyMessage => 'mesej kosong';

  @override
  String get send => 'Hantar';

  @override
  String publishFailed(Object e) {
    return 'Penerbitan gagal: $e';
  }

  @override
  String get sent => 'Dihantar…';

  @override
  String get unknown => 'Tidak diketahui';

  @override
  String get off => 'Mati';

  @override
  String get noNewStateReported => 'Tiada keadaan baharu dilaporkan';

  @override
  String get outsideTheSlider => ' (di luar gelangsar)';

  @override
  String get waitingForNumericData2 => 'Menunggu data berangka';

  @override
  String get waitingForAnImage => 'Menunggu imej';

  @override
  String get notAnImage => 'Bukan imej';

  @override
  String get decoders => 'Penyahkod';

  @override
  String get newDecoder => 'Penyahkod baharu';

  @override
  String get noCustomDecoders => 'Tiada penyahkod tersuai';

  @override
  String get turnBinarySensorPayloadsLorawanUplinks =>
      'Tukar payload sensor binari, uplink LoRaWAN, baris CSV atau teks key=value kepada JSON supaya boleh dicartakan, dipantau dan diberi amaran.';

  @override
  String get editDecoder => 'Edit penyahkod';

  @override
  String get preview => 'Pratonton';

  @override
  String get noMessageReceivedOnAMatching =>
      'Belum ada mesej diterima pada topik yang sepadan.';

  @override
  String get theLatestPayloadDoesNotFit =>
      'Payload terkini tidak sesuai dengan penyahkod ini.';

  @override
  String get bytesComeFrom => 'Bait datang daripada';

  @override
  String get littleEndian => 'Little endian';

  @override
  String get leastSignificantByteFirst => 'Bait paling kurang bererti dahulu';

  @override
  String get scale => '× skala';

  @override
  String get offset => '+ ofset';

  @override
  String get delimiter => 'Pemisah';

  @override
  String get fieldNamesCommaSeparated => 'Nama medan (dipisahkan koma)';

  @override
  String get pattern => 'Corak';

  @override
  String get namedGroupsNameBecomeFields =>
      'Kumpulan bernama (?<name>...) menjadi medan';

  @override
  String get pairSeparator => 'Pemisah pasangan';

  @override
  String get keyValueSeparator => 'Pemisah kunci/nilai';

  @override
  String get subscribedDevicesAppearAsTheirDescriptions =>
      'Telah dilanggan; peranti muncul apabila keterangannya tiba';

  @override
  String addedTileTilesAndNameAnd(num count, num count2) {
    String _temp0 = intl.Intl.pluralLogic(
      count2,
      locale: localeName,
      other: ' dan $count2 nama',
      zero: '',
    );
    return '$count jubin$_temp0 ditambah';
  }

  @override
  String get listenForDeviceDescriptions => 'Dengar keterangan peranti';

  @override
  String subscribesTo(Object join) {
    return 'Melanggan $join';
  }

  @override
  String get subscribe => 'Langgan';

  @override
  String get noDeviceDescriptionsYet => 'Belum ada keterangan peranti';

  @override
  String get homeAssistantMqttDiscoveryHomeassistantZigbee2mqtt =>
      'Penemuan MQTT Home Assistant (homeassistant/…), Zigbee2MQTT (zigbee2mqtt/bridge/devices) dan Tasmota (tasmota/discovery/…) menerbitkan keupayaan setiap peranti. Sebaik sahaja tiba, jubin dan nama untuk peranti anda boleh disediakan di sini sekali gus.';

  @override
  String get nameTopicsAfterDevices => 'Namakan topik mengikut peranti';

  @override
  String get eGShowZigbee2mqtt0x00158dAs =>
      'cth. paparkan zigbee2mqtt/0x00158d… sebagai \"Sensor dapur\". Nama yang anda beri sendiri dikekalkan.';

  @override
  String get applyNames => 'Guna nama';

  @override
  String addTileTiles(num selected) {
    return 'Tambah $selected jubin';
  }

  @override
  String get alreadyOnTheDashboard => 'Sudah ada pada papan pemuka';

  @override
  String get connectionCheck => 'Semakan sambungan';

  @override
  String get copyReport => 'Salin laporan';

  @override
  String get reportCopiedWithAddresses => 'Laporan disalin, dengan alamat';

  @override
  String get reportCopiedAddressesHidden =>
      'Laporan disalin, alamat disembunyikan';

  @override
  String get copyReportAddressesHidden => 'Salin laporan, alamat disembunyikan';

  @override
  String get copyReportWithAddresses => 'Salin laporan dengan alamat';

  @override
  String get checking => 'Menyemak…';

  @override
  String get runAgain => 'Jalankan semula';

  @override
  String get connectionWorks => 'Sambungan berfungsi';

  @override
  String get connectionFailed => 'Sambungan gagal';

  @override
  String get allChecksPassedWarningsIfAny =>
      'Semua semakan lulus. Amaran (jika ada) disenaraikan di bawah.';

  @override
  String get seeTheFailedStepBelowFor =>
      'Lihat langkah yang gagal di bawah untuk mengetahui puncanya.';

  @override
  String get copiedWithSensitiveInformationHidden =>
      'Disalin dengan maklumat sensitif disembunyikan';

  @override
  String get copiedAsReceived => 'Disalin seperti yang diterima';

  @override
  String get passwordsTokensAndKeys => 'Kata laluan, token dan kunci';

  @override
  String get peopleAndAccounts => 'Orang dan akaun';

  @override
  String get placesAndCoordinates => 'Tempat dan koordinat';

  @override
  String get ipMacAndNetworkNames => 'IP, MAC dan nama rangkaian';

  @override
  String get serialNumbersAndDeviceIds => 'Nombor siri dan ID peranti';

  @override
  String get yourOwnWords => 'Perkataan anda sendiri';

  @override
  String get binaryContentThatCannotBeChecked =>
      'Kandungan binari yang tidak dapat disemak';

  @override
  String get copyBranch => 'Salin cabang';

  @override
  String get shareMessages => 'Kongsi mesej';

  @override
  String get hideSensitiveInformation => 'Sembunyikan maklumat sensitif';

  @override
  String get passwordsPeoplePlacesAndAddressesAre =>
      'Kata laluan, orang, tempat dan alamat diganti dalam salinan';

  @override
  String get original => 'Asal';

  @override
  String get everythingAsReceivedIncludingAnythingSensitive =>
      'Semuanya seperti yang diterima, termasuk apa-apa yang sensitif';

  @override
  String get whatToHide => 'Apa yang disembunyikan';

  @override
  String found(Object n) {
    return '$n ditemui';
  }

  @override
  String get connectionNameAndBrokerAddress =>
      'Nama sambungan dan alamat broker';

  @override
  String get alsoHideTheseWords => 'Sembunyikan juga perkataan ini';

  @override
  String get customerNameSiteRecipe => 'Nama pelanggan, tapak, resipi';

  @override
  String get separatedByCommasAlsoMatchesTopic =>
      'Dipisahkan dengan koma. Turut memadankan nama topik dan medan.';

  @override
  String get format => 'Format';

  @override
  String get theFileCouldNotBeWritten =>
      'Fail tidak dapat ditulis. Storan peranti mungkin penuh.';

  @override
  String thisCouldNotBePrepared(Object error) {
    return 'Ini tidak dapat disediakan: $error';
  }

  @override
  String get lookingForSensitiveInformation => 'Mencari maklumat sensitif';

  @override
  String get theSearchCanMissThingsLook =>
      'Carian mungkin terlepas sesuatu. Semak pratonton, termasuk mesej tanpa penemuan.';

  @override
  String get messagesInTheAppAndRecordings =>
      'Mesej dalam aplikasi dan rakaman pada peranti ini kekal seperti sedia ada.';

  @override
  String get withFindings => 'Ada maklumat sensitif';

  @override
  String get withoutFindings => 'Tiada yang ditemui';

  @override
  String thePreviewEndsHereTheFile(Object messages) {
    return 'Pratonton berakhir di sini. Fail mengandungi $messages mesej.';
  }

  @override
  String get shareRedactedCopy => 'Kongsi salinan bertapis';

  @override
  String get shareOriginal => 'Kongsi yang asal';

  @override
  String get copyRedacted => 'Salin yang bertapis';

  @override
  String get copyOriginal => 'Salin yang asal';

  @override
  String nothingSensitiveWasFoundInMessage(num messages) {
    return 'Tiada apa-apa sensitif ditemui dalam $messages mesej.';
  }

  @override
  String noSensitiveInformationWasRecognisedIn(num messages) {
    return 'Tiada maklumat sensitif dikenal pasti dalam $messages mesej.';
  }

  @override
  String hiddenInOfMessages(Object changed, Object messages) {
    return 'Disembunyikan dalam $changed daripada $messages mesej.';
  }

  @override
  String sensitiveInformationInOfMessagesWill(Object changed, Object messages) {
    return 'Maklumat sensitif dalam $changed daripada $messages mesej akan dapat dibaca.';
  }

  @override
  String get before => 'Sebelum';

  @override
  String get after => 'Selepas';

  @override
  String get holdTheClockToLeaveKiosk =>
      'Tahan jam untuk keluar daripada mod kiosk';

  @override
  String get offline => 'Luar talian';

  @override
  String get showAll => 'Tunjuk semua';

  @override
  String withAPositionLooksForLat(Object count) {
    return '$count mempunyai kedudukan · mencari lat/lon (lng, latitude…) dan titik GeoJSON';
  }

  @override
  String mapWithPositions(Object count) {
    return 'Peta dengan $count kedudukan';
  }

  @override
  String get openstreetmapContributors => 'Penyumbang OpenStreetMap';

  @override
  String get showStreets => 'Tunjuk jalan?';

  @override
  String get theImagesComeFromOpenstreetmapOrg =>
      'Imej datang daripada openstreetmap.org, yang akan tahu kawasan yang anda lihat. Topik dan nilai tidak dihantar.';

  @override
  String get showLabel => 'Tunjuk';

  @override
  String get noTopicsWithCoordinatesYet => 'Belum ada topik dengan koordinat';

  @override
  String trackOfPoints(Object count) {
    return ' · jejak $count titik';
  }

  @override
  String get open => 'Buka';

  @override
  String get copyTopic => 'Salin topik';

  @override
  String get topicCopied => 'Topik disalin';

  @override
  String get openTopic => 'Buka topik';

  @override
  String get reply => 'Balas';

  @override
  String get showInTopics => 'Tunjuk dalam Topik';

  @override
  String get editAndPublish => 'Edit dan terbitkan';

  @override
  String get details => 'Butiran';

  @override
  String get checkTheMarkedFields => 'Semak medan yang ditandai';

  @override
  String get passwordNotSaved => 'Kata laluan tidak disimpan';

  @override
  String get theSecureStorageOfThisDevice =>
      'Storan selamat peranti ini menolak kata laluan atau kunci. Sambungan berfungsi buat masa ini, tetapi anda perlu memasukkannya semula selepas menutup aplikasi.';

  @override
  String get discardChanges => 'Buang perubahan?';

  @override
  String get whatYouEnteredHereIsNot =>
      'Apa yang anda masukkan di sini belum disimpan.';

  @override
  String get discard2 => 'Buang';

  @override
  String get signIn => 'Log masuk';

  @override
  String get safety => 'Keselamatan';

  @override
  String get readOnly => 'Baca sahaja';

  @override
  String get neverPublishOnThisConnectionFrom =>
      'Jangan terbitkan pada sambungan ini, dari mana-mana skrin';

  @override
  String get productionBroker => 'Broker pengeluaran';

  @override
  String get markedInRedAndPublishingAsks =>
      'Ditandai merah, dan penerbitan meminta pengesahan';

  @override
  String get certificates => 'Sijil';

  @override
  String get noneNothingWillBeReceived => 'Tiada: tiada apa-apa akan diterima';

  @override
  String get protocolAndSession => 'Protokol dan sesi';

  @override
  String mqttClientId(Object label, Object value) {
    return 'MQTT $label, client ID $value';
  }

  @override
  String get lastWill => 'Wasiat (last will)';

  @override
  String get colour => 'Warna';

  @override
  String get shownInTheList => 'Dipaparkan dalam senarai';

  @override
  String get mqttNotEncrypted => 'MQTT, tidak disulitkan';

  @override
  String get mqttWithTls => 'MQTT dengan TLS';

  @override
  String get websocketNotEncrypted => 'WebSocket, tidak disulitkan';

  @override
  String get websocketWithTls => 'WebSocket dengan TLS';

  @override
  String get broker => 'Broker';

  @override
  String get hostOrUrl => 'Hos atau URL';

  @override
  String get enterTheNameOrIpAddress => 'Masukkan nama atau alamat IP broker';

  @override
  String get thisAddressWasNotUnderstood => 'Alamat ini tidak difahami';

  @override
  String get onlyTheHostNameOrIp => 'Nama hos atau alamat IP sahaja';

  @override
  String get transport => 'Pengangkutan';

  @override
  String get port => 'Port';

  @override
  String get to65535 => '1 hingga 65535';

  @override
  String get websocketPath => 'Laluan WebSocket';

  @override
  String get sameAsTheHost => 'Sama seperti hos';

  @override
  String get thePasswordTravelsUnencryptedToThis =>
      'Kata laluan dihantar ke hos ini tanpa penyulitan. Gunakan TLS jika broker menawarkannya.';

  @override
  String get hideLabel => 'Sembunyi';

  @override
  String get usernameOptional => 'Nama pengguna (pilihan)';

  @override
  String get passwordOptional => 'Kata laluan (pilihan)';

  @override
  String get keptInThisDevicesSecureStorage =>
      'Disimpan dalam storan selamat peranti ini';

  @override
  String get azureIotHubToken => 'Token Azure IoT Hub';

  @override
  String get signInWithADeviceKey => 'Log masuk dengan kunci peranti';

  @override
  String get mqttVersion => 'Versi MQTT';

  @override
  String get deviceId => 'ID peranti';

  @override
  String get clientId => 'Client ID';

  @override
  String get generate => 'Jana';

  @override
  String get addARandomEnding => 'Tambah akhiran rawak';

  @override
  String get aBrokerAllowsEachClientId =>
      'Broker membenarkan setiap client ID sekali sahaja. Hidupkan jika peranti lain mungkin menggunakan ID ini; biarkan mati jika broker memerlukan ID yang tepat.';

  @override
  String get cleanStart => 'Mula bersih (Clean Start)';

  @override
  String get cleanSession => 'Sesi bersih (Clean Session)';

  @override
  String get offTheBrokerKeepsMessagesFor =>
      'Mati: broker menyimpan mesej untuk client ID ini semasa ia tiada';

  @override
  String get reconnectAutomatically => 'Sambung semula secara automatik';

  @override
  String get keepAliveInSeconds => 'Keep alive (saat)';

  @override
  String get giveUpConnectingAfterSeconds =>
      'Berhenti cuba menyambung selepas (saat)';

  @override
  String get sessionExpiryInSeconds => 'Tamat tempoh sesi (saat)';

  @override
  String get registerALastWill => 'Daftarkan wasiat (last will)';

  @override
  String get notUsedWhileTheConnectionIs =>
      'Tidak digunakan semasa sambungan baca sahaja';

  @override
  String get theBrokerPublishesThisIfThe =>
      'Broker menerbitkannya jika sambungan terputus';

  @override
  String get willTopic => 'Topik wasiat';

  @override
  String get willPayload => 'Payload wasiat';

  @override
  String get retainTheWill => 'Retain wasiat';

  @override
  String get addSubscription => 'Tambah langganan';

  @override
  String colour2(Object i) {
    return 'Warna $i';
  }

  @override
  String get notChecked => 'Tidak disemak';

  @override
  String get checked => 'Disemak';

  @override
  String get ownCa => 'CA sendiri';

  @override
  String loadedPkcs12Bundle(Object name) {
    return 'Berkas PKCS#12 $name dimuatkan';
  }

  @override
  String loaded(Object name) {
    return '$name dimuatkan';
  }

  @override
  String get anyMqttBroker => 'Sebarang broker MQTT';

  @override
  String get pickAServiceToFillIn =>
      'Pilih perkhidmatan untuk mengisi tetapan biasanya';

  @override
  String get devicePrimaryKey => 'Kunci utama peranti';

  @override
  String get base64KeyFromIotHubDevices =>
      'Kunci Base64 daripada IoT Hub, Devices. Disimpan dalam storan selamat peranti ini';

  @override
  String get requiredForSasAuthentication => 'Diperlukan untuk pengesahan SAS';

  @override
  String get notValidBase64 => 'Bukan Base64 yang sah';

  @override
  String get tokenLifetimeMinutes => 'Tempoh hayat token (minit)';

  @override
  String get usernameIsGeneratedAsHostDevice =>
      'Nama pengguna dijana sebagai <host>/<device ID>/?api-version=… dan token SAS baharu dicipta setiap kali menyambung.';

  @override
  String get acceptAnyCertificate => 'Terima sebarang sijil';

  @override
  String get skipsTheCheckThatThisIs =>
      'Melangkau semakan bahawa ini benar-benar broker anda. Untuk broker bertandatangan sendiri, menambah sijil CA di bawah lebih selamat.';

  @override
  String get alpnProtocolsOptional => 'Protokol ALPN (pilihan)';

  @override
  String get commaSeparatedAwsIotCoreOn =>
      'Dipisahkan koma. AWS IoT Core pada port 443 memerlukan x-amzn-mqtt-ca';

  @override
  String get forBrokersWithAPrivateOr =>
      'Untuk broker dengan sijil peribadi atau bertandatangan sendiri';

  @override
  String get clientCertificate2 => 'Sijil klien';

  @override
  String get ifTheBrokerAsksClientsFor =>
      'Jika broker meminta sijil daripada klien. Turut membaca .p12 dan .pfx';

  @override
  String get clientPrivateKey => 'Kunci peribadi klien';

  @override
  String get pkcs12ClientCertificate => 'Sijil klien PKCS#12';

  @override
  String kbKeptInSecureStorage(Object count) {
    return '$count KB · disimpan dalam storan selamat';
  }

  @override
  String get pkcs12KeyPassword => 'Kata laluan PKCS#12 / kunci';

  @override
  String get privateKeyPassword => 'Kata laluan kunci peribadi';

  @override
  String get pastePemOrLoadAFile => 'Tampal PEM atau muatkan fail';

  @override
  String get loadFromFile => 'Muatkan daripada fail';

  @override
  String to(Object min, Object max) {
    return '$min hingga $max';
  }

  @override
  String get thisIsARecording => 'Ini ialah rakaman';

  @override
  String get toPublishItsMessagesOpenRecordings =>
      'Untuk menerbitkan mesejnya, buka Rakaman daripada senarai sambungan dan pilih \"Main semula ke broker\".';

  @override
  String get readOnlyConnection => 'Sambungan baca sahaja';

  @override
  String get mqtteyePublishesNothingHereFromAny =>
      'MqttEye tidak menerbitkan apa-apa di sini, dari mana-mana skrin. Anda boleh mengubahnya di bawah Edit sambungan.';

  @override
  String get deleteTheRetainedMessage => 'Padam mesej retained?';

  @override
  String get publishToAProductionBroker => 'Terbitkan ke broker pengeluaran?';

  @override
  String nothingWasSent(Object e) {
    return 'Tiada apa-apa dihantar: $e';
  }

  @override
  String noReplyOnWithin10S(Object responseTopic, Object topic) {
    return 'Tiada jawapan pada $responseTopic dalam 10 s. Adakah penjawab mendengar pada $topic?';
  }

  @override
  String get waitingForReply => 'Menunggu jawapan…';

  @override
  String replyInMs(Object replyAfter, Object size) {
    return 'Jawapan dalam $replyAfter ms · $size';
  }

  @override
  String get theIntervalMustBeAtLeast =>
      'Selang mesti sekurang-kurangnya 0.05 s';

  @override
  String get saveMessage => 'Simpan mesej';

  @override
  String replace(Object label) {
    return 'Ganti \"$label\"?';
  }

  @override
  String get anotherSavedMessageHasThisName =>
      'Mesej lain yang disimpan mempunyai nama ini.';

  @override
  String get replace2 => 'Ganti';

  @override
  String saved(Object label) {
    return '\"$label\" disimpan';
  }

  @override
  String get millisecondsSince1970 => 'Milisaat sejak 1970';

  @override
  String get secondsSince1970 => 'Saat sejak 1970';

  @override
  String get dateAndTime => 'Tarikh dan masa';

  @override
  String get countsUpWithEveryMessage => 'Bertambah dengan setiap mesej';

  @override
  String get randomId => 'ID rawak';

  @override
  String get randomNumberBetweenAnd10 => 'Nombor rawak antara 0 dan 10';

  @override
  String get randomWholeNumber => 'Nombor bulat rawak';

  @override
  String get oneOfTheseWords => 'Salah satu perkataan ini';

  @override
  String get trueOrFalse => 'true atau false';

  @override
  String get waveBetween18And25Every =>
      'Gelombang antara 18 dan 25 setiap 60 s';

  @override
  String get climbsFromTo100Every30 => 'Naik dari 0 ke 100 setiap 30 s';

  @override
  String get wandersFrom50InStepsUp =>
      'Berubah-ubah dari 50 dengan langkah hingga 1';

  @override
  String get filledInAnewForEveryMessage =>
      'Diisi semula untuk setiap mesej yang dihantar, berguna dengan Ulang.';

  @override
  String publishTo(Object name) {
    return 'Terbitkan ke $name';
  }

  @override
  String isNotConnected(Object name) {
    return '$name tidak bersambung';
  }

  @override
  String get yourUnsentTextFromBefore => 'Teks anda yang belum dihantar tadi.';

  @override
  String get useLatestValue => 'Guna nilai terkini';

  @override
  String get payload => 'Payload';

  @override
  String writeAs(Object label) {
    return 'Tulis sebagai $label';
  }

  @override
  String get formatJson => 'Format JSON';

  @override
  String get prettyPrint => 'Kemaskan';

  @override
  String get minify => 'Padatkan';

  @override
  String get insertPlaceholder => 'Sisip pemegang tempat';

  @override
  String get retain => 'Retain';

  @override
  String get qosSentOnceNeverConfirmed =>
      'QoS 0: dihantar sekali, tidak pernah disahkan.';

  @override
  String get qosTheBrokerConfirmsMayArrive =>
      'QoS 1: broker mengesahkan; mungkin tiba dua kali.';

  @override
  String get qosTheBrokerConfirmsArrivesOnce =>
      'QoS 2: broker mengesahkan; tiba sekali sahaja.';

  @override
  String get retainTheBrokerKeepsItFor =>
      ' Retain: broker menyimpannya untuk pelanggan baharu.';

  @override
  String get propertiesResponseTopicAndRequestsNeed =>
      'Sifat, topik respons dan permintaan memerlukan MQTT 5. Sambungan ini menggunakan MQTT 3.1.1; versinya ada dalam tetapan sambungan.';

  @override
  String get publish => 'Terbitkan';

  @override
  String get saveThisMessage => 'Simpan mesej ini';

  @override
  String repeatingEverySent(Object every, Object sent) {
    return 'Mengulang setiap $every, $sent dihantar';
  }

  @override
  String editsAboveAreNotPickedUp(Object topic) {
    return '$topic. Suntingan di atas tidak diambil kira.';
  }

  @override
  String get stop => 'Henti';

  @override
  String get repeatEvery => 'Ulang setiap';

  @override
  String get start => 'Mula';

  @override
  String get topic => 'Topik';

  @override
  String get mqttProperties => 'Sifat MQTT 5';

  @override
  String get contentType => 'Jenis kandungan';

  @override
  String get expiryInSeconds => 'Tamat tempoh (saat)';

  @override
  String get never => 'Tidak pernah';

  @override
  String get responseTopic2 => 'Topik respons';

  @override
  String get correlationData => 'Data korelasi';

  @override
  String get sendAndWaitForReply => 'Hantar dan tunggu jawapan';

  @override
  String get key => 'Kunci';

  @override
  String get removeProperty => 'Buang sifat';

  @override
  String get userProperty => 'Sifat pengguna';

  @override
  String get savedMessages2 => 'Mesej disimpan';

  @override
  String get saveAMessageWithTheBookmark =>
      'Simpan mesej dengan butang penanda buku untuk menghantarnya semula kemudian.';

  @override
  String get retained => ' · retained';

  @override
  String get sendNow => 'Hantar sekarang';

  @override
  String get openInTheForm => 'Buka dalam borang';

  @override
  String playing(Object name) {
    return 'Menjalankan \"$name\"';
  }

  @override
  String get publishSeveralMessagesWithPausesIn =>
      'Terbitkan beberapa mesej dengan jeda di antaranya';

  @override
  String saved2(Object count) {
    return '$count disimpan';
  }

  @override
  String get publishedThisSession => 'Diterbitkan dalam sesi ini';

  @override
  String deleted(Object name) {
    return '\"$name\" dipadam';
  }

  @override
  String get undo => 'Buat asal';

  @override
  String get tooMuchDataForAQr => 'Terlalu banyak data untuk kod QR';

  @override
  String get scanWithMqtteyeMoreThenScan =>
      'Imbas dengan MqttEye (Lagi, kemudian Imbas kod QR). Kata laluan dan kunci peribadi tidak disertakan.';

  @override
  String leftOutToFitUseCopy(Object join) {
    return 'Ditinggalkan supaya muat: $join. Gunakan \"Salin sebagai JSON\" untuk berkongsi semuanya.';
  }

  @override
  String get jsonCopied => 'JSON disalin';

  @override
  String get copyJson => 'Salin JSON';

  @override
  String get notAnMqtteyeConnectionQrCode => 'Bukan kod QR sambungan MqttEye';

  @override
  String couldNotImport(Object e) {
    return 'Tidak dapat mengimport: $e';
  }

  @override
  String get scanConnectionQrCode => 'Imbas kod QR sambungan';

  @override
  String get cameraUnavailable => 'Kamera tidak tersedia';

  @override
  String get allowCameraAccessInSystemSettings =>
      'Benarkan akses kamera dalam tetapan sistem untuk mengimbas kod QR.';

  @override
  String get overdue => 'Lewat';

  @override
  String get quietMin => 'Senyap > 5 min';

  @override
  String get quietH => 'Senyap > 1 jam';

  @override
  String notSelectSinceNothingCanArrive(String offlineSince) {
    String _temp0 = intl.Intl.selectLogic(offlineSince, {
      'none': '',
      'other': ' sejak $offlineSince',
    });
    return 'Tidak bersambung$_temp0. Tiada apa-apa boleh tiba, jadi tiada yang dikira lewat.';
  }

  @override
  String topicsSilentForMoreThanTheir(Object overdueFactor) {
    return 'Topik yang senyap lebih daripada $overdueFactor× selang biasanya, dan nilai yang hanya diketahui daripada sesi lalu.';
  }

  @override
  String get longestSilentFirst => 'Paling lama senyap dahulu.';

  @override
  String get staticRetained => 'Retained statik';

  @override
  String get includeRetainedTopicsThatWereOnly =>
      'Sertakan topik retained yang hanya dihantar sekali, seperti konfigurasi';

  @override
  String get noTopicsYet => 'Belum ada topik';

  @override
  String get nothingOverdue => 'Tiada yang lewat';

  @override
  String get noTopicsThisQuiet => 'Tiada topik sesenyap ini';

  @override
  String get everyTopicWithARegularRhythm =>
      'Setiap topik yang mempunyai rentak tetap telah melapor tepat masa.';

  @override
  String get notSeenSinceTheLastSession => 'tidak dilihat sejak sesi lalu';

  @override
  String usuallyEvery(Object usual) {
    return 'biasanya setiap $usual';
  }

  @override
  String get retainedSentOnce => 'retained, dihantar sekali';

  @override
  String get notEnoughMessagesToKnowIts =>
      'mesej tidak cukup untuk mengetahui rentaknya';

  @override
  String get noRecordingsYet => 'Belum ada rakaman';

  @override
  String get openAConnectionAndChooseTools =>
      'Buka sambungan dan pilih Alat, Rakam mesej. Trafik disimpan ke dalam fail yang boleh anda teliti, kongsi atau main semula ke broker kemudian.';

  @override
  String msgs(Object started, Object value, Object messages, Object bytes) {
    return '$started · $value$messages mesej · $bytes';
  }

  @override
  String replay(Object connection) {
    return 'Main semula · $connection';
  }

  @override
  String replayMessageMessages(num n) {
    return 'Main semula $n mesej?';
  }

  @override
  String theyArePublishedToOnTheir(Object uri) {
    return 'Mesej diterbitkan ke $uri pada topik asalnya, termasuk mesej retained. Peranti yang mendengar di sana mungkin bertindak balas.';
  }

  @override
  String get replay2 => 'Main semula';

  @override
  String sentMessageMessagesTo(num sent, Object name) {
    return '$sent mesej dihantar ke $name';
  }

  @override
  String get deleteRecording => 'Padam rakaman?';

  @override
  String theFileWithMessageMessagesIs(num messages) {
    return 'Fail dengan $messages mesej akan dibuang selama-lamanya.';
  }

  @override
  String get recording => 'Rakaman';

  @override
  String get share => 'Kongsi';

  @override
  String get started => 'Bermula';

  @override
  String get duration => 'Tempoh';

  @override
  String get messages => 'Mesej';

  @override
  String get size => 'Saiz';

  @override
  String get filter => 'Penapis';

  @override
  String get openInExplorer => 'Lihat sebagai pepohon';

  @override
  String get replayToABroker => 'Main semula ke broker';

  @override
  String get rePublishesTheReceivedMessagesWith =>
      'Menerbitkan semula mesej yang diterima dengan masa asalnya ke broker yang bersambung (topik, QoS dan penanda retain dikekalkan). Berhenti apabila anda meninggalkan skrin ini.';

  @override
  String sent2(Object sent, Object total) {
    return '$sent / $total dihantar';
  }

  @override
  String get resume => 'Sambung semula';

  @override
  String get pause => 'Jeda';

  @override
  String get connectToABrokerFirstTo =>
      'Sambung ke broker dahulu untuk memainkannya semula.';

  @override
  String replayTo(Object name) {
    return 'Main semula ke $name';
  }

  @override
  String get newResponder => 'Penjawab baharu';

  @override
  String get noAutoResponders => 'Tiada penjawab automatik';

  @override
  String get letTheAppPlayADevice =>
      'Biar aplikasi berperanan sebagai peranti atau perkhidmatan semasa anda menguji: apabila mesej yang sepadan tiba, ia menerbitkan jawapan. Contohnya, jawab \"devices/+/get\" dengan keadaan peranti, sahkan arahan, atau balas permintaan MQTT 5.';

  @override
  String get sendReplies => 'Hantar jawapan';

  @override
  String get thisConnectionIsReadOnly => 'Sambungan ini baca sahaja.';

  @override
  String onlyWhileThisConnectionIsOpen(String production) {
    String _temp0 = intl.Intl.selectLogic(production, {
      'yes': ' Pada broker pengeluaran, ia bermula dalam keadaan mati.',
      'other': '',
    });
    return 'Hanya semasa sambungan ini terbuka.$_temp0';
  }

  @override
  String get sendAutomaticReplies => 'Hantar jawapan automatik?';

  @override
  String get allow => 'Benarkan';

  @override
  String repliesOnSent(Object describe, Object replyTopic, num id) {
    String _temp0 = intl.Intl.pluralLogic(
      id,
      locale: localeName,
      other: ' · $id dihantar',
      zero: '',
    );
    return '$describe\nMenjawab pada $replyTopic$_temp0';
  }

  @override
  String get theMqtt5ResponseTopic => 'topik respons MQTT 5';

  @override
  String get editResponder => 'Edit penjawab';

  @override
  String get eGFakeThermostat => 'cth. Termostat olok-olok';

  @override
  String get eGCmd => 'cth. cmd';

  @override
  String get condition => 'Syarat';

  @override
  String get oldStateReplayedWhenSubscribing =>
      'Keadaan lama yang dihantar semula semasa melanggan';

  @override
  String get replyTopic => 'Topik jawapan';

  @override
  String emptyTheRequestsMqttResponseTopic(Object value, Object value2) {
    return 'Kosong: topik respons MQTT 5 permintaan itu. $value dan $value2 (aras N, -1 = terakhir) boleh digunakan di sini.';
  }

  @override
  String get replyPayload => 'Payload jawapan';

  @override
  String get retainReplies => 'Retain jawapan';

  @override
  String get delayBeforeReplyingSeconds => 'Lengah sebelum menjawab (saat)';

  @override
  String get to3600 => '0 hingga 3600';

  @override
  String repliesToTheAppsOwnReplies(Object responderBurstLimit) {
    return 'Jawapan kepada jawapan aplikasi sendiri diabaikan, dan peraturan yang tercetus lebih daripada $responderBurstLimit kali sesaat dijeda untuk menghentikan gelung.';
  }

  @override
  String get repeatsUntilStopped => 'berulang sehingga dihentikan';

  @override
  String get runsOnce => 'dijalankan sekali';

  @override
  String runs(Object n) {
    return 'dijalankan $n×';
  }

  @override
  String get noSequencesYet => 'Belum ada urutan';

  @override
  String get aSequencePublishesSeveralMessagesWith =>
      'Urutan menerbitkan beberapa mesej dengan jeda di antaranya, cth. \"tetapkan mod, tunggu 2 s, cetus, tunggu 5 s, set semula\", untuk ujian peranti yang boleh diulang.';

  @override
  String playing2(Object name) {
    return 'Menjalankan \"$name\"';
  }

  @override
  String stepOf(Object sequenceStep, Object count, Object sequenceRound) {
    return 'Langkah $sequenceStep daripada $count$sequenceRound';
  }

  @override
  String get lastRunStopped => 'Larian terakhir berhenti';

  @override
  String stepSteps(num count, Object duration, Object s) {
    return '$count langkah · $duration · $s';
  }

  @override
  String get run => 'Jalankan';

  @override
  String run2(Object name) {
    return 'Jalankan \"$name\"?';
  }

  @override
  String get editSequence => 'Edit urutan';

  @override
  String delete3(Object name) {
    return 'Padam \"$name\"?';
  }

  @override
  String get sequence2 => 'Urutan';

  @override
  String get untilStopped => 'sehingga dihentikan';

  @override
  String get addStep => 'Tambah langkah';

  @override
  String step(Object index) {
    return 'Langkah $index';
  }

  @override
  String get moveUp => 'Gerak ke atas';

  @override
  String get moveDown => 'Gerak ke bawah';

  @override
  String get thenWaitSeconds => 'Kemudian tunggu (saat)';

  @override
  String get secondsOrMore => 'Saat, 0 atau lebih';

  @override
  String get pausedMessagesAreStillBeingReceived =>
      'Dijeda. Mesej masih diterima.';

  @override
  String get production => 'Pengeluaran';

  @override
  String get simulated => 'Simulasi';

  @override
  String newAlertNewAlerts(num unseen) {
    return '$unseen amaran baharu';
  }

  @override
  String get clearAllData2 => 'Kosongkan semua data?';

  @override
  String get removesTheTopicsMessagesAndStatistics =>
      'Membuang topik, mesej dan statistik yang dipaparkan di sini. Tiada apa-apa dipadam pada broker. Nilai yang disimpannya kembali apabila anda menyambung semula, yang lain dengan mesej seterusnya.';

  @override
  String get clear => 'Kosongkan';

  @override
  String savedMessageMessagesFindThemUnder(num messages) {
    return '$messages mesej disimpan. Cari di bawah Alat, Rakaman.';
  }

  @override
  String get writesEveryMessageToAFile =>
      'Menulis setiap mesej ke dalam fail pada peranti ini sehingga anda berhenti (200 MB paling banyak). Payload disimpan seadanya, tanpa penyulitan.';

  @override
  String get onlyTopicsMatching => 'Hanya topik yang sepadan';

  @override
  String couldNotStartRecording(Object e) {
    return 'Tidak dapat memulakan rakaman: $e';
  }

  @override
  String recordingMessageMessages(Object filter, num messages, Object bytes) {
    return 'Merakam $filter· $messages mesej · $bytes';
  }

  @override
  String recordingWithMessageMessagesNotConnected(num streamLength) {
    return 'Rakaman dengan $streamLength mesej. Tidak bersambung.';
  }

  @override
  String get theChangedConnectionSettingsApplyAfter =>
      'Tetapan sambungan yang diubah berkuat kuasa selepas menyambung semula.';

  @override
  String get reconnect => 'Sambung semula';

  @override
  String get moreMessagesArriveThanThisDevice =>
      'Lebih banyak mesej tiba daripada yang mampu diproses oleh peranti ini. Nilai dipaparkan lewat; kurangkan langganan.';

  @override
  String anotherClientConnectedWithTheClient(Object connectedClientId) {
    return 'Klien lain bersambung dengan client ID \"$connectedClientId\", jadi broker menutup sambungan ini.';
  }

  @override
  String theBrokerKeepsClosingThisConnection(Object connectedClientId) {
    return 'Broker sentiasa menutup sambungan ini sebaik sahaja menerimanya. Selalunya klien lain menggunakan client ID yang sama, \"$connectedClientId\".';
  }

  @override
  String get useANewId => 'Guna ID baharu';

  @override
  String get reconnecting2 => 'Menyambung semula…';

  @override
  String connectionLostCouldNotConnectTrying(String value, Object secs) {
    String _temp0 = intl.Intl.selectLogic(value, {
      'yes': 'Sambungan terputus',
      'other': 'Tidak dapat menyambung',
    });
    return '$_temp0. Mencuba lagi dalam $secs s.';
  }

  @override
  String get couldNotConnect => 'Tidak dapat menyambung';

  @override
  String get now => 'Sekarang';

  @override
  String get diagnose => 'Diagnos';

  @override
  String get retry => 'Cuba lagi';

  @override
  String get notConnected2 => 'Tidak bersambung.';

  @override
  String get notConnectedShowingTheLastValues =>
      'Tidak bersambung. Menunjukkan nilai terakhir yang diterima.';

  @override
  String get checkTheUsernameAndPasswordSome =>
      '. Semak nama pengguna dan kata laluan; sesetengah broker turut mengehadkan client ID yang boleh bersambung.';

  @override
  String get tryAnotherClientId => '. Cuba client ID lain.';

  @override
  String get tryTheOtherMqttVersion => '. Cuba versi MQTT yang satu lagi.';

  @override
  String get appearance => 'Paparan';

  @override
  String get system => 'Sistem';

  @override
  String get light => 'Cerah';

  @override
  String get dark => 'Gelap';

  @override
  String get highlightUpdates => 'Serlahkan kemas kini';

  @override
  String get flashTopicsInTheTreeWhen =>
      'Kelipkan topik dalam pepohon apabila berubah';

  @override
  String get readableTimestamps => 'Cap masa mudah dibaca';

  @override
  String get showTheDateNextToNumbers =>
      'Tunjuk tarikh di sebelah nombor yang kelihatan seperti cap masa Unix';

  @override
  String get showSysTopics => 'Tunjuk topik \$SYS';

  @override
  String get brokerStatisticsTopicsInTheTree =>
      'Topik statistik broker dalam pepohon';

  @override
  String get defaultPayloadView => 'Paparan payload lalai';

  @override
  String get keepScreenOn => 'Kekalkan skrin menyala';

  @override
  String get whileABrokerSessionIsOpen => 'Semasa sesi broker terbuka';

  @override
  String get stayConnectedInBackground => 'Kekal bersambung di latar belakang';

  @override
  String get keepsReceivingWhileTheAppIs =>
      'Terus menerima semasa aplikasi di latar belakang, dengan pemberitahuan berterusan. Menggunakan lebih banyak bateri. Mulai Android 15, paling lama 6 jam sehari. Berakhir apabila aplikasi dileret keluar daripada senarai aplikasi terkini.';

  @override
  String get iosPausesAppsInTheBackground =>
      'iOS menjeda aplikasi di latar belakang, jadi sambungan ditutup dan disambung semula secara automatik apabila anda kembali.';

  @override
  String get privacy => 'Privasi';

  @override
  String get appLock => 'Kunci aplikasi';

  @override
  String get askForFingerprintFaceOrScreen =>
      'Minta cap jari, muka atau kunci skrin untuk membuka MqttEye. Dimatikan secara lalai.';

  @override
  String get lockAgainAfter => 'Kunci semula selepas';

  @override
  String get timeInTheBackgroundBeforeIt =>
      'Masa di latar belakang sebelum ia berkunci';

  @override
  String get immediately => 'Serta-merta';

  @override
  String get min3 => '1 min';

  @override
  String get hideContentInTheAppSwitcher =>
      'Sembunyikan kandungan dalam penukar aplikasi';

  @override
  String get showsABlankPageThereScreenshots =>
      'Menunjukkan halaman kosong di sana. Tangkapan skrin masih boleh dibuat.';

  @override
  String get alsoBlocksScreenshotsAndScreenSharing =>
      'Turut menyekat tangkapan skrin dan perkongsian skrin.';

  @override
  String get streetImagesInTheMap => 'Imej jalan dalam peta';

  @override
  String get fromOpenstreetmapOrgWhichSeesThe =>
      'Daripada openstreetmap.org, yang tahu kawasan yang anda lihat';

  @override
  String get rememberLastValues => 'Ingat nilai terakhir';

  @override
  String get keepsTheLatestValueOfEvery =>
      'Menyimpan nilai terkini setiap topik pada peranti ini, untuk ditunjukkan sebaik sahaja aplikasi dibuka. Mematikannya akan memadam nilai itu.';

  @override
  String get memory => 'Memori';

  @override
  String get historyPerTopic => 'Sejarah setiap topik';

  @override
  String get messagesKeptForHistoryChartsDiffs =>
      'Mesej yang disimpan untuk sejarah, carta & perbezaan';

  @override
  String get dashboardHistory => 'Sejarah papan pemuka';

  @override
  String get howFarBackValueGaugeAnd =>
      'Sejauh mana jubin nilai, tolok dan carta mengingati (hingga 10,000 titik setiap topik), dikekalkan selepas mula semula';

  @override
  String get days => '3 hari';

  @override
  String get streamBuffer => 'Penimbal strim';

  @override
  String get messagesKeptInTheLiveStream =>
      'Mesej yang disimpan dalam strim langsung';

  @override
  String get confirmDestructiveActions => 'Sahkan tindakan yang memusnahkan';

  @override
  String get askBeforeDeletingRetainedMessagesOr =>
      'Tanya sebelum memadam mesej retained atau mengosongkan data';

  @override
  String get backupAndExport => 'Sandaran dan eksport';

  @override
  String get connectionsDashboardsRulesAndSettingsIn =>
      'Sambungan, papan pemuka, peraturan dan tetapan dalam satu fail; kata laluan hanya disulitkan dengan frasa laluan';

  @override
  String get restoreFromBackup => 'Pulihkan daripada sandaran';

  @override
  String get forExampleOnANewPhone => 'Contohnya pada telefon baharu';

  @override
  String get exportAllConnections => 'Eksport semua sambungan';

  @override
  String get copiesJsonToTheClipboardNo =>
      'Menyalin JSON ke papan keratan (tanpa kata laluan)';

  @override
  String connectionConnectionsCopied(num count) {
    return '$count sambungan disalin';
  }

  @override
  String get about => 'Perihal';

  @override
  String get mqttAndOverTcpTlsAnd =>
      'MQTT 3.1.1 dan 5.0 melalui TCP, TLS dan WebSocket. Tiada akaun, tiada analitik: aplikasi hanya berhubung dengan broker yang anda tambah, dan dengan openstreetmap.org jika anda membenarkan imej peta.';

  @override
  String get nothingStored => 'Tiada apa-apa disimpan';

  @override
  String onThisDevice(Object bytes) {
    return '$bytes pada peranti ini';
  }

  @override
  String delete4(Object toLowerCase) {
    return 'Padam $toLowerCase?';
  }

  @override
  String get forAllConnectionsThisCannotBe =>
      'Untuk semua sambungan. Ini tidak boleh dibuat asal.';

  @override
  String get lastValues => 'Nilai terakhir';

  @override
  String get protocol => 'Protokol';

  @override
  String get pingLatency => 'Kependaman ping';

  @override
  String get reconnects => 'Sambungan semula';

  @override
  String get received => 'Diterima';

  @override
  String get published => 'Diterbitkan';

  @override
  String get retained2 => 'Retained';

  @override
  String historyInMemoryOfAtMost(
    Object historyCost,
    Object maxHistoryCost,
    String memoryTrims,
  ) {
    String _temp0 = intl.Intl.selectLogic(memoryTrims, {
      'yes': ' Had telah dicapai, jadi mesej lama digugurkan. Setiap topik mengekalkan nilai terkininya.',
      'other': '',
    });
    return 'Sejarah dalam memori: $historyCost daripada paling banyak $maxHistoryCost.$_temp0';
  }

  @override
  String get messagesPerSecond => 'Mesej sesaat';

  @override
  String sPeakMsgSInLast(Object round, Object round2) {
    return '$round/s · puncak $round2 mesej/s dalam 60 s lalu';
  }

  @override
  String get busiestTopics => 'Topik paling sibuk';

  @override
  String get connectionLog => 'Log sambungan';

  @override
  String get noEvents => 'Tiada peristiwa';

  @override
  String get seeTheBrokersOwnStatistics => 'Lihat statistik broker sendiri';

  @override
  String get manyBrokersMosquittoEmqxPublishVersion =>
      'Banyak broker (Mosquitto, EMQX…) menerbitkan versi, masa beroperasi, klien dan beban di bawah \$SYS, yang tidak termasuk dalam \"#\".';

  @override
  String get noMessagesYet => 'Belum ada mesej';

  @override
  String get noMessagesMatchTheFilter => 'Tiada mesej sepadan dengan penapis';

  @override
  String get messagesAppearHereAsTheyArrive =>
      'Mesej muncul di sini sebaik sahaja tiba, yang terbaharu dahulu.';

  @override
  String get newest => 'Terbaharu';

  @override
  String newLabel3(Object newWhileHeld) {
    return '$newWhileHeld baharu';
  }

  @override
  String get selectAMessageToInspectIt => 'Pilih mesej untuk memeriksanya';

  @override
  String olderMessageOlderMessagesLeftThe(
    Object dropped,
    Object streamLimit,
    Object maxStreamCost,
    num dropped2,
  ) {
    return '$dropped mesej lama telah meninggalkan strim, yang memuatkan $streamLimit mesej atau $maxStreamCost. Untuk menyimpan semuanya, rakam ke fail.';
  }

  @override
  String get publishedOnly => 'diterbitkan sahaja';

  @override
  String get receivedOnly => 'diterima sahaja';

  @override
  String get retainedOnly => 'retained sahaja';

  @override
  String get searchingPayloads => 'mencari payload';

  @override
  String get textOrWildcardEGHome => 'Teks atau aksara bebas, cth. home/#';

  @override
  String get publishedHere => 'Diterbitkan di sini';

  @override
  String get retainedOnly2 => 'Retained sahaja';

  @override
  String get searchInPayloads => 'Cari dalam payload';

  @override
  String get clearStream => 'Kosongkan strim';

  @override
  String messageMessages(Object total, num total2) {
    return '$total mesej';
  }

  @override
  String ofMessages(Object shown, Object total) {
    return '$shown daripada $total mesej';
  }

  @override
  String get emptyDeletesTheRetainedMessage =>
      '(kosong: memadam mesej retained)';

  @override
  String get editSubscription => 'Edit langganan';

  @override
  String get matchesOneLevelMatchesAllRemaining =>
      '+ sepadan dengan satu aras, # sepadan dengan semua aras selebihnya';

  @override
  String get maxQos => 'QoS maksimum';

  @override
  String get noLocal => 'Tanpa mesej sendiri (No Local)';

  @override
  String get dontReceiveMessagesYouPublish =>
      'Jangan terima mesej yang anda terbitkan';

  @override
  String get retainAsPublished => 'Kekalkan retain seperti diterbitkan';

  @override
  String get keepTheOriginalRetainFlag => 'Kekalkan penanda retain asal';

  @override
  String get retainHandling => 'Pengendalian mesej retained';

  @override
  String get noSubscriptions => 'Tiada langganan';

  @override
  String get subscribeToATopicFilterSuch =>
      'Langgan penapis topik seperti # untuk mula menerima mesej.';

  @override
  String receive(Object filter) {
    return 'Terima $filter';
  }

  @override
  String topicTopics2(num matched) {
    return '$matched topik';
  }

  @override
  String get unsubscribe => 'Henti melanggan';

  @override
  String unsubscribedFrom2(Object filter) {
    return 'Langganan $filter dihentikan';
  }

  @override
  String get receiving => 'Menerima';

  @override
  String get waitingForBroker => 'Menunggu broker';

  @override
  String get refusedByBroker => 'Ditolak oleh broker';

  @override
  String get updated => 'Dikemas kini';

  @override
  String get matchesOneLevelEverythingBelow =>
      '+ sepadan dengan satu aras, # semua di bawahnya';

  @override
  String get jsonFieldsColumns => 'Medan JSON (lajur)';

  @override
  String get emptyShowsTheWholePayload => 'Kosong menunjukkan seluruh payload';

  @override
  String get enterAFilterToCompareTopics =>
      'Masukkan penapis untuk membandingkan topik sebelah-menyebelah.';

  @override
  String matchingTopicMatchingTopics(num count) {
    return '$count topik sepadan';
  }

  @override
  String get noMatchingTopicsYet => 'Belum ada topik yang sepadan';

  @override
  String get editTile => 'Edit jubin';

  @override
  String get close => 'Tutup';

  @override
  String get title => 'Tajuk';

  @override
  String get stateTopic => 'Topik keadaan';

  @override
  String get whereTheCurrentValueIsRead => 'Tempat nilai semasa dibaca';

  @override
  String get whereCommandsArePublished => 'Tempat arahan diterbitkan';

  @override
  String get eGStateOrSensorTemperature => 'cth. state atau sensor.temperature';

  @override
  String get unit => 'Unit';

  @override
  String get step2 => 'Langkah';

  @override
  String get onPayload => 'Payload hidup';

  @override
  String get offPayload => 'Payload mati';

  @override
  String get stateWhenOn => 'Keadaan semasa hidup';

  @override
  String get sameAsOnPayload => 'Sama seperti payload hidup';

  @override
  String get stateWhenOff => 'Keadaan semasa mati';

  @override
  String get sameAsOffPayload => 'Sama seperti payload mati';

  @override
  String get command => 'Arahan';

  @override
  String get commandTopic => 'Topik arahan';

  @override
  String get leaveEmptyToPublishToThe =>
      'Biarkan kosong untuk menerbitkan ke topik keadaan';

  @override
  String get payloadTemplate => 'Templat payload';

  @override
  String isReplacedEmptySendsTheValue(Object value) {
    return '$value diganti; kosong menghantar nilai seadanya';
  }

  @override
  String get askBeforeSending => 'Tanya sebelum menghantar';

  @override
  String get forThingsLikeDoorsLocksOr =>
      'Untuk perkara seperti pintu, kunci atau pam, di mana ketikan tersilap memberi kesan';

  @override
  String get look => 'Rupa';

  @override
  String get fullWidth => 'Lebar penuh';

  @override
  String get conversion => 'Penukaran';

  @override
  String get shownValueReportedMultiplyAddFor =>
      'Nilai dipaparkan = dilaporkan × darab + tambah. Untuk bacaan mentah, unit lain atau peratusan.';

  @override
  String get multiply => 'Darab';

  @override
  String get decimals => 'Tempat perpuluhan';

  @override
  String get cToF => '°C ke °F';

  @override
  String get fToC => '°F ke °C';

  @override
  String get to2 => '0–1 ke %';

  @override
  String get noConversion => 'Tiada penukaran';

  @override
  String newLabel4(Object unseenAlerts) {
    return '$unseenAlerts baharu';
  }

  @override
  String topicTopicsFailing(num failing) {
    return '$failing topik gagal';
  }

  @override
  String messageMessages2(num messages, Object bytes) {
    return '$messages mesej, $bytes';
  }

  @override
  String messagesJsonOrCsv(Object streamLength) {
    return '$streamLength mesej, JSON atau CSV';
  }

  @override
  String running(Object name) {
    return 'Menjalankan \"$name\"';
  }

  @override
  String pausedReady(Object responders) {
    return 'Dijeda, $responders sedia';
  }

  @override
  String refusedByTheBroker(Object refused) {
    return '$refused ditolak oleh broker';
  }

  @override
  String get noMessagesToExport => 'Tiada mesej untuk dieksport';

  @override
  String olderMessagesAreNoLongerIn(Object streamDropped) {
    return '$streamDropped mesej lama tiada lagi dalam memori dan tidak disertakan.';
  }

  @override
  String get publishToThisTopic => 'Terbitkan ke topik ini';

  @override
  String get history2 => 'Sejarah';

  @override
  String get diff => 'Beza';

  @override
  String notSelectSinceNoNewMessages(String offlineSince) {
    String _temp0 = intl.Intl.selectLogic(offlineSince, {
      'none': '',
      'other': ' sejak $offlineSince',
    });
    return 'Tidak bersambung$_temp0. Tiada mesej baharu boleh tiba.';
  }

  @override
  String pausedAtNewer(Object timestamp, num node) {
    String _temp0 = intl.Intl.pluralLogic(
      node,
      locale: localeName,
      other: ', $node lebih baharu',
      zero: '',
    );
    return 'Dijeda pada $timestamp$_temp0';
  }

  @override
  String fails(Object displayName, Object join) {
    return 'Gagal \"$displayName\": $join';
  }

  @override
  String get noValue => 'Tiada nilai';

  @override
  String get theRetainedMessageWasDeletedFrom =>
      'Mesej retained telah dipadam daripada broker.';

  @override
  String get theDataWasClearedInThis =>
      'Data telah dikosongkan dalam aplikasi ini. Topik muncul semula apabila mesej tiba.';

  @override
  String get nothingWasReceivedOnThisTopic =>
      'Tiada apa-apa diterima pada topik ini sendiri, hanya di bawahnya.';

  @override
  String get showInStream => 'Tunjuk dalam Strim';

  @override
  String get removeFromDashboard => 'Buang daripada papan pemuka';

  @override
  String get designADashboardTile => 'Reka jubin papan pemuka…';

  @override
  String get createAlert => 'Cipta amaran…';

  @override
  String get createDecoder => 'Cipta penyahkod…';

  @override
  String get friendlyName => 'Nama paparan…';

  @override
  String get exportHistory => 'Eksport sejarah…';

  @override
  String get requestSparkplugRebirth => 'Minta rebirth Sparkplug';

  @override
  String get deleteRetainedMessage => 'Padam mesej retained';

  @override
  String get holdTwoMessagesToCompareThem =>
      'Tahan dua mesej untuk membandingkannya.';

  @override
  String get nowPickTheSecondOne => 'Sekarang pilih yang kedua.';

  @override
  String get twoPickedTheDiffTabCompares =>
      'Dua dipilih. Tab Beza membandingkannya.';

  @override
  String olderMessagesAreNoLongerIn2(Object gone) {
    return '$gone mesej lama tiada lagi dalam memori. Had setiap topik ada dalam Tetapan.';
  }

  @override
  String get thatIsEverythingReceivedSinceConnecting =>
      'Itulah semua yang diterima sejak bersambung.';

  @override
  String get fromAnEarlierSession => 'Daripada sesi terdahulu';

  @override
  String get nothingToCompareYet => 'Belum ada apa-apa untuk dibandingkan';

  @override
  String get theDiffAppearsOnceThisTopic =>
      'Perbezaan muncul sebaik sahaja topik ini menerima sekurang-kurangnya dua mesej.';

  @override
  String toApart(Object timestamp, Object timestamp2, Object timestamp3) {
    return '$timestamp hingga $timestamp2, selang $timestamp3';
  }

  @override
  String get latestTwo => 'Dua terkini';

  @override
  String get sameAsBefore => 'Sama seperti sebelumnya';

  @override
  String removed(Object path) {
    return '$path dibuang';
  }

  @override
  String wasNow(Object path, Object before, Object after) {
    return '$path sebelum ini $before, kini $after';
  }

  @override
  String more2(Object more) {
    return ', $more lagi';
  }

  @override
  String get chartThisField => 'Cartakan medan ini';

  @override
  String get sameAsTheMessageBefore => 'Sama seperti mesej sebelumnya.';

  @override
  String before2(Object maxLength, Object changed) {
    return 'Sebelum: $maxLength$changed';
  }

  @override
  String get message => 'Mesej';

  @override
  String get timing => 'Selang mesej';

  @override
  String get justNow => 'baru sahaja';

  @override
  String ago3(Object age) {
    return '$age lalu';
  }

  @override
  String savedFromAnEarlierSessionNothing(Object ago) {
    return 'Disimpan daripada sesi terdahulu, $ago. Tiada apa-apa diterima sejak itu.';
  }

  @override
  String publishedFromThisApp(Object ago) {
    return 'Diterbitkan daripada aplikasi ini $ago';
  }

  @override
  String storedByTheBrokerDeliveredWhen(Object ago) {
    return 'Disimpan oleh broker, dihantar $ago. Masa asal penerbitannya tidak diketahui.';
  }

  @override
  String receivedMessagesUsuallyComeEverySo(Object ago, Object usual) {
    return 'Diterima $ago. Biasanya setiap $usual, jadi kali ini lebih lama.';
  }

  @override
  String receivedUsuallyEvery(Object ago, String usual) {
    String _temp0 = intl.Intl.selectLogic(usual, {
      'none': '',
      'other': ', biasanya setiap $usual',
    });
    return 'Diterima $ago$_temp0';
  }

  @override
  String get usualInterval => 'Selang biasa';

  @override
  String get shortest => 'Terpendek';

  @override
  String get longest => 'Terpanjang';

  @override
  String get basedOn => 'Berdasarkan';

  @override
  String theLastLiveMessages(Object count) {
    return '$count mesej langsung terakhir';
  }

  @override
  String get nothingToChart => 'Tiada apa-apa untuk dicartakan';

  @override
  String get numbersOnOffValuesAndNumeric =>
      'Nombor, nilai hidup/mati dan medan berangka dalam JSON boleh dicartakan. Topik ini tiada satu pun.';

  @override
  String get field => 'Medan';

  @override
  String get latest => 'Terkini';

  @override
  String get lowest => 'Terendah';

  @override
  String get highest => 'Tertinggi';

  @override
  String get average => 'Purata';

  @override
  String get oneValueSoFar => 'Satu nilai setakat ini.';

  @override
  String selectTheLineBreaksWhereNothing(Object count, String gaps) {
    String _temp0 = intl.Intl.selectLogic(gaps, {
      'yes': '. Garis terputus di tempat tiada apa-apa tiba buat seketika.',
      'other': '',
    });
    return '$count nilai$_temp0';
  }

  @override
  String get holdEachValueUntilTheNext =>
      'Kekalkan setiap nilai sehingga yang berikutnya';

  @override
  String get forTopicsThatOnlySendChanges =>
      'Untuk topik yang hanya menghantar perubahan';

  @override
  String get compareWithOtherTopics => 'Bandingkan dengan topik lain';

  @override
  String get selectATopicToSeeIts =>
      'Pilih topik untuk melihat nilai, sejarah dan cartanya';

  @override
  String theBrokerRefusedTheSubscriptionTo(Object single) {
    return 'Broker menolak langganan kepada $single. Sesetengah topik mungkin tiada.';
  }

  @override
  String theBrokerRefusedSubscriptionsTopicsMay(Object count) {
    return 'Broker menolak $count langganan. Sesetengah topik mungkin tiada.';
  }

  @override
  String get review => 'Semak';

  @override
  String get findATopic => 'Cari topik';

  @override
  String get sortAndExpand => 'Isih dan kembangkan';

  @override
  String get expandAll => 'Kembangkan semua';

  @override
  String get collapseAll => 'Kuncupkan semua';

  @override
  String topicLimitReachedMessagesOnOther(
    Object maxTopics,
    Object messagesOnIgnoredTopics,
  ) {
    return 'Had topik dicapai ($maxTopics). $messagesOnIgnoredTopics mesej pada topik lain hanya ada dalam strim. Langgan topik yang lebih sedikit untuk melihatnya di sini.';
  }

  @override
  String noTopicsMatch(Object query) {
    return 'Tiada topik sepadan dengan \"$query\"';
  }

  @override
  String get onlyTopicsAndFriendlyNamesAre =>
      'Hanya topik dan nama paparan dicari di sini.';

  @override
  String get searchPayloadsInStream => 'Cari payload dalam Strim';

  @override
  String get addASubscriptionToChooseWhich =>
      'Tambah langganan untuk memilih topik yang diterima.';

  @override
  String subscribedToTopicsAppearAsSoon(Object filters) {
    return 'Melanggan $filters. Topik muncul sebaik sahaja sesuatu diterbitkan kepadanya.';
  }

  @override
  String get connectToTheBrokerToBuild =>
      'Sambung ke broker untuk membina pepohon topik.';

  @override
  String get copyValue => 'Salin nilai';

  @override
  String get valueCopied => 'Nilai disalin';

  @override
  String get giveItAFriendlyName => 'Beri nama paparan';

  @override
  String rename2(Object path) {
    return 'Namakan semula \"$path\"';
  }

  @override
  String get showAsTable => 'Tunjuk sebagai jadual';

  @override
  String get copyBranchAsJson => 'Salin cabang sebagai JSON…';

  @override
  String get expandEverythingBelow => 'Kembangkan semua di bawah';

  @override
  String requestRebirthFrom(Object e) {
    return 'Minta rebirth daripada $e';
  }

  @override
  String sparkplugNcmdToGroup(Object g) {
    return 'NCMD Sparkplug ke kumpulan $g';
  }

  @override
  String deleteRetainedBelow(Object retainedBelow) {
    return 'Padam $retainedBelow mesej retained di bawah';
  }

  @override
  String get noLongerInMemory => '(tiada lagi dalam memori)';

  @override
  String get collapse => 'Kuncupkan';

  @override
  String get expand => 'Kembangkan';

  @override
  String get onDashboard => 'Pada papan pemuka';

  @override
  String ago4(Object value) {
    return '$value lalu';
  }

  @override
  String savedBeforeThisSessionNothingNewer(Object ago) {
    return 'Disimpan $ago, sebelum sesi ini. Tiada yang lebih baharu diterima.';
  }

  @override
  String retainedStoredByTheBrokerAnd(Object ago) {
    return 'Retained: disimpan oleh broker dan dihantar $ago. Masa asal penerbitannya tidak diketahui.';
  }

  @override
  String lastMessageTheyUsuallyComeEvery(Object ago, Object usual) {
    return 'Mesej terakhir $ago; biasanya tiba setiap $usual.';
  }

  @override
  String received2(Object ago) {
    return 'Diterima $ago';
  }

  @override
  String get topic2 => '1 topik';

  @override
  String topics(Object n) {
    return '$n topik';
  }

  @override
  String get mqtteyeIsLocked => 'MqttEye dikunci';

  @override
  String get unlock => 'Buka kunci';

  @override
  String get connecting => 'Menyambung…';

  @override
  String get publishingAsksForConfirmation => 'Penerbitan meminta pengesahan';

  @override
  String get thisAppNeverPublishesOnThis =>
      'Aplikasi ini tidak pernah menerbitkan pada sambungan ini';

  @override
  String get demo => 'Demo';

  @override
  String get simulatedOnThisDeviceNoNetwork =>
      'Disimulasikan pada peranti ini, tiada rangkaian';

  @override
  String get certificateNotChecked => 'Sijil tidak disemak';

  @override
  String get anyoneOnTheNetworkCouldImpersonate =>
      'Sesiapa pada rangkaian boleh menyamar sebagai broker ini';

  @override
  String qualityOfService(Object qos) {
    return 'Kualiti perkhidmatan $qos';
  }

  @override
  String get deliveredAsARetainedMessageThe =>
      'Dihantar sebagai mesej retained: ia disimpan oleh broker, jadi mungkin sudah lama';

  @override
  String get removedFromDashboard => 'Dibuang daripada papan pemuka';

  @override
  String get copied => 'Disalin';

  @override
  String get whatYouEnteredHereHasNot =>
      'Apa yang anda masukkan di sini belum disimpan.';

  @override
  String requestRebirthFrom2(Object edge) {
    return 'Minta rebirth daripada $edge?';
  }

  @override
  String get thisIsACommandToThe =>
      'Ini ialah arahan kepada peranti: \"Node Control/Rebirth = true\". Peranti dijangka menghantar semula sijil birth dengan semua nama dan nilai metrik.';

  @override
  String get sendCommand => 'Hantar arahan';

  @override
  String rebirthRequestSentToWatchFor(Object t) {
    return 'Permintaan rebirth dihantar ke $t. Perhatikan mesej NBIRTH baharu.';
  }

  @override
  String deleteRetainedMessages(Object n) {
    return 'Padam $n mesej retained?';
  }

  @override
  String ifTheBrokerHasStoredA(num n, String subtree) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'topik-topik ini, semua mesej itu',
      one: 'topik ini, mesej itu',
    );
    String _temp1 = intl.Intl.selectLogic(subtree, {
      'yes': '\n\nIni topik yang diketahui mempunyainya. Mungkin ada lagi: broker tidak menandai mesej langsung sebagai disimpan.',
      'other': '',
    });
    return 'Jika broker telah menyimpan mesej untuk $_temp0 akan hilang bagi semua orang, dan pelanggan baharu tidak menerima apa-apa sehingga sesuatu diterbitkan semula.$_temp1';
  }

  @override
  String deleteRequestSentTheTopicDisappears(num n) {
    return '$n permintaan padam dihantar. Topik hilang sebaik sahaja broker mengesahkan.';
  }

  @override
  String get friendlyName2 => 'Nama paparan';

  @override
  String get eGKitchenSensor => 'cth. Sensor dapur';

  @override
  String shownInsteadOfInTheTree(Object topic) {
    return 'Dipaparkan menggantikan \"$topic\" dalam pepohon, strim, carta dan amaran. Biarkan kosong untuk membuangnya.';
  }

  @override
  String get payloadsAreIdentical => 'Payload adalah sama';

  @override
  String lines(Object added, Object removed) {
    return '+$added  −$removed baris';
  }

  @override
  String get showMore => 'Tunjuk lagi';

  @override
  String get fold => 'Lipat';

  @override
  String get unfold => 'Buka lipatan';

  @override
  String get newLabel5 => '  baharu';

  @override
  String was(Object before) {
    return '  sebelum ini $before';
  }

  @override
  String get changed4 => '  berubah';

  @override
  String get wholePayload => 'Seluruh payload';

  @override
  String get copyPath => 'Salin laluan';

  @override
  String get pathCopied => 'Laluan disalin';

  @override
  String get emptyPayload => '(payload kosong)';

  @override
  String text2(Object d) {
    return 'Dinyahkod$d';
  }

  @override
  String asLabel(Object label) {
    return 'Sebagai $label';
  }

  @override
  String get doNotWrapLines => 'Jangan balut baris';

  @override
  String get wrapLines => 'Balut baris';

  @override
  String get copyPayload => 'Salin payload';

  @override
  String get copiedThePartShown => 'Bahagian yang dipaparkan disalin';

  @override
  String get payloadCopied => 'Payload disalin';

  @override
  String asATimestamp(Object plainDate, Object dateTime) {
    return 'Sebagai cap masa: $plainDate ($dateTime)';
  }

  @override
  String showingTheFirstExportTheMessage(Object renderLimit) {
    return 'Menunjukkan $renderLimit pertama. Eksport mesej untuk mendapatkan semuanya.';
  }

  @override
  String get direction => 'Arah';

  @override
  String get publishedFromThisApp2 => 'Diterbitkan daripada aplikasi ini';

  @override
  String get delivery => 'Penghantaran';

  @override
  String get yesTheBrokerWasAskedTo => 'Ya, broker diminta menyimpannya';

  @override
  String get no => 'Tidak';

  @override
  String get yesItMayHaveBeenPublished =>
      'Ya, mungkin diterbitkan lama sebelum ia tiba';

  @override
  String get notMarkedBrokersLeaveTheMark =>
      'Tidak ditandai. Broker tidak menandai mesej masa nyata.';

  @override
  String get yes => 'Ya';

  @override
  String get messageExpiry => 'Tamat tempoh mesej';

  @override
  String get payloadFormat => 'Format payload';

  @override
  String couldNotDecodeThisImage(Object format) {
    return 'Imej $format ini tidak dapat dinyahkod';
  }

  @override
  String imageSentAsBase64TapTo(Object format, Object count, String base64) {
    String _temp0 = intl.Intl.selectLogic(base64, {
      'yes': ' · dihantar sebagai base64',
      'other': '',
    });
    return 'Imej $format · $count$_temp0 · ketik untuk zum';
  }

  @override
  String get thisIsARecordingNotA => 'Ini rakaman, bukan broker';

  @override
  String get notConnectedNothingWasSent =>
      'Tidak bersambung. Tiada apa-apa dihantar.';

  @override
  String get sentWith => 'Dihantar dengan';

  @override
  String qosRetainedTheBrokerKeepsIt(Object qos, String retain) {
    String _temp0 = intl.Intl.selectLogic(retain, {
      'yes': 'retained: broker menyimpannya untuk pelanggan baharu',
      'other': 'bukan retained',
    });
    return 'QoS $qos, $_temp0';
  }

  @override
  String get keepsPublishingUntilYouStopIt =>
      'Terus menerbitkan sehingga anda menghentikannya.';

  @override
  String get dontAskForSingleMessagesFor =>
      'Jangan tanya untuk mesej tunggal selama 5 minit';

  @override
  String get noDeliveryInformationWasRecordedFor =>
      'Tiada maklumat penghantaran direkodkan untuk mesej ini.';

  @override
  String get sent3 => 'Dihantar';

  @override
  String get handedToTheConnectionMqttNever =>
      'Diserahkan kepada sambungan. MQTT tidak pernah mengesahkan QoS 0, jadi tidak diketahui sama ada broker menerimanya. Gunakan QoS 1 untuk mengetahuinya.';

  @override
  String sentWithQosTheBrokerHas(Object qos) {
    return 'Dihantar dengan QoS $qos. Broker belum menjawab.';
  }

  @override
  String get acknowledgedByBroker => 'Disahkan oleh broker';

  @override
  String theBrokerTookTheSelectAfter(String value, String noSubscribers) {
    String _temp0 = intl.Intl.selectLogic(value, {
      'none': '',
      'other': ' selepas $value ms',
    });
    String _temp1 = intl.Intl.selectLogic(noSubscribers, {
      'yes': 'Ia melaporkan bahawa tiada sesiapa melanggan topik ini. ',
      'other': '',
    });
    return 'Broker menerima mesej$_temp0. ${_temp1}Ini tidak menyatakan sama ada peranti menerima atau bertindak ke atasnya, dan broker mungkin mengesahkan mesej yang kemudiannya digugurkan.';
  }

  @override
  String reasonGiven(Object reason) {
    return 'Sebab diberikan: $reason.';
  }

  @override
  String get noAnswerFromBroker => 'Tiada jawapan daripada broker';

  @override
  String noAcknowledgementWithinSTheMessage(Object inSeconds) {
    return 'Tiada pengesahan dalam $inSeconds s. Mesej mungkin masih telah tiba.';
  }

  @override
  String get outcomeUnknown => 'Hasil tidak diketahui';

  @override
  String get theConnectionEndedBeforeTheBroker =>
      'Sambungan tamat sebelum broker menjawab. Mesej mungkin telah atau belum tiba. Semak topik sebelum menghantarnya semula.';

  @override
  String publishingToProductionWithoutAskingLeft(Object value) {
    return 'Menerbitkan ke pengeluaran tanpa bertanya, tinggal $value';
  }

  @override
  String get askAgain => 'Tanya semula';

  @override
  String automationsArePublishing(Object count) {
    return '$count automasi sedang menerbitkan';
  }

  @override
  String get stopAll => 'Hentikan semua';

  @override
  String disconnectFrom(Object name) {
    return 'Putuskan sambungan dari $name?';
  }

  @override
  String get automatedPublishingStops => 'Penerbitan automatik berhenti.';

  @override
  String messageIsStillWaitingForThe(num waiting) {
    return '$waiting mesej masih menunggu broker; hasilnya tidak akan diketahui.';
  }

  @override
  String get theRecordingStaysOpenButReceives =>
      'Rakaman kekal terbuka tetapi tidak menerima apa-apa sehingga anda menyambung semula.';

  @override
  String chartFromToLatestLowestHighest(
    Object time,
    Object time2,
    Object value,
    Object first,
    Object first2,
  ) {
    return 'Carta dari $time hingga $time2, terkini $value, terendah $first, tertinggi $first2';
  }
}
