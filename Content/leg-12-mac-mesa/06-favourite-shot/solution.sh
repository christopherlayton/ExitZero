#!/usr/bin/env bash
# Print the favourite shot's size (WxH), when it was taken, and the trip it was taken on.
shot="favourites/come back here.tiff"
width=$(sips -g pixelWidth "$shot" | awk '/pixelWidth:/ { print $2 }')
height=$(sips -g pixelHeight "$shot" | awk '/pixelHeight:/ { print $2 }')
taken=$(sips -g creation "$shot" | awk '/creation:/ { print $2, $3 }')
day=${taken%% *}
day=${day//:/-}
echo "${width}x${height}"
echo "$day ${taken#* }"
photo=$(grep -rl "Taken: $day" 20*/)
photo=${photo%%$'\n'*}
trip=${photo#*/}
echo "${trip%%/*}"
