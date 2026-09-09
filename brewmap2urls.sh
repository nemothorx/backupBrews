#!/bin/bash

pubmapcsv=${1:-publications_map.csv}

[ ! -e "$pubmapcsv" ] && echo "!! Please provide a publications_map.csv" && exit 1

# publications_map.csv file is in the format of 
# editURL,shareID,Name
# eg:
# https://homebrewery.naturalcrit.com/edit/DrN454GpPSYO,bW6nQIszIcWa,shadow-bug-example

# This script turns that URL and implied URL into two full URLs:
# https://homebrewery.naturalcrit.com/edit/DrN454GpPSYO  https://homebrewery.naturalcrit.com/share/bW6nQIszIcWa  shadow-bug-example
#

tail -n +2 $pubmapcsv | tr "/," " " | awk '(/^http/) {print $1"//"$2"/edit/"$4"  "$1"//"$2"/share/"$5"  "$6} (! /^http/) {print}'

# TODO:
# * consider renaming the whole "publications_map.csv" thing to "brewmap.csv" for clarity of "homebrewery" and also brevity
# * be smarter about ignoring the first line (assumed to be csv header)
# * consider markdown output (and rename script to brewmapcsv2md)
