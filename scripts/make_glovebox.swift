// Generates the glovebox drive: Mags Lund's archive of road trips (fiction; see STORY.md).
//
//   swift scripts/make_glovebox.swift [output-folder]      default: Content/glovebox
//
// The drive is generated, not hand-made, so every number in the story can be reproduced: the
// same seed always gives byte-for-byte the same files. Levels that use part of the drive keep
// their own copy under `files/`; scripts/validate_content.sh regenerates the drive into a
// temporary folder and fails if Content/glovebox or any level's copy has drifted from it.
//
// First version (Step 3): one folder per year of trips, each with trip folders named
// "YYYY - Place", each trip with notes.txt and a photos/ folder whose files are named every
// which way (IMG_0042.JPG, img_42.jpeg, "photo 3.jpg", DSC00012.JPG). Plus README.txt and a
// scripts/ folder. Later steps add the messes the curriculum needs (fuel receipt CSVs in three
// date formats, Windows line endings, a duplicate trip folder, …). Hidden .DS_Store files are
// not stored here: git and Finder both meddle with them, so levels that need them create them
// in setup.sh inside the sandbox.
//
// Only Foundation is used. Places are real; Mags and her trips are made up.
import Foundation

// MARK: - Deterministic randomness (SplitMix64, as in the app)

struct SplitMix64: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

let seed: UInt64 = 1990   // the year the Shebang was built
var rng = SplitMix64(seed: seed)
func roll(_ range: ClosedRange<Int>) -> Int { Int.random(in: range, using: &rng) }
func pick<T>(_ items: [T]) -> T { items[roll(0...(items.count - 1))] }

// MARK: - Output folder

let root = URL(fileURLWithPath: CommandLine.arguments[0]).deletingLastPathComponent().deletingLastPathComponent()
let output = CommandLine.arguments.count > 1
    ? URL(fileURLWithPath: CommandLine.arguments[1])
    : root.appendingPathComponent("Content/glovebox")
let fm = FileManager.default
let readmeHeader = "GLOVEBOX DRIVE (property of M. Lund)"

if fm.fileExists(atPath: output.path) {
    let contents = (try? fm.contentsOfDirectory(atPath: output.path)) ?? []
    let readme = (try? String(contentsOf: output.appendingPathComponent("README.txt"), encoding: .utf8)) ?? ""
    // Only ever replace an earlier glovebox drive (or an empty folder), never anything else.
    guard contents.isEmpty || readme.hasPrefix(readmeHeader) else {
        FileHandle.standardError.write("make_glovebox: \(output.path) exists and isn't a glovebox drive; not touching it.\n".data(using: .utf8)!)
        exit(1)
    }
    try fm.removeItem(at: output)
}
try fm.createDirectory(at: output, withIntermediateDirectories: true)

func write(_ path: String, _ text: String) throws {
    let url = output.appendingPathComponent(path)
    try fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try Data(text.utf8).write(to: url)
}

// MARK: - The drive

let places = [
    "Utah", "Big Sur", "Badlands", "Olympic Peninsula", "Joshua Tree", "Glacier", "Outer Banks",
    "Ozarks", "Grand Canyon", "Death Valley", "Oregon Coast", "Black Hills", "Moab", "Yellowstone",
    "Zion", "White Sands", "Great Smoky Mountains", "Acadia", "Sedona", "Sierra Nevada",
]
// Twenty years on the road, 2005–2024, except 2020, when the van stayed in the driveway.
let years = (2005...2024).filter { $0 != 2020 }

try write("README.txt", """
    \(readmeHeader)
    One folder per year. Inside, one folder per trip.
    Photos are in a mess. Sorry. The laptop only speaks shell.
    If you're reading this, the Shebang is yours now. Look after her.
    - M.

    """)

try write("scripts/where.sh", """
    # where.sh - print which trip a folder is from
    # (Mags never got this one working.)
    echo "This trip is: $(basename $PWD)"

    """)

var photoNumber = 1
for year in years {
    let tripCount = roll(1...3)
    var used = Set<String>()
    for _ in 0..<tripCount {
        var place = pick(places)
        while used.contains(place) { place = pick(places) }
        used.insert(place)
        let trip = "\(year)/\(year) - \(place)"
        let nights = roll(3...21)
        let miles = roll(4...40) * 50
        try write("\(trip)/notes.txt", """
            Trip: \(place)
            Year: \(year)
            Nights: \(nights)
            Miles: \(miles)

            """)
        for _ in 0..<roll(2...6) {
            let n = photoNumber
            photoNumber += roll(1...9)
            let name: String = switch roll(0...3) {
            case 0: String(format: "IMG_%04d.JPG", n)
            case 1: "img_\(n).jpeg"
            case 2: "photo \(n).jpg"
            default: String(format: "DSC%05d.JPG", n)
            }
            try write("\(trip)/photos/\(name)", "not really a photo: \(place) \(year) #\(n)\n")
        }
    }
}

print("Wrote the glovebox drive (seed \(seed), \(years.count) years) to \(output.path)")
