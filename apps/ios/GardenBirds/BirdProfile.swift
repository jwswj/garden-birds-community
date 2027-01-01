import Foundation

/// A stable introduction that stays with the species as its daily note changes.
struct BirdProfile {
    let appearance: String
    let habitat: String
    let food: String

    private init(_ appearance: String, _ habitat: String, _ food: String) {
        self.appearance = appearance
        self.habitat = habitat
        self.food = food
    }

    // Use BirdNET's scientific names so regional English spellings share a profile.
    static let species: [String: BirdProfile] = [
        "Pachycephala rufiventris": .init(
            "A male has a white throat framed in black, like a bib above a rusty tummy. Females have fine streaks down the front.",
            "Listen for a burst of whistles above the bushes in open woodland.",
            "It picks insects off twigs and leaves, sometimes stopping for a berry."),
        "Colluricincla harmonica": .init(
            "Look for a sturdy grey bird with a strong beak. Here in eastern Australia its back can be an olive brown.",
            "Follow the sound of clear, ringing notes through the trees to a fallen log.",
            "It searches cracks in wood for beetles and spiders and sometimes catches a little lizard."),
        "Eopsaltria australis": .init(
            "A splash of lemon yellow below a soft grey head gives this little bird away. Look for a pale patch just under the beak.",
            "Check low branches in shady bushland and the sides of tree trunks beside tracks.",
            "Beetles, ants and other tiny creatures make a meal. A robin can snatch one right off the forest floor."),
        "Gymnorhina tibicen": .init(
            "Look for a white patch on the back of the neck and a pale beak dipped in black. An adult’s eyes are reddish brown.",
            "Watch the grass in parks and gardens near tall trees where a family can perch together.",
            "A magpie pokes its beak into soft soil to pull out worms and beetle grubs."),
        "Cacatua galerita": .init(
            "A big black beak stands out against snowy white feathers. The curved yellow crest can spring up like an open fan.",
            "Look for a noisy gathering in tall gum trees near open grassland or a park.",
            "It cracks nuts and seeds with its curved beak and can hold a snack in one foot."),
        "Coracina novaehollandiae": .init(
            "An adult wears a black mask that reaches down its throat. The rest of the bird is pale grey, with darker tips on the wings.",
            "Scan the bare branches at the tops of trees or the wires above a leafy street.",
            "It hunts for big insects such as grasshoppers and caterpillars, and also eats fruit."),
        "Cacomantis flabelliformis": .init(
            "A bright yellow ring surrounds each dark eye of an adult. Watch for a long tail that opens up to show neat stripes.",
            "Follow a falling, rattling trill into the leafy middle of a forest or garden tree.",
            "It watches from a branch, then darts down for caterpillars, including hairy ones."),
        "Zosterops lateralis": .init(
            "This tiny olive-green bird looks as if it’s wearing white glasses. A band of grey crosses its back between the wings.",
            "Watch for a whole little flock slipping through a hedge or a fruit tree.",
            "It sips nectar, pecks at soft fruit and searches leaves for small insects."),
        "Cormobates leucophaea": .init(
            "A snowy throat stands out against a brown back. Look for the curved claws that help this bird cling to a trunk.",
            "Start near the bottom of a rough-barked tree and follow the bird as it spirals upwards.",
            "It slips its narrow beak into cracks in the bark to pick out ants and other insects."),
        "Pachycephala pectoralis": .init(
            "A male has a black hood, a white throat and a golden collar that wraps round the back of his neck. Females are mostly grey.",
            "Listen for a loud whistle from inside the thick leaves of a forest tree.",
            "It inspects leaves and loose bark for spiders and insects. It also takes small berries."),
        "Caligavis chrysops": .init(
            "A bright yellow stripe sweeps under the eye, with black lines above and below. Look for the little tuft of white behind it.",
            "Watch the treetops in open forest, especially when flocks are travelling in autumn.",
            "It probes blossoms for nectar and catches insects among leaves or in the air."),
        "Acanthorhynchus tenuirostris": .init(
            "The long, fine beak curves down like a crescent moon. Look for a chestnut patch in the middle of a pale throat.",
            "Check flowering shrubs close to the ground, especially grevilleas and banksias.",
            "It reaches deep into flowers for nectar and picks tiny insects from the leaves."),
        "Chalcites lucidus": .init(
            "Look for a small, slim bird with a coppery shine on its wings. The curved stripes underneath look like ripples on water.",
            "Listen for a row of rising whistles from the leafy part of a woodland tree.",
            "It searches branches for insects and can swallow caterpillars covered in prickly hairs."),
        "Eudynamys orientalis": .init(
            "A male is glossy black with a red eye. A female looks quite different, with white spots on her back and stripes along her tail.",
            "Listen for a loud rising call from the thick crown of a tree in spring and summer.",
            "It plucks soft fruit such as figs from high branches and can swallow a small fruit whole."),
        "Rhipidura albiscapa": .init(
            "Two little white eyebrows stand out on a grey head. Even when the bird sits still, its long tail flicks from side to side.",
            "Watch the open spaces between bushes along a woodland path.",
            "It twists and loops after tiny flying insects, catching them in its beak in mid-air."),
        "Dacelo novaeguineae": .init(
            "This big kingfisher has a dark stripe through each eye and a beak shaped like a sturdy wedge. Look for blue flecks on the wings.",
            "Check a low branch or fence post with a clear view of the ground.",
            "It sits very still, then swoops down on a worm, a beetle or even a small snake."),
        "Cacatua sanguinea": .init(
            "Look for a short pale beak and a blue patch of bare skin that dips below each eye. A touch of pink shows near the beak.",
            "Scan playing fields and grassy flats near water for a flock feeding together.",
            "It gathers grass seeds and grains from the ground and sometimes digs up roots."),
        "Pardalotus punctatus": .init(
            "This tiny bird has white spots scattered across dark wings. Look for a bright red patch just above the tail.",
            "Look up into the outer leaves of tall gum trees, where a pair may be feeding quietly.",
            "It peels tiny sugary shelters called lerps off leaves and eats the insects that made them."),
        "Phaps chalcoptera": .init(
            "A fine white line curves below each eye of this plump pigeon. Turn your attention to the wing for a flash of green or purple.",
            "Watch the ground near bushes at the edge of woodland, especially near a drinking spot.",
            "It walks as it feeds, picking up fallen seeds one at a time with its short beak."),
        "Corvus mellori": .init(
            "This black bird has a strong beak and a small tuft of feathers under its throat. Listen for a string of quick, low calls.",
            "Look for a group walking across a paddock, sports oval or open park.",
            "It finds grain and insects on the ground and also eats fruit and small animals."),
        "Cacatua tenuirostris": .init(
            "A streak of red crosses this white bird’s throat. Its long, pointed upper beak curves down like the end of a gardener’s tool.",
            "Check grassy paddocks and ovals for a flock leaving little holes in the turf.",
            "It digs out the swollen underground parts of plants and also picks up grain."),
        "Eolophus roseicapilla": .init(
            "Look for a pale pink cap above a much deeper pink face and chest. Grey wings cover most of the pink when you look from behind.",
            "Scan the ground under scattered trees in open country, parks and playing fields.",
            "It walks through short grass stripping seeds from the stems and picking up fallen grain."),
        "Anthochaera carunculata": .init(
            "This large, streaky honeyeater has a yellow patch on its belly. Two red flaps called wattles hang below the cheeks.",
            "Listen for a scratchy, rattling call from a flowering gum tree or a tall garden shrub.",
            "Its brush-tipped tongue soaks up nectar. It can also dart out from a branch to catch insects."),
        "Strepera graculina": .init(
            "Look for golden eyes and a heavy black beak. When this bird flies, flashes of white appear in the wings and at the tip of the tail.",
            "Listen for a ringing ‘curra-wong’ from high in the trees in forests and leafy suburbs.",
            "It picks fruit from trees and searches for insects, lizards and other small animals."),
        "Cracticus torquatus": .init(
            "A black hood sits above a white collar and a soft grey back. Look closely at the little hook on the end of the beak.",
            "Follow a clear, piping tune to an open branch overlooking grass or a garden bed.",
            "It swoops down for big insects and small lizards. A fork in a branch can hold dinner still while it eats."),
        "Todiramphus sanctus": .init(
            "A blue-green back and wings catch the light above a creamy belly. A dark stripe through the eye points along a long, straight beak.",
            "Watch a low branch beside open ground in woodland, near a creek or along a forest edge.",
            "It dives down for insects and little reptiles on land. Near water it can catch crabs and fish too."),
        "Malurus cyaneus": .init(
            "Watch for a tiny bird carrying its long tail almost straight up. A male in breeding colours has dazzling blue cheeks and a blue cap.",
            "Check the edges of tangled bushes. A family may hop out together and dart back under cover.",
            "It hops along the ground picking up ants, small beetles and other insects."),
        "Acanthiza pusilla": .init(
            "Look for a little brown bird with fine pencil-like streaks down its throat. Its tail has a dark band near the tip.",
            "Watch the lower branches of thick shrubs, especially along a bush track or creek.",
            "It checks leaves and twigs for tiny insects, sometimes hanging upside down to get a better angle."),
        "Falco peregrinus": .init(
            "Long pointed wings and a dark stripe down each cheek help you spot this falcon. Adults have fine bars across a pale belly.",
            "Look up above cliffs or tall city buildings with ledges that make good lookout spots.",
            "It hunts other birds in flight, diving from above to catch them with its powerful feet."),
        "Turdus merula": .init(
            "A male has black feathers and a bright yellow-orange beak. A female is brown with mottled patches on her chest.",
            "Listen for rustling under hedges or look on a damp lawn early in the morning.",
            "It flips leaves over with its beak to uncover worms, snails and insects, and also eats berries."),
        "Cinclosoma punctatum": .init(
            "A pattern of browns, black spots and pale stripes helps this bird disappear among dry leaves. A bold pale line runs above the eye.",
            "Scan the floor of dry forest near rocks and fallen branches for a low, crouching run.",
            "It searches among the leaves for seeds and insects and occasionally catches a small lizard."),
        "Corcorax melanorhamphos": .init(
            "An adult has striking red eyes and a long black beak that bends downwards. The big white wing patches hide when the wings fold.",
            "Watch for a family walking in a loose line through open gum forest.",
            "The birds sweep aside leaves and loose soil with their beaks to find insects and seeds."),
        "Trichoglossus moluccanus": .init(
            "Look for a blue head, a green back and a chest that glows orange and red. A narrow yellow-green collar crosses the neck.",
            "Listen for fast, chattering flocks around the tops of flowering trees in parks and gardens.",
            "It laps up nectar and gathers pollen with the tiny bristles at the end of its tongue."),
        "Chloris chloris": .init(
            "Look for flashes of yellow along the folded wings and the sides of the tail. Females are usually a softer brown-green than males.",
            "Check hedges near grassy fields, orchards and gardens where a flock can feed close to shelter.",
            "Its thick, cone-shaped beak cracks the outer coats of seeds so it can eat the soft part inside."),
        "Zanda funerea": .init(
            "Watch for a slow, deep wingbeat and a very long tail. Yellow patches on the cheeks and tail stand out against dark feathers.",
            "Listen for a long, wavering cry above gum forests, coastal banksias and stands of pine trees.",
            "It tears into wood to reach grubs inside and prises seeds out of tough cones."),
        "Alisterus scapularis": .init(
            "An adult male has a scarlet head and tummy with green wings. A female has a green head above a bright red belly.",
            "Look among the branches of tall, leafy trees in wet forest and nearby gardens.",
            "It climbs along branches to pick fruit and seeds, sometimes holding a piece steady with one foot."),
        "Menura novaehollandiae": .init(
            "Look for a large brown bird with powerful legs. The two outside feathers of an adult male’s tail curl like the sides of a lyre, a musical instrument.",
            "Follow the sound of leaves being scratched aside on the floor of a damp forest.",
            "It rakes the soil backwards with its feet, uncovering worms, insects and spiders."),
        "Hydroprogne caspia": .init(
            "Look for a big red bill with a dark tip, pale grey wings and a black cap that can turn speckled outside the breeding season.",
            "Watch above lakes, river mouths and sheltered bays, or among gulls resting on a sandbank.",
            "It scans the water from the air, then folds its wings and plunges headfirst after a fish."),
        "Phylidonyris novaehollandiae": .init(
            "Bright yellow flashes along the wings and tail break up a pattern of black and white streaks. Adults have striking white eyes.",
            "Watch for quick dashes between flowering bushes in gardens and coastal heath.",
            "It reaches deep into banksias for sweet nectar with its long tongue and also snacks on insects."),
        "Ninox boobook": .init(
            "This little brown owl has pale spots and streaks down its front. Dark patches around the eyes look like a pair of goggles.",
            "After sunset, listen for a soft two-note ‘boo-book’ from a high branch in woodland or a leafy suburb.",
            "It watches and listens from a perch, then swoops on a mouse or catches a moth in the air."),
        "Oriolus sagittatus": .init(
            "An olive-green back blends in with the leaves. Look for dark streaks on a creamy tummy and a reddish beak on an adult.",
            "Listen for a rolling ‘orry-orry-oriole’ from the treetops in spring and summer.",
            "It searches the canopy for insects and fruit, moving through the leaves alone or with a partner."),
        "Manorina melanocephala": .init(
            "This grey honeyeater wears a black face mask with a bright yellow patch behind the eye. Its beak and legs are yellow too.",
            "Listen for a whole neighbourhood of birds calling together in parks and open gum woodland.",
            "It drinks nectar, pecks at fruit and hunts for insects both in the trees and on the ground."),
        "Corvus tasmanicus": .init(
            "This big black raven has a thick, curved beak with a hook at the tip. Its tail looks quite short compared with its solid body.",
            "Look in mountain forests, among coastal shrubs and out in the open beside trees.",
            "It hunts for insects and little lizards. It also cleans up by feeding on animals that have died."),
        "Smicrornis brevirostris": .init(
            "This tiny bird has a very short, pale beak and a fine pale eyebrow. In southern Australia its feathers are mostly soft brown and olive.",
            "Watch the very tips of the branches high in a gum tree for a small group moving together.",
            "It picks insects from leaves, including tiny scale insects that look like bumps on the surface.")
    ]
}

struct FieldGuideEntry {
    let profile: BirdProfile?
    let overview: String
    let daily: FieldNote

    init(bird: Bird, date: Date) {
        profile = BirdProfile.species[bird.id]
        overview = profile?.appearance ?? FieldNote.baseNote(for: bird).overview
        let note = FieldNote.note(for: bird, date: date)
        // For a new visitor the local observation already introduces the bird.
        daily = note.overview == overview
            ? FieldNote("Our garden microphone listens for patterns in sounds. Two birds can sound alike, so its guess is worth checking.", note.challenge)
            : note
    }

    var narration: String {
        var parts = [overview]
        if let profile { parts += [profile.habitat, profile.food] }
        return (parts + [daily.overview, daily.challenge]).joined(separator: " ")
    }
}
