#!/bin/bash

# a new implementation by Nemo, who wants to do things different enough that he's starting over. Also means this is a minimum viable implementation for now

# usage: 
# $1 - shareID
# $2 - baseURL  (optional)
#   defaults to https://homebrewery.naturalcrit.com
#   likely alt to be given is http://localhost:8000

# TODO: consider an entry like backupBrews with it's -b param which gives title and ID in one. I could do one with editURL,shareID,title as a triplet
# ...then calculate the baseURL from the editURL


[ -z "$1" ] && echo "\$1 as shareID. optional \$2 as baseURL (perhaps http://localhost:8000" && exit 1

shareID=$1
baseurl=${2:-https://homebrewery.naturalcrit.com}
dt=$(date +%FT%T)

curl -s "$baseurl/share/$shareID" | grep script.start_app | sed -e 's/.*script.start_app(//g ; s/)..script.*//g' | jq '. | del(.brew ["textBin", "text", "style"] )' > $1.$dt.meta
curl -s "$baseurl/source/$shareID" > $1.$dt

# TODO: 
# * identify what's in textBin, text and style - do they need keeping? (I suspect not because those are in the 'source' ??
# * review the "cleanup" that backupBrews did. Do I need it?
# * rename to the 'Title' from the meta
#   * should I use a commandline Title for the final filename, or use the 'title' field in the meta? 
# * report the version (from the meta) of each brew obtained
#   * maybe report in git log friendly form?

ls -l $1.$dt.meta $1.$dt
