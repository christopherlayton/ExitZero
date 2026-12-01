// Generates the glovebox drive: Mags Lund's archive of road trips (fiction; see STORY.md).
//
//   swift scripts/make_glovebox.swift [output-folder]      default: Content/glovebox
//
// The drive is generated, not hand-made, so every number in the story can be reproduced: the
// same seed always gives byte-for-byte the same files. Levels that use part of the drive keep
// their own copy under `files/`; scripts/validate_content.sh regenerates the drive into a
// temporary folder and fails if Content/glovebox or any level's copy has drifted from it.
//
// Contents: one folder per year of trips, each with trip folders named "YYYY - Place", each
// trip with notes.txt and a photos/ folder whose files are named every which way
// (IMG_0042.JPG, img_42.jpeg, "photo 3.jpg", DSC00012.JPG). README.txt, a scripts/ folder, a
// hidden .campsites.txt, and receipts/fuel-YYYY.csv (date,town,state,gallons,price,total; every
// trip starts with a fill-up at home in Kanab, UT). Messes planted for later legs: the receipts
// use three date formats (MM/DD/YYYY up to 2010, YYYY-MM-DD 2011–2017, "D Mon YYYY" from 2018)
// and fuel-2016.csv has Windows (CRLF) line endings. Hidden .DS_Store files are not stored here:
// git and Finder both meddle with them, so levels that need them create them in setup.sh inside
// the sandbox.
//
// History: Step 3 wrote the year, trip, README and scripts parts; Step 6 added receipts and
// .campsites.txt (drawn after everything else, so the earlier parts didn't change); Step 9 added
// favourites/ and campsites.txt, Step 11 photo dates, Step 13 laptop/ (Mags's dotfiles), Step 14
// favourites/come back here.tiff (a real image).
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
    # where.sh - print which trip a folder is from.
    # Written for the 2011 trip to Death Valley. Run it inside a trip folder.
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

// MARK: - Step 6: fuel receipts and a hidden file
// Drawn from the same generator *after* everything above, so adding them changed nothing that
// was already on the drive.

try write(".campsites.txt", """
    Campsites worth going back to (don't tell anyone):
    - Muley Point, Utah
    - Alstrom Point, Utah
    - Kaiser Pass, California

    """)

// Towns where Mags bought fuel near each place, with their states.
let fuelTowns: [String: [(String, String)]] = [
    "Utah": [("Moab", "UT"), ("Green River", "UT"), ("Hanksville", "UT")],
    "Big Sur": [("Monterey", "CA"), ("Cambria", "CA"), ("Salinas", "CA")],
    "Badlands": [("Wall", "SD"), ("Rapid City", "SD"), ("Kadoka", "SD")],
    "Olympic Peninsula": [("Port Angeles", "WA"), ("Forks", "WA"), ("Aberdeen", "WA")],
    "Joshua Tree": [("Twentynine Palms", "CA"), ("Yucca Valley", "CA"), ("Indio", "CA")],
    "Glacier": [("Whitefish", "MT"), ("Browning", "MT"), ("Kalispell", "MT")],
    "Outer Banks": [("Nags Head", "NC"), ("Hatteras", "NC"), ("Manteo", "NC")],
    "Ozarks": [("Harrison", "AR"), ("Branson", "MO"), ("Jasper", "AR")],
    "Grand Canyon": [("Tusayan", "AZ"), ("Williams", "AZ"), ("Flagstaff", "AZ")],
    "Death Valley": [("Beatty", "NV"), ("Lone Pine", "CA"), ("Pahrump", "NV")],
    "Oregon Coast": [("Newport", "OR"), ("Florence", "OR"), ("Coos Bay", "OR")],
    "Black Hills": [("Custer", "SD"), ("Hill City", "SD"), ("Rapid City", "SD")],
    "Moab": [("Moab", "UT"), ("Monticello", "UT"), ("Green River", "UT")],
    "Yellowstone": [("West Yellowstone", "MT"), ("Gardiner", "MT"), ("Cody", "WY")],
    "Zion": [("Springdale", "UT"), ("Hurricane", "UT"), ("St. George", "UT")],
    "White Sands": [("Alamogordo", "NM"), ("Las Cruces", "NM"), ("Tularosa", "NM")],
    "Great Smoky Mountains": [("Gatlinburg", "TN"), ("Cherokee", "NC"), ("Pigeon Forge", "TN")],
    "Acadia": [("Bar Harbor", "ME"), ("Ellsworth", "ME"), ("Bangor", "ME")],
    "Sedona": [("Sedona", "AZ"), ("Cottonwood", "AZ"), ("Flagstaff", "AZ")],
    "Sierra Nevada": [("Bishop", "CA"), ("Mammoth Lakes", "CA"), ("Lee Vining", "CA")],
]
let months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

func receiptDate(_ year: Int, _ month: Int, _ day: Int) -> String {
    switch year {
    case ...2010: String(format: "%02d/%02d/%04d", month, day, year)
    case 2011...2017: String(format: "%04d-%02d-%02d", year, month, day)
    default: "\(day) \(months[month - 1]) \(year)"
    }
}

// The trips again, in the order written above, read back from the folders on disk.
for year in years {
    let tripFolders = try fm.contentsOfDirectory(atPath: output.appendingPathComponent("\(year)").path).sorted()
    var lines = ["date,town,state,gallons,price,total"]
    // A rough price per gallon for the year (made up, rising over time with some wobble).
    let basePrice = 2.10 + Double(year - 2005) * 0.07 + Double(roll(-20...20)) / 100
    var month = roll(3...6)
    for folder in tripFolders {
        let place = String(folder.dropFirst("\(year) - ".count))
        var day = roll(1...20)
        func stop(_ town: (String, String)) {
            let gallons = Double(roll(90...240)) / 10
            let price = basePrice + Double(roll(-15...25)) / 100
            lines.append(String(format: "%@,%@,%@,%.1f,%.2f,%.2f", receiptDate(year, month, day), town.0, town.1,
                                gallons, price, gallons * price))
            day = min(day + roll(1...3), 28)
        }
        stop(("Kanab", "UT"))   // home: every trip starts with a full tank
        for _ in 0..<roll(2...5) { stop(pick(fuelTowns[place] ?? [("Kanab", "UT")])) }
        month = min(month + roll(1...3), 12)
    }
    let ending = year == 2016 ? "\r\n" : "\n"   // one file saved on a Windows machine
    try write("receipts/fuel-\(year).csv", lines.joined(separator: ending) + ending)
}

// MARK: - Step 9: Quote Canyon's awkward names and Fork Junction's campsite ratings
// Drawn from a second generator with its own seed, so nothing above changes.

var rng2 = SplitMix64(seed: 2009)
func roll2(_ range: ClosedRange<Int>) -> Int { Int.random(in: range, using: &rng2) }

// Folder and file names that need quoting: spaces, a $, brackets, parentheses and a quote.
try write("favourites/$ave for later/canyon.txt", """
    Canyon de Chelly, Arizona.
    Spider Rock at sunset, from the South Rim overlook.
    Go back in October.

    """)
try write("favourites/best of 2019 [final].txt", "Black Hills, then White Sands. Best summer.\n")
try write("favourites/budget $40 a day.txt", "Fuel first, then food, then everything else.\n")
try write("favourites/Zion (Mags's pick)/notes.txt", "The Narrows, in September.\n")

// Campsite ratings, written three ways over the years: "N/5", "N/10" and stars ("****").
// Normalised to 10, Muley Point is the only 10.
let campsites: [(String, String)] = [
    ("Alstrom Point", "UT"), ("Kaiser Pass", "CA"), ("Goosenecks", "UT"), ("Valley of the Gods", "UT"),
    ("Toroweap", "AZ"), ("Alabama Hills", "CA"), ("Sage Creek", "SD"), ("Kirk Creek", "CA"),
    ("Ruby Beach", "WA"), ("Bowman Lake", "MT"), ("Oregon Inlet", "NC"), ("Buffalo Point", "AR"),
    ("Mather", "AZ"), ("Mesquite Spring", "NV"), ("Cape Lookout", "OR"), ("Wolf Creek", "SD"),
    ("Willow Flat", "UT"), ("Slough Creek", "WY"), ("Watchman", "UT"), ("Aguirre Spring", "NM"),
    ("Cades Cove", "TN"), ("Blackwoods", "ME"), ("Manzanita Lake", "CA"), ("Rock Creek", "CA"),
]
var ratingLines = ["# Campsites, and how good they were. (I never could decide how to score them.)"]
for (index, site) in campsites.enumerated() {
    let rating: String
    switch index % 3 {
    case 0: rating = "\(roll2(2...4))/5"
    case 1: rating = "\(roll2(3...9))/10"
    default: rating = String(repeating: "*", count: roll2(2...4))
    }
    ratingLines.append("\(site.0), \(site.1) | \(rating)")
}
ratingLines.insert("Muley Point, UT | *****", at: 1 + roll2(5...18))
try write("campsites.txt", ratingLines.joined(separator: "\n") + "\n")

// MARK: - Step 11: photo dates (and more photos) for Switchback Ridge
// A third generator with its own seed. Every photo gets a "Taken:" date inside its trip, and
// each trip gets more photos, bringing the drive to about four hundred. One day is made the
// clear busiest (Leg 6's postcard).

var rng3 = SplitMix64(seed: 2015)
func roll3(_ range: ClosedRange<Int>) -> Int { Int.random(in: range, using: &rng3) }
func dateString(_ year: Int, _ month: Int, _ day: Int) -> String { String(format: "%04d-%02d-%02d", year, month, day) }
let daysInMonth = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]

var photoCounter = 1000
var perDay: [String: Int] = [:]
var tripDays: [(folder: String, place: String, year: Int, dates: [String])] = []
for year in years {
    for folder in try fm.contentsOfDirectory(atPath: output.appendingPathComponent("\(year)").path).sorted() {
        let trip = "\(year)/\(folder)"
        let place = String(folder.dropFirst("\(year) - ".count))
        let notes = try String(contentsOf: output.appendingPathComponent("\(trip)/notes.txt"), encoding: .utf8)
        let nights = Int(notes.split(separator: "\n").first { $0.hasPrefix("Nights:") }?.split(separator: " ").last ?? "3") ?? 3
        // The trip's days, from a start date (kept inside one month for simplicity).
        let month = roll3(4...10)
        let days = min(nights + 1, daysInMonth[month - 1])
        let first = roll3(1...(daysInMonth[month - 1] - days + 1))
        let dates = (0..<days).map { dateString(year, month, first + $0) }
        tripDays.append((trip, place, year, dates))
        // The photos already on the drive, then more.
        let photoFolder = output.appendingPathComponent("\(trip)/photos")
        var names = try fm.contentsOfDirectory(atPath: photoFolder.path).sorted()
        for _ in 0..<roll3(4...9) {
            let n = photoCounter
            photoCounter += roll3(1...4)
            let name: String = switch roll3(0...3) {
            case 0: String(format: "IMG_%04d.JPG", n)
            case 1: "img_\(n).jpeg"
            case 2: "photo \(n).jpg"
            default: String(format: "DSC%05d.JPG", n)
            }
            names.append(name)
            try write("\(trip)/photos/\(name)", "not really a photo: \(place) \(year) #\(n)\n")
        }
        for name in names {
            let url = photoFolder.appendingPathComponent(name)
            let firstLine = (try String(contentsOf: url, encoding: .utf8)).split(separator: "\n").first.map(String.init) ?? ""
            let date = dates[roll3(0...(dates.count - 1))]
            perDay[date, default: 0] += 1
            try write("\(trip)/photos/\(name)", firstLine + "\nTaken: \(date)\n")
        }
    }
}
// The busiest day: one day of one trip gets enough extra photos to be the clear winner.
let busiestTrip = tripDays[roll3(0...(tripDays.count - 1))]
let busiestDate = busiestTrip.dates[roll3(0...(busiestTrip.dates.count - 1))]
let needed = (perDay.values.max() ?? 0) - (perDay[busiestDate] ?? 0) + 6
for _ in 0..<needed {
    let n = photoCounter
    photoCounter += 1
    try write("\(busiestTrip.folder)/photos/IMG_\(n).JPG", "not really a photo: \(busiestTrip.place) \(busiestTrip.year) #\(n)\nTaken: \(busiestDate)\n")
}

// MARK: - Step 13: Mags's dotfiles for Dotfile Harbor
// Copied from her laptop into laptop/. Fixed text, no randomness, so nothing above changes.
// (The drive was mounted at ~/Drive on the laptop; `home` points at her last Big Sur trip.)
try write("laptop/.zshenv", """
    # Read by every zsh, scripts too. Keep it short.
    export EDITOR=nano
    export DRIVE="$HOME/Drive"

    """)
try write("laptop/.zprofile", """
    # Login shells only: on a Mac, every new Terminal window.
    path=(/opt/homebrew/bin $path)

    """)
try write("laptop/.zshrc", """
    # Interactive shells. Mags, 2024. If you're reading this, the van is yours.
    setopt AUTO_CD            # type a folder's name to go there
    setopt HIST_IGNORE_DUPS
    HISTSIZE=5000
    PROMPT='%F{yellow}%1~%f %# '

    alias ll='ls -lhG'
    alias drive='cd "$DRIVE"'
    alias trips='ls -d "$DRIVE"/*/*/'
    alias home='cd "$DRIVE/2024/2024 - Big Sur"'

    autoload -Uz zmv

    """)
try write("laptop/.bash_profile", """
    # From before the Mac switched to zsh (2019). Bash read this one at login.
    export PS1='\\W \\$ '
    alias ll='ls -lh'

    """)

// MARK: - Step 14: Mags's favourite shot, for Mac Mesa and the finale
// A real (small, uncompressed) TIFF image, so macOS's sips can read its size and the date it was
// taken (the TIFF DateTime tag). Drawn from fixed numbers, no randomness, so nothing above changes.
// The date falls on the 2011 Acadia trip (photos there are "Taken: 2011-10-27"); the finale
// matches the two up to find the place she marked "come back here".
func tiff(width: Int, height: Int, dateTime: String, pixel: (Int, Int) -> (UInt8, UInt8, UInt8)) -> Data {
    var pixels = Data(capacity: width * height * 3)
    for y in 0..<height { for x in 0..<width { let p = pixel(x, y); pixels.append(contentsOf: [p.0, p.1, p.2]) } }
    let date = Array(dateTime.utf8) + [0]
    // Header, then one IFD, then the bits-per-sample values, the date, and the pixels.
    let entries: [(tag: UInt16, type: UInt16, count: UInt32, value: UInt32)] = [
        (256, 3, 1, UInt32(width)), (257, 3, 1, UInt32(height)), (258, 3, 3, 0), (259, 3, 1, 1),
        (262, 3, 1, 2), (273, 4, 1, 0), (277, 3, 1, 3), (278, 3, 1, UInt32(height)),
        (279, 4, 1, UInt32(pixels.count)), (306, 2, UInt32(date.count), 0),
    ]
    let ifd = 8
    let bitsAt = ifd + 2 + 12 * entries.count + 4
    let dateAt = bitsAt + 6
    let pixelsAt = dateAt + date.count
    var out = Data()
    func u16(_ v: UInt16) { out.append(contentsOf: [UInt8(v & 0xff), UInt8(v >> 8)]) }
    func u32(_ v: UInt32) { for shift in stride(from: 0, to: 32, by: 8) { out.append(UInt8((v >> UInt32(shift)) & 0xff)) } }
    out.append(contentsOf: Array("II".utf8)); u16(42); u32(UInt32(ifd))
    u16(UInt16(entries.count))
    for e in entries {
        u16(e.tag); u16(e.type); u32(e.count)
        switch e.tag {
        case 258: u32(UInt32(bitsAt))
        case 273: u32(UInt32(pixelsAt))
        case 306: u32(UInt32(dateAt))
        default: if e.type == 3 { u16(UInt16(e.value)); u16(0) } else { u32(e.value) }
        }
    }
    u32(0)
    u16(8); u16(8); u16(8)
    out.append(contentsOf: date)
    out.append(pixels)
    return out
}
// Sunrise over the sea from a mountain top: sky graded from deep blue to orange, a low sun, a
// dark ridge in front, the sea below.
let shot = tiff(width: 160, height: 120, dateTime: "2011:10:27 06:58:12") { x, y in
    let ridge = 92 - Int(14 * sin(Double(x) / 23.0)) - (x > 100 ? (x - 100) / 3 : 0)
    if y >= ridge { return (24, 22, 30) }
    if y > 70 { return (UInt8(40 + (y - 70)), UInt8(70 + (y - 70)), 110) }   // sea
    let dx = Double(x - 112), dy = Double(y - 64)
    if dx * dx + dy * dy < 81 { return (255, 214, 120) }                     // sun
    let t = Double(y) / 70
    return (UInt8(40 + 210 * t), UInt8(50 + 110 * t), UInt8(120 - 40 * t))
}
let shotURL = output.appendingPathComponent("favourites/come back here.tiff")
try fm.createDirectory(at: shotURL.deletingLastPathComponent(), withIntermediateDirectories: true)
try shot.write(to: shotURL)

print("Wrote the glovebox drive (seed \(seed), \(years.count) years) to \(output.path)")
