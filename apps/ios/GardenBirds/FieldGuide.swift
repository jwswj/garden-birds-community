import Foundation

struct FieldNote {
    let overview: String
    let challenge: String

    init(_ overview: String, _ challenge: String) {
        self.overview = overview
        self.challenge = challenge
    }

    static func baseNote(for bird: Bird) -> FieldNote {
        if let note = species[bird.id] { return note }

        var overview = "Scientists call the \(bird.name) \(bird.scientificName)."
        if let counts = bird.hourlyCounts, counts.count == 24,
           let peak = counts.max(), peak > 0, let hour = counts.firstIndex(of: peak) {
            let clock = "\(hour % 12 == 0 ? 12 : hour % 12) \(hour < 12 ? "am" : "pm")"
            if bird.count == 1 {
                overview += " Our microphones picked up one possible call in the hour starting at \(clock)."
            } else {
                overview += " One of its busiest times in our garden was the hour starting at \(clock). A single bird can call many times."
            }
        } else {
            overview += " Birdwatchers all over the world use this same scientific name, even when they speak different languages."
        }
        return FieldNote(overview, "Pick out one call. Can you tap its rhythm with your fingers?")
    }

    // Keyed by scientific name so regional spelling changes don't lose the field note.
    static let species: [String: FieldNote] = [
        "Pachycephala rufiventris": .init(
            "This whistler hunts for insects high in the trees. The female uses spider silk to hold her tiny cup of a nest in place between two branches.",
            "Listen for a sharp crack among the whistles. Can you whistle the next bit?"),
        "Colluricincla harmonica": .init(
            "Fallen logs are a good place to watch for this grey bird. It looks for spiders and insects on the ground, then searches up tree trunks too.",
            "Can you find a patch of brown among the grey feathers?"),
        "Eopsaltria australis": .init(
            "This little robin waits on a low branch and watches the ground. When it spots a spider or an insect, it drops down to catch it.",
            "Find the bright yellow tummy. What colour is the bird’s back?"),
        "Gymnorhina tibicen": .init(
            "Magpies walk across the lawn looking for insects and grubs. They work together too. Scientists have even seen them help each other take off tracking devices.",
            "Can you copy the way a magpie’s song bubbles up and down?"),
        "Cacatua galerita": .init(
            "While a flock of these white cockatoos eats seeds on the ground, a few birds often stay up in the trees to keep watch.",
            "The yellow feathers on top make a crest. Is it standing up or lying flat?"),
        "Coracina novaehollandiae": .init(
            "Watch this bird fly. It flaps a few times, folds its wings and glides. It can even hover beside a tree to pick insects off leaves.",
            "How far down its throat does the black mask go?"),
        "Cacomantis flabelliformis": .init(
            "This cuckoo has a grey back and a warm rusty belly. Underneath its long tail is a pattern of black and white stripes.",
            "Look closely at an adult’s eye. Can you see a tiny yellow ring?"),
        "Zosterops lateralis": .init(
            "Some of these tiny birds fly all the way from Tasmania to Queensland. Along the way they can snack on fruit, insects and sweet nectar.",
            "Can you find the circle of white feathers that gives the Silvereye its name?"),
        "Cormobates leucophaea": .init(
            "Treecreepers spend much of their time climbing tree trunks. They search the bark for food, and ants are their favourite meal.",
            "Find the white throat. Where else can you see white streaks?"),
        "Pachycephala pectoralis": .init(
            "Golden Whistlers pick spiders and insects from the branches. Both parents build the nest, weaving twigs and bark together with spider silk.",
            "Look through the photos. Are all Golden Whistlers golden?"),
        "Caligavis chrysops": .init(
            "These birds search flowers for nectar and leaves for insects. When they travel together, thousands can fly past in just one hour.",
            "Follow the yellow stripe on its face. Does it run above or below the eye?"),
        "Acanthorhynchus tenuirostris": .init(
            "A spinebill can hover beside a flower while it drinks nectar. Its long, curved beak reaches deep inside flowers shaped like tubes.",
            "Trace the curve of the beak in the air with your finger."),
        "Chalcites lucidus": .init(
            "The back of this little cuckoo can shine green or bronze in the light. Its pale belly has rows of dark bars across it.",
            "Which photo shows the shiniest feathers?"),
        "Eudynamys orientalis": .init(
            "Koels travel to Australia in spring and feast on fruit high in the trees. A female lays her egg in another bird’s nest, where the other bird raises her chick.",
            "Listen for a rising ‘koo-el’ sound. Can you hear how the bird got its name?"),
        "Rhipidura albiscapa": .init(
            "This little bird darts through the air after flying insects. Watch its long tail open wide like a paper fan, then fold up again.",
            "Which photo shows the widest fan?"),
        "Dacelo novaeguineae": .init(
            "That big laugh is a family announcement. Kookaburras call together to tell other birds this patch is taken. Older chicks can even help raise their younger siblings.",
            "How many voices can you pick out in the laughter?"),
        "Cacatua sanguinea": .init(
            "Little Corellas gather in noisy flocks to eat grass seeds on the ground. When they fly, you might see a flash of yellow under their white wings.",
            "Can you spot the blue skin around the eye?"),
        "Pardalotus punctatus": .init(
            "This tiny bird searches the tops of gum trees for insects. To make a nest, a pair can dig a tunnel into a bank of earth.",
            "Count the white spots on one wing. Can you spot any on the head?"),
        "Phaps chalcoptera": .init(
            "This pigeon walks along the ground picking up seeds. Its wings have patches that shine like metal when the light catches them.",
            "Can you find more than one colour in the shiny wing patch?"),
        "Corvus mellori": .init(
            "Little Ravens often travel in groups. Look closely at an adult and you’ll see a pale eye surrounded by glossy black feathers.",
            "Where does the light make the black feathers look a different colour?"),
        "Cacatua tenuirostris": .init(
            "These white cockatoos gather in flocks to look for food on the ground. The top half of the beak sticks out well past the bottom half.",
            "Can you find a side view that shows how long the beak is?"),
        "Eolophus roseicapilla": .init(
            "Galahs gather in noisy pink and grey flocks to eat seeds. Both parents look after the eggs in a hollow tree lined with leaves.",
            "Which is the palest pink, the top of the head or the chest?"),
        "Anthochaera carunculata": .init(
            "This noisy honeyeater drinks nectar from flowers. It sometimes chases other birds away from a favourite flowering tree.",
            "Look below the cheek for a little red flap of skin. That’s a wattle!")
    ]
}

extension FieldNote {
    static let dailyFacts: [String: [String]] = {
        guard let file = Bundle.main.url(forResource: "DailyFacts", withExtension: "json"),
              let bytes = try? Data(contentsOf: file),
              let facts = try? JSONDecoder().decode([String: [String]].self, from: bytes)
        else { return [:] }
        return facts
    }()

    static func note(for bird: Bird, date: Date) -> FieldNote {
        // Count calendar days, not 24-hour periods. Swift's hashValue changes at launch.
        let calendar = GardenDay.calendar
        let epoch = calendar.startOfDay(for: Date(timeIntervalSinceReferenceDate: 0))
        let days = calendar.dateComponents([.day], from: epoch, to: calendar.startOfDay(for: date)).day ?? 0
        let seed = bird.id.utf8.reduce(0) { ($0 * 31 + Int($1)) % 997 }
        let slot = ((days + seed) % 21 + 21) % 21
        let facts = dailyFacts[bird.id] ?? []
        if slot == 0 { return baseNote(for: bird) }
        let position = (slot - 1) / 2
        if slot % 2 == 1, facts.indices.contains(position) {
            return FieldNote(facts[position], activities[(position + seed) % activities.count])
        }
        // Stagger the shared lessons so neighbouring birds have different topics.
        let index = slot.isMultiple(of: 2) ? position : position + 10
        let lesson = lessons[(index + seed) % lessons.count]
        return FieldNote(lesson.overview.replacingOccurrences(of: "{bird}", with: bird.name), lesson.challenge)
    }

    private static let activities = [
        "What’s the first thing you’d tell a friend to look for?",
        "Try drawing the outline of this bird without lifting your pencil.",
        "Play a recording. Can you copy the rhythm with a clap?",
        "Find two photos taken from different sides. What looks different?",
        "How many colours can you find in the feathers?",
        "Is the tail longer or shorter than the folded wing?",
        "Close your eyes and listen. What other sounds are in the garden?",
        "Look at the beak from the side. What shape does it make?",
        "Which photo would help you spot this bird from far away?",
        "Listen twice. Does the loudest sound come at the start or the end?"
    ]

    private static let lessons: [FieldNote] = [
        .init("The {bird} has tiny ear openings hidden under feathers on the sides of its head.", "Find the eye. Can you point just behind it, where the ear hides?"),
        .init("The {bird} uses its beak to tidy its feathers. Birdwatchers call this preening.", "Pretend your fingers are a beak. How would you reach your back?"),
        .init("The {bird} grows new feathers to replace worn ones. This slow change of outfit is called a moult.", "Look for a feather with a worn or fluffy edge."),
        .init("The long feathers at the end of this bird’s wings are called primaries. They help push the bird forward.", "Fold your arms like wings. Where would your longest feathers go?"),
        .init("The soft feathers under a bird’s outer coat trap little pockets of warm air.", "Can you puff up like a bird on a cold morning?"),
        .init("The {bird} makes sounds with a voice box called a syrinx. It sits where the windpipe splits in two.", "Can you hear a high note and a low note?"),
        .init("The {bird} can spread its tail to help slow down for a landing.", "Open your fingers like a fan. Can you find a tail shaped like that?"),
        .init("Feathers and your fingernails both contain a tough material called keratin.", "Look for the stiff line down the middle of a feather."),
        .init("This bird has a third eyelid that sweeps across the eye to clean and protect it.", "Blink once. Imagine your eyelid moving sideways instead!"),
        .init("The {bird} starts life inside an egg. Tiny holes in the shell let air through to the growing chick.", "Draw an egg just big enough for a curled-up chick."),
        .init("The top of the {bird}’s head is called its crown. Birdwatchers use that word to describe markings.", "Does the crown match the cheeks?"),
        .init("The {bird} has tiny branches on each flight feather. Little hooks hold them together like a zip.", "Look for feathers that overlap like roof tiles."),
        .init("This bird’s ankle sits well above its toes. The joint that looks like a backwards knee is actually an ankle.", "Can you stand on your toes like a bird?"),
        .init("The two halves of this bird’s beak have a special name. Each half is called a mandible.", "Which half curves more?"),
        .init("A bird’s feathers can make it look much bigger than the body underneath.", "Compare two pictures. Which bird looks fluffier?"),
        .init("The {bird} uses its eyes to gather clues about food and danger. Turning its head changes the view.", "Try looking to one side without moving your feet."),
        .init("The patch on this bird’s back just above the tail is called the rump.", "Can you see it best from the front, back or side?"),
        .init("The {bird} has no teeth. A strong part of its stomach called the gizzard helps break up food.", "What food do you think this beak could pick up?"),
        .init("A baby bird uses a tiny bump on its beak called an egg tooth to break out of the shell.", "Tap a fingertip softly against your palm like a chick hatching."),
        .init("The feathers covering this bird’s body give it a smooth shape that helps air flow past.", "Trace the outline from the top of its head to the tip of its tail.")
    ]
}
