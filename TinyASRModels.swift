// Generated from the official TinyASR model configs (TelegramMessenger/TinyASR).
import Foundation

struct TinyLanguage: Identifiable, Hashable {
  let code: String
  let nativeName: String
  let englishName: String
  let pack: String

  var id: String { code }

  var sizeText: String {
    let bytes = TinyLanguageCatalog.packBytes[pack] ?? 0
    return String(format: "%.0f MB", Double(bytes) / 1_000_000)
  }

  func matches(_ query: String) -> Bool {
    let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !q.isEmpty else { return true }
    return nativeName.localizedCaseInsensitiveContains(q)
      || englishName.localizedCaseInsensitiveContains(q)
      || code.localizedCaseInsensitiveContains(q)
      || pack.localizedCaseInsensitiveContains(q)
  }
}

enum TinyLanguageCatalog {
  static let baseURL = URL(
    string: "https://huggingface.co/TelegramMessenger/TinyASR/resolve/main/models/")!

  static func modelURL(forPack pack: String) -> URL {
    baseURL.appendingPathComponent("\(pack).tzf.gz")
  }

  /// Compressed download size of every language pack, in bytes.
  static let packBytes: [String: Int64] = [
    "am": 36730123,
    "ar": 31288180,
    "be": 36771925,
    "bg-sr-hr-bs-sl-mk": 36792910,
    "bn": 35834382,
    "el": 35845004,
    "en-es-it-pt": 32201841,
    "en-fa": 30111631,
    "en-km": 30127841,
    "en-ru-uk": 33400935,
    "fa": 35815690,
    "fr-de": 32274593,
    "gu-bn-pa-si-or-as": 38290793,
    "he": 37799563,
    "hi-mr-ur": 31845582,
    "hu-fi-et": 37774766,
    "id-ms": 31307736,
    "ja": 38764152,
    "ka-hy": 36813389,
    "kk-ky": 37766858,
    "ko": 37771646,
    "ku": 36787158,
    "lt-lv": 36807639,
    "mn": 36715471,
    "my": 35838550,
    "nl-sv-no-da-is-af": 38278216,
    "pl-cs-sk": 31813763,
    "ro-sq": 36809390,
    "ta-te-kn-ml": 38749394,
    "tg": 36742394,
    "th-lo": 36804870,
    "tk": 36778359,
    "tr-az": 31313496,
    "tt-ba": 37754681,
    "uz": 34192838,
    "vi": 36794068,
    "yue": 39728127,
    "zh": 37248428,
  ]

  /// SHA-256 of each compressed `.tzf.gz` from the official TinyASR manifest.
  /// Downloaded packs are verified before unpacking and loading.
  static let packSHA256: [String: String] = [
    "am": "51a75b6df8bdc1b1d220015c5a9849499dfe63b8e1c59b7e9d4fa5777f6bb827",
    "ar": "ab77dcb6a17fd2b4b0d0ecf1534f6b1147ab28dbabcd6e5a4c4340bdd5eeb4e3",
    "be": "550c75a2e67f7d9a8f9a294a30d174ea3d4e6823035ce7905581f034c406f744",
    "bg-sr-hr-bs-sl-mk": "5a0818f88129b4ca15a6e5684901329a056661d9b8b8025d69ac8bb242d9d189",
    "bn": "acf676cdf33b97072f83224a5af7af105f1a4d86d7e448b6a4afc5d387cba791",
    "el": "d3f8672c1908d2bcc34c92ee33b32ea89deea0c0e94559b923d5b4a7f3cc2361",
    "en-es-it-pt": "7f2dcfcf16abd076769291aff538afa48ae08697c1ec69b90c7b9896f28b2e20",
    "en-fa": "026ec5da9f9eede7619f2c18e1fe2766a389dd6368f998572d2edc7cb9e36411",
    "en-km": "3c967ecf85208ef859f8610084df306b844f01a82f072aeda1413f960774d590",
    "en-ru-uk": "5215d4e6c90b9c119f1267862d83833ba5b6ea9c28c5df4ebefe4265e26f2f53",
    "fa": "88dce8f9af55e337f325834222808017fe5764a35e5a8ac52375b4779808e71f",
    "fr-de": "bad824503ae2250abab9004e36e863746e540209e01200a2294314e185a6b226",
    "gu-bn-pa-si-or-as": "5199fb8981ed019731d7baa1b078043607814b9c10ee76f0ef741a4583d9c83d",
    "he": "dcda824d137c690816796803af6dfccaab82beb3a1d9387e446803b12aa2d365",
    "hi-mr-ur": "e3e961db0dfb0fc7508b70015280a1e7aae97d5a458840ca08b7d475e59a94ed",
    "hu-fi-et": "1a9748a89206e1dd0d34111d36e9c26e6ce81118da9258287601adcaaebca353",
    "id-ms": "5f4dc3a9a59b4ffbac3dfcef3cbd487c1859cb3967f38c1400e7a85230ae7eac",
    "ja": "a45ae9ceefd835f445129186d305162ee40a2c7603b2c8bd762e4a51cbb303d7",
    "ka-hy": "28977ea8f4dae34968e1bc8f717dc8c34773fdbad97e5991c4fa369e22e5d73b",
    "kk-ky": "9af0bc3bb49824d7c5e02a9f81118b19d5d8984af75479a8ab18e8e0ccc7bd12",
    "ko": "90628502ceb88b0d06f7d47a0d01f2a2c5be7ff5df940050c8a58837396a24f0",
    "ku": "142e1985f19571e75761fecd7d40d27d67f6c21090e4245cdebbb28205b08ae8",
    "lt-lv": "908d833e27a77289c20ff114b9567e45836d33eb7b79af037df649906b7d6991",
    "mn": "4ad0c074a4996f2e7de27a96504b5967fb53dc218b1c701c7c7b34d87f50f295",
    "my": "d0deec7b8c745e5f66424c3b98e745d300b0c5f881372a040216dfcbdffda7ce",
    "nl-sv-no-da-is-af": "f3953e13b986071c11fc333ae6d9ca973fc0a67e9364fb5203e4ac7082e8d234",
    "pl-cs-sk": "66ecf9a7b787e9dc77e8b1eb56357e38f309101ea8c531825b34961f8da891fd",
    "ro-sq": "3ded1e7a2330cf38ebabbf1521d90f91ab6f3c32fbf01be009910fc190546d91",
    "ta-te-kn-ml": "650a602c38c3472f0edc7aed79419fa059dc1b8887dc2e49e2333503add04853",
    "tg": "362f72d70df36b7c7dfeb78b440165d2c3035468dcb39eed0997aa371ebe2f69",
    "th-lo": "0293cfe94a3a344c308365e348570427d6436f7bcc737da961d69eedc4c2b7d8",
    "tk": "17c8a03f92f6a80f3d20536fea81b685b8fe801f7b2226c767cf0f27fb27c967",
    "tr-az": "8c24de3262e4615cb0734a32be7ebf9e48eaddf60d9a9bfd4f95d16bb0691a78",
    "tt-ba": "3417ec872ce7cd9fff0935534a01d788d05b66d5c3e1b6c84f2b46d020442052",
    "uz": "28593eb4d94907077162a508c3953913e25ee1ae7e1c49888812e86e4a955546",
    "vi": "57435cb0ccc03aabd571b15fe550dcb5474f7abc75d4e7f541aaa7d5cf6d25fe",
    "yue": "8e7cce5aed5c546930259bb7f0eb5073b72194c2a403775b5b30e00c32fec29e",
    "zh": "533cd1ccf30fc6f4e0308dfa81f80f0323bacc51a927c1850a24e7a8e176bb59",
  ]

  static let languages: [TinyLanguage] = [
    TinyLanguage(code: "am", nativeName: "አማርኛ", englishName: "Amharic", pack: "am"),
    TinyLanguage(code: "ar", nativeName: "العربية", englishName: "Arabic", pack: "ar"),
    TinyLanguage(code: "ar-EG", nativeName: "العربية (مصر)", englishName: "Arabic (Egypt)", pack: "ar"),
    TinyLanguage(code: "ar-Levantine", nativeName: "العربية (الشام)", englishName: "Arabic (Levant)", pack: "ar"),
    TinyLanguage(code: "ar-Gulf", nativeName: "العربية (الخليج)", englishName: "Arabic (Gulf)", pack: "ar"),
    TinyLanguage(code: "ar-IQ", nativeName: "العربية (العراق)", englishName: "Arabic (Iraq)", pack: "ar"),
    TinyLanguage(code: "ar-MA", nativeName: "العربية (المغرب)", englishName: "Arabic (Morocco)", pack: "ar"),
    TinyLanguage(code: "ar-DZ", nativeName: "العربية (الجزائر)", englishName: "Arabic (Algeria)", pack: "ar"),
    TinyLanguage(code: "ar-TN", nativeName: "العربية (تونس)", englishName: "Arabic (Tunisia)", pack: "ar"),
    TinyLanguage(code: "ar-LY", nativeName: "العربية (ليبيا)", englishName: "Arabic (Libya)", pack: "ar"),
    TinyLanguage(code: "ar-SD", nativeName: "العربية (السودان)", englishName: "Arabic (Sudan)", pack: "ar"),
    TinyLanguage(code: "ar-YE", nativeName: "العربية (اليمن)", englishName: "Arabic (Yemen)", pack: "ar"),
    TinyLanguage(code: "ar-MR", nativeName: "العربية (موريتانيا)", englishName: "Arabic (Mauritania)", pack: "ar"),
    TinyLanguage(code: "be", nativeName: "Беларуская", englishName: "Belarusian", pack: "be"),
    TinyLanguage(code: "bg", nativeName: "Български", englishName: "Bulgarian", pack: "bg-sr-hr-bs-sl-mk"),
    TinyLanguage(code: "sr", nativeName: "Српски", englishName: "Serbian", pack: "bg-sr-hr-bs-sl-mk"),
    TinyLanguage(code: "sr_latn", nativeName: "Srpski (latinica)", englishName: "Serbian (Latin)", pack: "bg-sr-hr-bs-sl-mk"),
    TinyLanguage(code: "hr", nativeName: "Hrvatski", englishName: "Croatian", pack: "bg-sr-hr-bs-sl-mk"),
    TinyLanguage(code: "bs", nativeName: "Bosanski", englishName: "Bosnian", pack: "bg-sr-hr-bs-sl-mk"),
    TinyLanguage(code: "sl", nativeName: "Slovenščina", englishName: "Slovenian", pack: "bg-sr-hr-bs-sl-mk"),
    TinyLanguage(code: "mk", nativeName: "Македонски", englishName: "Macedonian", pack: "bg-sr-hr-bs-sl-mk"),
    TinyLanguage(code: "bn", nativeName: "বাংলা", englishName: "Bengali", pack: "bn"),
    TinyLanguage(code: "el", nativeName: "Ελληνικά", englishName: "Greek", pack: "el"),
    TinyLanguage(code: "en", nativeName: "English", englishName: "English", pack: "en-es-it-pt"),
    TinyLanguage(code: "es", nativeName: "Español", englishName: "Spanish", pack: "en-es-it-pt"),
    TinyLanguage(code: "it", nativeName: "Italiano", englishName: "Italian", pack: "en-es-it-pt"),
    TinyLanguage(code: "pt", nativeName: "Português", englishName: "Portuguese", pack: "en-es-it-pt"),
    TinyLanguage(code: "km", nativeName: "ខ្មែរ", englishName: "Khmer", pack: "en-km"),
    TinyLanguage(code: "ru", nativeName: "Русский", englishName: "Russian", pack: "en-ru-uk"),
    TinyLanguage(code: "uk", nativeName: "Українська", englishName: "Ukrainian", pack: "en-ru-uk"),
    TinyLanguage(code: "fa", nativeName: "فارسی", englishName: "Persian", pack: "fa"),
    TinyLanguage(code: "fr", nativeName: "Français", englishName: "French", pack: "fr-de"),
    TinyLanguage(code: "de", nativeName: "Deutsch", englishName: "German", pack: "fr-de"),
    TinyLanguage(code: "gu", nativeName: "ગુજરાતી", englishName: "Gujarati", pack: "gu-bn-pa-si-or-as"),
    TinyLanguage(code: "pa", nativeName: "ਪੰਜਾਬੀ", englishName: "Punjabi", pack: "gu-bn-pa-si-or-as"),
    TinyLanguage(code: "si", nativeName: "සිංහල", englishName: "Sinhala", pack: "gu-bn-pa-si-or-as"),
    TinyLanguage(code: "or", nativeName: "ଓଡ଼ିଆ", englishName: "Odia", pack: "gu-bn-pa-si-or-as"),
    TinyLanguage(code: "as", nativeName: "অসমীয়া", englishName: "Assamese", pack: "gu-bn-pa-si-or-as"),
    TinyLanguage(code: "he", nativeName: "עברית", englishName: "Hebrew", pack: "he"),
    TinyLanguage(code: "hi", nativeName: "हिन्दी", englishName: "Hindi", pack: "hi-mr-ur"),
    TinyLanguage(code: "hi-Deva", nativeName: "हिन्दी (Devanagari)", englishName: "Hindi (Devanagari)", pack: "hi-mr-ur"),
    TinyLanguage(code: "mr", nativeName: "मराठी", englishName: "Marathi", pack: "hi-mr-ur"),
    TinyLanguage(code: "mr-Deva", nativeName: "मराठी (Devanagari)", englishName: "Marathi (Devanagari)", pack: "hi-mr-ur"),
    TinyLanguage(code: "ur", nativeName: "اردو", englishName: "Urdu", pack: "hi-mr-ur"),
    TinyLanguage(code: "hu", nativeName: "Magyar", englishName: "Hungarian", pack: "hu-fi-et"),
    TinyLanguage(code: "fi", nativeName: "Suomi", englishName: "Finnish", pack: "hu-fi-et"),
    TinyLanguage(code: "et", nativeName: "Eesti", englishName: "Estonian", pack: "hu-fi-et"),
    TinyLanguage(code: "id", nativeName: "Bahasa Indonesia", englishName: "Indonesian", pack: "id-ms"),
    TinyLanguage(code: "ms", nativeName: "Bahasa Melayu", englishName: "Malay", pack: "id-ms"),
    TinyLanguage(code: "ja", nativeName: "日本語", englishName: "Japanese", pack: "ja"),
    TinyLanguage(code: "ja-Hira", nativeName: "日本語 (ひらがな)", englishName: "Japanese (Hiragana)", pack: "ja"),
    TinyLanguage(code: "ja-Kana", nativeName: "日本語 (カタカナ)", englishName: "Japanese (Katakana)", pack: "ja"),
    TinyLanguage(code: "ka", nativeName: "ქართული", englishName: "Georgian", pack: "ka-hy"),
    TinyLanguage(code: "hy", nativeName: "Հայերեն", englishName: "Armenian", pack: "ka-hy"),
    TinyLanguage(code: "kk", nativeName: "Қазақша", englishName: "Kazakh", pack: "kk-ky"),
    TinyLanguage(code: "ky", nativeName: "Кыргызча", englishName: "Kyrgyz", pack: "kk-ky"),
    TinyLanguage(code: "ko", nativeName: "한국어", englishName: "Korean", pack: "ko"),
    TinyLanguage(code: "ku-Kurmanji", nativeName: "Kurdî (Kurmancî)", englishName: "Kurdish (Kurmanji)", pack: "ku"),
    TinyLanguage(code: "ku-Sorani", nativeName: "کوردی (سۆرانی)", englishName: "Kurdish (Sorani)", pack: "ku"),
    TinyLanguage(code: "lt", nativeName: "Lietuvių", englishName: "Lithuanian", pack: "lt-lv"),
    TinyLanguage(code: "lv", nativeName: "Latviešu", englishName: "Latvian", pack: "lt-lv"),
    TinyLanguage(code: "mn", nativeName: "Монгол", englishName: "Mongolian", pack: "mn"),
    TinyLanguage(code: "my", nativeName: "မြန်မာ", englishName: "Burmese", pack: "my"),
    TinyLanguage(code: "nl", nativeName: "Nederlands", englishName: "Dutch", pack: "nl-sv-no-da-is-af"),
    TinyLanguage(code: "sv", nativeName: "Svenska", englishName: "Swedish", pack: "nl-sv-no-da-is-af"),
    TinyLanguage(code: "no-Bokmål", nativeName: "Norsk bokmål", englishName: "Norwegian Bokmål", pack: "nl-sv-no-da-is-af"),
    TinyLanguage(code: "no-Nynorsk", nativeName: "Norsk nynorsk", englishName: "Norwegian Nynorsk", pack: "nl-sv-no-da-is-af"),
    TinyLanguage(code: "da", nativeName: "Dansk", englishName: "Danish", pack: "nl-sv-no-da-is-af"),
    TinyLanguage(code: "is", nativeName: "Íslenska", englishName: "Icelandic", pack: "nl-sv-no-da-is-af"),
    TinyLanguage(code: "af", nativeName: "Afrikaans", englishName: "Afrikaans", pack: "nl-sv-no-da-is-af"),
    TinyLanguage(code: "pl", nativeName: "Polski", englishName: "Polish", pack: "pl-cs-sk"),
    TinyLanguage(code: "cs", nativeName: "Čeština", englishName: "Czech", pack: "pl-cs-sk"),
    TinyLanguage(code: "sk", nativeName: "Slovenčina", englishName: "Slovak", pack: "pl-cs-sk"),
    TinyLanguage(code: "ro", nativeName: "Română", englishName: "Romanian", pack: "ro-sq"),
    TinyLanguage(code: "sq", nativeName: "Shqip", englishName: "Albanian", pack: "ro-sq"),
    TinyLanguage(code: "ta", nativeName: "தமிழ்", englishName: "Tamil", pack: "ta-te-kn-ml"),
    TinyLanguage(code: "te", nativeName: "తెలుగు", englishName: "Telugu", pack: "ta-te-kn-ml"),
    TinyLanguage(code: "kn", nativeName: "ಕನ್ನಡ", englishName: "Kannada", pack: "ta-te-kn-ml"),
    TinyLanguage(code: "ml", nativeName: "മലയാളം", englishName: "Malayalam", pack: "ta-te-kn-ml"),
    TinyLanguage(code: "tg", nativeName: "Тоҷикӣ", englishName: "Tajik", pack: "tg"),
    TinyLanguage(code: "th", nativeName: "ไทย", englishName: "Thai", pack: "th-lo"),
    TinyLanguage(code: "lo", nativeName: "ລາວ", englishName: "Lao", pack: "th-lo"),
    TinyLanguage(code: "tk", nativeName: "Türkmençe", englishName: "Turkmen", pack: "tk"),
    TinyLanguage(code: "tr", nativeName: "Türkçe", englishName: "Turkish", pack: "tr-az"),
    TinyLanguage(code: "az", nativeName: "Azərbaycanca", englishName: "Azerbaijani", pack: "tr-az"),
    TinyLanguage(code: "tt", nativeName: "Татарча", englishName: "Tatar", pack: "tt-ba"),
    TinyLanguage(code: "ba", nativeName: "Башҡортса", englishName: "Bashkir", pack: "tt-ba"),
    TinyLanguage(code: "uz-Latn", nativeName: "Oʻzbekcha", englishName: "Uzbek (Latin)", pack: "uz"),
    TinyLanguage(code: "uz-Cyrl", nativeName: "Ўзбекча", englishName: "Uzbek (Cyrillic)", pack: "uz"),
    TinyLanguage(code: "uz-Latin-Russian", nativeName: "Oʻzbekcha (Lotin, rus)", englishName: "Uzbek (Latin, Russian)", pack: "uz"),
    TinyLanguage(code: "vi", nativeName: "Tiếng Việt", englishName: "Vietnamese", pack: "vi"),
    TinyLanguage(code: "yue", nativeName: "粵語", englishName: "Cantonese", pack: "yue"),
    TinyLanguage(code: "zh-Hans", nativeName: "简体中文", englishName: "Chinese (Simplified)", pack: "zh"),
    TinyLanguage(code: "zh-Hant", nativeName: "繁體中文", englishName: "Chinese (Traditional)", pack: "zh"),
  ]

  static let byCode: [String: TinyLanguage] = Dictionary(
    uniqueKeysWithValues: languages.map { ($0.code, $0) }
  )

  static let packs: [String: [TinyLanguage]] = Dictionary(grouping: languages, by: \.pack)

  static func language(_ code: String) -> TinyLanguage {
    byCode[code] ?? byCode["en"] ?? languages[0]
  }

  /// Best language for the device locale, falling back to English.
  static var defaultCode: String {
    let current = Locale.current.language
    let lang = current.languageCode?.identifier ?? "en"
    if lang == "zh" {
      let code = current.script?.identifier == "Hant" ? "zh-Hant" : "zh-Hans"
      if byCode[code] != nil { return code }
    }
    if let exact = byCode[lang] { return exact.code }
    if let match = languages.first(where: {
      $0.code.hasPrefix(lang + "-") || $0.code.hasPrefix(lang + "_")
    }) {
      return match.code
    }
    return "en"
  }
}
