expect_exit 0
expect_tree "photos/
photos/2019-0042.jpg
photos/2019-0043.jpg
photos/2019-0107.jpg
photos/beach.JPG
photos/notes.txt" --label "IMG_ files renamed; the others left alone"
expect_used zmv --label "Uses zmv"
