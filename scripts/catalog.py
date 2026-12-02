# Generates Dewy/Models/Catalog.swift from a compact table.
# Products are real K-beauty items; prices are estimated ILS retail; texts are our own.
import sys
SKIN = {"dry": "יבש", "oily": "שמן", "combo": "מעורב", "normal": "רגיל", "sens": "רגיש"}
TINT = {"ניקוי": 0xECE6DA, "טונר": 0xE8E2DA, "אסנס": 0xE6E3EA, "סרום": 0xE3D9CC, "טיפול ממוקד": 0xDCE3E6,
        "קרם": 0xE3E8E1, "עיניים": 0xE8DCD8, "הגנה": 0xD9DFE2, "מסכות": 0xE0E6DC}
rows = []
def P(id, brand, name, price, cat, shape, active, size, rating, reviews, concerns, skin, tags, time, why, how, tint=None):
    rows.append(dict(id=id, brand=brand, name=name, price=price, cat=cat, shape=shape, active=active, size=size,
                     rating=rating, reviews=reviews, concerns=concerns.split() if concerns else [],
                     skin=[SKIN[s] for s in skin.split()] if skin else [], tags=tags.split() if tags else [],
                     time=time, why=why, how=how, tint=tint or TINT[cat]))

C = "ניקוי"
P("banila-clean-it-zero", "Banila Co", "Clean It Zero Cleansing Balm Original", 95, C, "jar", "באלם שמנים", "100 מ״ל", 5, 2840, "acne_comedonal_open dullness", "", "oil fragrance", "pm",
  "באלם שנמס לשמן ומסיר איפור וקרם הגנה עמיד בלי לשפשף.", "כף קטנה על פנים יבשות, לעסות, להוסיף מים עד שמתחלב ולשטוף.", 0xF0D9DC)
P("manyo-pure-cleansing-oil", "Ma:nyo", "Pure Cleansing Oil", 99, C, "pump", "שמנים צמחיים", "200 מ״ל", 5, 1960, "acne_comedonal_open enlarged_pores", "oily combo normal", "oil", "pm",
  "שמן ניקוי שממיס נקודות שחורות ושאריות קרם הגנה מתוך הנקבוביות.", "2–3 לחיצות על פנים יבשות, לעסות דקה, להוסיף מים ולשטוף.")
P("heimish-all-clean-balm", "Heimish", "All Clean Balm", 85, C, "jar", "באלם עם שמנים אתריים", "120 מ״ל", 4, 1210, "dryness", "dry normal combo", "oil eo", "pm",
  "באלם עדין שמשאיר את העור רך, מתאים לעור יבש.", "כמות של שקד על פנים יבשות, לעסות ולשטוף במים פושרים.")
P("roundlab-dokdo-cleanser", "Round Lab", "1025 Dokdo Cleanser", 69, C, "tube", "מי ים עמוקים", "150 מ״ל", 5, 1650, "dehydration", "", "gentle", "both",
  "קצף רך עם pH מאוזן שמנקה בלי לייבש. בחירה בטוחה כמעט לכל עור.", "כמות של אפונה, לעסות דקה ולשטוף.")
P("cosrx-good-morning-gel", "COSRX", "Low pH Good Morning Gel Cleanser", 55, C, "tube", "BHA עדין ועץ התה", "150 מ״ל", 4, 3120, "oiliness acne_comedonal_closed acne_inflammatory", "oily combo", "bha tea_tree", "both",
  "ג׳ל עם pH נמוך ומעט BHA, מנקה שומן עודף בלי לפגוע במחסום העור.", "כמות של אפונה, לעסות 30 שניות ולשטוף.")
P("anua-heartleaf-foam", "Anua", "Heartleaf Quercetinol Pore Deep Cleansing Foam", 69, C, "tube", "הארטליף וקוורצטין", "150 מ״ל", 5, 1430, "enlarged_pores oiliness acne_comedonal_open", "oily combo normal", "", "both",
  "קצף שמנקה לעומק את הנקבוביות ומרגיע את העור.", "להקציף בידיים, לעסות ולשטוף.")
P("etude-soonjung-whip", "Etude", "SoonJung pH 6.5 Whip Cleanser", 55, C, "tube", "פנתנול, pH 6.5", "150 מ״ל", 5, 980, "redness compromised_barrier", "sens dry normal", "gentle", "both",
  "קצף עדין במיוחד בלי בישום, לעור שמגיב לכל דבר.", "להקציף מעט, לעסות בעדינות ולשטוף.")
P("boj-green-plum-cleanser", "Beauty of Joseon", "Green Plum Refreshing Cleanser", 59, C, "tube", "שזיף ירוק וחומצות פירות עדינות", "100 מ״ל", 4, 760, "dullness oiliness", "combo normal oily", "", "both",
  "ג׳ל מרענן שמשאיר את העור נקי ורך, לא מתוח.", "כמות של אפונה על פנים רטובות, לעסות ולשטוף.")
P("skin1004-centella-foam", "Skin1004", "Madagascar Centella Ampoule Foam", 59, C, "tube", "סנטלה", "125 מ״ל", 4, 890, "redness acne_inflammatory", "sens combo normal", "gentle", "both",
  "קצף מרגיע עם סנטלה, טוב לעור מעורב עם אדמומיות.", "להקציף, לעסות דקה ולשטוף.")
P("torriden-divein-foam", "Torriden", "Dive-in Low Molecular Hyaluronic Acid Cleansing Foam", 65, C, "tube", "חומצה היאלורונית", "150 מ״ל", 4, 540, "dehydration dryness", "dry normal sens", "gentle", "both",
  "ניקוי ששומר על הלחות, לעור שמרגיש מתוח אחרי שטיפה.", "כמות קטנה, לעסות ולשטוף במים פושרים.")
P("isntree-green-tea-cleanser", "Isntree", "Green Tea Fresh Cleanser", 62, C, "tube", "תה ירוק", "120 מ״ל", 4, 410, "oiliness enlarged_pores", "oily combo", "", "both",
  "ג׳ל קליל עם תה ירוק שמאזן שומניות.", "כמות של אפונה, לעסות ולשטוף.")

T = "טונר"
P("anua-heartleaf-77-toner", "Anua", "Heartleaf 77% Soothing Toner", 95, T, "pump", "77% תמצית הארטליף", "250 מ״ל", 5, 4210, "redness acne_inflammatory compromised_barrier", "", "gentle", "both",
  "טונר מרגיע שמוריד אדמומיות ומאזן עור שנוטה לפצעונים.", "לטפוח בכפות הידיים או על פד, עד ספיגה.", 0xE4EADF)
P("roundlab-dokdo-toner", "Round Lab", "1025 Dokdo Toner", 79, T, "pump", "מי ים עמוקים ו־PHA עדין", "200 מ״ל", 5, 2380, "dehydration rough_texture dullness", "", "gentle", "both",
  "טונר מים שמחליק את המרקם בעדינות ומוסיף לחות.", "על פד בבוקר, בכפות הידיים בערב.")
P("cosrx-aha-bha-toner", "COSRX", "AHA/BHA Clarifying Treatment Toner", 69, T, "pump", "AHA ו־BHA בריכוז נמוך", "150 מ״ל", 4, 1720, "acne_comedonal_closed acne_comedonal_open enlarged_pores rough_texture", "oily combo normal", "aha bha", "pm",
  "פילינג עדין יומיומי שפותח נקבוביות סתומות ומחליק את העור.", "על פד, בערב בלבד, 3 פעמים בשבוע בהתחלה.")
P("somebymi-miracle-toner", "Some By Mi", "AHA BHA PHA 30 Days Miracle Toner", 75, T, "pump", "AHA, BHA, PHA ועץ התה", "150 מ״ל", 4, 2950, "acne_inflammatory acne_comedonal_closed oiliness rough_texture", "oily combo", "aha bha pha tea_tree", "pm",
  "טונר לעור עם פצעונים: שלוש חומצות עדינות ועץ התה.", "על פד בערב, 3–4 פעמים בשבוע. לא באותו ערב עם רטינול.")
P("isntree-ha-toner", "Isntree", "Hyaluronic Acid Toner", 79, T, "pump", "חומצה היאלורונית", "200 מ״ל", 5, 870, "dehydration dryness", "", "gentle", "both",
  "שכבת לחות מיידית, מעולה לעור צמא.", "לטפוח בכפות הידיים, אפשר שתי שכבות.")
P("torriden-divein-toner", "Torriden", "Dive-in Low Molecular Hyaluronic Acid Toner", 85, T, "pump", "5 סוגי חומצה היאלורונית", "300 מ״ל", 5, 1340, "dehydration dryness", "", "gentle light", "both",
  "טונר מים קליל שנספג מיד ומשאיר את העור רווי.", "לטפוח עד ספיגה, בוקר וערב.")
P("klairs-supple-toner", "Dear Klairs", "Supple Preparation Unscented Toner", 85, T, "pump", "בטא־גלוקן ופנתנול", "180 מ״ל", 5, 1980, "redness compromised_barrier dehydration", "sens dry normal", "gentle", "both",
  "טונר בלי בישום שמרגיע ומחזק עור רגיש.", "לטפוח בכפות הידיים, 2–3 טיפות.")
P("pyunkangyul-essence-toner", "Pyunkang Yul", "Essence Toner", 79, T, "pump", "שורש אסטרגלוס", "200 מ״ל", 5, 1130, "dryness compromised_barrier", "dry sens normal", "gentle", "both",
  "טונר סמיך מעט עם 7 רכיבים בלבד, לעור יבש ורגיש.", "כמה טיפות בכפות הידיים, לטפוח.")
P("imfrom-rice-toner", "I'm From", "Rice Toner", 99, T, "pump", "77% תמצית אורז וניאצינאמיד", "150 מ״ל", 5, 2210, "dullness dryness pih", "dry normal combo", "niacinamide", "both",
  "טונר חלבי שמבהיר ומעניק זוהר.", "לנער, לטפוח בכפות הידיים עד ספיגה.", 0xF1ECE2)
P("haruharu-black-rice-toner", "Haruharu Wonder", "Black Rice Hyaluronic Toner Fragrance Free", 85, T, "pump", "אורז שחור מותסס", "150 מ״ל", 4, 640, "dehydration fine_lines", "", "gentle", "both",
  "טונר מותסס בלי בישום שמוסיף לחות ונוגדי חמצון.", "לטפוח עד ספיגה.")
P("medicube-zero-pore-pad", "Medicube", "Zero Pore Pad 2.0", 109, T, "jar", "AHA ו־BHA על פדים", "70 פדים", 4, 1880, "enlarged_pores oiliness acne_comedonal_open rough_texture", "oily combo", "aha bha", "pm",
  "פדים מוכנים שמנקים נקבוביות ומהדקים את המראה שלהן.", "פד אחד בערב על אזור T, 3 פעמים בשבוע.")
P("numbuzin-no3-toner", "Numbuzin", "No.3 Super Glowing Essence Toner", 99, T, "pump", "גלקטומיסס ותסיסות", "200 מ״ל", 4, 920, "dullness enlarged_pores", "normal combo dry", "", "both",
  "טונר מותסס שמחזיר זוהר לעור עייף.", "לטפוח בכפות הידיים, אפשר שכבה כפולה.")
P("benton-aloe-bha-toner", "Benton", "Aloe BHA Skin Toner", 75, T, "pump", "אלוורה ו־BHA 0.5%", "200 מ״ל", 4, 690, "acne_inflammatory oiliness acne_comedonal_closed", "oily combo sens", "bha gentle", "both",
  "BHA עדין עם אלוורה, מתאים לעור עם פצעונים שגם רגיש.", "לטפוח בכפות הידיים, בוקר או ערב.")

E = "אסנס"
P("cosrx-snail-96", "COSRX", "Advanced Snail 96 Mucin Power Essence", 89, E, "pump", "96% ריר שבלולים", "100 מ״ל", 5, 5630, "dehydration pih compromised_barrier dullness", "", "gentle", "both",
  "אסנס מתקן שמוסיף לחות ועוזר לסימני פצעונים להיעלם מהר יותר.", "2 לחיצות אחרי הטונר, לטפוח עד ספיגה.", 0xE7E4EC)
P("mixsoon-bean-essence", "Mixsoon", "Bean Essence", 99, E, "dropper", "פולי סויה מותססים", "50 מ״ל", 5, 1720, "rough_texture dullness enlarged_pores", "normal combo oily", "", "both",
  "אסנס מותסס שמחליק את המרקם בעדינות ומבהיר.", "2–3 טיפות אחרי הטונר.")
P("mixsoon-centella-essence", "Mixsoon", "Centella Asiatica Essence", 95, E, "dropper", "100% סנטלה", "100 מ״ל", 4, 610, "redness compromised_barrier acne_inflammatory", "", "gentle", "both",
  "אסנס של רכיב אחד בלבד, מרגיע עור מגורה.", "2–3 טיפות, לטפוח.")
P("benton-snail-bee", "Benton", "Snail Bee High Content Essence", 95, E, "pump", "ריר שבלולים וארס דבורים", "60 מ״ל", 4, 780, "pih acne_inflammatory dehydration", "oily combo normal", "", "both",
  "מרגיע פצעונים ומשפר סימנים שנשארים אחריהם.", "2 לחיצות אחרי הטונר.")
P("missha-first-treatment", "Missha", "Time Revolution The First Treatment Essence", 149, E, "pump", "תמצית שמרים מותססת", "150 מ״ל", 4, 830, "dullness fine_lines rough_texture", "normal dry combo", "fragrance", "both",
  "אסנס קלאסי שמשפר זוהר ומרקם עם הזמן.", "לטפוח בכפות הידיים מיד אחרי הניקוי.")
P("laneige-cream-skin", "Laneige", "Cream Skin Toner & Moisturizer", 139, E, "pump", "תה לבן וקרמידים", "170 מ״ל", 5, 1150, "dryness dehydration compromised_barrier", "dry normal sens", "rich fragrance", "both",
  "טונר־קרם חלבי, שכבה עשירה לעור יבש.", "לטפוח 2–3 שכבות בכפות הידיים.")

S = "סרום"
P("anua-heartleaf-80-ampoule", "Anua", "Heartleaf 80% Moisture Soothing Ampoule", 109, S, "dropper", "80% הארטליף", "30 מ״ל", 5, 1240, "redness acne_inflammatory compromised_barrier", "", "gentle", "both",
  "אמפולה מרגיעה שמורידה אדמומיות ומחזקת עור רגיש.", "2–3 טיפות אחרי הטונר.")
P("anua-peach-niacinamide", "Anua", "Peach 70% Niacinamide Serum", 99, S, "dropper", "ניאצינאמיד ותמצית אפרסק", "30 מ״ל", 5, 2010, "dullness pih enlarged_pores", "", "niacinamide", "both",
  "סרום מבהיר שמאחיד את הגוון ומשפר מראה נקבוביות.", "2–3 טיפות, בוקר וערב.")
P("anua-azelaic-10", "Anua", "Azelaic Acid 10 Hyaluron Redness Soothing Serum", 105, S, "dropper", "חומצה אזלאית 10%", "30 מ״ל", 4, 680, "acne_inflammatory redness pih pie", "", "azelaic", "both",
  "חומצה אזלאית מטפלת בפצעונים, באדמומיות ובכתמים אחריהם, ועדינה מספיק גם לעור רגיש.", "שכבה דקה פעם ביום בהתחלה, אחר כך פעמיים.")
P("boj-glow-serum", "Beauty of Joseon", "Glow Serum: Propolis + Niacinamide", 79, S, "dropper", "פרופוליס וניאצינאמיד 2%", "30 מ״ל", 5, 4420, "acne_inflammatory oiliness dullness enlarged_pores", "oily combo normal", "niacinamide", "both",
  "מרגיע פצעונים ומאזן שומניות, ומוסיף זוהר.", "2–3 טיפות, בוקר וערב.", 0xEAD9B8)
P("boj-glow-deep-serum", "Beauty of Joseon", "Glow Deep Serum: Rice + Alpha-Arbutin", 79, S, "dropper", "אלפא ארבוטין 2% ואורז", "30 מ״ל", 5, 3170, "pih solar_lentigines dullness melasma", "", "arbutin niacinamide", "both",
  "מבהיר כתמים בעדינות, בלי ויטמין C, מתאים גם לעור רגיש.", "2–3 טיפות, בוקר וערב.", 0xEDE3D2)
P("boj-revive-serum", "Beauty of Joseon", "Revive Serum: Ginseng + Snail Mucin", 79, S, "dropper", "ג׳ינסנג וריר שבלולים", "30 מ״ל", 5, 1980, "fine_lines dullness laxity", "dry normal combo", "", "both",
  "סרום מזין שמשפר גמישות וזוהר.", "2–3 טיפות.")
P("boj-calming-serum", "Beauty of Joseon", "Calming Serum: Green Tea + Panthenol", 79, S, "dropper", "תה ירוק ופנתנול", "30 מ״ל", 4, 1210, "redness oiliness acne_inflammatory", "", "gentle", "both",
  "סרום מרגיע שמאזן שומן ומוריד אדמומיות.", "2–3 טיפות.")
P("skin1004-centella-ampoule", "Skin1004", "Madagascar Centella Ampoule", 89, S, "dropper", "100% סנטלה", "55 מ״ל", 5, 3890, "redness compromised_barrier acne_inflammatory", "", "gentle light", "both",
  "אמפולה מימית ומרגיעה, אהובה על עור מגורה ומעורב.", "3–4 טיפות, לטפוח.")
P("skin1004-tone-brightening", "Skin1004", "Centella Tone Brightening Capsule Ampoule", 99, S, "dropper", "סנטלה, ניאצינאמיד וגלוטתיון", "50 מ״ל", 4, 820, "dullness pih pie", "", "niacinamide", "both",
  "מבהיר ומאחיד גוון בעדינות, עם בסיס מרגיע.", "3–4 טיפות.")
P("torriden-divein-serum", "Torriden", "Dive-in Low Molecular Hyaluronic Acid Serum", 95, S, "dropper", "5 סוגי חומצה היאלורונית", "50 מ״ל", 5, 3610, "dehydration dryness fine_lines", "", "gentle light", "both",
  "סרום לחות קליל שממלא עור צמא, בלי תחושה דביקה.", "3–4 טיפות על עור לח.")
P("klairs-vitamin-drop", "Dear Klairs", "Freshly Juiced Vitamin Drop", 99, S, "dropper", "ויטמין C 5%", "35 מ״ל", 4, 2280, "dullness pih solar_lentigines", "normal dry combo sens", "vitc", "am",
  "ויטמין C בריכוז עדין, טוב להתחלה ולעור רגיש יחסית.", "2–3 טיפות בבוקר, לפני הקרם וההגנה.", 0xEBDDB8)
P("bywishtrend-vitc-215", "By Wishtrend", "Pure Vitamin C 21.5 Advanced Serum", 119, S, "dropper", "ויטמין C טהור 21.5%", "30 מ״ל", 4, 960, "solar_lentigines pih dullness fine_lines", "normal oily combo", "vitc strong", "am",
  "ויטמין C חזק לכתמי שמש ולגוון לא אחיד. לא לעור רגיש.", "2–3 טיפות בבוקר. מתחילים כל יומיים.", 0xE8C98E)
P("goodal-tangerine-vitac", "Goodal", "Green Tangerine Vita C Dark Spot Care Serum", 109, S, "dropper", "תמצית מנדרינה ירוקה ונגזרת ויטמין C", "40 מ״ל", 5, 2740, "pih dullness solar_lentigines", "", "fragrance", "both",
  "מבהיר כתמים כהים עם נגזרת עדינה של ויטמין C.", "2–3 טיפות, בוקר וערב.", 0xDCE6C6)
P("somebymi-retinol", "Some By Mi", "Retinol Intense Reactivating Serum", 115, S, "dropper", "רטינול 0.1%", "30 מ״ל", 4, 520, "fine_lines wrinkles rough_texture laxity", "normal dry combo", "retinoid strong", "pm",
  "רטינול בריכוז התחלתי למרקם חלק יותר ולקמטוטים.", "2 טיפות בערב, פעמיים בשבוע, ומעלים בהדרגה.")
P("innisfree-retinol-cica", "Innisfree", "Retinol Cica Repair Ampoule", 149, S, "dropper", "רטינול עדין וסנטלה", "30 מ״ל", 4, 760, "rough_texture pih acne_comedonal_closed fine_lines", "normal combo oily", "retinoid", "pm",
  "רטינול מעוטף עם סנטלה: מחליק מרקם ומשפר סימני פצעונים, עדין יותר מרטינול רגיל.", "2 טיפות בערב, 3 פעמים בשבוע.")
P("medicube-pdrn-serum", "Medicube", "PDRN Pink Peptide Serum", 139, S, "dropper", "PDRN ופפטידים", "30 מ״ל", 4, 1460, "laxity fine_lines dullness", "", "peptide", "both",
  "פפטידים לגמישות ולמראה מוצק יותר.", "2–3 טיפות, בוקר וערב.", 0xF0D6DA)
P("purito-galacto-niacin", "Purito", "Galacto Niacin 97 Power Essence", 95, S, "dropper", "גלקטומיסס וניאצינאמיד 5%", "60 מ״ל", 4, 540, "enlarged_pores dullness pih oiliness", "", "niacinamide", "both",
  "מאחד גוון, מהדק נקבוביות ומאזן שומן.", "3 טיפות אחרי הטונר.")
P("axisy-dark-spot", "Axis-Y", "Dark Spot Correcting Glow Serum", 89, S, "dropper", "ניאצינאמיד 5% ושמן אשחר", "50 מ״ל", 4, 1390, "pih dullness pie", "", "niacinamide", "both",
  "סרום לכתמים אחרי פצעונים ולגוון לא אחיד.", "2–3 טיפות, בוקר וערב.", 0xEFDDBC)
P("numbuzin-no5-serum", "Numbuzin", "No.5 Vitamin-Concentrated Serum", 109, S, "dropper", "גלוטתיון, ויטמינים וטרנקסמית", "50 מ״ל", 5, 1120, "melasma pih solar_lentigines dullness", "", "tranexamic niacinamide", "both",
  "סרום להבהרה עם חומצה טרנקסמית, טוב לכתמים עקשניים.", "2–3 טיפות, בוקר וערב.", 0xEAD3C4)
P("cosrx-niacinamide-15", "COSRX", "The Niacinamide 15 Serum", 95, S, "dropper", "ניאצינאמיד 15%", "20 מ״ל", 4, 830, "enlarged_pores oiliness pih acne_inflammatory", "oily combo", "niacinamide strong", "both",
  "ריכוז גבוה של ניאצינאמיד לשומניות ולנקבוביות. לא לעור רגיש מאוד.", "2 טיפות בערב, אחר כך גם בבוקר.")
P("cosrx-vitc-23", "COSRX", "The Vitamin C 23 Serum", 115, S, "dropper", "ויטמין C טהור 23%", "20 מ״ל", 4, 640, "solar_lentigines pih dullness", "normal oily combo", "vitc strong", "am",
  "ויטמין C בריכוז גבוה לכתמי שמש. מתאים למי שכבר רגילה לחומרים פעילים.", "טיפה–שתיים בבוקר, כל יומיים בהתחלה.", 0xE6C48A)
P("manyo-bifida-ampoule", "Ma:nyo", "Bifida Biome Complex Ampoule", 129, S, "dropper", "פרוביוטיקה (ביפידה)", "50 מ״ל", 5, 870, "compromised_barrier fine_lines dehydration", "", "gentle", "both",
  "מחזק את מחסום העור ומשפר גמישות.", "3 טיפות אחרי הטונר.")

X = "טיפול ממוקד"
P("cosrx-bha-blackhead", "COSRX", "BHA Blackhead Power Liquid", 95, X, "pump", "BHA 4% (בטאין סליצילט)", "100 מ״ל", 4, 3480, "acne_comedonal_open enlarged_pores acne_comedonal_closed oiliness", "oily combo", "bha strong", "pm",
  "מנקה נקודות שחורות מתוך הנקבובית. החומר הכי יעיל לאף ולסנטר.", "על פד או בידיים, בערב, 2–3 פעמים בשבוע. לא באותו ערב עם רטינול.")
P("cosrx-aha-7", "COSRX", "AHA 7 Whitehead Power Liquid", 85, X, "pump", "חומצה גליקולית 7%", "100 מ״ל", 4, 1210, "acne_comedonal_closed rough_texture dullness pih", "normal combo oily dry", "aha strong", "pm",
  "פילינג שמחליק בליטות קטנות ומשפר זוהר.", "בערב, פעמיים בשבוע. לא באותו ערב עם רטינול או BHA.")
P("cosrx-pimple-patch", "COSRX", "Acne Pimple Master Patch", 29, X, "mask", "הידרוקולואיד", "24 מדבקות", 5, 6120, "acne_inflammatory acne_hormonal", "", "gentle patch", "pm",
  "מדבקה שסופגת את הפצעון ומונעת נגיעה. בלי חומרים פעילים.", "על עור נקי ויבש, ללילה שלם.", 0xE9E4DA)
P("cosrx-retinol-01", "COSRX", "The Retinol 0.1 Cream", 95, X, "tube", "רטינול 0.1%", "20 מ״ל", 4, 990, "fine_lines rough_texture acne_comedonal_closed wrinkles", "normal combo oily", "retinoid strong", "pm",
  "רטינול עדין להתחלה: מרקם, קמטוטים ובליטות קטנות.", "כמות של אפונה בערב, פעמיים בשבוע, ומעלים בהדרגה.")
P("isntree-aha-8", "Isntree", "Clear Skin 8% AHA Essence", 85, X, "pump", "חומצה גליקולית 8%", "100 מ״ל", 4, 520, "rough_texture dullness acne_comedonal_closed", "normal combo oily", "aha strong", "pm",
  "פילינג נוזלי שמחליק מרקם ומבהיר.", "בערב, פעמיים בשבוע.")
P("somebymi-spot-solution", "Some By Mi", "AHA BHA PHA 30 Days Miracle Clear Spot", 69, X, "tube", "עץ התה ושלוש חומצות", "30 מ״ל", 4, 460, "acne_inflammatory acne_hormonal", "oily combo", "aha bha tea_tree", "pm",
  "טיפול נקודתי שמייבש פצעון מודלק.", "נקודה קטנה רק על הפצעון, בערב.")

K = "קרם"
P("roundlab-birch-cream", "Round Lab", "Birch Juice Moisturizing Cream", 99, K, "jar", "מיץ ליבנה וחומצה היאלורונית", "80 מ״ל", 5, 1580, "dehydration dryness", "", "gentle", "both",
  "קרם לחות מאוזן שמתאים כמעט לכל עור.", "שכבה דקה, כולל צוואר.")
P("cosrx-snail-92", "COSRX", "Advanced Snail 92 All in One Cream", 89, K, "jar", "92% ריר שבלולים", "100 גר׳", 5, 4180, "compromised_barrier dehydration pih", "", "gentle", "both",
  "קרם ג׳לי שמרגיע ומתקן, נוח גם לעור מעורב.", "שכבה דקה בסוף השגרה.")
P("etude-soonjung-cream", "Etude", "SoonJung 2x Barrier Intensive Cream", 79, K, "tube", "פנתנול ומדקסוסיד", "60 מ״ל", 5, 2150, "compromised_barrier redness dryness", "sens dry normal combo", "gentle", "both",
  "קרם מחסום בלי בישום, לעור שצורב או מאדים בקלות.", "שכבה דקה, בוקר וערב.")
P("boj-dynasty-cream", "Beauty of Joseon", "Dynasty Cream", 99, K, "jar", "מי אורז ושמן סויה", "50 מ״ל", 5, 2620, "dryness fine_lines dullness", "dry normal", "rich", "both",
  "קרם עשיר ומזין שמשאיר את העור רך וזוהר.", "שכבה דקה, ובערב שכבה נדיבה יותר.")
P("skin1004-centella-cream", "Skin1004", "Madagascar Centella Soothing Cream", 89, K, "jar", "סנטלה וסרמידים", "75 מ״ל", 5, 1340, "redness compromised_barrier acne_inflammatory", "", "gentle", "both",
  "קרם מרגיע שמחזק את מחסום העור ומוריד אדמומיות.", "שכבה דקה, כולל צוואר.")
P("isntree-aqua-gel", "Isntree", "Hyaluronic Acid Aqua Gel Cream", 89, K, "jar", "חומצה היאלורונית", "100 מ״ל", 5, 1720, "dehydration oiliness", "oily combo normal", "light gel", "both",
  "ג׳ל־קרם קליל במיוחד, לא משמין, מושלם לקיץ הישראלי.", "שכבה דקה.")
P("torriden-divein-cream", "Torriden", "Dive-in Low Molecular Hyaluronic Acid Soothing Cream", 95, K, "jar", "חומצה היאלורונית ופנתנול", "100 מ״ל", 5, 1260, "dehydration redness", "", "gentle light", "both",
  "קרם קליל שמרווה ומרגיע בלי כבדות.", "שכבה דקה, בוקר וערב.")
P("illiyoon-ceramide-ato", "Illiyoon", "Ceramide Ato Concentrate Cream", 89, K, "jar", "סרמידים", "200 מ״ל", 5, 1840, "dryness compromised_barrier", "dry sens normal", "gentle rich", "both",
  "קרם סרמידים עשיר ובלי בישום לעור יבש מאוד ולנטייה לאקזמה.", "שכבה נדיבה על עור לח.")
P("aestura-atobarrier-365", "Aestura", "Atobarrier 365 Cream", 119, K, "tube", "סרמידים", "80 מ״ל", 5, 1520, "compromised_barrier dryness redness", "dry sens normal combo", "gentle", "both",
  "קרם מחסום מבוסס סרמידים שמחזיר לעור שקט ולחות לאורך זמן.", "שכבה דקה, בוקר וערב.")
P("drjart-ceramidin", "Dr.Jart+", "Ceramidin Skin Barrier Moisturizing Cream", 189, K, "jar", "5 סוגי סרמידים", "50 מ״ל", 4, 690, "dryness compromised_barrier", "dry normal sens", "rich", "both",
  "קרם עשיר לחורף ולעור יבש מאוד.", "שכבה נדיבה בערב, דקה בבוקר.")
P("laneige-water-bank-cream", "Laneige", "Water Bank Blue Hyaluronic Cream", 179, K, "jar", "חומצה היאלורונית", "50 מ״ל", 4, 830, "dehydration dryness", "normal dry combo", "fragrance", "both",
  "קרם לחות עשיר במים שמשאיר זוהר.", "שכבה דקה.")
P("belif-aqua-bomb", "belif", "The True Cream Aqua Bomb", 169, K, "jar", "עשבי מרפא וחומצה היאלורונית", "50 מ״ל", 4, 1460, "dehydration oiliness", "oily combo normal", "light gel fragrance", "both",
  "ג׳ל־קרם מרענן שנספג מיד, לעור שמן וצמא.", "שכבה דקה.")
P("sulwhasoo-ginseng-cream", "Sulwhasoo", "Concentrated Ginseng Rejuvenating Cream", 620, K, "jar", "ג׳ינסנג", "50 מ״ל", 5, 410, "laxity wrinkles fine_lines dryness", "dry normal", "rich fragrance peptide", "both",
  "קרם יוקרה עשיר לגמישות ולמוצקות.", "כמות קטנה, לעסות כלפי מעלה.")
P("anua-heartleaf-cream", "Anua", "Heartleaf 70 Intense Calming Cream", 99, K, "tube", "70% הארטליף", "50 מ״ל", 4, 540, "redness acne_inflammatory compromised_barrier", "", "gentle", "both",
  "קרם מרגיע לעור עם אדמומיות ופצעונים.", "שכבה דקה.")
P("innisfree-greentea-cream", "Innisfree", "Green Tea Seed Hyaluronic Cream", 109, K, "jar", "זרעי תה ירוק", "50 מ״ל", 4, 760, "dehydration dryness", "normal dry combo", "fragrance", "both",
  "קרם לחות עם תה ירוק, מתאים לעור רגיל עד יבש.", "שכבה דקה.")

Y = "עיניים"
P("boj-revive-eye", "Beauty of Joseon", "Revive Eye Serum: Ginseng + Retinal", 79, Y, "tube", "רטינל וג׳ינסנג", "30 מ״ל", 5, 1630, "fine_lines dark_circles wrinkles", "normal dry combo", "retinoid", "pm",
  "רטינל עדין לקמטוטים סביב העיניים.", "כמות של אורז לכל עין, לטפוח בקמיצה, בערב.")
P("isntree-tw-real-eye", "Isntree", "TW-Real Eye Cream", 99, Y, "tube", "חומצה היאלורונית ופפטידים", "30 מ״ל", 4, 540, "fine_lines puffiness dark_circles", "", "gentle peptide", "both",
  "קרם עיניים עדין שמרכך קמטוטים ומרענן.", "נקודה קטנה, לטפוח בקמיצה.")
P("cosrx-snail-eye", "COSRX", "Advanced Snail Peptide Eye Cream", 89, Y, "tube", "ריר שבלולים ופפטידים", "25 מ״ל", 4, 610, "fine_lines dark_circles", "", "gentle peptide", "both",
  "קרם עיניים מזין עם פפטידים.", "כמות קטנה בקמיצה, בוקר וערב.")
P("ahc-real-eye", "AHC", "Youth Lasting Real Eye Cream for Face", 149, Y, "tube", "קולגן ופפטידים", "30 מ״ל", 4, 880, "fine_lines wrinkles laxity dark_circles", "normal dry", "fragrance peptide", "both",
  "קרם עיניים עשיר שאפשר למרוח גם על כל הפנים.", "כמות קטנה סביב העיניים.")

H = "הגנה"
P("boj-relief-sun", "Beauty of Joseon", "Relief Sun: Rice + Probiotics SPF50+ PA++++", 75, H, "tube", "SPF50+ PA++++", "50 מ״ל", 5, 7830, "solar_lentigines melasma pih", "", "gentle light", "am",
  "קרם ההגנה הקוריאני הכי אהוב: קליל, לא משאיר לבן ולא שומני.", "2 אצבעות, תמיד אחרון. לחדש כל שעתיים בשמש.", 0xF0E6CF)
P("roundlab-birch-sun", "Round Lab", "Birch Juice Moisturizing Sun Cream SPF45", 79, H, "tube", "SPF45 PA++++", "50 מ״ל", 5, 1940, "dryness dehydration solar_lentigines", "dry normal sens", "gentle", "am",
  "הגנה עם לחות, טובה לעור יבש ולחורף.", "2 אצבעות, אחרון בשגרה.")
P("skin1004-sun-serum", "Skin1004", "Hyalu-Cica Water-fit Sun Serum SPF50+", 79, H, "tube", "SPF50+ PA++++", "50 מ״ל", 5, 3260, "oiliness solar_lentigines redness", "oily combo normal", "light", "am",
  "סרום הגנה מימי, הכי קליל שיש. מצוין לעור שמן ולמזג אוויר לח.", "2 אצבעות, לחדש כל שעתיים.")
P("isntree-watery-sun-gel", "Isntree", "Hyaluronic Acid Watery Sun Gel SPF50+", 79, H, "tube", "SPF50+ PA++++", "50 מ״ל", 4, 2120, "oiliness dehydration", "oily combo normal", "light alcohol", "am",
  "ג׳ל הגנה שקוף ומרענן, מרגיש כמו קרם לחות קליל.", "2 אצבעות, אחרון בשגרה.")
P("anua-heartleaf-sun", "Anua", "Heartleaf Silky Moisture Sun Cream SPF50+", 85, H, "tube", "SPF50+ PA++++", "50 מ״ל", 4, 690, "redness dehydration", "", "gentle", "am",
  "הגנה מרגיעה עם הארטליף, לעור רגיש ומאדים.", "2 אצבעות, לחדש בשמש.")
P("torriden-divein-sun", "Torriden", "Dive-in Watery Moisture Sun Cream SPF50+", 85, H, "tube", "SPF50+ PA++++", "60 מ״ל", 4, 870, "dehydration", "", "gentle light", "am",
  "הגנה לחה וקלה, לא משאירה לבן.", "2 אצבעות.")
P("drg-green-mild-sun", "Dr.G", "Green Mild Up Sun+ SPF50+", 89, H, "tube", "מסנן מינרלי SPF50+", "50 מ״ל", 4, 1180, "redness compromised_barrier rosacea", "sens dry normal", "gentle mineral", "am",
  "הגנה מינרלית בלבד, הבחירה הבטוחה לעור רגיש מאוד, לבני נוער ולהריון.", "2 אצבעות, לפזר היטב.")
P("purito-daily-sun", "Purito", "Daily Go-To Sunscreen SPF50+", 79, H, "tube", "SPF50+ PA++++", "60 מ״ל", 4, 760, "solar_lentigines", "", "gentle", "am",
  "הגנה יומיומית בלי בישום, מתאימה לכל עור.", "2 אצבעות, אחרון בשגרה.")

M = "מסכות"
P("laneige-water-sleeping", "Laneige", "Water Sleeping Mask", 139, M, "jar", "מי מעיינות וחומצה היאלורונית", "70 מ״ל", 5, 2930, "dehydration dullness", "", "sleeping fragrance", "pm",
  "מסכת לילה שמעירה את העור רווי וזוהר.", "שכבה דקה כשלב אחרון, 2–3 לילות בשבוע.", 0xD6E0EE)
P("laneige-lip-sleeping", "Laneige", "Lip Sleeping Mask", 85, M, "jar", "פירות יער וויטמין C", "20 גר׳", 5, 9120, "dryness", "", "sleeping fragrance", "pm",
  "מסכת לילה לשפתיים יבשות.", "שכבה נדיבה על השפתיים לפני השינה.", 0xF0D3DA)
P("somebymi-yuja-sleeping", "Some By Mi", "Yuja Niacin Brightening Sleeping Mask", 99, M, "jar", "יוזו וניאצינאמיד", "60 גר׳", 4, 870, "dullness pih", "", "sleeping niacinamide fragrance", "pm",
  "מסכת לילה מבהירה לעור עייף.", "שכבה דקה בסוף השגרה, 2 לילות בשבוע.", 0xF2E3B9)
P("innisfree-volcanic-clay", "Innisfree", "Super Volcanic Pore Clay Mask", 79, M, "jar", "אפר געשי ו־AHA", "100 מ״ל", 4, 1420, "enlarged_pores oiliness acne_comedonal_open", "oily combo", "aha", "pm",
  "מסכת חימר שסופגת שומן ומנקה נקבוביות.", "שכבה על אזור T, 10 דקות, פעם בשבוע.", 0xCFCFCC)
P("mediheal-teatree-mask", "Mediheal", "Tea Tree Care Solution Essential Mask ×10", 69, M, "mask", "עץ התה", "10 מסכות", 4, 1730, "acne_inflammatory oiliness redness", "oily combo", "sheet tea_tree", "pm",
  "מסכות בד מרגיעות לעור עם פצעונים.", "15–20 דקות, פעמיים בשבוע.")
P("abib-heartleaf-sheet", "Abib", "Gummy Sheet Mask Heartleaf Sticker", 15, M, "mask", "הארטליף", "יחידה", 5, 860, "redness compromised_barrier", "", "sheet gentle", "pm",
  "מסכת בד מרגיעה במיוחד, לימים שהעור מגורה.", "20 דקות, לא לשטוף.")
P("torriden-divein-mask", "Torriden", "Dive-in Low Molecular Hyaluronic Acid Mask", 12, M, "mask", "חומצה היאלורונית", "יחידה", 5, 1190, "dehydration dryness", "", "sheet gentle", "pm",
  "מסכת בד של לחות עמוקה, פעמיים בשבוע.", "15 דקות, לא לשטוף.")
P("imfrom-mugwort-mask", "I'm From", "Mugwort Mask", 119, M, "jar", "לענה", "110 גר׳", 5, 980, "redness acne_inflammatory compromised_barrier", "", "gentle", "pm",
  "מסכת לענה מרגיעה לעור מאדים ומגורה.", "שכבה, 10–15 דקות, לשטוף. פעמיים בשבוע.", 0xD9E1D3)

ids = [r["id"] for r in rows]
assert len(ids) == len(set(ids)), "duplicate id"

def s(x): return '"' + x.replace('\\', '\\\\').replace('"', '\\"') + '"'
def arr(xs): return "[" + ", ".join(s(x) for x in xs) + "]"
out = ["// Generated from a table by scripts/catalog.py. Do not edit by hand.",
       "// Real K-beauty products. Prices are estimated Israeli retail in ILS; descriptions are our own.",
       "import Foundation", "", "extension Catalog {", "    static let all: [Product] = ["]
for r in rows:
    out.append(f'        Product(id: {s(r["id"])}, name: {s(r["name"])}, brand: {s(r["brand"])}, price: {r["price"]}, category: {s(r["cat"])}, '
               f'shape: .{r["shape"]}, tintHex: 0x{r["tint"]:06X}, keyActive: {s(r["active"])}, size: {s(r["size"])}, '
               f'rating: {r["rating"]}, reviews: {r["reviews"]}, why: {s(r["why"])}, howTo: {s(r["how"])}, '
               f'concerns: {arr(r["concerns"])}, skinTypes: {arr(r["skin"])}, tags: {arr(r["tags"])}, time: .{r["time"]}),')
out += ["    ]", "}", ""]
open(sys.argv[1], "w").write("\n".join(out))
from collections import Counter
print(len(rows), Counter(r["cat"] for r in rows))
