import Foundation

/// Zweite Wortliste: Zeichen, Emoji, Wörter. Formen wie "Träumer" oder "running" findet  Suche über den Wortstamm.
extension Pictograms {
    static let more: [(icon: String, emoji: String, words: String)] = [
        // Gefühle
        ("face.dashed", "😢", "sad sadness lonely alone lonesome traurig traurige traurigkeit einsam einsamkeit allein alleine blue sorrow kummer leid enttäuscht vermisst vermisse missing solo triste seul solo sola"),
        ("flame.circle.fill", "😡", "angry anger mad hate hating rage wut wütend sauer hass hasse hassen zorn böse ärger rache revenge"),
        ("exclamationmark.bubble.fill", "😱", "scared afraid fear fears scream screaming shout shouting angst ängste panik schrei schreien schreit furcht miedo peur paura terror horror"),
        ("heart.circle.fill", "🥰", "baby babe darling honey schatz schatzi liebling verliebt crush sweetheart mi-amor habibi liebste liebster lieblings romantik romance romantic"),
        ("heart.text.square.fill", "💝", "valentine liebesbrief affection zärtlich zärtlichkeit gefühl gefühle feeling feelings feel fühle fühl fühlen fühlst spür spüre spüren emotion emotions"),
        ("bolt.heart.fill", "💓", "heartbeat herzschlag puls pulse passion leidenschaft excited aufgeregt verlangen desire"),
        ("figure.arms.open", "🤗", "free freedom frei freiheit libre libertad liberté liberi welcome willkommen "),
        ("hands.and.sparkles.fill", "🙏", "pray prayer praying bless blessed blessing god gott jesus amen lord beten bete gebet segen dankbar thankful dios dieu dio allah faith glaube glauben believe believer glaubst hallelujah"),
        ("hands.clap.fill", "👏", "clap clapping applause applaus klatschen klatscht bravo danke thanks thank merci gracias grazie dank"),
        ("hand.thumbsup.fill", "👍", "good yes okay fine great best nice cool geil super perfekt perfect gut beste bester besten toll stark ja prima klasse alright"),
        ("hand.thumbsdown.fill", "👎", "bad worst wrong schlecht schlechte falsch falsche mies schlimm terrible awful böses"),
        ("xmark.circle.fill", "❌", "no never nein niemals nie nicht nothing nobody none nope nichts niemand kein keine keiner cancel ohne without nada rien niente"),
        ("questionmark.circle.fill", "❓", "why what how question questions ask asking warum wieso weshalb frage fragen fragst frag wer wo wonder wondering maybe vielleicht pourquoi perché"),
        ("exclamationmark.circle.fill", "❗️", "must need needs brauch brauche brauchst brauchen important wichtig warning warnung attention achtung hey"),
        ("checkmark.seal.fill", "✅", "true truth real really right honest wahr wahrheit wirklich echt ehrlich richtig stimmt fact facts promise versprechen versprochen versprich verdad vrai vero loyal treu"),
        ("theatermask.and.paintbrush.fill", "🎭", "lie lies liar lying lüge lügen lügst lügner fakes pretend disguise clown show theater theatre bühne stage"),
        ("eye.slash.fill", "🙈", "hide hiding hidden blind secret secrets invisible verstecken versteckt versteck geheim geheimnis unsichtbar disappear verschwinden verschwindet vanish gone weg shy schüchtern"),
        ("zzz", "🥱", "tired müde langsam slow slowly lazy faul exhausted erschöpft kaputt nap"),
        ("brain", "🤯", "crazy insane verrückt wahnsinn irre loco loca folle pazzo genie genius schlau clever smart dumm dumb stupid stoopid wahnsinnig verstand sense"),
        ("memories", "💭", "remember remembering memory memories erinnern erinnerst erinnerung erinnerungen forget forgot forgotten vergessen vergiss vergesse past vergangenheit früher damals yesterday gestern souvenir recuerdo"),
        ("figure.2.arms.open", "🫂", "hug hugs embrace umarmen umarmung umarm umarmst hold holding halt halte halten hältst hält kuscheln cuddle"),
        ("drop.fill", "💧", "weine weinst weinend heul heule heulen heult sobbing"), ("arrow.down.to.line", "⏬", "deep deeper tief tiefe tiefer"), ("map.fill", "🗺️", "far faraway weit weite weiter fern ferne distance distanz"),
        // Menschen
        ("person.fill", "🧍", "man mann boy girl woman lady guy kerl typ junge jung mädchen frau person mensch somebody someone jemand myself yourself self shawty homme femme hombre mujer ragazza ragazzo girls boys jungs mädels"),
        ("person.3.fill", "👥", "people crowd everybody everyone squad crew gang leute menschen menge masse alle jeder team bande homies partys gente tous tutti"),
        ("figure.and.child.holdinghands", "👩‍👧", "mother mama mom mommy mum mutter papa dad daddy father vater eltern parents child children kid kids kind kinder sohn son daughter tochter madre padre mère père"),
        ("person.2.circle.fill", "🤝", "brother brothers bro bros bruder brüder digga homie dawg dawgs sister schwester sisters geschwister hermano frère fratello agree deal"),
        ("figure.2.arms.open", "👫", "us both beide beiden couple paar pair zwei two gemeinsam unser unsere unsre side"),
        ("figure.stand.line.dotted.figure.stand", "💔", "goodbyes leave leaving left lost lose losing verlassen verlässt verlier verlieren verliere verloren trennung trennen separate apart getrennt "),
        ("stethoscope", "🩺", "doktor doctors sick krank ill medicine medizin nurse heilen gesund health healthy fieber fever"),
        ("person.badge.shield.checkmark.fill", "👮", "police cops cop polizei bullen fbi sheriff officer jail prison gefängnis knast arrest"),
        ("figure.child", "👶", "born birth geboren geburt newborn kindheit childhood klein kleine kleiner little small tiny"),
        ("star.circle.fill", "🤩", "famous fame star berühmt ruhm superstar celebrity hollywood popstar rockstar legend legends legende legenden"),
        ("person.crop.circle.badge.questionmark", "👤", "stranger strangers fremd fremder fremde unknown unbekannt name namen names"),
        ("figure.mind.and.body", "🧘", "breathe breath breathing atmen atme atem atmest calm peace peaceful ruhe ruhig frieden silence silent stille quiet leise relax entspannt chill chillen paz paix pace"),
        ("face.smiling", "😂", "laugh laughing laughter lacht lache lachst funny lustig joke witz fun spass spaß joy freude freu cheerful"),
        ("eyebrow", "😏", "sexy pretty beautiful cute schön schöne schönheit schöner hübsch gorgeous beauty bella bello belle beau hermosa attraktiv lovely"),
        ("hand.point.right.fill", "👉", "here there show zeig zeigen zeigst zeigt hier dort da this dieser diese point"),
        ("hand.draw.fill", "🫳", "touch touching feelin berühren berühr berührung haut skin anfassen fass"),
        ("hand.tap.fill", "👆", "press click drück knopf button taste tippen push"),
        ("hand.raised.fingers.spread.fill", "🖐️", "finger fingers fingern"),
        ("figure.cooldown", "💪", "body körper bodies back rücken beine legs bein arm arme arms shoulder schulter cuerpo corps corpo"),
        ("mustache.fill", "🧔", "beard bart mustache"), ("comb.fill", "💇", "hair haar haare cheveux pelo capelli"),
        ("nose.fill", "👃", "nose smell nase riechen riecht duft parfum perfume geruch"), ("brain.head.profile", "🤔", "head face gesicht cara visage viso mindset idea ideen imagine imagination vorstellen fantasie fantasy know knows wissen weiß weiss weisst weißt kenn kennen kennst kennt understand versteh verstehen verstehst"),
        // Bewegung
        ("figure.dance", "💃", "party-time moves groove grooving move moving beweg bewegen bewegt bewegung bounce shake twist swing club clubs rave raver tanzfläche dancefloor"),
        ("figure.stand", "🧍‍♂️", "stand standing stay stays staying steh stehen stehst steht bleib bleiben bleibt bleibst stehe"),
        ("figure.jumprope", "🤸", "jump jumping hop springen spring springt sprung hüpfen"),
        ("figure.climbing", "🧗", "climb climbing klettern steigen steigt steig rise rising up aufstieg"),
        ("figure.fall.circle.fill", "🫨", "crash crashing crashes crashed stolpern trip trippin trippin' collapse abstürzen absturz sinken sink down unten"),
        ("figure.boxing", "🥊", "fight fighting fighter punch hit hits kampf kämpfen kämpf kämpfe kämpfer schlag schlagen schlägt box boxen battle krieg streit guerra guerre"),
        ("figure.pool.swim", "🏊", "swimming pool schwimm schwimmt dive diving tauchen tauch"), ("figure.surfing", "🏄", "surf surfing surfen"),
        ("figure.skateboarding", "🛹", "skate skateboard skaten"), ("figure.skiing.downhill", "⛷️", "ski skiing skifahren piste"),
        ("figure.outdoor.cycle", "🚴", "cycling radfahren radeln"), ("figure.martial.arts", "🥋", "karate ninja kungfu kick kicks"),
        ("figure.wave", "👋", "wink winken winkt servus hola salut hallöchen salam"), ("figure.seated.side", "🪑", "sit sitting sitz sitze sitzen sitzt sitzst chair stuhl sofa couch sessel"),
        ("arrow.right.circle.fill", "➡️", "go goes going geh gehe gehen geht gehst los weiter further forward vorwärts ahead go-go next nächste nächster"),
        ("arrow.uturn.backward.circle.fill", "↩️", "return returning again wieder zurück comeback zurückkommen nochmal repeat"), 
        ("arrow.down.forward.and.arrow.up.backward", "🧲", "close closer near nah näher nähe come komm komme kommen kommst kommt kommet coming ven viens vieni"),
        ("arrow.triangle.turn.up.right.diamond.fill", "🔀", "turn turning turns direction drehen dreh dreht richtung links rechts abbiegen wrong-way"),
        ("arrow.triangle.2.circlepath", "🔄", "change changes changing changed ändern ändert veränderung verändert circle circles kreis kreise round runde runden spin spinning loop"),
        ("arrow.up.circle.fill", "⬆️", "above over oben top hoch hohe high highs aufwärts lift heben hebt raise"), 
        ("infinity", "♾️", "eternal eternity endless unendlich endlos always immer ewigkeit für-immer siempre toujours sempre"),
        ("flag.checkered", "🏁", "finish end final start begin beginning anfang beginn beginnt schluss ziellinie last letzte letzter letzten first erste erster fin fine-line"),
        // Natur und Wetter
        ("cloud.fog.fill", "🌫️", "fog mist nebel haze dunst grey gray grau"), ("cloud.sun.fill", "⛅️", "day-light daylight weather wetter spring frühling frühjahr"),
        ("cloud.snow.fill", "🌨️", "snowing schneit blizzard schneesturm snowman"), ("thermometer.sun.fill", "🥵", "heat warm warmth wärme hitze heiße sweat schwitzen schweiß burnin"),
        ("thermometer.snowflake", "🥶", "chilly kühl kalte kalter freezing friert frieren eiskalt frio froid freddo"),
        ("moonphase.full.moon", "🌕", "fullmoon vollmond"), ("moonphase.new.moon", "🌑", "dark darkness dunkel dunkelheit dunkle finster schatten shadow shadows black schwarz schwarze oscuridad noir nero"),
        ("sun.horizon.fill", "🌇", "horizon horizont dawn dusk dämmerung sunrise-sky golden-hour tagesanbruch abendlicht abendrot"), ("sun.haze.fill", "🌤️", "afternoon nachmittag noon mittag mittags"),
        ("star.leadinghalf.filled", "🌠", "comet komet shooting-star sternschnuppe galaxy galaxie universe universum space weltall cosmos kosmos all orbit planet planeten planets"),
        ("moon.stars.circle.fill", "🌌", "sterne-himmel starlight sternenhimmel milky"), ("laurel.leading", "🌿", "grass gras wiese field fields feld felder garden garten plant pflanze pflanzen green grün"),
        ("sun.dust.fill", "🏜️", "dust sand desert wüste staub dirt erde-boden"), ("drop.triangle.fill", "🌀", "flood flut überschwemmen drown drowning ertrinken ertrinke "),
        ("bubbles.and.sparkles.fill", "🫧", "bubble bubbles blase blasen seifenblasen foam schaum bath baden"), ("ladybug.fill", "🐞", "bug bugs käfer insect insekt bee biene bees bienen"), ("ant.fill", "🐜", "ant ants ameise ameisen"),
        ("hare.fill", "🐇", "rabbit bunny bunnies hase hare quick rapid flink beeil hurry"), ("tortoise.fill", "🐢", "turtle schildkröte langsamer"), ("teddybear.fill", "🧸", "bear bär teddy toy toys spielzeug puppe doll"),
        ("bird.circle.fill", "🦅", "wings wing flügel eagle adler angel angels engel feather feder angelo ange"), ("tree.circle.fill", "🌲", "woods wood holz jungle dschungel tannenbaum park branch ast"),
        ("mountain.2.circle.fill", "🏔️", "peak gipfel summit alps alpen rock rocks fels felsen stein steine stone stones bergen"), ("water.waves.and.arrow.down", "🏝️", "island insel coast küste shore ufer ocean-floor beach-house"),
        ("fossil.shell.fill", "🐚", "shell muschel"), ("carrot.fill", "🥕", "carrot vegetables gemüse"), ("basket.fill", "🍎", "apple apfel fruit frucht früchte cherry kirsche strawberry erdbeere lemon zitrone"),
        // Stadt, Wege, Häuser
        ("building.columns.fill", "🏛️", "bank museum law gesetz gericht court palace palast castle burg politik politics"), ("building.fill", "🏢", "building gebäude tower turm skyscraper hochhaus office büro hotel penthouse etage floor stock"),
        ("storefront.fill", "🏪", "store shop laden kiosk späti market markt supermarkt"), ("house.lodge.fill", "🏚️", "cabin hütte villa apartment wohnung room rooms zimmer wohnzimmer küche kitchen dach roof wand wände wall walls"),
        ("signpost.right.fill", "🪧", "sign signs schild path weg-weiser lead führt führen follow folge folgen folgst"), ("road.lanes", "🛣️", "highway autobahn freeway lane speedway asphalt spur"),
        ("bus.fill", "🚌", "bus busse taxi uber"), ("tram.fill.tunnel", "🚇", "subway metro underground tunnel u-bahnstation station bahnhof"), ("ferry.fill", "🚢", "ferry fähre anchor anker sailor captain kapitän hafen harbor harbour"),
        ("motorcycle.fill", "🏍️", "motorcycle motorbike harley motorrad roller vespa"), ("steeringwheel", "🛞", "wheel wheels lenkrad reifen tires bmw mercedes audi lambo lamborghini ferrari tesla rover maybach bugatti rari vroom motor engine rolls bentley"),
        ("headlight.high.beam.fill", "🔦", "headlights scheinwerfer flashlight taschenlampe beam strahl strahlen strahlt laser"), ("parkingsign", "🅿️", "parkin parking parken parkplatz"),
        ("suitcase.fill", "🧳", "travel traveling trip-away koffer reisen verreisen suitcase tour vacation vacay luggage abroad"), ("airplane.departure", "🛫", "takeoff abheben abflug landed landung landing flights flughafen airport jet jets pilot"),
        ("location.fill", "🧭", "where wohin woher find finding found finden gefunden finde search searching suche suchen suchst lost-way compass kompass location berlin hamburg paris london york zürich wien münchen miami la tokyo"),
        ("mappin.circle.fill", "📍", "hood ghetto viertel kiez corner ecke spot dorf village land country heimat town-square"), ("ml.zaun", "🚧", "fence zaun border grenze grenzen barrier"),
        ("lamp.floor.fill", "🛋️", "lamp-light laterne lantern chandelier"), ("sofa.fill", "🛋", "living couch-potato gemütlich cozy"), ("shower.fill", "🚿", "shower dusche duschen wash waschen clean sauber"),
        ("figure.stairs", "🪜", "steps step schritt schritte ladder leiter stufe stufen"), ("door.right.hand.closed", "🚪", "shut zu-machen geschlossen closed knock klopf klopfen klopft open öffnen öffne offen "),
        // Dinge
        ("iphone", "📱", "phone-screen handy cellphone iphone screen bildschirm facetime app tiktok insta instagram snapchat social media online internet"), ("message.badge.fill", "📲", "texts texting dm dms sms whatsapp tell telling told say says saying said sag sage sagen sagst sagt gesagt speak speaking sprechen sprich spricht words word wort worte wörter"),
        ("bubble.left.and.bubble.right.fill", "🗣️", "conversation gespräch redet redest rede erzähl erzählen erzählt chat gossip gerücht answer antwort antworten"), ("laptopcomputer", "💻", "computer laptop hacker code program programm digital matrix robot roboter cyber"),
        ("camera.viewfinder", "📸", "pic pics selfie flash fotos bilder snapshot portrait image"), ("video.fill", "📹", "video videos reels youtube clip record filming netflix"), ("radio.fill", "📻", "radio station-fm antenna"),
        ("opticaldisc.fill", "💿", "record-player vinyl album platte cd charts track tracks single dj"), ("pianokeys", "🎹", "piano klavier keys-black keyboard symphony symphonie"), ("metronome.fill", "🥁", "beat beats rhythm takt drum drums trommel trommeln tempo ritmo rhythmus"),
        ("music.quarternote.3", "🎶", "melodies harmony harmonie chorus refrain tune tunes notes note jazz rap rapper hiphop rock'n'roll rocknroll techno pop"), ("tuningfork", "🎻", "violin geige strings saite saiten orchestra orchester"),
        ("lightbulb.led.fill", "🔆", "neon hell helle bright-lights bulb licht-an flash-light flacker flackern flicker"), ("ml.kerze", "🕯️", "candle candles kerze kerzen"), ("flame", "🚬", "lighter cigarette cigarettes zigarette zigaretten kippe kippen feuerzeug ash asche matches streichholz weed joint blunt"),
        ("party.popper.fill", "🎊", "feuerwerk confetti konfetti silvester celebration jubel jubeln hooray surprise überraschung carnival karneval"), ("balloon.fill", "🎈", "balloon balloons ballon luftballon luftballons"), ("ml.tanne", "🎄", "christmas weihnachten xmas santa"),
        ("mug.fill", "🍺", "beer bier biere pub kneipe cheers prost oktoberfest"), ("ml.flasche", "🍾", "champagne bottle bottles flasche flaschen vodka wodka schnaps whiskey whisky gin tequila rum liquor alkohol alcohol drunk besoffen betrunken bar shots shot"),
        ("takeoutbag.and.cup.and.straw.fill", "🍔", "burger pizza fries hungry hunger kebab döner snack mcdonald's sandwich"), ("frying.pan.fill", "🍳", "cook cooking kochen kocht pan chef breakfast frühstück recipe"), ("popcorn.fill", "🍿", "popcorn"), ("waterbottle.fill", "🥤", "thirst thirsty durst durstig cola sprite soda lean"),
        ("crown", "🏰", "throne thron reign kingdom königreich prince prinz princess prinzessin royal royalty"), ("medal.fill", "🥇", "medal gold-medal proud stolz pride ehre honor honour number-one best-of"), ("rosette", "🎖️", "award preis prize belohnung reward"),
        ("creditcard.and.123", "🏦", "pay paying paid zahlen bezahlen bezahlt price prices cost costs kosten kostet spend spending spent buy buying bought kaufen kauf kauft gekauft sold sell selling verkaufen"), ("dollarsign.circle.fill", "🤑", "million millions millionen millionär millionaire billion wealthy bank-account paper-chase racks euro euros cents wealth reichtum konto profit"),
        ("cart.fill", "🛒", "cart einkaufen mall designer gucci prada louis vuitton chanel dior balenciaga versace nike"), ("handbag.fill", "👛", "purse handtasche backpack rucksack"), ("hanger", "👗", "dress kleid jacket jacke jeans hose pants suit anzug outfit fashion mode style wear wearing tragen trägt trage"), ("hat.widebrim.fill", "👒", " hut cap mütze cowboy"),
        ("sunglasses.fill", "😎", "sunglasses sonnenbrille shades swag drip coolness chillig"), ("watch.analog", "⌚️", "watch-band rolex uhren patek late early spät früh"), ("ring", "💍", "ringe rings marry married wedding hochzeit heiraten bride braut engagement necklace jewelry schmuck"),
        ("gauge.open.with.lines.needle.84percent.exclamation", "🚀", "rocket rockets rakete raketen launch spaceship raumschiff nasa accelerate vollgas gaspedal boost"), ("atom", "⚛️", "chemistry chemie science wissenschaft atom atomic physics molecule dopamin dopamine"), ("testtube.2", "🧪", "poison toxic gift-stoff giftig potion elixir experiment"),
        ("syringe.fill", "💉", "needle nadel injection addicted addiction addict süchtig sucht dosis dose"), ("scale.3d", "⚖️", "balance justice gerechtigkeit fair weight gewicht schwer heavy leicht light-weight"), ("hammer.fill", "🔨", "hammer build building-up bauen baut built gebaut construct break-down smash"), ("wrench.and.screwdriver.fill", "🔧", "fix fixing repair reparieren tool tools machine maschine werkzeug"),
        ("bandage", "🤕", "scar scars narbe narben bleed bleeding blood blut bluten blutet injury verletzt verletzen verletzung kill killing killed"), ("burst.fill", "🔫", "shoot shooting shooter schießen schiessen schuss schüsse gun guns pistole bullet bullets kugel waffe trigger"), ("bolt.shield.fill", "⚔️", "sword schwert knight ritter armor rüstung hero heroes held helden heldin warrior krieger superhero save saved rescue retten rettet rette"), ("trash.fill", "🗑️", "trash garbage müll waste throw wirf werfen wegwerfen"),
        ("puzzlepiece.fill", "🧩", "puzzle piece pieces stück stücke scherben broken-glass teil teile teilen fragments complete fit"), ("lock.open.fill", "🔓", "unlock unlocked escape entkommen flucht flüchten flieh fliehen release loslassen loslass lass lassen lasst letting let"), ("lanyardcard.fill", "🎫", "ticket tickets concert konzert backstage vip v.i.p entry eintritt festival"), ("newspaper.fill", "📰", "news newspaper zeitung headline schlagzeile magazine"),
        ("books.vertical.fill", "📚", "chapter kapitel page pages seite seiten library poem gedicht poet dichter roman novel fairytale märchen tale"), ("signature", "✍️", "sign-name unterschrift unterschreib autograph contract vertrag"), ("paintpalette.fill", "🎨", "art kunst artist künstler painting paint malen malt gemalt color farbe bunt bunte lila purple pink rosa orange"), ("circle.fill", "🔴", "red rot rote rouge rosso rojo"), ("paperplane.fill", "✈", "send sending sent schicken schick schickt senden post pigeon"),
        ("gamecontroller", "🕹️", "arcade playstation nintendo xbox level levels player spieler playboy verlierer loser losers"), ("suit.spade.fill", "🃏", "poker casino joker ace gambling gamble wette wetten bet betting risk risiko lotto"), ("figure.basketball", "⛹️", "court-side dunk hoop baller"), ("figure.soccer", "⚽️", "messi ronaldo striker stürmer stadion stadium fan fans"), ("sportscourt.fill", "🏟️", "match arena champions-league"),
        ("ml.geist", "👻", "ghost ghosts geist geister spirit spirits haunted spuk soul seele seelen soulmate souls alma âme anima"), ("flame.fill", "😈", "devil teufel hell demon demons dämon dämonen satan evil hölle diablo sin sins sünde sünden"), ("cross.case.fill", "⚰️", "dead death dying dies tot tod sterben sterbe stirbt gestorben grave grab sarg coffin funeral rest-in-peace muerte mort morte"), ("leaf.arrow.circlepath", "🌱", "life live lives living leben lebe lebt lebst alive lebendig grow growing wachsen wächst new neu neue neuer neues young youth jugend vida vie vita rebirth"),
        ("clock.badge.exclamationmark.fill", "⏱️", "moment moments second seconds sekunde sekunden augenblick now jetzt soon bald instant sofort already schon-lange"), ("clock.arrow.circlepath", "🕰️", "year years jahr jahre jahren ago history old alt alte alter lange long timeless zeitlos vintage retro future zukunft"), ("calendar.badge.clock", "🗓️", "monday tuesday wednesday thursday friday saturday sunday montag dienstag mittwoch donnerstag freitag samstag sonntag weekend wochenende month monat monate tomorrow morgen-früh january februar märz april may juni juli august september oktober november dezember december"),
        ("alarm.fill", "⏰", "wake waking awake woke wach wache aufwachen aufgewacht alarm wecker ringing"), ("bell.badge.fill", "🛎️", "notify nachricht-von erinnert remind reminder"), ("speaker.slash.fill", "🔇", "mute stumm taub deaf noiseless schweig schweigen"), ("waveform", "〰️", "voice voices stimme stimmen vibration vibrieren vibrate frequency echo echos vibe vibes voz voix voce"), ("wifi", "📶", "signal connect connection verbindung verbunden wifi wlan"),
        ("battery.25percent", "🪫", "empty leer battery akku drained"), ("battery.100percent", "🔋", "full voll recharge charged aufgeladen volle energie-voll"), ("tray.full.fill", "📦", "package paket deliver delivery delivered bring bringen bringt mitbringen"), ("map", "🌐", "international global nation everywhere überall anywhere"), ("mountain.2", "🌋", "volcano vulkan lava eruption explode explodiert explosion bomb bombe boom"), ("dot.radiowaves.left.and.right", "💥", "bang knall knallt knallen blast peng"),
    ]
    /// Ausdrücke aus mehreren Wörtern, sie gelten für das letzte Wort
    static let phrases: [String: String] = {
        let list = """
        heart.slash.fill=broken heart|heart broken|break my heart|broke my heart|breaking my heart|gebrochenes herz|gebrochenem herz|herz gebrochen|herz bricht|brichst mein herz
        heart.circle.fill=fall in love|falling in love|fell in love|in love|bin verliebt|in dich verliebt|love you|liebe dich|lieb dich|te amo|je t'aime|ti amo
        infinity=for life|for ever|für immer|all my life|mein leben lang|bis in alle ewigkeit|till the end|bis zum ende
        moon.fill=all night|all night long|die ganze nacht|ganze nacht|heute nacht|in the dark|im dunkeln
        clock.badge.exclamationmark.fill=right now|out of time|keine zeit|no time|im moment
        figure.fall=fall down|falling down|let me down|am boden|zu boden
        figure.arms.open=let go|let it go|lass los|let me go|come back|komm zurück
        door.right.hand.closed=let me in|lass mich rein|knock knock|walk away|geh weg|hau ab
        brain.head.profile.fill=on my mind|out of my mind|in my head|in meinem kopf|im kopf|lose my mind
        hand.wave.fill=say goodbye|auf wiedersehen|bye bye|mach's gut
        flame.fill=on fire|in flammen|set fire|feuer und flamme
        house.fill=take me home|come home|way home|nach hause|nach haus|zu hause|heimweg
        beach.umbrella.fill=am strand|on the beach|am meer
        cloud.fill=cloud nine|wolke sieben|wolke 7|auf wolken
        star.leadinghalf.filled=outer space|shooting star|shooting stars|to the moon|bis zum mond
        building.2.fill=in the city|in der stadt|big city|durch  stadt|city lights
        road.lanes=on the road|auf der straße|auf der strasse|down the road|unterwegs
        car.fill=in my car|in the car|im auto|im wagen|in my whip
        phone.fill=call me|ruf mich an|ruf an|on the phone|am telefon|pick up
        eye.slash.fill=close your eyes|close my eyes|schließ  augen|schliess  augen|augen zu
        hands.and.sparkles.fill=thank god|gott sei dank|oh my god|oh mein gott
        dollarsign.circle.fill=get rich|get money|viel geld|get paid
        figure.dance=let's dance|lass tanzen|hands up|hände hoch|on the floor
        moon.zzz.fill=can't sleep|kann nicht schlafen|wach auf|good night|gute nacht
        """
        var m: [String: String] = [:]
 for l in list.split(separator: "\n") { let p = l.split(separator: "=", maxSplits: 1); if p.count == 2 { for x in p[1].split(separator: "|") { m[String(x)] = String(p[0]) } } }
        return m
    }()
}
