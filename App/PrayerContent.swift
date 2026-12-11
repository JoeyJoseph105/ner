import Foundation

/// One screen in a prayer flow (matches the Modeh Ani → Shema → Tehillim sessions in the reference app).
struct PrayerStep: Identifiable {
    let id: String
    let title: String
    let titleHebrew: String
    let subtitle: String
    let when: String
    let hebrew: [String]
    let english: [String]
}

/// Starter content. The Hebrew here is the standard liturgy (public domain).
/// For the full siddur, run tools/fetch_sefaria.py and load the JSON it produces instead.
enum PrayerContent {
    static let modehAni = PrayerStep(
        id: "modeh-ani",
        title: "Modeh Ani", titleHebrew: "מוֹדֶה אֲנִי",
        subtitle: "Morning gratitude prayer",
        when: "Upon waking, before getting out of bed",
        hebrew: ["מוֹדֶה אֲנִי לְפָנֶיךָ מֶלֶךְ חַי וְקַיָּם,",
                 "שֶׁהֶחֱזַרְתָּ בִּי נִשְׁמָתִי בְּחֶמְלָה,",
                 "רַבָּה אֱמוּנָתֶךָ."],
        english: ["I thank You, living and enduring King,",
                  "for You have graciously returned my soul within me.",
                  "Great is Your faithfulness."]
    )

    static let shema = PrayerStep(
        id: "shema",
        title: "Shema", titleHebrew: "קריאת שמע",
        subtitle: "Declaration of faith",
        when: "Said aloud, covering your eyes",
        hebrew: ["שְׁמַע יִשְׂרָאֵל יְהוָה אֱלֹהֵינוּ יְהוָה אֶחָד:",
                 "בָּרוּךְ שֵׁם כְּבוֹד מַלְכוּתוֹ לְעוֹלָם וָעֶד"],
        english: ["Hear, O Israel: the LORD our God, the LORD is One.",
                  "Blessed be the name of His glorious kingdom for ever and ever."]
        // TODO: add V'ahavta (Devarim 6:4-9) and the other paragraphs via the Sefaria script.
    )

    /// The three daily services — fill `steps` from the Sefaria export.
    static let services: [(name: String, hebrew: String)] = [
        ("Shacharit", "שחרית"), ("Mincha", "מנחה"), ("Maariv", "מעריב"),
    ]

    static let morningSession: [PrayerStep] = [modehAni, shema]
}
