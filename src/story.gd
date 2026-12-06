class_name Story
extends RefCounted
## "The Locksmith's Notebook": Lucie Lacroix, Tic the clockwork cat, and grandfather Émile's
## notebook (project doc rotor/STORY.md). Told lightly: a chapter card when a wing opens and at its
## Grand Vault, Lucie's one-line reactions on the level screen, Tic as the Hint, and a notebook page
## for every ten levels. English first, French second.

const ART := "res://assets/story/"

## Lucie's five faces and Tic's three (portraits painted with Runway, rotor/STORY.md "Art").
const LUCIE := ["focus", "joy", "wow", "worry", "proud"]
const TIC := ["listen", "happy", "curious"]

const CHAPTERS := {
	"montreal": {"n": 1,
		"title": ["The Empty Shop", "L’atelier vide"],
		"open": [
			["Montréal, winter 1927. Grandpa Émile is gone. His shop is cold, his tools still on the bench.",
			"He left me his notebook, full of dials, and Tic, the clockwork cat he built.",
			"The first page shows a bank vault on Rue Saint-Jacques. Tic’s ears are already twitching."],
			["Montréal, hiver 1927. Grand-papa Émile a disparu. L’atelier est froid, ses outils encore sur l’établi.",
			"Il m’a laissé son carnet, rempli de cadrans, et Tic, le chat mécanique qu’il a construit.",
			"La première page montre une chambre forte, rue Saint-Jacques. Les oreilles de Tic frémissent déjà."]],
		"vault": [
			["The Mount Royal Egg! Grandpa opened this vault before me, then locked it again with his own combination.",
			"Under the egg, the next page of his notebook. And on the floor, a white card: a key and a C.",
			"Someone else is following Grandpa."],
			["L’œuf du mont Royal ! Grand-papa a ouvert cette chambre forte avant moi, puis l’a refermée avec sa propre combinaison.",
			"Sous l’œuf, la page suivante de son carnet. Et par terre, une carte blanche : une clé et un C.",
			"Quelqu’un d’autre suit grand-papa."]]},
	"cairo": {"n": 2,
		"title": ["Sand Remembers", "Le sable se souvient"],
		"open": [
			["Grandpa’s page: “In Cairo the marbles fall like sand. Clear from the top.”",
			"Tic and I took the first ship to Alexandria. The tomb’s gate is still warm from the sun."],
			["La page de grand-papa : « Au Caire, les billes tombent comme du sable. Dégage par le haut. »",
			"Tic et moi avons pris le premier bateau pour Alexandrie. La porte du tombeau est encore chaude de soleil."]],
		"vault": [
			["The Scarab of Thebes, safe, with another page beside it.",
			"The Collector’s card was already waiting. He isn’t following Grandpa. He’s ahead of me."],
			["Le scarabée de Thèbes, en sécurité, avec une autre page à côté.",
			"La carte du Collectionneur m’attendait déjà. Il ne suit pas grand-papa. Il me devance."]]},
	"kyoto": {"n": 3,
		"title": ["Two Rings, One Heart", "Deux bagues, un seul cœur"],
		"open": [
			["In Kyoto, a letter in Grandpa’s hand, addressed to me: “Lucie, if you’re reading this, you followed. Good.”",
			"“Some rings only turn together, like old friends. Like us.”"],
			["À Kyoto, une lettre de la main de grand-papa, à mon nom : « Lucie, si tu lis ceci, tu m’as suivi. Bien. »",
			"« Certaines bagues ne tournent qu’ensemble, comme de vieux amis. Comme nous. »"]],
		"vault": [
			["The Crane Fan, folded in silk. Grandpa sealed this vault only days ago.",
			"Tic found a teapot still warm on the stove. We’re getting close."],
			["L’éventail aux grues, plié dans la soie. Grand-papa a scellé cette chambre il y a quelques jours à peine.",
			"Tic a trouvé une théière encore tiède sur le poêle. On se rapproche."]]},
	"prague": {"n": 4,
		"title": ["The Clockmaker’s Hour", "L’heure de l’horloger"],
		"open": [
			["Prague, snow on the old square. Grandpa’s page: “Some marbles keep time. Wait for them.”",
			"Tic hears footsteps high in the clock tower. Someone got here before us."],
			["Prague, la neige sur la vieille place. La page de grand-papa : « Certaines billes marquent le temps. Attends-les. »",
			"Tic entend des pas tout en haut de la tour de l’horloge. Quelqu’un nous a devancés."]],
		"vault": [
			["The Collector! Grey coat, white gloves. Tic jammed the gears and we ran, the astrolabe in my arms.",
			"He didn’t chase us. He only smiled, as if he had all the time in the world."],
			["Le Collectionneur ! Manteau gris, gants blancs. Tic a bloqué les engrenages et on a couru, l’astrolabe dans mes bras.",
			"Il ne nous a pas poursuivis. Il a souri, comme s’il avait tout son temps."]]},
	"venice": {"n": 5,
		"title": ["Mirrors Don’t Lie", "Les miroirs ne mentent pas"],
		"open": [
			["Venice, carnival night. Masks everywhere, and one man in a grey coat who never takes his off.",
			"Grandpa’s page: “Mirrors show what’s hidden. Trust the reflection.”"],
			["Venise, nuit de carnaval. Des masques partout, et un homme en manteau gris qui ne l’enlève jamais.",
			"La page de grand-papa : « Les miroirs montrent ce qui est caché. Fie-toi au reflet. »"]],
		"vault": [
			["In the great mirror I saw him: the Collector, reading six sealed letters. The letters that called Grandpa away.",
			"He wrote them himself. He tricked Grandpa into opening the six vaults for him."],
			["Dans le grand miroir, je l’ai vu : le Collectionneur, lisant six lettres scellées. Celles qui ont fait partir grand-papa.",
			"C’est lui qui les a écrites. Il a piégé grand-papa pour qu’il ouvre les six chambres fortes à sa place."]]},
	"cusco": {"n": 6,
		"title": ["Where the Sun Rises", "Là où se lève le soleil"],
		"open": [
			["The last page has no dial, only a sun and a date: tomorrow, at dawn, in Cusco.",
			"Tic runs ahead up the stone steps. He knows who’s waiting."],
			["La dernière page n’a pas de cadran, seulement un soleil et une date : demain, à l’aube, à Cusco.",
			"Tic court devant moi sur les marches de pierre. Il sait qui nous attend."]],
		"vault": [
			["Grandpa! He was one step ahead the whole time, locking every vault again so only his notebook could open it.",
			"The Collector is locked out for good. Now we take the six treasures home to Montréal."],
			["Grand-papa ! Il avait une longueur d’avance depuis le début, refermant chaque chambre pour que seul son carnet puisse l’ouvrir.",
			"Le Collectionneur est enfermé dehors pour de bon. Maintenant, on rapporte les six trésors à Montréal."]]},
}

## Émile's notebook: one line per page, a page for every ten levels of a wing.
const NOTES := {
	"montreal": [
		["Listen before you turn. A lock tells you what it wants.", "Écoute avant de tourner. Une serrure te dit ce qu’elle veut."],
		["Lucie broke her first pick at six. She cried, then asked for another.", "Lucie a cassé son premier crochet à six ans. Elle a pleuré, puis en a demandé un autre."],
		["Count your turns like coins. Spend them on purpose.", "Compte tes tours comme des pièces. Dépense-les exprès."],
		["The bank manager thinks I’m slow. Locks don’t like hurry.", "Le directeur de la banque me trouve lent. Les serrures n’aiment pas la hâte."],
		["Tic purrs when a ring falls into place. I never built him to.", "Tic ronronne quand une bague tombe en place. Je ne l’ai jamais construit pour ça."],
		["Three of a colour on one spoke. That’s all a tumbler asks.", "Trois d’une couleur sur un rayon. C’est tout ce que demande un barillet."],
		["A letter today, sealed in grey wax. Six vaults. No name.", "Une lettre aujourd’hui, cachetée de cire grise. Six chambres fortes. Pas de nom."],
		["If the dial fights you, turn it back. Undo is not defeat.", "Si le cadran résiste, reviens en arrière. Annuler n’est pas perdre."],
		["Lucie, the spare key on your cord opens the shop. And more.", "Lucie, la clé à ton cou ouvre l’atelier. Et plus encore."],
		["I leave tonight. Tic will know where to find me.", "Je pars ce soir. Tic saura où me trouver."]],
	"cairo": [
		["Sand falls. Clear the top ring and the rest follows.", "Le sable tombe. Dégage la bague du haut et le reste suit."],
		["The guards here sing while they work. I’ve learned three songs.", "Les gardiens chantent en travaillant. J’ai appris trois chansons."],
		["Old locks are patient. Be more patient than the lock.", "Les vieilles serrures sont patientes. Sois plus patient qu’elles."],
		["A second grey letter, waiting at my hotel. How did he know?", "Une deuxième lettre grise m’attendait à l’hôtel. Comment savait-il ?"],
		["The scarab’s vault was built by a father for his daughter.", "La chambre du scarabée a été bâtie par un père pour sa fille."],
		["Never force a ring. If it fights you, the order is wrong.", "Ne force jamais une bague. Si elle résiste, l’ordre est mauvais."],
		["I changed the combination. Only these pages can open it now.", "J’ai changé la combinaison. Seules ces pages peuvent l’ouvrir."],
		["Tic, if you’re reading this over her shoulder: purr twice.", "Tic, si tu lis ceci par-dessus son épaule : ronronne deux fois."],
		["The desert is cold at night. I miss the shop’s stove.", "Le désert est froid la nuit. Le poêle de l’atelier me manque."],
		["Next: Kyoto. Two rings that only turn together.", "Prochaine étape : Kyoto. Deux bagues qui ne tournent qu’ensemble."]],
	"kyoto": [
		["Linked rings move as one. Plan for both.", "Les bagues liées bougent ensemble. Pense aux deux."],
		["A merchant here keeps a whole garden for one maple tree.", "Un marchand d’ici garde tout un jardin pour un seul érable."],
		["Lucie, you were always better at puzzles than at waiting.", "Lucie, tu as toujours été meilleure aux casse-têtes qu’à l’attente."],
		["Every lock has a heart. Find it, and the rest is just turning.", "Chaque serrure a un cœur. Trouve-le, le reste n’est que tourner."],
		["The grey letters smell of the same cologne. I don’t like it.", "Les lettres grises sentent la même eau de Cologne. Je n’aime pas ça."],
		["Tea first. Then the vault. Then more tea.", "D’abord le thé. Puis la chambre forte. Puis encore du thé."],
		["When two rings fight, move the one that helps both.", "Quand deux bagues se disputent, bouge celle qui aide les deux."],
		["I sealed the vault again and left the fan for you.", "J’ai refermé la chambre et je t’ai laissé l’éventail."],
		["I think someone reads my letters before I do.", "Je crois que quelqu’un lit mes lettres avant moi."],
		["Next: Prague. Bring a scarf. The tower is cold.", "Prochaine étape : Prague. Prends un foulard, la tour est froide."]],
	"prague": [
		["Clock marbles never stop. Count their steps before you turn.", "Les billes-horloges ne s’arrêtent jamais. Compte leurs pas avant de tourner."],
		["The old clock is six hundred years old and still on time.", "La vieille horloge a six cents ans et elle est toujours à l’heure."],
		["I saw grey gloves on the tower stairs. I didn’t wait.", "J’ai vu des gants gris dans l’escalier de la tour. Je n’ai pas attendu."],
		["Time is a tool. Let the clock do half the work.", "Le temps est un outil. Laisse l’horloge faire la moitié du travail."],
		["Tic slept in the gears all night. He felt at home.", "Tic a dormi dans les engrenages toute la nuit. Il se sentait chez lui."],
		["Hurry breaks locks. Slow hands open them.", "La hâte casse les serrures. Les mains lentes les ouvrent."],
		["I hid the astrolabe where only you would look.", "J’ai caché l’astrolabe là où toi seule chercherais."],
		["The man in grey is no collector. He’s a thief with manners.", "L’homme en gris n’est pas un collectionneur. C’est un voleur bien élevé."],
		["If he finds you, run. Tic knows the way out.", "S’il te trouve, cours. Tic connaît la sortie."],
		["Next: Venice. Don’t believe everything you see.", "Prochaine étape : Venise. Ne crois pas tout ce que tu vois."]],
	"venice": [
		["Mirror marbles show their colour on the other side.", "Les billes-miroirs montrent leur couleur de l’autre côté."],
		["A city built on water, and every lock here is dry as bone.", "Une ville bâtie sur l’eau, et chaque serrure est sèche comme un os."],
		["Read a reflection backwards. It’s still the truth.", "Lis un reflet à l’envers. C’est toujours la vérité."],
		["Masks everywhere tonight. I prefer honest faces, like Tic’s.", "Des masques partout ce soir. Je préfère les visages honnêtes, comme celui de Tic."],
		["I’ve seen the letters on his desk. He wrote them all.", "J’ai vu les lettres sur son bureau. Il les a toutes écrites."],
		["He wants the six treasures. He won’t get even one.", "Il veut les six trésors. Il n’en aura pas un seul."],
		["The chandelier is lighter than it looks. So are you.", "Le lustre est plus léger qu’il n’en a l’air. Toi aussi."],
		["I locked his own letters in the vault. Let him crack that.", "J’ai enfermé ses propres lettres dans la chambre. Qu’il l’ouvre, s’il peut."],
		["Lucie, I’m sorry I left without a word. Soon you’ll see why.", "Lucie, pardon d’être parti sans un mot. Tu comprendras bientôt."],
		["Last stop: Cusco. Meet me where the sun rises.", "Dernière étape : Cusco. Rejoins-moi là où se lève le soleil."]],
	"cusco": [
		["Sun stones only move in daylight. Turn toward the light.", "Les pierres-soleil ne bougent qu’au jour. Tourne vers la lumière."],
		["These stones fit so well a knife can’t pass between them.", "Ces pierres s’ajustent si bien qu’une lame ne passe pas entre elles."],
		["The Inca built locks that last. So should we.", "Les Incas bâtissaient des serrures qui durent. Faisons pareil."],
		["I can hear you coming. Tic purrs louder near me.", "Je t’entends venir. Tic ronronne plus fort près de moi."],
		["The Collector thinks I’m tired. I’m only patient.", "Le Collectionneur me croit fatigué. Je suis seulement patient."],
		["Each vault I closed, I closed for you.", "Chaque chambre que j’ai refermée, je l’ai refermée pour toi."],
		["A good locksmith keeps things safe. A great one lets them go.", "Un bon serrurier garde les choses en sûreté. Un grand sait les laisser partir."],
		["Back home, the shop needs a new sign: Lacroix & Granddaughter.", "À la maison, l’atelier aura une nouvelle enseigne : Lacroix & petite-fille."],
		["The last lock is the hardest. Take your time. I’ll wait.", "La dernière serrure est la plus dure. Prends ton temps. Je t’attends."],
		["You made it, Lucie. I knew you would.", "Tu as réussi, Lucie. Je le savais."]],
}

## Lucie's one-line reactions on the level screen: [face, [EN lines], [FR lines]].
const REACT := {
	"start": ["focus", ["Allez, Tic. Let’s listen.", "Easy does it.", "One click at a time.", "Grandpa would start with the outer ring."],
		["Allez, Tic. On écoute.", "Doucement.", "Un clic à la fois.", "Grand-papa commencerait par la bague extérieure."]],
	"perfect": ["joy", ["Perfect crack!", "Not a turn wasted!", "Did you hear that click?", "Grandpa would be proud.", "Like butter!"],
		["Ouverture parfaite !", "Pas un tour de trop !", "T’as entendu ce clic ?", "Grand-papa serait fier.", "Comme dans du beurre !"]],
	"three": ["proud", ["Three stars. Tic’s purring.", "That’s how it’s done.", "Clean work."],
		["Trois étoiles. Tic ronronne.", "C’est comme ça qu’on fait.", "Du beau travail."]],
	"win": ["wow", ["Open! A bit slow, but open.", "Click. I love that sound.", "We’ll do it faster next time.", "Got it!"],
		["Ouvert ! Un peu lent, mais ouvert.", "Clic. J’adore ce son.", "On fera plus vite la prochaine fois.", "Ça y est !"]],
	"fail": ["worry", ["Oh non… let’s try again.", "Every lock opens. Just not on the first try.", "Tic, you heard it too, right?"],
		["Oh non… on recommence.", "Toutes les serrures s’ouvrent. Pas toujours du premier coup.", "Tic, t’as entendu aussi, hein ?"]],
	"page": ["wow", ["A new page in Grandpa’s notebook!"], ["Une nouvelle page du carnet de grand-papa !"]],
}

## What a carried-over player missed: shown once, in place of the chapters already played.
const PREVIOUSLY := [
	["New: the story", "Previously…", "Grandpa Émile, the best locksmith in Montréal, vanished in the winter of 1927. His granddaughter Lucie and his clockwork cat Tic are following his notebook, one vault at a time.", "Your progress is all here, and the notebook pages you’ve earned are filled in."],
	["Nouveau : l’histoire", "Précédemment…", "Grand-papa Émile, le meilleur serrurier de Montréal, a disparu à l’hiver 1927. Sa petite-fille Lucie et son chat mécanique Tic suivent son carnet, une chambre forte à la fois.", "Toute ta progression est là, et les pages du carnet que tu as gagnées sont remplies."],
]


static func _fr() -> bool:
	return str(SaveData.setting("lang")) == "fr"


static func _i() -> int:
	return 1 if _fr() else 0


static func chapter_title(w: String) -> String:
	var c: Dictionary = CHAPTERS[w]
	return ("Chapitre %d · %s" if _fr() else "Chapter %d · %s") % [int(c["n"]), c["title"][_i()]]


## The 2–3 lines of a chapter card; `part` is "open" (the wing opens) or "vault" (its Grand Vault).
static func lines(w: String, part: String) -> Array:
	return CHAPTERS[w][part][_i()]


static func scene(w: String, part: String) -> String:
	return ART + "%s_%s.jpg" % [w, part]


static func lucie(face: String) -> String:
	return ART + "lucie_%s.png" % face


static func tic(pose: String) -> String:
	return ART + "tic_%s.png" % pose


## Pages per wing: one for every ten levels.
static func pages(w: String) -> int:
	return int(Levels.count(w) / 10)


## Page k (1-based) is earned by solving level 10·k of the wing.
static func page_earned(w: String, k: int) -> bool:
	return SaveData.d["stars"].has("%s-%03d" % [w, k * 10])


static func pages_earned(w: String) -> int:
	var n := 0
	for k in range(1, pages(w) + 1):
		if page_earned(w, k):
			n += 1
	return n


## Pages earned in every open wing.
static func pages_earned_all() -> int:
	var n := 0
	for w in Wings.ORDER:
		if Levels.wing(w) and Wings.is_open(w) and NOTES.has(w):
			n += pages_earned(w)
	return n


static func note(w: String, k: int) -> String:
	return NOTES[w][k - 1][_i()]


## A reaction for `kind`: [face, line]. `seed` picks the line (the caller varies it).
static func react(kind: String, seed: int) -> Array:
	var r: Array = REACT[kind]
	var bank: Array = r[1 + _i()]
	return [r[0], bank[posmod(seed, bank.size())]]


static func previously() -> Array:
	return PREVIOUSLY[_i()]
