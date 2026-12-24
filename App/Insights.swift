import SwiftUI

struct Insight {
    let simple: String
    let takeaway: String
    let apply: String
}

enum Insights {
    static func lookup(_ title: String) -> Insight? {
        let t = title.lowercased()
        if t.hasPrefix("psalm "), let n = Int(t.dropFirst(6).trimmingCharacters(in: .whitespaces)), n >= 1, n <= psalms.count {
            let p = psalms[n - 1].components(separatedBy: "|")
            if p.count == 3 { return Insight(simple: p[0], takeaway: p[1], apply: p[2]) }
        }
        for (keys, ins) in prayers where keys.contains(where: { t.contains($0) }) { return ins }
        return nil
    }

    static let prayers: [([String], Insight)] = [
        (["modeh", "modah"], Insight(simple: "The first words of the day: thanking God for returning your soul to you after sleep. It has no God's name in it, so you can say it before washing.", takeaway: "Start the day with thanks before you do anything.", apply: "Say it, or just think one thing you are thankful for, before you pick up your phone.")),
        (["asher yatzar", "asher yetzar"], Insight(simple: "A blessing said after using the bathroom, thanking God that the body's openings and vessels work as they should.", takeaway: "Health is a miracle we only notice when it stops.", apply: "Next time, take ten seconds to notice that your body is working.")),
        (["birkot hashachar", "birchot hashachar", "birkhot hashahar", "morning blessings", "blessings of the morning", "birkhot ha-shahar"], Insight(simple: "A string of short blessings for things we take for granted: sight, clothes, standing up, being free, having strength.", takeaway: "Gratitude is trained by noticing ordinary things.", apply: "Pick one blessing today and notice the thing it names.")),
        (["torah blessing", "birkot hatorah", "birchot hatorah", "blessings on the torah", "blessings over the torah"], Insight(simple: "Before learning Torah we thank God for the gift of it and ask that its words be sweet in our mouths.", takeaway: "Learning is a gift, not a chore.", apply: "Before you read or learn anything today, pause and decide why it matters to you.")),
        (["korbanot", "sacrifices", "offerings"], Insight(simple: "Readings about the Temple offerings, said as a way of connecting to the service that once took place there.", takeaway: "Giving something up is a way of getting closer.", apply: "Give something small, such as time or money, to someone today.")),
        (["pesukei", "verses of praise", "zemirot"], Insight(simple: "A warm-up of psalms and praise that gets you into a prayerful mood before the main prayers begin.", takeaway: "Prayer needs a warm-up, like exercise.", apply: "Before an important task, take a minute to settle your mind.")),
        (["ashrei"], Insight(simple: "Psalm 145 begins with 'happy are those who dwell in Your house'. It is said three times a day and praises God for kindness to all creatures. The Talmud says whoever says it three times daily is guaranteed a place in the World to Come.", takeaway: "Happiness is found in noticing how much is given to us.", apply: "Say it, or just read the English, once today and think about one person who looks after you.")),
        (["hallel"], Insight(simple: "A group of psalms of praise said on festivals and Rosh Chodesh, remembering how we were saved and calling the whole world to give thanks.", takeaway: "Joy is a decision to recall what went right.", apply: "Write down three things that went well this week.")),
        (["shema", "keriat", "kriat"], Insight(simple: "'Hear, Israel, God is our God, God is One.' The central declaration of Jewish belief, followed by love of God, teaching children, and the mitzvot we wear and put on our doors.", takeaway: "One God, one purpose, and a promise to pass it on.", apply: "Say the first line with your eyes closed and think what you would like to pass on to the next generation.")),
        (["amidah", "shemoneh", "shmoneh", "standing prayer"], Insight(simple: "The silent standing prayer, said three times a day. It begins with praise, then asks for needs such as wisdom, health, forgiveness and peace, and ends with thanks.", takeaway: "Prayer is praise first, then asking, then gratitude.", apply: "Take a moment to say what you need out loud, as if talking to a friend.")),
        (["tachanun", "tahanun", "supplication"], Insight(simple: "A prayer of humility and asking for mercy, said after the Amidah on ordinary days.", takeaway: "Saying 'I am not perfect' is the start of change.", apply: "Admit one small mistake to yourself and decide how to fix it.")),
        (["aleinu", "alenu"], Insight(simple: "A prayer at the end of every service that says we have a duty to praise God, and looks forward to a day when everyone recognises one God.", takeaway: "We are meant to improve the world, not only ourselves.", apply: "Do one small thing today to make a space a bit better.")),
        (["kaddish", "kadish"], Insight(simple: "A prayer of praise in Aramaic that marks the divisions of the service. Mourners say it to honour those who died.", takeaway: "Praising in hard times is a way of staying connected.", apply: "Call or think about someone you have lost, or someone who is lonely.")),
        (["ein kelohenu", "ein keloheinu", "ein k'lohenu"], Insight(simple: "A song at the end of Shabbat and festival morning prayers that says there is none like our God, and goes through God's names.", takeaway: "Simple songs make faith feel natural.", apply: "Hum it, or any tune you like, while you do something routine.")),
        (["adon olam"], Insight(simple: "A well known hymn about a God who ruled before creation and who stays with us, 'in my hand I place my spirit'.", takeaway: "You can feel at ease when you hand over what you cannot control.", apply: "Sing it quietly before sleep and let the day go.")),
        (["yigdal"], Insight(simple: "A poem that summarises the thirteen principles of Jewish faith, sung at the end of evening prayers.", takeaway: "Belief can be put into simple words.", apply: "Write down in one sentence something you do believe in.")),
        (["uva letzion", "u'va letzion", "uva l'tzion", "u-va"], Insight(simple: "A verse-collection after the morning prayers that includes the Kedusha, 'holy, holy, holy', translated into Aramaic so everyone could understand it.", takeaway: "Spiritual texts are best when you understand them.", apply: "Read the English side first, then the Hebrew.")),
        (["birkat hamazon", "birkat ha-mazon", "grace after meals", "after meals", "post meal"], Insight(simple: "The thanks after eating: for the food, for the land, for Jerusalem and for goodness. It comes from the verse 'you shall eat, be satisfied and bless'.", takeaway: "We bless when we are full, not only when we are hungry.", apply: "After your next meal, stop for a few seconds and say thank you.")),
        (["bedtime", "al hamitah", "hamitah"], Insight(simple: "Said before sleep: the Shema, a prayer for a peaceful night and for the soul to be watched over.", takeaway: "End the day by letting go.", apply: "Forgive someone, including yourself, before you sleep.")),
        (["tefilat haderech", "tefillat haderech", "traveler", "wayfarer"], Insight(simple: "A short prayer for a safe trip, said once we have left town on a journey.", takeaway: "A journey is a moment to recognise that we are not in control of everything.", apply: "Say it before a long trip, or wish safe travels to a friend.")),
        (["lecha dodi", "lekha dodi", "kabbalat shabbat", "kabbalat"], Insight(simple: "A song welcoming Shabbat like a bride, composed in Safed in the 1500s. Its verses call to 'come, my beloved, to greet the bride'.", takeaway: "Shabbat is something to welcome with joy.", apply: "Put your phone away for a few minutes when Shabbat comes in.")),
        (["kiddush"], Insight(simple: "A blessing over wine that sanctifies Shabbat and festivals and says that the day reminds us of creation and the exodus.", takeaway: "Marking a day as special makes it special.", apply: "Raise a glass, with wine or juice, and say what you are glad about this week.")),
        (["havdalah", "havdala"], Insight(simple: "The ceremony that ends Shabbat with wine, spices and a flame, separating the holy from the weekday.", takeaway: "Transitions deserve a pause.", apply: "Take a deep breath of something pleasant, like spices or coffee, as the week begins.")),
        (["shacharit", "shaharit", "morning service"], Insight(simple: "The morning service, said from sunrise until about a third of the day has gone. It is said to match the daily offering in the Temple.", takeaway: "Starting the day facing something bigger than yourself changes how it goes.", apply: "Spend two minutes in the morning in quiet before the noise starts.")),
        (["minchah", "mincha", "afternoon service"], Insight(simple: "The short afternoon service, said between midday and sunset. Prayers in the afternoon were first introduced by Yitzchak in a field.", takeaway: "The middle of a busy day is the best time to pause.", apply: "Take a one-minute break at 3pm to breathe and decide how to finish the day.")),
        (["maariv", "arvit", "evening service"], Insight(simple: "The evening service, said after nightfall. It is built around the Shema and the Amidah and was started by Yaakov.", takeaway: "Even in darkness we can find direction.", apply: "Close the day by recalling one thing you did well.")),
        (["parashat", "parasha"], Insight(simple: "The weekly Torah portion, read in order through the year so the whole Torah is completed annually.", takeaway: "A little each week adds up to the whole book.", apply: "Read just the first ten lines and write down one question you have.")),
        (["haftarah", "haftara"], Insight(simple: "A reading from the Prophets that is paired with the weekly Torah portion and shares its theme.", takeaway: "Torah is tied to the voice of conscience in the prophets.", apply: "Find the one line that speaks to the world today.")),
        (["daf yomi"], Insight(simple: "A daily page of Talmud, learned by Jews worldwide on the same schedule, taking about seven and a half years to finish.", takeaway: "Learning is a conversation across generations.", apply: "Look at one argument and ask who you agree with and why.")),
        (["mishnah", "mishna"], Insight(simple: "A short passage of the Mishnah, the first written collection of the Oral Torah, put together around the year 200.", takeaway: "Short, daily bites are a good way to learn.", apply: "Read it twice and explain it to someone in one sentence.")),
        (["rambam", "maimonides"], Insight(simple: "A daily section of the Mishneh Torah, Maimonides' clear summary of all Jewish law.", takeaway: "Clear thinking and clear writing make Torah accessible.", apply: "Pick one law and decide how it would look in real life.")),
        (["halakhah", "halacha", "halachah"], Insight(simple: "A short daily Jewish law, which explains what to do in an everyday situation.", takeaway: "Judaism is about what we do, as well as what we believe.", apply: "Try to put it into practice once today.")),
        (["tanakh", "tanach"], Insight(simple: "A few verses a day, going through the Hebrew Bible in order.", takeaway: "Reading the stories directly gives you your own view.", apply: "Underline one verse that surprises you.")),
        (["tanya"], Insight(simple: "A daily section of the Tanya, the founding book of Chabad Chassidut, about the struggle between the good and selfish inclinations in everyone.", takeaway: "Everyone has an inner struggle; the goal is to nudge the balance.", apply: "Notice one moment today where you chose the better impulse.")),
    ]

    static let psalms: [String] = [
        "Two paths: a person who delights in Torah is like a tree planted by water, and the wicked are like chaff blown away.|What you feed your mind and who you spend time with shape who you become.|Choose one good influence to add today and one to step back from.",
        "Nations rage against God's chosen one, but God is unbothered and gives the king authority.|Real power is not always where it appears to be.|When a problem feels huge, remember that you are not carrying the final outcome alone.",
        "David flees from his son Avshalom, yet lies down and sleeps in peace, trusting God as his shield.|Calm is possible in the middle of danger.|Before you sleep tonight, name one worry and hand it over.",
        "An evening prayer: calling out in distress, then settling into trust and lying down in peace.|Contentment is worth more than abundance.|Notice what you already have before you ask for more.",
        "A morning prayer asking God to listen and to guide, and to protect from those who lie.|A day goes better if you set your direction at the beginning.|Take a minute in the morning to decide what matters most today.",
        "A plea from someone who is ill and worn out, whose tears turn into confidence that his prayer was heard.|It is healthy to cry out.|Tell a friend, or God, honestly how you are.",
        "Falsely accused, David asks God to judge fairly and says evil falls on those who dig a pit for others.|A clear conscience is a strong shelter.|Do not retaliate today. Act in a way you could defend.",
        "Looking at the moon and stars, David wonders why God cares about people, yet we are given responsibility over creation.|We are small and still important.|Look at the night sky and feel both humble and responsible.",
        "Thanks to God for justice, for being a refuge for the oppressed, and for not forgetting the poor.|Injustice does not last forever.|Do one concrete thing for someone who is overlooked.",
        "Why does God seem hidden while the powerful hurt others? The psalm ends sure that God hears the humble.|Doubt and faith can live together.|If you feel unheard, say that honestly.",
        "When people say 'flee like a bird', David answers that his trust is in God, who sees everything.|Do not abandon your values under pressure.|Stay steady on one principle when it's tempting to drop it.",
        "Honest people have vanished and everyone flatters; God's words are pure like refined silver.|Words matter.|Say only what you mean today.",
        "'How long, God?' A person who feels forgotten ends by saying 'I trusted in Your kindness, my heart will rejoice'.|Waiting hurts and trust can still hold.|Write down what you are waiting for and take one small step.",
        "People say there is no God and act corruptly. David longs for salvation to come from Zion.|Living without ethics leads to decay.|Do one honest thing today that nobody will notice.",
        "Who may stay with God? One who walks honestly, speaks truth, does not gossip and keeps promises even when it costs.|Character is the ticket in.|Keep a promise you've been putting off.",
        "A song of trust: 'God is my portion and my cup', and 'You show me the path of life'.|Fullness comes from appreciating what you have.|Be satisfied with your portion for one day.",
        "Pleading for protection: 'guard me like the apple of Your eye'.|You are precious.|Treat yourself with the care you'd give to something treasured.",
        "David's thanks after being rescued from Saul and his enemies, describing God as a rock and fortress.|Gratitude after a rescue deepens it.|Remember a time you were helped and thank the person.",
        "The heavens speak of God's glory without words; the Torah is perfect and sweeter than honey.|Nature and Torah both speak to us.|Spend a few minutes outside and then read one line of Torah.",
        "A prayer for the people before battle: some trust in chariots and horses, we call on God's name.|Prepare well, then trust.|Do your part and let go of the rest.",
        "The king thanks God for victory and for the strength that made it possible.|Success is rarely only our own.|Thank someone who helped you succeed.",
        "'My God, why have You forsaken me?' The psalm moves from deep despair to praise.|Even abandonment can lead to hope.|If you feel alone, say it honestly in prayer.",
        "'The Lord is my shepherd, I shall not want.' Even in the valley of deep shadow, I fear no evil.|You are guided and cared for.|Take three slow breaths and picture being cared for.",
        "The earth belongs to God. Who may climb His mountain? One with clean hands and a pure heart.|Integrity opens doors.|Fix one small dishonest habit.",
        "An alphabetical prayer for guidance and forgiveness: 'show me Your ways, teach me Your paths'.|Humble learners grow most.|Ask for direction before your next decision.",
        "David says he has lived honestly and loves the place where God's presence rests.|Live so that you could stand behind your choices.|Look back over the week and fix one thing.",
        "'The Lord is my light and my salvation, whom shall I fear?' One thing I ask: to dwell in God's house.|Fear shrinks when you have one clear goal.|Choose the one thing that matters most this week.",
        "A plea not to be ignored: 'God is my strength and shield'. It ends with a blessing for the people.|Trust gives strength.|Reach out to someone when you need help.",
        "The voice of God thunders over the waters and shakes the wilderness, yet 'God gives strength to His people, God blesses His people with peace'.|Awe and peace belong together.|Notice the power of nature today, and then be quiet.",
        "A song for the dedication of a house: 'weeping may stay for the night, but joy comes in the morning'.|Hard times pass.|If today is hard, remember there is a morning.",
        "'Into Your hand I entrust my spirit.' A prayer of trust in a time of trouble.|Letting go is sometimes the bravest thing.|Hand over one thing you cannot control.",
        "Joy of being forgiven: hiding a wrong weighs on you, but admitting it lifts the weight.|Admitting a mistake heals.|Apologise for something you've avoided apologising for.",
        "A song of praise: 'sing to Him a new song'. God's plans stand and He watches over those who hope in Him.|Joyful singing is part of faith.|Sing or hum something today.",
        "'Taste and see that God is good.' Guard your tongue from evil, turn from wrong, seek peace and chase it.|Peace takes effort.|Hold your tongue once today when you want to snap.",
        "David asks God to defend him against those who attack him for no reason.|You do not have to fight every battle.|Do not escalate a conflict today.",
        "The contrast of cruel plans with God's kindness reaching the heavens: 'in Your light we see light'.|Clarity comes from the right source.|Spend time with someone or something that makes you see clearly.",
        "Do not be upset by those who do wrong; trust, do good, and the meek will inherit the land.|Envy hurts you more than anyone else.|Stop comparing yourself to others for a day.",
        "A confession of sickness and guilt, ending 'I wait for You, God'.|Owning a mistake is the first step.|Make amends for something small.",
        "'Teach me to know my end... I am a passing guest.' David keeps silent and says 'my hope is in You'.|Life is short, so use it well.|Decide one thing you want to have done a year from now and begin it.",
        "'I waited patiently and God lifted me out of the pit.' Offerings matter less than doing God's will.|Gratitude shows in action.|Do something good today simply because it is right.",
        "Happy is the one who cares for the weak; God will look after him when he is ill.|Kindness comes back.|Call or visit someone who is sick or alone.",
        "'As a deer longs for streams of water, so my soul longs for You.' 'Why are you downcast, my soul? Hope in God.'|Longing is a form of connection.|Talk to yourself gently, as to a friend.",
        "A continuation of the previous psalm: 'send Your light and Your truth, let them lead me'.|Light comes to guide us.|Ask for clarity before choosing.",
        "A national lament: 'we were faithful and yet we suffer'. 'Awake, why do You sleep?'|Honest questions are allowed.|Ask the question you are afraid to ask.",
        "A wedding song for a king, praising beauty, truth and justice.|Celebration is part of a good life.|Appreciate something beautiful in a relationship.",
        "'God is our refuge and strength.' Though the earth shakes, 'be still and know that I am God'.|Stillness steadies you.|Sit in silence for two minutes.",
        "All peoples clap hands; God is king of the whole earth and the shofar sounds.|Joy is meant to be shared.|Celebrate with someone today.",
        "The beauty of Zion, the city of the great King, with towers and walls that remind us of strength.|A place can feel like home.|Notice where you feel at home and why.",
        "Wealth cannot redeem a life, since both wise and foolish die; God will redeem my soul.|Perspective on what lasts.|Spend on something that has lasting meaning.",
        "God does not need animal offerings, He wants thanks and keeping promises.|The heart matters more than ritual.|Do one ritual today with real intention.",
        "David's repentance after Bat Sheva: 'create in me a pure heart, renew a steadfast spirit'.|You can always begin again.|After a mistake, repair it and move forward.",
        "Doeg's cruel tongue is contrasted with the righteous who are like an olive tree growing in God's house.|Words can destroy.|Say nothing negative about anyone today.",
        "Nearly the same as Psalm 14: people act corruptly and think there is no God.|Ethics keep a society together.|Be honest when nobody is watching.",
        "A prayer when betrayed by informers: 'God is my helper'.|Help is available.|Ask someone for help today.",
        "A friend betrays David; 'cast your burden on God and He will sustain you'.|You do not have to carry it all.|Share a burden with someone you trust.",
        "'When I am afraid, I trust in You. In God I trust, I will not fear.'|Courage means acting despite fear.|Do one small thing you've been afraid of.",
        "Hiding in a cave from Saul: 'my heart is steady, I will wake the dawn'.|Rise to meet the day.|Get up a little earlier and use the time well.",
        "A cry against corrupt judges: there is a God who judges the earth.|Justice matters.|Be fair in a decision today.",
        "Saul's men surround David's house; 'You are my fortress and my refuge'.|Safety can be found even when surrounded.|Create a safe space for someone else.",
        "After a defeat David pleads for help: 'with God we will do valiantly'.|You can recover after a setback.|Return to something you gave up on.",
        "'From the end of the earth I call: lead me to the rock that is higher than I.'|Distance is no barrier to prayer.|Pray wherever you are today.",
        "'My soul waits in silence for God alone.'|Calm comes from trust, not from control.|Sit still without a screen for a few minutes.",
        "Thirsty in a desert, David says 'Your kindness is better than life'.|Meaning matters more than comfort.|Do something that gives you meaning, not just pleasure.",
        "Enemies plot in secret but their own words will turn against them.|Truth comes out.|Do not stress about what is hidden.",
        "Praise for God who hears prayer, who waters the earth and crowns the year with goodness.|Thank for provision.|Say a blessing slowly over your next meal.",
        "Come and see God's deeds: we passed through fire and water and came to abundance.|Hard times can lead somewhere good.|Recall a hard time that turned out well.",
        "'May God be gracious to us and bless us', so that all nations will know His ways.|Blessing is for sharing.|Bless someone with a kind word.",
        "God rises and scatters enemies; He is a father of orphans and defender of widows.|God cares for the vulnerable, and so should we.|Help someone who has less than you.",
        "'Save me, God, for the waters have come up to my neck.' A cry from deep overwhelm.|Ask for help before you are underwater.|Tell someone you are overwhelmed.",
        "Almost the same as the end of Psalm 40: 'God, hurry to help me'.|A short, urgent prayer is enough.|Say one line when you are stressed.",
        "'Do not cast me off in old age.' A prayer from someone who has trusted God since youth.|Honour the elderly.|Call a grandparent or an older friend.",
        "A prayer for a just king, one who defends the poor and brings peace.|Leaders are measured by how they treat the needy.|Use your influence fairly.",
        "The writer envies the wicked until he enters God's sanctuary and understands: 'closeness to God is my good'.|Perspective ends envy.|Pause when you feel envious and ask what you actually want.",
        "A lament over the destruction of the Temple.|Grief deserves space.|Allow yourself to be sad about something, without rushing past it.",
        "God is the judge who raises one and lowers another.|Humility is wise.|Do not boast today.",
        "A song of victory: God is known in Judah and the earth fears.|Strength can bring peace.|Use your strength to protect, not to dominate.",
        "'In my trouble I sought God.' Remembering past wonders gives strength.|Memory fuels hope.|List three good things that happened in the last year.",
        "A long history lesson, so that each generation tells the next and does not forget.|Stories carry values.|Tell a child a story from your family.",
        "A lament over destruction, asking God not to hold us to past wrongs.|Mercy can come after judgement.|Forgive someone for an old mistake.",
        "'Restore us, God, make Your face shine, and we will be saved.'|Returning is possible.|Ask for a fresh start.",
        "A festival song: 'I am the Lord who took you out of Egypt'. If only My people would listen.|Listening changes everything.|Listen without interrupting to someone today.",
        "God stands among judges: defend the weak and the orphan.|Fairness is a divine concern.|Stand up for someone who is being treated unfairly.",
        "A list of enemies who conspire against Israel; 'let them know that You alone are the Most High'.|Trust, not panic.|Take a breath before reacting.",
        "'How lovely are Your dwellings.' A day in God's courts is better than a thousand elsewhere.|Holy places refresh us.|Visit a quiet place, or a synagogue, this week.",
        "'Kindness and truth have met, justice and peace have kissed.'|Opposites can be reconciled.|Look for a way to make peace in a disagreement.",
        "A prayer of a poor and humble person: 'teach me Your way, unite my heart'.|Humble learners grow.|Ask someone to teach you something.",
        "Zion is the city of God, where all peoples are said to be born.|A sense of belonging.|Think of what makes you feel part of the Jewish people.",
        "The darkest psalm: it ends without light. The writer has been calling for help day and night.|It is allowed to feel despair.|Be gentle with someone who is going through a dark time.",
        "God's covenant with David and kindness that lasts forever, then a lament that the promise seems broken.|Promises matter, even when it is hard to see them kept.|Keep a commitment this week.",
        "A prayer of Moshe: 'teach us to count our days so we may gain a wise heart'.|Time is the thing we cannot get back.|Decide how you want to use today.",
        "'He who dwells in the shelter of the Most High.' God protects like wings.|You are safe under protection.|Say it before travelling or when anxious.",
        "A song for Shabbat: 'It is good to thank God'. The righteous flourish like a palm tree.|Shabbat is a time for gratitude.|Pause on Shabbat to thank someone.",
        "God reigns, clothed in majesty, mightier than the roaring seas.|Awe at power.|Watch the sea or the rain for a minute.",
        "God of justice, shine out. 'When I said my foot slips, Your kindness supported me.'|Support comes when we stumble.|Accept help when you need it.",
        "Come, let us sing to God. 'Today, if you hear His voice, do not harden your hearts.'|Today is the day to open up.|Say yes to something good you've avoided.",
        "Sing to God a new song; tell His glory to all the nations.|Renewal is a mitzvah.|Try one new thing today.",
        "God reigns, so earth, rejoice. Light is sown for the righteous and joy for the upright.|Goodness plants seeds of light.|Do one good deed and let it grow.",
        "Sing a new song for God's wonders, with harp and trumpet; the sea roars and rivers clap.|All creation joins in.|Join in with music or nature today.",
        "God is holy; Moshe, Aharon and Shmuel called out and were answered.|Leaders pray.|Talk to someone you look up to.",
        "'Serve God with joy.' Enter His gates with thanks and His courts with praise.|Gladness is a way to serve.|Smile when you help someone today.",
        "David vows to rule with honesty and to keep away from dishonest people.|Integrity starts at home.|Be as honest in private as you are in public.",
        "A prayer of someone who is very weak: 'my days vanish like smoke', but 'You will rebuild Zion'.|When you are weak, your prayer is still heard.|Pray when you are worn out.",
        "'Bless God, my soul, and do not forget any of His kindnesses.' God is merciful like a father.|Remember what you have received.|Write down three kindnesses from the last week.",
        "A poem of creation: springs in valleys, birds in trees, wine that gladdens the heart.|Nature shows how everything is cared for.|Take a walk and notice details.",
        "A history of wonders from Avraham through the Exodus, so that we will keep the commandments.|Remember so that you will act.|Recall a family story and what it taught you.",
        "A history of our failures, yet God remembered His covenant and had pity.|Mercy outlasts mistakes.|Learn from a past mistake without being stuck on it.",
        "'Give thanks to God for He is good.' Four who must thank: travellers, prisoners, the sick and sailors.|We thank after danger passes.|Thank someone who helped you through a hard time.",
        "A repeat of verses from Psalms 57 and 60: 'I will awaken the dawn'.|Courage comes after praise.|Begin the day with something positive.",
        "A person slandered by false speech responds with prayer: 'I am prayer'.|Respond to hate with calm.|When someone hurts you, pause before replying.",
        "A royal psalm: 'sit at My right hand'. The king is also a priest.|Leadership comes with responsibility.|Think about the role you play for others.",
        "God's works are great; 'the beginning of wisdom is awe of God'.|Wisdom begins with humility.|Start your learning with a question, not a conclusion.",
        "Happy is the one who respects God: generous, steady, not afraid of bad news.|A steady heart gives confidence.|Respond calmly to the next bad news.",
        "Hallel: 'from sunrise to sunset God's name is praised'. He raises the poor from the dust.|Everyone has dignity.|Treat everyone you meet today as important.",
        "The Exodus: the sea saw and fled, the Jordan turned back, the mountains skipped like rams.|Nature bows to God's plan.|Remember that obstacles can open.",
        "'Not to us, God, but to Your name give glory.' Idols are lifeless; trust in God.|Real trust is in what is alive and real.|Ask what you really rely on.",
        "'I love God because He heard my voice.' What can I give back for all His kindness?|Gratitude asks for a response.|Give something back to someone who helped you.",
        "The shortest psalm: all nations, praise God because His kindness is great.|Even a short praise counts.|Say thank you in one sentence today.",
        "'Give thanks to God for He is good.' 'From the narrow place I called and He answered with wide space.' 'The stone the builders rejected became the cornerstone.'|What is rejected can become central.|Say thank you for something that didn't seem like a good thing at the time.",
        "The longest psalm: an alphabet of love for Torah, with eight verses for each letter.|Torah is a companion for life.|Learn one verse and think how it would look in real life.",
        "A Song of Ascents: 'I am for peace, but when I speak they are for war'.|Peace is a choice even when others don't join.|Respond to anger with calm.",
        "'I lift my eyes to the mountains, from where will my help come? My help is from God.' The Guardian of Israel neither slumbers nor sleeps.|You are watched over.|Say it when you travel or feel alone.",
        "'I rejoiced when they said let us go to God's house.' Pray for the peace of Jerusalem.|Going together brings joy.|Invite someone along to something meaningful.",
        "'To You I lift my eyes.' Like a servant looks to his master for mercy.|Look up when you are overwhelmed.|When stressed, look out of a window and breathe.",
        "'If not for God who was on our side.' We escaped like a bird from the hunter's trap.|Gratitude for narrow escapes.|Think of a close call, and be thankful.",
        "Those who trust in God are like Mount Zion that cannot be shaken; as mountains surround Jerusalem, God surrounds His people.|Trust gives stability.|Stand firm on a principle today.",
        "'When God returned the captives of Zion we were like dreamers.' 'Those who sow in tears will reap in joy.'|Effort and tears are seeds for later joy.|Keep working on something that is hard right now.",
        "'Unless God builds the house, its builders labour in vain.' He gives sleep to those He loves.|Do your best, then rest.|Let go of work at a reasonable hour.",
        "The blessing of a God-fearing person: eating from your own labour, a spouse like a fruitful vine, children like olive shoots.|Simple home life is a blessing.|Appreciate the people at your table.",
        "'They have often attacked me from my youth, yet they have not prevailed.'|You have survived all of your difficult days so far.|Remind yourself of what you've overcome.",
        "'From the depths I call to You.' 'With You there is forgiveness, so that You may be feared.'|There is a way back from any depth.|Ask for forgiveness and then forgive yourself.",
        "'I have calmed my soul like a weaned child with its mother.' A short psalm on humility.|You don't need to know everything.|Let go of the need to be right today.",
        "David remembers his promise to find a home for God before he rests.|Dedication to a purpose.|Give time to a cause you care about.",
        "'How good and pleasant it is for brothers to dwell together.' Like oil on Aharon's beard, like dew of Hermon.|Unity is precious.|Reach out to a relative you've drifted from.",
        "'Bless God, all servants of God who stand in His house at night.'|Night is a time for quiet praise.|Spend a minute in the evening reflecting on the day.",
        "A psalm of praise, comparing God's power with idols that have mouths but cannot speak.|Real things can respond.|Ask where you place your trust.",
        "'Give thanks to God for He is good, for His kindness endures forever.' The refrain repeats 26 times as it goes through creation and history.|Kindness is constant.|Look for kindness in something ordinary today.",
        "'By the rivers of Babylon we sat and wept.' 'If I forget you, Jerusalem, may my right hand forget.'|Memory keeps us connected.|Keep a memory alive, and share it.",
        "'I thank You with all my heart.' 'God will complete what He has begun for me.'|Thanks should come from the whole heart.|Thank someone sincerely today.",
        "'You search me and know me.' 'I praise You for I am awesomely and wonderfully made.' Wherever I go, You are there.|You are fully known, and still accepted.|Accept something about yourself that you've been hard on.",
        "A prayer to be rescued from violent people who harm with their tongue.|Violence starts in words.|Speak gently today.",
        "'Let my prayer be like incense before You.' 'Set a guard over my mouth.'|Control of speech is a skill.|Pause for one second before you speak.",
        "A prayer from a cave: 'no one cares for me', yet 'You are my refuge'.|Even alone, you are not forgotten.|Check on someone who may feel alone.",
        "'Do not bring Your servant to judgement, for no one living is righteous before You.' Teach me to do Your will.|Humility opens us to learning.|Ask for feedback.",
        "'Blessed be God who trains my hands for war.' A prayer for peace and for well-being in the land.|Strength is meant to protect.|Use your skills to help someone.",
        "Ashrei: 'Happy are those who dwell in Your house.' God is near to all who call Him; He opens His hand and satisfies every living thing.|Daily praise brings happiness.|Say it daily, or read the English once today.",
        "'Do not trust in princes.' God keeps faith for ever, frees the captives and lifts up those who are bent.|Trust the lasting, not the powerful.|Do not put all your hope in one person or one job.",
        "'He heals the broken hearted.' God counts the stars and calls each one by name.|You are known by name.|Look at the stars and think of everyone you care about.",
        "Everything praises: the sun, the moon, the heavens, sea monsters and mountains, fruit trees, young and old.|Everything has a role in praise.|Find your own way of praising today.",
        "Sing a new song in the assembly of the faithful, with dance and drum.|Praise can be joyful and physical.|Dance, or move, to a song you love.",
        "'Let everything that has breath praise God.' The last psalm in the book.|Each breath is a reason to praise.|Take one conscious breath and say thank you.",
    ]
}

struct InsightPanel: View {
    let insight: Insight
    @State private var open: Int? = 0

    private func row(_ i: Int, _ icon: String, _ title: String, _ he: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) { open = (open == i) ? nil : i }
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: icon).foregroundStyle(Theme.gold).frame(width: 24)
                    Text(title).font(.headline).foregroundStyle(Theme.navy)
                    Text(he).font(.system(size: 15, design: .serif)).foregroundStyle(Theme.navy.opacity(0.6))
                    Spacer()
                    Image(systemName: open == i ? "chevron.up" : "chevron.down").font(.footnote).foregroundStyle(Theme.navy.opacity(0.5))
                }
                .padding(.vertical, 14)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if open == i {
                Text(text).font(.body).foregroundStyle(Theme.navy).lineSpacing(4)
                    .padding(.bottom, 14)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            row(0, "book", "Simple explanation", "הסבר פשוט", insight.simple)
            Divider()
            row(1, "lightbulb", "Key takeaway", "מסקנה", insight.takeaway)
            Divider()
            row(2, "leaf", "Apply it", "ליישם", insight.apply)
        }
        .padding(.horizontal, 18)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(Theme.navy.opacity(0.08), lineWidth: 1))
    }
}
