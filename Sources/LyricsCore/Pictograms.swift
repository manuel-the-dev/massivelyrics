import Foundation

/// Wort → Bild. Namen mit "ml." sind eigene Zeichnungen, der Rest sind Apples SF Symbols.
public enum Pictograms {
    private static let table: [(String, String)] = [
        ("ml.disco", "dance dancing danced dancer disco party tanz tanze tanzen tanzt tanzt"),
        ("ml.butterfly", "butterfly butterflies schmetterling schmetterlinge schmetterlingen"),
        ("star.fill", "star stars stern sterne sternen"),
        ("cloud.rain.fill", "rain raining rainy regen regnet"),
        ("cloud.fill", "cloud clouds wolke wolken"),
        ("cloud.bolt.fill", "thunder storm donner gewitter sturm"),
        ("bolt.fill", "lightning electric electricity power energy blitz strom energie"),
        ("snowflake", "snow ice cold frozen freeze winter schnee eis kalt frost"),
        ("sun.max.fill", "sun sunshine sunlight summer sonne sommer sonnenschein"),
        ("sunrise.fill", "morning sunrise morgen sonnenaufgang"),
        ("moon.fill", "moon night nights midnight tonight mond nacht nächte mitternacht"),
        ("moon.zzz.fill", "sleep sleeping asleep dream dreams dreaming schlaf schlafen schläft traum träume träumen träumst"),
        ("wind", "wind blow breeze"),
        ("flame.fill", "fire burn burning burned flame flames hot feuer brennen brennt flamme heiss heiß"),
        ("drop.fill", "water drip tear tears cry crying wasser träne tränen weinen weint tropfen"),
        ("water.waves", "sea ocean wave waves river swim meer ozean welle wellen fluss see schwimmen"),
        ("building.2.fill", "city town downtown streets street stadt strasse straße strassen straßen block"),
        ("house.fill", "home house haus heim zuhause hause daheim"),
        ("door.left.hand.open", "door doors tür türe türen"),
        ("window.vertical.closed", "window windows fenster"),
        ("bed.double.fill", "bed bett"),
        ("heart.fill", "love loved loving lover heart hearts liebe lieb liebst liebt herz herzen"),
        ("heart.slash.fill", "heartbreak heartbroken broken herzschmerz"),
        ("eyes.inverse", "eyes eye look looking watch watching augen auge blick schau siehst sehen"),
        ("mouth.fill", "kiss lips mouth kissing kuss küssen lippen mund"),
        ("ear.fill", "hear listen listening hör hören höre ohr ohren"),
        ("hand.raised.fill", "hand hands stop hände"),
        ("brain.head.profile.fill", "mind brain think thinking kopf denken denke gedanken"),
        ("figure.run", "run running rennen laufen renn renne"),
        ("figure.walk", "walk walking"),
        ("bird.fill", "bird birds fly flying flies vogel vögel fliegen fliegt fliege flieg"),
        ("airplane", "plane airplane flight flugzeug flug"),
        ("car.fill", "car cars drive driving ride whip auto autos fahren fahr fahre wagen benz porsche"),
        ("bicycle", "bike bicycle velo fahrrad"),
        ("tram.fill", "train bahn zug tram ubahn u-bahn"),
        ("fuelpump.fill", "gas fuel benzin"),
        ("map.fill", "map road way journey karte weg reise"),
        ("globe.europe.africa.fill", "world earth globe welt erde"),
        ("mountain.2.fill", "mountain mountains hill hills berg berge"),
        ("tree.fill", "tree trees forest baum bäume wald"),
        ("leaf.fill", "leaf leaves autumn blatt blätter herbst"),
        ("camera.macro", "flower flowers rose roses blume blumen rosen blüte"),
        ("phone.fill", "phone call calling called telefon anruf ruf rufst anrufen"),
        ("message.fill", "text message talk talking nachricht reden"),
        ("envelope.fill", "letter mail brief"),
        ("music.note", "music song songs sing singing melody musik lied lieder singen singt melodie"),
        ("music.mic", "mic microphone mikrofon"),
        ("speaker.wave.3.fill", "loud sound bass noise laut klang lärm"),
        ("headphones", "headphones kopfhörer"),
        ("guitars.fill", "guitar gitarre"),
        ("camera.fill", "picture photo camera foto bild kamera"),
        ("movieclapper.fill", "movie film scene kino szene"),
        ("tv.fill", "tv television fernseher"),
        ("gamecontroller.fill", "game games play playing spiel spiele spielen"),
        ("dice.fill", "dice luck lucky chance würfel glück"),
        ("crown.fill", "king queen crown könig königin krone"),
        ("trophy.fill", "win winning winner champion gewinnen sieg sieger"),
        ("diamond.fill", "diamond diamonds diamant diamanten ice'd"),
        ("banknote.fill", "money cash bands dollar dollars rich geld reich cash"),
        ("bag.fill", "bag bags shopping tasche taschen"),
        ("creditcard.fill", "card cards karten"),
        ("clock.fill", "time clock hour hours minute minutes zeit uhr stunde stunden minuten"),
        ("calendar", "day days week today tag tage woche heute"),
        ("hourglass", "wait waiting forever warten warte ewig"),
        ("key.fill", "key keys schlüssel"),
        ("lock.fill", "lock locked schloss"),
        ("gift.fill", "gift present birthday geschenk geburtstag"),
        ("wineglass.fill", "wine drink drinks drinking wein trinken trink"),
        ("cup.and.saucer.fill", "coffee tea kaffee tee"),
        ("fork.knife", "eat food dinner essen"),
        ("smoke.fill", "smoke smoking rauch rauchen"),
        ("pills.fill", "pill pills drug drugs pillen drogen"),
        ("cross.fill", "doctor hospital arzt spital krankenhaus"),
        ("shield.fill", "protect safe shield sicher schutz"),
        ("sparkles", "magic shine shining bright glow light lights magie licht lichter leuchten glanz"),
        ("rainbow", "rainbow colors colours regenbogen farben"),
        ("eyeglasses", "glasses brille"),
        ("tshirt.fill", "shirt clothes hemd kleider"),
        ("shoe.fill", "shoe shoes sneakers schuh schuhe"),
        ("cat.fill", "cat cats kitty katze katzen"),
        ("dog.fill", "dog dogs hund hunde"),
        ("fish.fill", "fish fisch fische"),
        ("lizard.fill", "snake lizard schlange"),
        ("pawprint.fill", "wild animal animals beast tier tiere"),
        ("figure.2.and.child.holdinghands", "family familie"),
        ("person.2.fill", "friend friends together freund freunde freundin zusammen"),
        ("face.smiling.fill", "smile smiling happy lächeln lachen glücklich"),
        ("exclamationmark.triangle.fill", "danger warning gefahr"),
        ("arrow.up", "higher höher"),
        ("arrow.down", "runter"),
        ("book.fill", "book story read buch geschichte lesen"),
        ("pencil", "write writing schreiben"),
        ("bell.fill", "bell bells ring glocke glocken"),
        ("beach.umbrella.fill", "beach holiday strand ferien urlaub"),
        // Spanisch, Französisch, Italienisch, Türkisch
        ("ml.disco", "bailar baila bailando danser danse dansons ballare ballo balla dans"),
        ("star.fill", "estrella estrellas étoile étoiles stella stelle yıldız yıldızlar"),
        ("cloud.rain.fill", "lluvia pluie pioggia yağmur"), ("sun.max.fill", "sol soleil sole güneş verano été estate yaz"),
        ("moon.fill", "luna lune noche noches nuit nuits notte notti gece geceler"), ("flame.fill", "fuego feu fuoco ateş"),
        ("heart.fill", "amor amour amore aşk aşkım corazón coeur cœur cuore kalp kalbim amo aimer aime amar"),
        ("water.waves", "mar mer mare deniz playa plage"), ("building.2.fill", "ciudad ville città calle rue strada şehir sokak"),
        ("house.fill", "casa maison ev"), ("eyes.inverse", "ojos ojo yeux occhi gözler gözlerin göz mirar"),
        ("mouth.fill", "beso besos bisou baiser bacio baci öpücük boca bouche bocca"), ("car.fill", "coche carro voiture macchina araba"),
        ("music.note", "música canción musique chanson musica canzone müzik şarkı"), ("banknote.fill", "dinero argent soldi"),
        ("clock.fill", "tiempo temps tempo zaman hora heure ora"), ("globe.europe.africa.fill", "mundo monde mondo dünya"),
        ("camera.macro", "flor flores fleur fleurs fiore fiori çiçek gül"), ("moon.zzz.fill", "dormir sueño sueños rêve rêves rêver sogno sogni rüya uyku"),
        ("crown.fill", "rey reina roi reine regina kral kraliçe"), ("drop.fill", "agua eau acqua lágrimas larmes lacrime gözyaşı"),
        // Weitere Wörter aus Liedtexten
        ("cube.fill", "box boxes cube"), ("fireworks", "party parties feier feiern celebrate feiert"), ("scope", "target aim ziel"),
        ("gauge.with.dots.needle.67percent", "speed fast faster schnell schneller race racing"), 
        ("sailboat.fill", "boat ship sail schiff boot segeln"), ("tent.fill", "camp tent zelt"), ("lightbulb.fill", "idea lamp lampe idee"),
        ("umbrella.fill", "umbrella schirm regenschirm"), ("wand.and.stars", "wish wishes wunsch wünsche spell zauber"), ("theatermasks.fill", "mask fake act drama maske"),
        ("bandage.fill", "hurt pain heal wound wehtun schmerz schmerzen wunde"), ("figure.fall", "fall falling fell fallen falle fällt"),
        ("dumbbell.fill", "strong stronger strength gym stark stärker"), ("basketball.fill", "ball basketball"), ("soccerball", "goal football fussball fußball tor"),
        ("graduationcap.fill", "school class college schule"), ("briefcase.fill", "work working job arbeit arbeiten boss"), ("scissors", "cut cutting schneiden"),
        ("link", "chain chains kette ketten"), ("sparkle", "gold golden silver silber glitter"), ("birthday.cake.fill", "cake sweet sugar honey kuchen süss süß zucker"),
        ("flag.fill", "flag fahne flagge"), ("tornado", "tornado hurricane wirbelsturm"), ("sunset.fill", "evening sunset abend sonnenuntergang"),
        ("mappin.and.ellipse", "place somewhere ort irgendwo"), ("arrow.up.arrow.down.square.fill", "elevator aufzug lift"), ("stairs", "stairs treppe"),
        ("hand.wave.fill", "hello hi goodbye bye hallo tschüss ciao"), ("moon.stars.fill", "sky heaven himmel cielo ciel gökyüzü"),
    ]
    /// Farbige Emojis als Alternative
    private static let emojis: [String: String] = {
        let pairs = "ml.disco 🪩 ml.butterfly 🦋 star.fill ⭐️ cloud.rain.fill 🌧️ cloud.fill ☁️ cloud.bolt.fill ⛈️ bolt.fill ⚡️ snowflake ❄️ sun.max.fill ☀️ sunrise.fill 🌅 moon.fill 🌙 moon.zzz.fill 😴 wind 💨 flame.fill 🔥 drop.fill 💧 water.waves 🌊 building.2.fill 🏙️ house.fill 🏠 door.left.hand.open 🚪 window.vertical.closed 🪟 bed.double.fill 🛏️ heart.fill ❤️ heart.slash.fill 💔 eyes.inverse 👀 mouth.fill 💋 ear.fill 👂 hand.raised.fill ✋ brain.head.profile.fill 🧠 figure.run 🏃 figure.walk 🚶 bird.fill 🕊️ airplane ✈️ car.fill 🚗 bicycle 🚲 tram.fill 🚋 fuelpump.fill ⛽️ map.fill 🗺️ globe.europe.africa.fill 🌍 mountain.2.fill ⛰️ tree.fill 🌳 leaf.fill 🍂 camera.macro 🌹 phone.fill 📞 message.fill 💬 envelope.fill ✉️ music.note 🎵 music.mic 🎤 speaker.wave.3.fill 🔊 headphones 🎧 guitars.fill 🎸 camera.fill 📷 movieclapper.fill 🎬 tv.fill 📺 gamecontroller.fill 🎮 dice.fill 🎲 crown.fill 👑 trophy.fill 🏆 diamond.fill 💎 banknote.fill 💸 bag.fill 👜 creditcard.fill 💳 clock.fill ⏰ calendar 📅 hourglass ⏳ key.fill 🔑 lock.fill 🔒 gift.fill 🎁 wineglass.fill 🍷 cup.and.saucer.fill ☕️ fork.knife 🍽️ smoke.fill 💨 pills.fill 💊 cross.fill 🏥 shield.fill 🛡️ sparkles ✨ rainbow 🌈 eyeglasses 👓 tshirt.fill 👕 shoe.fill 👟 cat.fill 🐈 dog.fill 🐕 fish.fill 🐟 lizard.fill 🐍 pawprint.fill 🐾 person.2.fill 👯 face.smiling.fill 😊 exclamationmark.triangle.fill ⚠️ book.fill 📖 pencil ✏️ bell.fill 🔔 beach.umbrella.fill 🏖️ fireworks 🎉 scope 🎯 sailboat.fill ⛵️ tent.fill ⛺️ lightbulb.fill 💡 umbrella.fill ☂️ wand.and.stars 🪄 theatermasks.fill 🎭 bandage.fill 🩹 dumbbell.fill 💪 basketball.fill 🏀 soccerball ⚽️ graduationcap.fill 🎓 briefcase.fill 💼 scissors ✂️ link ⛓️ sparkle ✨ birthday.cake.fill 🍰 flag.fill 🚩 tornado 🌪️ sunset.fill 🌇 mappin.and.ellipse 📍 hand.thumbsup.fill 👍 hand.wave.fill 👋 moon.stars.fill 🌌".split(separator: " ").map(String.init)
        return Dictionary(uniqueKeysWithValues: stride(from: 0, to: pairs.count - 1, by: 2).map { (pairs[$0], pairs[$0 + 1]) })
    }()
    public static func emoji(for icon: String) -> String? { emojis[icon] ?? moreEmojis[icon] }
    private static let moreEmojis = Dictionary(more.map { ($0.icon, $0.emoji) }, uniquingKeysWith: { a, _ in a })

    private static let map: [String: String] = {
        var m: [String: String] = [:]
        for (icon, words) in table { for w in words.split(separator: " ") where m[String(w)] == nil { m[String(w)] = icon } }
        for x in more { for w in x.words.split(separator: " ") where m[String(w)] == nil { m[String(w)] = x.icon } }
        return m
    }()
    public static var allIcons: [String] { Array(Set(table.map(\.0) + more.map(\.icon) + phrases.values)).sorted() }
    public static var wordCount: Int { map.count + phrases.count }

    /// Gleich geschrieben, andere Bedeutung: deutsch, englisch
    private static let twins: [String: (String?, String?)] = [
        "die": (nil, "cross.case.fill"), "war": (nil, "figure.boxing"), "hat": (nil, "hat.widebrim.fill"), "see": ("water.waves", "eyes.inverse"), "rot": ("circle.fill", nil), "gift": ("testtube.2", "gift.fill"),
        "hell": ("lightbulb.led.fill", "flame.fill"), "fast": (nil, "gauge.with.dots.needle.67percent"), "man": (nil, "person.fill"), "still": ("figure.mind.and.body", nil), "bad": ("shower.fill", "hand.thumbsdown.fill"), "all": (nil, nil), "arm": ("figure.cooldown", "figure.cooldown"),
        "kind": ("figure.and.child.holdinghands", nil), "wand": ("house.lodge.fill", "wand.and.stars"), "tot": ("cross.case.fill", nil), "boot": ("sailboat.fill", "shoe.fill"), "brief": ("envelope.fill", nil), "tag": ("calendar", nil), "ton": ("speaker.wave.3.fill", nil), "art": (nil, "paintpalette.fill"), "last": (nil, nil), "bar": ("ml.flasche", "ml.flasche"), "mode": ("hanger", nil), "wind": ("wind", "wind"), "warm": ("thermometer.sun.fill", "thermometer.sun.fill"),
    ]
    private static let german = Set("ich und der das nicht ist du ein mit es wir den dich mich mein dein wie wenn im zum bin hab was sie von auch noch so".split(separator: " ").map(String.init))
    private static let english = Set("the and you i i'm to my it of is me we your that on with be don't it's for this what she he".split(separator: " ").map(String.init))
    /// Sprache rund um das Wort: Zählt typische kleine Wörter
    private static func isGerman(_ words: [Word], _ k: Int) -> Bool {
        var n = 0; for i in max(0, k - 14)..<min(words.count, k + 15) { let w = plain(words[i].text); if german.contains(w) { n += 1 } else if english.contains(w) { n -= 1 } }
        return n > 0
    }
    static func plain(_ word: String) -> String {
        word.lowercased().replacingOccurrences(of: "’", with: "'").trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
    }
    /// Verneinung, Fragewörter und Füllsel wären als Bild nur Unruhe
    private static let quiet = Set("no not nicht nichts nein nie kein keine keiner nothing never why what how here there hier dort da this diese dieser warum wo wer yes ja go goes going geh gehe geht gehen come komm komme kommt kommst say says said sag sage sagt know knows weiß weiss weißt us both alle jeder jetzt now schon let lass lassen again wieder up down auf top over need brauch brauche must good gut okay hey new neu neue long lange always immer first erste last letzte ohne left right".split(separator: " ").map(String.init))

    /// strict: nur Wörter, die für sich allein ein Bild ergeben
    public static func icon(for word: String, strict: Bool = true) -> String? {
        let w = plain(word)
        if strict && quiet.contains(w) { return nil }
        if let t = twins[w] { return t.0 == t.1 ? t.0 : nil }      // ohne Zusammenhang nicht zu entscheiden
        if let hit = map[w] { return hit }
        if w.hasSuffix("'s") { return map[String(w.dropLast(2))] }
        if w.hasSuffix("in'") || w.hasSuffix("in"), w.count > 4, let hit = map[w.replacingOccurrences(of: "'", with: "") + "g"] { return hit }
        // Wortstamm: Endungen abschneiden, aber nur, wenn genug übrig bleibt
        for end in ["ing", "ern", "est", "ten", "te", "en", "er", "es", "em", "st", "ed", "ly", "s", "e", "n", "t"] where w.hasSuffix(end) && w.count - end.count >= 4 {
            let stem = String(w.dropLast(end.count))
            for x in [stem, stem + "e", stem + "en"] where !(strict && quiet.contains(x)) { if let hit = map[x] { return hit } }
        }
        // Zusammengesetzt: "Sommerregen", "Nachtzug" – das hintere Wort zählt
        if w.count >= 9 { for n in 4...(w.count - 4) { let tail = String(w.suffix(w.count - n)); if tail.count >= 4, map[String(w.prefix(n))] != nil || (w.dropLast(tail.count).last == "s" && map[String(w.prefix(n - 1))] != nil), let hit = map[tail] { return hit } } }
        return nil
    }

    /// Bild für das Wort k in seinem Zusammenhang: Ausdrücke wie "broken heart" gehen vor.
    public static func icon(_ words: [Word], _ k: Int) -> String? {
        var tail = plain(words[k].text), n = k, best: String?
        while n > 0, k - n < 3, words[n - 1].line == words[k].line { n -= 1; tail = plain(words[n].text) + " " + tail; if let hit = phrases[tail] { best = hit } }
        if best == nil, let t = twins[plain(words[k].text)] { return isGerman(words, k) ? t.0 : t.1 }
        return best ?? icon(for: words[k].text)
    }
}
