// Capacitor yerel projelerini mağazaya hazırlar (npx cap add/sync'ten SONRA çalışır; iki kez çalışması güvenlidir).
// Android: AdMob uygulama kimliği, reklam kimliği izni, satın alma için launchMode, sürüm numaraları.
// iOS: AdMob kimliği, izleme izni metni, SKAdNetwork, şifreleme beyanı, ekran adı, sürüm numaraları.
import fs from "node:fs";
import path from "node:path";

const kok = path.dirname(new URL(import.meta.url).pathname);
const ayar = JSON.parse(fs.readFileSync(path.join(kok, "magaza.json"), "utf8"));
const ortam = (k, v) => (process.env[k] && process.env[k].trim()) || v;
const surumAdi = ortam("SURUM_ADI", ayar.surumAdi);
const surumKodu = parseInt(ortam("SURUM_KODU", String(ayar.surumKodu)), 10);
const admobAndroid = ortam("ADMOB_ANDROID_UYGULAMA", ayar.admobAndroidUygulama);
const admobIos = ortam("ADMOB_IOS_UYGULAMA", ayar.admobIosUygulama);
const kimlikDogru = (x) => /^ca-app-pub-\d{16}~\d{10}$/.test(x);
if (!kimlikDogru(admobAndroid) || !kimlikDogru(admobIos)) throw new Error("AdMob uygulama kimliği biçimi hatalı (ca-app-pub-XXXXXXXXXXXXXXXX~YYYYYYYYYY olmalı).");
const testMi = (x) => x.includes("3940256099942544");
const degistir = (dosya, fn) => { const d = fs.readFileSync(dosya, "utf8"); const y = fn(d); if (y !== d) fs.writeFileSync(dosya, y); return y !== d; };
const xmlKac = (s) => s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");

// ---------------- Android ----------------
const and = path.join(kok, "android");
if (fs.existsSync(and)) {
  const manifest = path.join(and, "app/src/main/AndroidManifest.xml");
  degistir(manifest, (m) => {
    m = m.replace(/\s*<meta-data android:name="com\.google\.android\.gms\.ads\.APPLICATION_ID"[^>]*\/>/g, "");
    m = m.replace(/(<application\b[^>]*>)/, `$1\n        <meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" android:value="${admobAndroid}"/>`);
    if (!m.includes("com.google.android.gms.permission.AD_ID"))
      m = m.replace(/(<\/manifest>)/, `    <uses-permission android:name="com.google.android.gms.permission.AD_ID" />\n$1`);
    if (!m.includes("android.permission.INTERNET"))
      m = m.replace(/(<\/manifest>)/, `    <uses-permission android:name="android.permission.INTERNET" />\n$1`);
    // RevenueCat: banka doğrulaması için uygulama arka plana geçince satın alma iptal olmasın
    m = m.replace(/android:launchMode="singleTask"/g, 'android:launchMode="singleTop"');
    // Oyun dikey ekran için tasarlandı
    if (!/android:screenOrientation=/.test(m)) m = m.replace(/(<activity\b)/, '$1 android:screenOrientation="portrait"');
    // Dikey kilit, Play'de "android.hardware.screen.portrait zorunlu" sayılıp tablet/Chromebook/PC'yi dışlıyor.
    // Özelliği isteğe bağlı bildir: uygulama yine dikey açılır, ama hiçbir cihaz yükleyemez duruma düşmez.
    if (!m.includes("android.hardware.screen.portrait"))
      m = m.replace(/(<\/manifest>)/, `    <uses-feature android:name="android.hardware.screen.portrait" android:required="false" />\n$1`);
    return m;
  });
  // Telefon bildirimleri (Firebase): ayar dosyası, beyaz bildirim simgesi ve rengi
  const fb = path.join(kok, "firebase");
  if (fs.existsSync(path.join(fb, "google-services.json"))) {
    fs.copyFileSync(path.join(fb, "google-services.json"), path.join(and, "app/google-services.json"));
    for (const alt of ["drawable", "values"]) {
      const kaynak = path.join(fb, "android-res", alt), hedef = path.join(and, "app/src/main/res", alt);
      if (!fs.existsSync(kaynak)) continue;
      fs.mkdirSync(hedef, { recursive: true });
      for (const f of fs.readdirSync(kaynak)) fs.copyFileSync(path.join(kaynak, f), path.join(hedef, f));
    }
    degistir(manifest, (m) => {
      m = m.replace(/\s*<meta-data android:name="com\.google\.firebase\.messaging\.default_notification_(icon|color)"[^>]*\/>/g, "");
      return m.replace(/(<application\b[^>]*>)/, `$1
        <meta-data android:name="com.google.firebase.messaging.default_notification_icon" android:resource="@drawable/ic_stat_secim"/>
        <meta-data android:name="com.google.firebase.messaging.default_notification_color" android:resource="@color/bildirim_renk"/>`);
    });
    console.log("Android: Firebase bildirimleri hazır (google-services.json, simge)");
  }
  const gradle = path.join(and, "app/build.gradle");
  degistir(gradle, (g) => g.replace(/versionCode\s+\d+/, `versionCode ${surumKodu}`).replace(/versionName\s+"[^"]*"/, `versionName "${surumAdi}"`));
  // Yayın derlemesinde küçültme kapalı (WebView uygulaması; eklentilerin yansıma kullanımı bozulmasın)
  degistir(gradle, (g) => g.replace(/minifyEnabled\s+true/g, "minifyEnabled false"));
  console.log(`Android hazır: ${surumAdi} (${surumKodu}) · AdMob ${admobAndroid}${testMi(admobAndroid) ? " [TEST KİMLİĞİ]" : ""}`);
}

// ---------------- iOS ----------------
const ios = path.join(kok, "ios/App");
if (fs.existsSync(ios)) {
  const plist = path.join(ios, "App/Info.plist");
  const anahtarSil = (p, k) => p.replace(new RegExp(`\\s*<key>${k}</key>\\s*(<string>[^<]*</string>|<true/>|<false/>|<array>[\\s\\S]*?</array>)`, "g"), "");
  degistir(plist, (p) => {
    for (const k of ["GADApplicationIdentifier", "NSUserTrackingUsageDescription", "SKAdNetworkItems", "ITSAppUsesNonExemptEncryption", "CFBundleDisplayName", "UISupportedInterfaceOrientations", "UISupportedInterfaceOrientations~ipad", "UIBackgroundModes", "NSCameraUsageDescription", "NSPhotoLibraryUsageDescription"]) p = anahtarSil(p, k);
    const ek = `
	<key>CFBundleDisplayName</key>
	<string>Seçim Online</string>
	<key>GADApplicationIdentifier</key>
	<string>${admobIos}</string>
	<key>NSUserTrackingUsageDescription</key>
	<string>${xmlKac(ayar.izlemeAciklamasi)}</string>
	<key>ITSAppUsesNonExemptEncryption</key>
	<false/>
	<key>NSCameraUsageDescription</key>
	<string>Mahkemeye delil olarak fotoğraf çekip eklemek için kamerayı kullanırız. Fotoğrafı yalnız dava tarafları, mahkeme ve oyun yönetimi görür.</string>
	<key>NSPhotoLibraryUsageDescription</key>
	<string>Mahkemeye delil olarak ekran görüntüsü ya da fotoğraf seçmen için fotoğraflarına erişiriz. Yalnız seçtiğin görüntü yüklenir.</string>
	<key>UISupportedInterfaceOrientations</key>
	<array>
		<string>UIInterfaceOrientationPortrait</string>
	</array>
	<key>UIBackgroundModes</key>
	<array>
		<string>remote-notification</string>
	</array>
	<key>SKAdNetworkItems</key>
	<array>
		<dict><key>SKAdNetworkIdentifier</key><string>cstr6suwn9.skadnetwork</string></dict>
	</array>`;
    return p.replace(/<dict>/, "<dict>" + ek);
  });
  // Apple izleme izni (ATT) penceresi: uygulama ön plana geldiğinde, karar verilmemişse 1,5 sn sonra sorulur.
  // JS tarafı (mobil_yerel.js) pencereyi açmaz, yalnız cevabı bekler (çift istek reklam katmanını kilitleyebiliyor).
  const attKod = `
    // Seçim Online: reklam izleme izni (App Tracking Transparency)
    func attSor() {
        if #available(iOS 14, *) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                if ATTrackingManager.trackingAuthorizationStatus == .notDetermined {
                    ATTrackingManager.requestTrackingAuthorization { _ in }
                }
            }
        }
    }
`;
  const sahne = path.join(ios, "App/SceneDelegate.swift"), temsilci = path.join(ios, "App/AppDelegate.swift");
  const attEkle = (dosya, imza) => degistir(dosya, (s) => {
    if (s.includes("ATTrackingManager")) return s;
    s = s.replace(/import Capacitor\n/, "import Capacitor\nimport AppTrackingTransparency\n");
    if (s.includes(imza)) s = s.replace(new RegExp(`(${imza.replace(/[()]/g, "\\$&")}[^{]*\\{)`), "$1\n        attSor()");
    else s = s.replace(/\}\s*$/, `\n    ${imza} {\n        attSor()\n    }\n}\n`);
    return s.replace(/\}\s*$/, attKod + "}\n");
  });
  if (fs.existsSync(sahne)) attEkle(sahne, "func sceneDidBecomeActive(_ scene: UIScene)");
  else attEkle(temsilci, "func applicationDidBecomeActive(_ application: UIApplication)");

  // Telefon bildirimleri (Firebase): AppDelegate köprüsü (yalnız Capacitor; Firebase'i eklenti kendisi başlatır)
  degistir(temsilci, (s) => {
    if (s.includes("capacitorDidRegisterForRemoteNotifications")) return s;
    const kod = `
    // Seçim Online: telefon bildirimleri (@capacitor-firebase/messaging)
    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        NotificationCenter.default.post(name: .capacitorDidRegisterForRemoteNotifications, object: deviceToken)
    }

    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        NotificationCenter.default.post(name: .capacitorDidFailToRegisterForRemoteNotifications, object: error)
    }

    func application(_ application: UIApplication, didReceiveRemoteNotification userInfo: [AnyHashable: Any], fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void) {
        NotificationCenter.default.post(name: Notification.Name.init("didReceiveRemoteNotification"), object: completionHandler, userInfo: userInfo)
    }
`;
    return s.replace(/\}\s*$/, kod + "}\n");
  });

  // SPM "symlink" paketleri (capacitor.config.json experimental.ios.spm) mutlak yol olarak yazılıyor
  // (/home/runner/...). Proje zip'i MacinCloud'da açılınca yol bulunmasın diye göreli yola çevrilir.
  const kisaYollar = path.join(ios, "CapApp-SPM/symlinks");
  if (fs.existsSync(kisaYollar)) {
    for (const ad of fs.readdirSync(kisaYollar)) {
      const yol = path.join(kisaYollar, ad);
      if (!fs.lstatSync(yol).isSymbolicLink()) continue;
      const hedef = fs.readlinkSync(yol);
      if (!path.isAbsolute(hedef)) continue;
      const goreli = path.relative(kisaYollar, hedef);
      fs.unlinkSync(yol); fs.symlinkSync(goreli, yol);
      if (!fs.existsSync(yol)) throw new Error(`SPM kısayolu çözülemedi: ${ad} → ${goreli}`);
      console.log(`iOS: SPM kısayolu göreli yapıldı: ${ad} → ${goreli}`);
    }
  }

  const pbx = path.join(ios, "App.xcodeproj/project.pbxproj");
  const fbIos = path.join(kok, "firebase");
  if (fs.existsSync(path.join(fbIos, "GoogleService-Info.plist"))) {
    fs.copyFileSync(path.join(fbIos, "GoogleService-Info.plist"), path.join(ios, "App/GoogleService-Info.plist"));
    fs.copyFileSync(path.join(fbIos, "App.entitlements"), path.join(ios, "App/App.entitlements"));
    degistir(pbx, (x) => {
      // Push Notifications yetkisi (Xcode, mağaza arşivinde aps-environment'ı production yapar)
      if (!x.includes("CODE_SIGN_ENTITLEMENTS")) x = x.replace(/(\n(\s*)INFOPLIST_FILE = App\/Info\.plist;)/g, "\n$2CODE_SIGN_ENTITLEMENTS = App/App.entitlements;$1");
      if (x.includes("GoogleService-Info.plist")) return x;
      // GoogleService-Info.plist'i, capacitor.config.json'un durduğu yere (App grubu + Resources) kaynak olarak ekle
      const dosyaRef = "5EC1F1B02C00000000000001", yapiRef = "5EC1F1B02C00000000000002";
      const once = x;
      x = x.replace(/(\n(\s*)\w+ \/\* capacitor\.config\.json in Resources \*\/ = \{isa = PBXBuildFile;[^\n]*)/,
        `$1\n$2${yapiRef} /* GoogleService-Info.plist in Resources */ = {isa = PBXBuildFile; fileRef = ${dosyaRef} /* GoogleService-Info.plist */; };`);
      x = x.replace(/(\n(\s*)\w+ \/\* capacitor\.config\.json \*\/ = \{isa = PBXFileReference;[^\n]*)/,
        `$1\n$2${dosyaRef} /* GoogleService-Info.plist */ = {isa = PBXFileReference; fileEncoding = 4; lastKnownFileType = text.plist.xml; path = "GoogleService-Info.plist"; sourceTree = "<group>"; };`);
      x = x.replace(/(\n(\s*)\w+ \/\* capacitor\.config\.json \*\/,)/, `$1\n$2${dosyaRef} /* GoogleService-Info.plist */,`);
      x = x.replace(/(\n(\s*)\w+ \/\* capacitor\.config\.json in Resources \*\/,)/, `$1\n$2${yapiRef} /* GoogleService-Info.plist in Resources */,`);
      if (x === once || (x.match(/GoogleService-Info\.plist/g) || []).length < 4) throw new Error("GoogleService-Info.plist Xcode projesine eklenemedi (proje şablonu değişmiş olabilir).");
      return x;
    });
    console.log("iOS: Firebase bildirimleri hazır (GoogleService-Info.plist, Push yetkisi, arka plan bildirimi)");
  }
  // Yalnız iPhone (iPad ekran görüntüsü zorunluluğu olmasın), sürüm numaraları
  degistir(pbx, (x) => x.replace(/MARKETING_VERSION = [^;]+;/g, `MARKETING_VERSION = ${surumAdi};`).replace(/CURRENT_PROJECT_VERSION = [^;]+;/g, `CURRENT_PROJECT_VERSION = ${surumKodu};`)
    .replace(/TARGETED_DEVICE_FAMILY = [^;]+;/g, "TARGETED_DEVICE_FAMILY = 1;"));
  console.log(`iOS hazır: ${surumAdi} (${surumKodu}) · AdMob ${admobIos}${testMi(admobIos) ? " [TEST KİMLİĞİ]" : ""}`);
}
